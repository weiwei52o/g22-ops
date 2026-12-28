# G22-452 ACL 阶段矩阵生成器
# 输入：evidence\E06_p3_targets.txt（P3 实测）、E07_everyone_scope.txt（Everyone 范围）、E09_entries.txt（入口件）
# 输出：ACL_PHASE_MATRIX.csv（逐对象 × 阶段 × 命令 × 验证 × 回滚 × 失败停止条件）
# 只读：本脚本只读证据文件，不接触任何 ACL
param(
  [string]$Root    = 'D:\G22_CENTER\07_Deploy\G22-452',
  [string]$ProdRoot= 'D:\G22_CENTER\01_Server\Production'
)
$Evidence = Join-Path $Root 'evidence'
$out      = Join-Path $Root 'ACL_PHASE_MATRIX.csv'
$BA  = 'BUILTIN\Administrators'
$SY  = 'NT AUTHORITY\SYSTEM'
$BU  = 'BUILTIN\Users'
$UY  = 'DESKTOP-IAI62H7\youyou'
$SQL = 'NT SERVICE\MSSQL$SQLEXPRESS'
$AP  = 'IIS APPPOOL\G22Ranking'
$bkRoot = Join-Path $Root 'work\acl_backup'

$rows = New-Object System.Collections.Generic.List[object]

# ---- 解析 E06 原始行 ----
$p3 = @()
$e6 = Join-Path $Evidence 'E06_p3_targets.txt'
if(Test-Path -LiteralPath $e6){
  $start = $false
  foreach($l in (Get-Content -LiteralPath $e6 -Encoding UTF8)){
    if($l -match '^## 供矩阵生成使用的原始行'){ $start = $true; continue }
    if(-not $start -or $l -match '^\s*$' -or $l -match '^#'){ continue }
    $parts = $l -split '\|'
    if($parts.Count -lt 5){ continue }
    $p3 += [pscustomobject]@{ Rel=$parts[0]; Files=$parts[1]; Protected=$parts[2]; Explicit=$parts[3]; Latest=$parts[4] }
  }
}

# ---- 解析 Everyone 规模 ----
$evDir = 0; $evFile = 0
$e7 = Join-Path $Evidence 'E07_everyone_scope.txt'
if(Test-Path -LiteralPath $e7){
  foreach($l in (Get-Content -LiteralPath $e7 -Encoding UTF8)){
    if($l -match 'Everyone 显式目录 = (\d+)'){ $evDir = [int]$Matches[1] }
    if($l -match 'Everyone 显式文件 = (\d+)'){ $evFile = [int]$Matches[1] }
  }
}

# ---- 解析入口件数 ----
$entryCount = 0
$e9 = Join-Path $Evidence 'E09_entries.txt'
if(Test-Path -LiteralPath $e9){
  foreach($l in (Get-Content -LiteralPath $e9 -Encoding UTF8)){
    if($l -match '入口文件数 = (\d+)'){ $entryCount = [int]$Matches[1] }
  }
}

# ================= P1：Everyone 显式弱授权清理 =================
$p1Id = 0
foreach($t in @(
  [pscustomobject]@{ Rel='GameServer64_ch1\data'; Note='Everyone:FullControl 显式，覆盖 866 目录 / 24,918 文件' },
  [pscustomobject]@{ Rel='_bak\script_junk_20261213\Event - 副本'; Note='Everyone:FullControl 显式（归档副本）' },
  [pscustomobject]@{ Rel='_bak\script_junk_20261213\Event修改后'; Note='Everyone:FullControl 显式（归档副本）' }
)){
  $p1Id++
  $abs = Join-Path $ProdRoot $t.Rel
  $id  = ('P1-{0:D2}' -f $p1Id)
  $parent = Split-Path $abs -Parent
  $rows.Add([pscustomobject]@{
    Phase='P1'; ID=$id; Class='T9'; Target=$abs; Kind='DIR'
    CurrentACL=$t.Note
    TargetACL='去除 Everyone 显式 ACE；其余 ACE 不动（本阶段不收敛继承）'
    Command=('icacls "{0}" /remove:g "Everyone" /T /C' -f $abs)
    Verify=('icacls "{0}" /T /C 输出中 Everyone 命中数=0；目录/文件计数与本阶段前一致（目录 868 / 文件 25450 全量口径）' -f $abs)
    PreStartGuard='可在游戏运行时执行；执行前后不启停任何进程；执行前确认未在云盘同步窗口内'
    Rollback=('先 icacls "{0}" /save "{1}\{2}.acl" /T；回滚 icacls "{3}" /restore "{1}\{2}.acl"' -f $abs,$bkRoot,$id,$parent)
    FailStop='任一子树仍能命中 Everyone -> 停止，不进入 P2'
    Status='READY（待批准）'
  })
}

