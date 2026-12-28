# G22-452 只读取证生成器
# 用途：为「ACL 加固实施准备 + 云盘解绑准备 + G22-451 回执补正」采集可复现证据
# 只读：不做任何 Set-Acl / icacls 写操作 / 不改生产文件 / 不启停服务 / 不启动云盘客户端
param(
  [string]$Root    = 'D:\G22_CENTER\07_Deploy\G22-452',
  [string]$ProdRoot= 'D:\G22_CENTER\01_Server\Production',
  [string]$Repo    = 'D:\G22_CENTER\04_Repository\g22-ops',
  [string]$Prev451 = 'D:\G22_CENTER\07_Deploy\G22-451'
)
$ErrorActionPreference = 'Continue'
$Evidence = Join-Path $Root 'evidence'
New-Item -ItemType Directory -Path $Evidence -Force | Out-Null
$Git = 'C:\Program Files\Git\cmd\git.exe'
$stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')

function Write-Ev {
  param([string]$Name, [string[]]$Lines)
  $p = Join-Path $Evidence $Name
  $head = @("# $Name", "# 采集时间 $stamp", "# 采集方式：只读（Get-* / git ls-remote / SQLite 只读副本）", "")
  Set-Content -LiteralPath $p -Value ($head + $Lines) -Encoding UTF8
  "$Name  -> " + $Lines.Count + " 行"
}

# ---------------- E01 Git 三端状态 ----------------
$g = New-Object System.Collections.Generic.List[string]
$g.Add('## 本地引用')
foreach($ref in @('HEAD','refs/heads/main','origin/main','github/main')){
  $v = (& $Git -C $Repo rev-parse $ref 2>&1) -join ' '
  $g.Add(("{0,-18} {1}" -f $ref, $v.Trim()))
}
$g.Add(''); $g.Add('## ls-remote origin (Gitea Private)')
$g.Add(((& $Git -C $Repo ls-remote origin refs/heads/main 2>&1) -join "`n"))
$g.Add(''); $g.Add('## ls-remote github (Public mirror)')
$g.Add(((& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main 2>&1) -join "`n"))
$g.Add(''); $g.Add('## tags')
$g.Add(((& $Git -C $Repo tag -l 2>&1) -join ' '))
$g.Add(''); $g.Add('## log --oneline -10')
$g.Add(((& $Git -C $Repo log --oneline -10 2>&1) -join "`n"))
$g.Add(''); $g.Add('## status --porcelain')
$g.Add(((& $Git -C $Repo status --porcelain 2>&1) -join "`n"))
Write-Ev 'E01_git_state.txt' $g.ToArray() | Out-Null

# ---------------- E02 G22-451 文档旧提交号引用扫描 ----------------
$targets = @('REPORT.md','CHECK.log','SHA256SUMS.txt')
$ids     = @('ed3ef71','59fe840','b5b9f7d','801ae2d','f39490f','f5f3cc1')
$s = New-Object System.Collections.Generic.List[string]
$s.Add('## 文件指纹（扫描时点）')
foreach($n in $targets){
  $fp = Join-Path $Prev451 $n
  if(Test-Path -LiteralPath $fp){
    $fi = Get-Item -LiteralPath $fp
    $s.Add(("{0,-16} {1,9} B  修改 {2}  sha256={3}" -f $n, $fi.Length, $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash))
  } else { $s.Add("$n  MISSING") }
}
$s.Add('')
$s.Add('## 旧/新提交号出现次数（逐文件逐串）')
$s.Add(("{0,-16} {1}" -f 'file', ($ids -join '  ')))
foreach($n in $targets){
  $fp = Join-Path $Prev451 $n
  if(-not (Test-Path -LiteralPath $fp)){ continue }
  $txt = [IO.File]::ReadAllText($fp, [Text.Encoding]::UTF8)
  $counts = foreach($id in $ids){ ([regex]::Matches($txt, [regex]::Escape($id))).Count }
  $s.Add(("{0,-16} {1}" -f $n, ($counts -join '        ')))
}
$s.Add('')
$s.Add('## 命中行原文（REPORT.md / CHECK.log 中出现的旧回执断言）')
foreach($n in @('REPORT.md','CHECK.log')){
  $fp = Join-Path $Prev451 $n
  if(-not (Test-Path -LiteralPath $fp)){ continue }
  $i = 0
  foreach($line in Get-Content -LiteralPath $fp -Encoding UTF8){
    $i++
    if($line -match '59fe840|b5b9f7d|三端一致|回执基准|同步至'){
      $s.Add(("{0}:{1}: {2}" -f $n, $i, $line.Trim()))
    }
  }
}
Write-Ev 'E02_g22451_docs_scan.txt' $s.ToArray() | Out-Null