# ================= P2：Production 根断链 + 入口件收敛 =================
$rootAbs = $ProdRoot
$rows.Add([pscustomobject]@{
  Phase='P2'; ID='P2-01'; Class='T1/T6'; Target=$rootAbs; Kind='DIR'
  CurrentACL='Protected=False；8 条 ACE 全继承自 D:\ 卷根（AU:Modify + AU:DELETE(OI/CI) 由此而来）'
  TargetACL='继承关闭；仅保留 Administrators:(OI)(CI)F、SYSTEM:(OI)(CI)F、Users:(OI)(CI)RX；不再出现 Authenticated Users'
  Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)RX"' -f $rootAbs,$BA,$SY,$BU)
  Verify='Get-Acl -> AreAccessRulesProtected=True；ACE 身份集合 ⊆ {Administrators,SYSTEM,Users}；Authenticated Users 命中=0'
  PreStartGuard='停机窗口执行（子对象继承会批量重算）；执行前确认 12 个游戏进程=0、端口未监听'
  Rollback=('先 icacls "{0}" /save "{1}\P2-01.acl" /T；回滚 icacls "{0}" /restore "{1}\P2-01.acl"' -f $rootAbs,$bkRoot)
  FailStop='断链后若关键目录出现“预期可写却不可写”且窗口内无法完成 P3 -> 整段回滚（P2 与 P3 必须同窗口）'
  Status='READY（待批准，须与 P3 同窗口）'
})
$rows.Add([pscustomobject]@{
  Phase='P2'; ID='P2-02'; Class='T1'; Target=(Join-Path $rootAbs '（根下 .bat/.ps1 入口件）'); Kind='SET'
  CurrentACL=('入口件当前继承 AU:Modify，任何交互登录会话可改可删；基线指纹见 E09（' + $entryCount + ' 个）')
  TargetACL='入口件只允许 Administrators/SYSTEM 改写；Users 仅读取执行 RX'
  Command=('对 {0} 个文件逐个执行： icacls "<file>" /inheritance:r /grant:r "{1}:F" "{2}:F" "{3}:RX"' -f $entryCount,$BA,$SY,$BU)
  Verify=('逐个 Get-Acl：Protected=True、无 AU、无 Everyone；入口件 SHA256 与 E09 基线逐个一致（共 ' + $entryCount + ' 个）')
  PreStartGuard='执行前记录 23 个入口件 SHA256（E09 基线）；执行时不运行任何 BAT'
  Rollback=('逐文件 icacls /save 到 {0}\P2-02-<name>.acl；回滚 /restore' -f $bkRoot)
  FailStop='任一入口件哈希与 E09 不符 -> 立即停止并交复核（可能已有未授权改写）'
  Status='READY（待批准）'
})

# ================= P3：日志 / 缓存 / 运行时数据独立授权 =================
$p3Skip = @('publish','Redis-x64-3.2.100')
$idx = 0
foreach($d in $p3){
  if($p3Skip -contains $d.Rel){ continue }
  $idx++
  $abs = Join-Path $ProdRoot $d.Rel
  $id  = ('P3-{0:D2}' -f $idx)
  $parent = Split-Path $abs -Parent
  $latest = if($d.Latest){ $d.Latest } else { '（无文件）' }
  $rows.Add([pscustomobject]@{
    Phase='P3'; ID=$id; Class='T3'; Target=$abs; Kind='DIR'
    CurrentACL=('Protected=False；继承 AU:Modify（AU 可写可删）；文件 {0}；最新写入 {1}' -f $d.Files,$latest)
    TargetACL='断链；仅 Administrators/SYSTEM 全权 + youyou 修改（含 DELETE_CHILD，满足 *.log -> *.log.old 轮转）；不给 Authenticated Users'
    Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)M" /T /C' -f $abs,$BA,$SY,$UY)
    Verify='Get-Acl：Protected=True、身份集合 ⊆ {Administrators,SYSTEM,youyou}；写入抽检（建临时文件后删）成功；文件计数不减'
    PreStartGuard='开服前检查：该目录无锁文件、游戏进程=0；写入抽检必须由 youyou 交互会话执行'
    Rollback=('先 icacls "{0}" /save "{1}\{2}.acl" /T；回滚 icacls "{3}" /restore "{1}\{2}.acl"' -f $abs,$bkRoot,$id,$parent)
    FailStop='写入抽检失败（无法创建/删除临时文件）-> 立即 restore 该目录并停止后续 P3 项'
    Status='READY（待批准）'
  })
}

# Redis：运行时数据
$redisAbs = Join-Path $ProdRoot 'Redis-x64-3.2.100'
$rows.Add([pscustomobject]@{
  Phase='P3'; ID=('P3-{0:D2}' -f ($idx+1)); Class='T3'; Target=$redisAbs; Kind='DIR'
  CurrentACL='Protected=False；继承 AU:Modify；dump.rdb 自 2024-06-19 无新写入'
  TargetACL='断链；Administrators/SYSTEM 全权 + youyou 修改'
  Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)M" /T /C' -f $redisAbs,$BA,$SY,$UY)
  Verify='Get-Acl 断言同上；Redis 启动后 SAVE 可写 dump.rdb（属实施阶段动作）'
  PreStartGuard='Redis 当前未运行；若实施时在运行，先确认 RDB 路径在树内'
  Rollback=('先 icacls "{0}" /save "{1}\P3-Redis.acl" /T；回滚 /restore' -f $redisAbs,$bkRoot)
  FailStop='Redis 启动失败 -> restore 并停止'
  Status='READY（待批准）'
})

# ================= P4：IIS 应用池 =================
$pubAbs = Join-Path $ProdRoot 'publish'
$rows.Add([pscustomobject]@{
  Phase='P4'; ID='P4-01'; Class='T5'; Target=$pubAbs; Kind='DIR'
  CurrentACL='Protected=False；继承 AU:Modify；32 个目录存在 IIS APPPOOL\G22Ranking:ReadAndExecute 显式 ACE'
  TargetACL='断链；Administrators/SYSTEM 全权 + G22Ranking RX；不给 AU'
  Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)RX" /T /C' -f $pubAbs,$BA,$SY,$AP)
  Verify='Get-Acl：apppool ACE 仍在；netsh http show servicestate 队列 G22Ranking 仍在；HTTP 18085 探测非 5xx'
  PreStartGuard='w3wp 未运行（attached=0）；实施后首次访问需观察 500.19/401 类错误'
  Rollback=('先 icacls "{0}" /save "{1}\P4-01.acl" /T；回滚 /restore' -f $pubAbs,$bkRoot)
  FailStop='站点返回 5xx 或 apppool 无法读取 -> restore 并停止'
  Status='READY（待批准；应用池身份配置侧 BLOCKED，只能 ACL 侧收敛）'
})
$wwwAbs = Join-Path $ProdRoot 'wwwroot'
$rows.Add([pscustomobject]@{
  Phase='P4'; ID='P4-02'; Class='T5'; Target=$wwwAbs; Kind='DIR'
  CurrentACL='Protected=False；继承 AU:Modify；含 web/ 静态与 Launcher 发布物'
  TargetACL='断链；Administrators/SYSTEM 全权 + Users RX（公开静态资源需要匿名读）'
  Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)RX" /T /C' -f $wwwAbs,$BA,$SY,$BU)
  Verify='Get-Acl 断言；HTTP 静态资源探测 200'
  PreStartGuard='同上'
  Rollback=('先 icacls "{0}" /save "{1}\P4-02.acl" /T；回滚 /restore' -f $wwwAbs,$bkRoot)
  FailStop='静态资源 403/404 异常 -> restore'
  Status='READY（待批准）'
})