# ---------------- E03 云盘绑定与客户端状态 ----------------
$c = New-Object System.Collections.Generic.List[string]
$proc = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'ecloud|CloudDisk|syncdisk' })
$c.Add('## 同步客户端进程')
if($proc.Count -eq 0){ $c.Add('进程数=0（未运行）') } else { foreach($x in $proc){ $c.Add(("{0} PID={1} 启动={2}" -f $x.ProcessName,$x.Id,$x.StartTime)) } }
$c.Add('')
$c.Add('## 安装目录 C:\Program Files\ecloud')
if(Test-Path -LiteralPath 'C:\Program Files\ecloud'){
  foreach($f in (Get-ChildItem -LiteralPath 'C:\Program Files\ecloud' -File -Filter '*.exe')){
    $c.Add(("{0,-28} {1,10} B  {2}" -f $f.Name,$f.Length,$f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
  }
} else { $c.Add('未安装') }
$c.Add('')
$c.Add('## 相关服务')
$svc = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'ecloud|Cloud' }
if($svc){ foreach($x in $svc){ $c.Add(("{0} State={1} StartMode={2} StartName={3}" -f $x.Name,$x.State,$x.StartMode,$x.StartName)) } } else { $c.Add('无匹配服务') }
$c.Add('')
$c.Add('## 开机自启项（HKCU/HKLM Run）')
$found=$false
foreach($k in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\Run')){
  if(Test-Path $k){
    foreach($pr in (Get-ItemProperty -Path $k).PSObject.Properties){
      if($pr.Name -like 'PS*'){ continue }
      if("$($pr.Value)" -match 'ecloud'){ $c.Add("$k :: $($pr.Name) = $($pr.Value)"); $found=$true }
    }
  }
}
if(-not $found){ $c.Add('两个 Run 键中无 ecloud 相关自启项') }
$c.Add('')
$c.Add('## 同步仓库库（只读副本解析）')
$dbCopy = Join-Path $Root 'work\ecloud\syncdiskRepoDB.db'
if(Test-Path -LiteralPath $dbCopy){
  $fi = Get-Item -LiteralPath $dbCopy
  $c.Add(("副本 {0} {1} B sha256={2}" -f $fi.Name,$fi.Length,(Get-FileHash -LiteralPath $fi.FullName -Algorithm SHA256).Hash))
  $src='C:\Users\youyou\AppData\Roaming\ecloud\syncdiskDatabase\syncdiskRepoDB.db'
  if(Test-Path -LiteralPath $src){ $c.Add(("原库 {0} B sha256={1}" -f (Get-Item -LiteralPath $src).Length,(Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash)) }
  $Py='C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\python\python.exe'
  $dump = Join-Path $Root 'work\ecloud\dump_repo.py'
  if((Test-Path -LiteralPath $Py) -and (Test-Path -LiteralPath $dump)){
    $c.Add('--- dump_repo.py 输出 ---')
    $c.Add(((& $Py $dump 2>&1) -join "`n"))
  }
} else { $c.Add('副本不存在，未解析') }
$c.Add('')
$c.Add('## 本地目录存在性（解绑不影响本地文件的核验基准）')
foreach($p in @('D:\G22_CENTER','D:\G22_CENTER\01_Server\Production')){
  if(Test-Path -LiteralPath $p){
    $st = Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue
    $c.Add(("{0} 存在；一级条目 {1} 个" -f $p, @($st).Count))
  } else { $c.Add("$p MISSING") }
}
Write-Ev 'E03_cloud_state.txt' $c.ToArray() | Out-Null

# ---------------- E04 Production ACL 现场快照 ----------------
$a = New-Object System.Collections.Generic.List[string]
$acl = Get-Acl -LiteralPath $ProdRoot
$a.Add('## 根对象')
$a.Add("路径      : $ProdRoot")
$a.Add("Owner     : " + $acl.Owner)
$a.Add("Protected : " + $acl.AreAccessRulesProtected)
$a.Add("SDDL      : " + $acl.Sddl)
$a.Add('')
$a.Add('## ACE 明细（Identity / Rights / Inherited / Propagation）')
foreach($e in $acl.Access){
  $a.Add(("{0,-42} {1,-34} inherited={2} prop={3}" -f $e.IdentityReference, $e.FileSystemRights, $e.IsInherited, $e.PropagationFlags))
}
$a.Add('')
$a.Add('## 顶层计数')
$a.Add("顶层条目=" + @(Get-ChildItem -LiteralPath $ProdRoot -Force).Count + " 目录=" + @(Get-ChildItem -LiteralPath $ProdRoot -Directory).Count + " 文件=" + @(Get-ChildItem -LiteralPath $ProdRoot -File).Count)
$a.Add("BAT=" + @(Get-ChildItem -LiteralPath $ProdRoot -File -Filter '*.bat').Count + " PS1=" + @(Get-ChildItem -LiteralPath $ProdRoot -File -Filter '*.ps1').Count)
$a.Add('')
$a.Add('## 关键目录 ACL（改前基线，供 P1–P5 对照）')
$keyDirs = @(
  '.', '_logs', '__DumpEventLog', 'GameServer64_ch1', 'GameServer64_ch1\Log', 'GameServer64_ch1\cache\script_cache', 'GameServer64_ch1\data\db',
  'GameServer64_house', 'GameServer64_house\Log', 'GameServer64_house\cache\script_cache', 'GameServer64_house\data\db',
  'LoginServer64', 'LoginServer64\Log', 'LoginServer64\BLOG', 'LoginServer64\IPAUTHLOG',
  'NpcClient_ch1\Log', 'NpcClient_ch2\Log', 'NpcClient_ch3\Log', 'NpcClient_house\Log',
  'Coordinator64', 'MessengerServer', 'Authenticator', 'AuctionServer', 'DB_XMLServer', 'aura',
  'publish', 'wwwroot', 'Redis-x64-3.2.100', '_bak'
)
foreach($rd in $keyDirs){
  $full = if($rd -eq '.'){ $ProdRoot } else { Join-Path $ProdRoot $rd }
  if(-not (Test-Path -LiteralPath $full)){ $a.Add(("[MISS] {0}" -f $rd)); continue }
  try{
    $x = Get-Acl -LiteralPath $full
    $ev = @($x.Access | Where-Object { $_.IdentityReference -eq 'Everyone' }).Count
    $au = @($x.Access | Where-Object { $_.IdentityReference -like '*Authenticated Users*' }).Count
    $uu = @($x.Access | Where-Object { $_.IdentityReference -like '*\youyou' }).Count
    $a.Add(("[{0}] Protected={1} ACE={2} Everyone={3} AU={4} youyou={5} 显式={6}" -f $rd,$x.AreAccessRulesProtected,@($x.Access).Count,$ev,$au,$uu,@($x.Access | Where-Object { -not $_.IsInherited }).Count))
    foreach($e in ($x.Access | Where-Object { -not $_.IsInherited })){
      $a.Add(("    EXPLICIT {0,-38} {1}" -f $e.IdentityReference, $e.FileSystemRights))
    }
  } catch { $a.Add(("[ERR] {0} : {1}" -f $rd, $_.Exception.Message)) }
}
Write-Ev 'E04_acl_live.txt' $a.ToArray() | Out-Null

# ---------------- E05 IIS / SQL 状态 ----------------
$q = New-Object System.Collections.Generic.List[string]
$sql = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'MSSQL$SQLEXPRESS' }
if($sql){ $q.Add(("MSSQL`$SQLEXPRESS State={0} StartMode={1} StartName={2}" -f $sql.State,$sql.StartMode,$sql.StartName)) } else { $q.Add('MSSQL$SQLEXPRESS 未查询到') }
$q.Add('')
$q.Add('## netsh http show servicestate（摘要）')
try{
  $ns = & netsh http show servicestate view=requestq 2>&1
  $keep = $ns | Where-Object { $_ -match 'Request queue name|Registered URLs|Process IDs|State' }
  foreach($l in ($keep | Select-Object -First 60)){ $q.Add($l.TrimEnd()) }
}catch{ $q.Add('netsh 失败: ' + $_.Exception.Message) }
$q.Add('')
$q.Add('## IIS 应用池配置文件可读性')
foreach($p in @('C:\Windows\System32\inetsrv\config\applicationHost.config','C:\Windows\System32\inetsrv\config\redirection.config')){
  try{ $null=[IO.File]::OpenRead($p); $q.Add("$p 可读") }
  catch { $q.Add("$p READ DENIED -> BLOCKED（" + $_.Exception.GetType().Name + "）") }
}
$q.Add('')
$q.Add('## SQL 数据目录 ACL（P5 目标）')
foreach($p in @('D:\g22\_db','D:\g22\_db\g22','D:\g22\_attach')){
  if(Test-Path -LiteralPath $p){
    try{
      $x = Get-Acl -LiteralPath $p
      $q.Add(("[{0}] Protected={1} ACE={2}" -f $p,$x.AreAccessRulesProtected,@($x.Access).Count))
      foreach($e in $x.Access){ $q.Add(("    {0,-40} {1,-30} inherited={2}" -f $e.IdentityReference,$e.FileSystemRights,$e.IsInherited)) }
    }catch{ $q.Add("[$p] ERR " + $_.Exception.Message) }
  } else { $q.Add("$p MISSING") }
}
Write-Ev 'E05_iis_sql.txt' $q.ToArray() | Out-Null

# ---------------- E06 P3 目标目录实测（日志/缓存/运行时） ----------------
$w = New-Object System.Collections.Generic.List[string]
$w.Add('## P3 候选目录实测（存在性、文件数、Protected、显式 ACE）')
$p3 = @(
  '_logs','__DumpEventLog',
  'GameServer64_ch1\Log','GameServer64_ch1\cache','GameServer64_ch1\cache\script_cache','GameServer64_ch1\data\db',
  'GameServer64_house\Log','GameServer64_house\cache','GameServer64_house\cache\script_cache','GameServer64_house\data\db',
  'LoginServer64\Log','LoginServer64\BLOG','LoginServer64\IPAUTHLOG',
  'NpcClient_ch1\Log','NpcClient_ch2\Log','NpcClient_ch3\Log','NpcClient_house\Log',
  'Coordinator64\log','Coordinator64\Log','MessengerServer\Log','Authenticator\Log','AuctionServer\Log','DB_XMLServer\log','aura\log',
  'Redis-x64-3.2.100','publish'
)
$rows = New-Object System.Collections.Generic.List[string]
foreach($rd in $p3){
  $full = Join-Path $ProdRoot $rd
  if(-not (Test-Path -LiteralPath $full)){ $w.Add("[MISS] $rd"); continue }
  try{
    $x = Get-Acl -LiteralPath $full
    $files = @(Get-ChildItem -LiteralPath $full -Recurse -File -Force -ErrorAction SilentlyContinue).Count
    $latest = Get-ChildItem -LiteralPath $full -Recurse -File -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $w.Add(("[{0}] 文件={1} Protected={2} 显式={3} Everyone={4} AU={5} 最新写={6}" -f $rd,$files,$x.AreAccessRulesProtected,@($x.Access|Where-Object{-not $_.IsInherited}).Count,@($x.Access|Where-Object{$_.IdentityReference -eq 'Everyone'}).Count,@($x.Access|Where-Object{$_.IdentityReference -like '*Authenticated Users*'}).Count,($(if($latest){$latest.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}else{'无文件'}))))
    $rows.Add(('{0}|{1}|{2}|{3}|{4}' -f $rd,$files,$x.AreAccessRulesProtected,@($x.Access|Where-Object{-not $_.IsInherited}).Count,($(if($latest){$latest.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}else{''}))))
  }catch{ $w.Add("[ERR] $rd : " + $_.Exception.Message) }
}
$w.Add('')
$w.Add('## 供矩阵生成使用的原始行（相对路径|文件数|Protected|显式ACE数|最新写入）')
foreach($r in $rows){ $w.Add($r) }
Write-Ev 'E06_p3_targets.txt' $w.ToArray() | Out-Null

# ---------------- E07 Everyone 显式授权范围（复用 G22-451 全树扫描结果并复核计数） ----------------
$v = New-Object System.Collections.Generic.List[string]
$e4d = Join-Path $Prev451 'evidence\E04_explicit_ace_dirs.csv'
$e4f = Join-Path $Prev451 'evidence\E04_explicit_ace_files.csv'
foreach($fp in @($e4d,$e4f)){
  if(Test-Path -LiteralPath $fp){
    $fi=Get-Item -LiteralPath $fp
    $v.Add(("输入 {0} {1} B sha256={2}" -f $fi.Name,$fi.Length,(Get-FileHash -LiteralPath $fi.FullName -Algorithm SHA256).Hash))
  } else { $v.Add("输入缺失: $fp") }
}
$dirs = Import-Csv -LiteralPath $e4d
$files = Import-Csv -LiteralPath $e4f
$evDirs = @($dirs | Where-Object { $_.Explicit -like '*Everyone*' })
$evFiles= @($files | Where-Object { $_.Explicit -like '*Everyone*' })
$v.Add('')
$v.Add("Everyone 显式目录 = " + $evDirs.Count)
$v.Add("Everyone 显式文件 = " + $evFiles.Count)
$v.Add("按顶层目录（目录）：")
$evDirs | Group-Object TopDir | ForEach-Object { $v.Add(("  {0,-22} {1}" -f $_.Name,$_.Count)) }
$v.Add("按顶层目录（文件）：")
$evFiles | Group-Object TopDir | ForEach-Object { $v.Add(("  {0,-22} {1}" -f $_.Name,$_.Count)) }
$v.Add('')
$v.Add('GameServer64_ch1 二级分布（目录）：')
$evDirs | Where-Object { $_.TopDir -eq 'GameServer64_ch1' } | ForEach-Object { ($_.RelPath -split '\\')[2] } | Group-Object | Sort-Object Count -Descending | ForEach-Object { $v.Add(("  {0,-22} {1}" -f $_.Name,$_.Count)) }
Write-Ev 'E07_everyone_scope.txt' $v.ToArray() | Out-Null

# ---------------- E09 入口文件清单（P2/T1 对象） ----------------
$e = New-Object System.Collections.Generic.List[string]
$e.Add('## Production 根入口文件（.bat / .ps1）逐个指纹 + ACL 概况')
$entries = @(Get-ChildItem -LiteralPath $ProdRoot -File | Where-Object { $_.Extension -in '.bat','.ps1' } | Sort-Object Name)
$e.Add("入口文件数 = " + $entries.Count + "（bat=" + @($entries | Where-Object {$_.Extension -eq '.bat'}).Count + " ps1=" + @($entries | Where-Object {$_.Extension -eq '.ps1'}).Count + "）")
$e.Add(("{0,-34} {1,8} {2,-19} {3} {4}" -f 'Name','Bytes','LastWrite','SHA256(16)','ACL'))
foreach($f in $entries){
  $x = Get-Acl -LiteralPath $f.FullName
  $ex = @($x.Access | Where-Object { -not $_.IsInherited }).Count
  $e.Add(("{0,-34} {1,8} {2,-19} {3} Protected={4} 显式={5}" -f $f.Name,$f.Length,$f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'),(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.Substring(0,16),$x.AreAccessRulesProtected,$ex))
}
$e.Add('')
$e.Add('## 应用池显式授权目录（P4 对象，源自 G22-451 E04 dirs）')
$ap = @($dirs | Where-Object { $_.Explicit -like '*AppPool*' })
$e.Add("应用池显式目录 = " + $ap.Count)
foreach($x in ($ap | Select-Object -First 40)){ $e.Add("  " + $x.RelPath + " :: " + $x.Explicit) }
if($ap.Count -gt 40){ $e.Add("  ... 其余 " + ($ap.Count - 40) + " 条同属 publish 子目录") }
Write-Ev 'E09_entries.txt' $e.ToArray() | Out-Null

# ---------------- E08 复现说明 ----------------
$r = New-Object System.Collections.Generic.List[string]
$r.Add('1. 全部命令只读：Get-Acl / Get-ChildItem / Get-FileHash / Get-CimInstance / netsh http show servicestate / git ls-remote。')
$r.Add('2. 未执行：icacls 任何写参数、Set-Acl、服务启停、BAT、云盘客户端、清空日志、任何移动/删除。')
$r.Add('3. 云盘库只做「复制后只读解析」，原库未改动（哈希见 E03）。')
$r.Add('4. Everyone 范围复用 G22-451 全树扫描产物（E04 CSV，含哈希），本轮不重扫全树以免 3–4 分钟重复扫描与日志写入干扰。')
$r.Add('5. 复跑：pwsh -NoProfile -File scripts\gen_evidence.ps1（参数可覆盖 Root/ProdRoot/Repo/Prev451）。')
$r.Add('6. 已知限制：非提升会话下 server_gmsecret / inetsrv\config 不可读 -> BLOCKED；游戏进程未运行 -> 运行时令牌 NOT TESTED。')
Write-Ev 'E08_repro_notes.txt' $r.ToArray() | Out-Null

"`n=== 证据生成完成 ==="
Get-ChildItem -LiteralPath $Evidence -File | Select-Object Name,Length | Format-Table -AutoSize