# ================= P5：SQL 数据目录 =================
$i5 = 0
foreach($db in @('D:\g22\_db','D:\g22\_db\g22','D:\g22\_attach')){
  $i5++
  if(-not (Test-Path -LiteralPath $db)){ continue }
  $id = ('P5-{0:D2}' -f $i5)
  $parent = Split-Path $db -Parent
  $rows.Add([pscustomobject]@{
    Phase='P5'; ID=$id; Class='T10'; Target=$db; Kind='DIR'
    CurrentACL='含 MSSQL$SQLEXPRESS:FullControl 显式 ACE，但 AU:Modify 未去除（继承自 D:\ 卷根）'
    TargetACL='仅 MSSQL$SQLEXPRESS / Administrators / SYSTEM；去除 AU 与 Everyone'
    Command=('icacls "{0}" /inheritance:r /grant:r "{1}:(OI)(CI)F" "{2}:(OI)(CI)F" "{3}:(OI)(CI)F" /T /C' -f $db,$SQL,$BA,$SY)
    Verify='SQL 服务可启动；SELECT 数据库可取；DBCC CHECKDB 通过（或至少 master 加载成功）'
    PreStartGuard='执行前必须停止 MSSQL$SQLEXPRESS（文件被占用）；确认无 sqlservr 进程'
    Rollback=('先 icacls "{0}" /save "{1}\{2}.acl" /T；回滚 icacls "{3}" /restore "{1}\{2}.acl"' -f $db,$bkRoot,$id,$parent)
    FailStop='SQL 无法启动或数据库不可访问 -> 立即 restore 并重启 SQL 验证'
    Status='READY（待批准，需单独停机窗口）'
  })
}

# ================= P6：暂缓 =================
$rows.Add([pscustomobject]@{
  Phase='P6'; ID='P6-01'; Class='T11'; Target='（专用服务账号 svc_g22）'; Kind='N/A'
  CurrentACL='当前服务身份=交互操作身份 youyou（无服务账号），最小权限无法到位'
  TargetACL='本轮不实施：继续 00_一键启动全部.bat 交互启动'
  Command='不执行（裁决②：P6 暂缓，不得改造为 Windows 服务）'
  Verify='不适用'
  PreStartGuard='不适用（启动方式不变即满足）'
  Rollback='不适用'
  FailStop='不适用'
  Status='DEFERRED（裁决暂缓）'
})

# ================= P0：卷根禁止触碰 =================
$rows.Add([pscustomobject]@{
  Phase='P0'; ID='P0-01'; Class='T0'; Target='D:\'; Kind='DIR'
  CurrentACL='8 条 ACE 为显式（Production 继承源头）；AU:Modify + AU:DELETE(OI/CI) 在此定义'
  TargetACL='本轮及后续均不修改（裁决①：只处理 Production）'
  Command='不执行（禁止对 D:\ 卷根做任何 icacls 写操作）'
  Verify='保持现状即为满足；G22-452 已实测 SDDL 未变（E04）'
  PreStartGuard='不适用'
  Rollback='不适用'
  FailStop='若发现 D:\ 根 ACL 被改动 -> 立即停止全部 ACL 工作并上报'
  Status='FORBIDDEN（裁决禁止）'
})

$rows | Export-Csv -LiteralPath $out -NoTypeInformation -Encoding UTF8
"ACL_PHASE_MATRIX.csv 行数 = " + $rows.Count
"P1=" + @($rows | Where-Object {$_.Phase -eq 'P1'}).Count + " P2=" + @($rows | Where-Object {$_.Phase -eq 'P2'}).Count + " P3=" + @($rows | Where-Object {$_.Phase -eq 'P3'}).Count + " P4=" + @($rows | Where-Object {$_.Phase -eq 'P4'}).Count + " P5=" + @($rows | Where-Object {$_.Phase -eq 'P5'}).Count + " P6=" + @($rows | Where-Object {$_.Phase -eq 'P6'}).Count + " P0=" + @($rows | Where-Object {$_.Phase -eq 'P0'}).Count
