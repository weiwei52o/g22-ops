# G22-451 构建 ACL_INVENTORY / SERVICE_IDENTITY / WRITE_DEPENDENCY_MATRIX（只读，不修改任何 ACL）
$ErrorActionPreference = 'Continue'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$OutDir   = 'D:\G22_CENTER\07_Deploy\G22-451'
$Ev       = Join-Path $OutDir 'evidence'

function Decode-Rights2([string]$Rights) {
    $v = 0L
    if ($Rights -match '^-?\d+$') { $v = [int64]$Rights } else { return $Rights }
    if ($v -lt 0) { $v = $v + 4294967296 }
    $map = @(
        @(0x10000000,'GENERIC_ALL'), @(0x80000000,'GENERIC_READ'), @(0x40000000,'GENERIC_WRITE'), @(0x20000000,'GENERIC_EXECUTE'),
        @(0x1,'READ_DATA'), @(0x2,'WRITE_DATA'), @(0x4,'APPEND_DATA'), @(0x8,'READ_EA'), @(0x10,'WRITE_EA'),
        @(0x20,'EXECUTE'), @(0x40,'DELETE_CHILD'), @(0x80,'READ_ATTR'), @(0x100,'WRITE_ATTR'),
        @(0x10000,'DELETE'), @(0x20000,'READ_CONTROL'), @(0x40000,'WRITE_DAC'), @(0x80000,'WRITE_OWNER'), @(0x100000,'SYNCHRONIZE')
    )
    $parts = @(); foreach ($m in $map) { if (($v -band $m[0]) -ne 0) { $parts += $m[1] } }
    if ($parts.Count -eq 0) { $parts = @('NONE') }
    return ($parts -join '+')
}

function AclDesc([string]$Path) {
    $a = Get-Acl -LiteralPath $Path -ErrorAction Stop
    $h = [ordered]@{
        Owner = $a.Owner; Protected = $a.AreAccessRulesProtected
        Explicit = @($a.Access | Where-Object { -not $_.IsInherited }).Count
        AU = ''; EV = ''; US = ''; AD = ''; SY = ''; AP = ''; SQ = ''; OT = @()
    }
    foreach ($ace in $a.Access) {
        $id = $ace.IdentityReference.Value
        $flg = if ($ace.IsInherited) { 'I' } else { 'E' }
        $inh = ($ace.InheritanceFlags.ToString() -replace 'None','') + ($ace.PropagationFlags.ToString() -replace 'None','')
        $d = $flg + ':' + (Decode-Rights2 $ace.FileSystemRights.ToString()) + $(if ($inh) { '(' + $inh + ')' } else { '' })
        switch -Regex ($id) {
            'Authenticated Users'      { $h.AU = (($h.AU, $d) | Where-Object {$_}) -join ' | ' }
            '^Everyone$'               { $h.EV = (($h.EV, $d) | Where-Object {$_}) -join ' | ' }
            'BUILTIN\\Users$'          { $h.US = (($h.US, $d) | Where-Object {$_}) -join ' | ' }
            'BUILTIN\\Administrators'  { $h.AD = (($h.AD, $d) | Where-Object {$_}) -join ' | ' }
            'NT AUTHORITY\\SYSTEM'     { $h.SY = (($h.SY, $d) | Where-Object {$_}) -join ' | ' }
            'APPPOOL\\'                { $h.AP = (($h.AP, ($id + '=' + $d)) | Where-Object {$_}) -join ' | ' }
            'MSSQL\$SQLEXPRESS'        { $h.SQ = (($h.SQ, $d) | Where-Object {$_}) -join ' | ' }
            default                    { $h.OT += ($id + '=' + $d) }
        }
    }
    $h.Others = (($h.OT | Select-Object -Unique) -join ';')
    return $h
}

# 运行时角色 / 必需访问 / 目标 ACL 类
function Classify([string]$rel) {
    $r = $rel -replace '/','\'
    if ($r -eq '.') { return @('ENTRY_ROOT','Read+Exec（启动脚本与子目录遍历）；内容变更仅管理员','T1_ADMIN_ENTRY') }
    if ($r -eq '.\server_gmsecret') { return @('SECRET','未采集','T7_BLOCKED') }
    if ($r -match '^\.\\(RCSWork|MabiPacker|MabiOpTool|GM工具|工具|架设和修改|充值系统源码|新版登录器和源码|UserMonitor|sqlbak|sqlbak空数据库|_backups|_bak)') { return @('DORMANT_OR_ADMIN','仅管理员维护','T8_ADMIN_ARCHIVE') }
    if ($r -match '^\.\\(wwwroot)') { return @('WEB_CONTENT','IIS/应用池读；发布与改版仅管理员','T5_APPPOOL_RX') }
    if ($r -match '^\.\\排行榜服务器代码') { return @('RANKING_WEB','应用池 G22Ranking 只读','T5_APPPOOL_RX') }
    if ($r -match '^\.\\_master') { return @('PUBLISH_PORTAL','发布工具写入（Launcher/updates）','T4_ADMIN_PUBLISH_RW') }
    if ($r -eq '.\_logs') { return @('LOG_SINK','创建/追加/改名/删除（_start_all.ps1 重定向 + .log->.log.old）','T3_LOG_RW') }
    if ($r -eq '.\__DumpEventLog') { return @('LOG_SINK','写入事件日志转储','T3_LOG_RW') }
    if ($r -match '\\cache\\script_cache$') { return @('CACHE_RW','创建/替换/删除（脚本缓存重建 26,887 / 53,738 文件）','T3_LOG_RW') }
    if ($r -match '\\cache$') { return @('CACHE_RW','创建/替换/删除','T3_LOG_RW') }
    if ($r -match '\\Log$' -or $r -match '\\Log\\' -or $r -match '\\log$' -or $r -match '\\BLOG$' -or $r -match 'BLOG\\' -or $r -match 'IPAUTHLOG|INVALIDIPAUTHLOG|IPCHECKLOG|CharacterDBLog') { return @('LOG_SINK','创建/追加（按日目录）','T3_LOG_RW') }
    if ($r -match '\\Dump$') { return @('DUMP_SINK','写入崩溃转储','T3_LOG_RW') }
    if ($r -match '\\data\\db$') { return @('CONFIG_RW','NpcInfo.xml 运行时重写；NPC.xml/CollectionBook 等由运维改写','T2_SERVICE_RW_DATA') }
    if ($r -match '\\data') { return @('DATA_READ','运行时只读（world/color/local/locale/script）','T6_SERVICE_RX') }
    if ($r -eq '.\Redis-x64-3.2.100') { return @('SERVICE_RW','dump.rdb 落盘（当前 2024-06-19 未见新写入）','T2_SERVICE_RW_DATA') }
    return @('PROGRAM','只读执行（exe/dll/资源）；升级仅管理员','T6_SERVICE_RX')
}

$rows = New-Object System.Collections.Generic.List[object]
function AddRow([string]$Scope, [string]$FullPath, [string]$Rel, [string]$Type, [string]$WriteEvidence, [string]$Note) {
    $cls = Classify $Rel
    $row = [ordered]@{
        Scope = $Scope; RelPath = $Rel; Type = $Type
        Owner = ''; Protected = ''; ExplicitACE = ''; AuthenticatedUsers = ''; Everyone = ''
        Users = ''; Administrators = ''; SYSTEM = ''; AppPool = ''; SqlService = ''; OtherIdentities = ''
        RuntimeRole = $cls[0]; RequiredAccess = $cls[1]; TargetACLClass = $cls[2]
        WriteEvidence = $WriteEvidence; LastWriteTime = ''; Note = $Note
    }
    try {
        $h = AclDesc $FullPath
        $row.Owner = $h.Owner; $row.Protected = $h.Protected; $row.ExplicitACE = $h.Explicit
        $row.AuthenticatedUsers = $h.AU; $row.Everyone = $h.EV; $row.Users = $h.US
        $row.Administrators = $h.AD; $row.SYSTEM = $h.SY; $row.AppPool = $h.AP; $row.SqlService = $h.SQ
        $row.OtherIdentities = $h.Others
    } catch {
        $row.Owner = 'BLOCKED_ACL_READ'; $row.Note = ((@($row.Note, 'ACL 读取被拒(Access denied)') | Where-Object {$_}) -join '；')
    }
    try { $row.LastWriteTime = (Get-Item -LiteralPath $FullPath -ErrorAction Stop).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') } catch {}
    $rows.Add([pscustomobject]$row)
}

# 生产根
AddRow 'Production' $ProdRoot '.' 'DIR' '根级 33 文件 12-23~12-24 被改写（BAT/说明txt）' '入口层：20 支 BAT + 3 支 PS1 + 说明文档'
$top = @(Get-ChildItem -LiteralPath $ProdRoot -ErrorAction SilentlyContinue | Sort-Object Name)
foreach ($it in $top) {
    $rel = '.\' + $it.Name
    AddRow 'Production' $it.FullName $rel $(if ($it.PSIsContainer) { 'DIR' } else { 'FILE' }) '' ''
}

# 关键子目录（显式 AddRow：日志/缓存/数据/发布）
$subs = @(
    'GameServer64_ch1\cache', 'GameServer64_ch1\cache\script_cache', 'GameServer64_ch1\Log', 'GameServer64_ch1\Dump',
    'GameServer64_ch1\data', 'GameServer64_ch1\data\db', 'GameServer64_ch1\data\script', 'GameServer64_ch1\data\world',
    'GameServer64_ch1\data\color', 'GameServer64_ch1\data\local', 'GameServer64_ch1\data\locale',
    'GameServer64_house\cache\script_cache', 'GameServer64_house\Log', 'GameServer64_house\data\db',
    'LoginServer64\Log', 'LoginServer64\BLOG', 'LoginServer64\IPAUTHLOG', 'LoginServer64\INVALIDIPAUTHLOG',
    'LoginServer64\IPCHECKLOG', 'LoginServer64\CharacterDBLog', 'LoginServer64\data',
    'NpcClient_ch1\Log\Common', 'NpcClient_ch2\Log\Common', 'NpcClient_ch3\Log\Common', 'NpcClient_ch2\Log\Error',
    'NpcClient_ch3\Log\Error', 'NpcClient_ch2\Log\Network', 'NpcClient_ch3\Log\Network',
    'Coordinator64\log', 'Coordinator64\Log', 'AuctionServer\Log', 'DB_XMLServer\Log', 'aura\log',
    '_master\Launcher', '_master\updates', 'wwwroot\web', 'wwwroot\web\gm', 'wwwroot\web\webshop',
    'publish', 'MessengerServer', 'Authenticator', 'Redis-x64-3.2.100', 'sqlbak', 'UserMonitor'
)
$WEv = @{
    'GameServer64_ch1\cache\script_cache' = '26,887 文件 / 最新 2026-12-27 15:25:58'
    'GameServer64_house\cache\script_cache' = '53,738 文件 / 最新 2026-12-27 15:26:53'
    'GameServer64_ch1\data\db' = '8 文件（NpcInfo.xml 等）最新 2026-12-27 14:57:55'
    'GameServer64_house\data\db' = '8 文件（NpcInfo.xml 等）最新 2026-12-27 14:57:55'
    'GameServer64_ch1\Log' = '10 文件 / 最新 2026-12-27 19:22:47'
    'GameServer64_house\Log' = '8 文件 / 最新 2026-12-27 15:27:50'
    'LoginServer64\BLOG' = '8,861 文件（按日目录 20261223~20261227）'
    'LoginServer64\Log' = '8 文件 / 最新 2026-12-27 19:28:05'
    'LoginServer64\IPAUTHLOG' = '2 文件 / 最新 2026-12-27 19:22:42'
    'NpcClient_ch2\Log\Common' = '12 文件 / 最新 2026-12-27 19:27:52'
    'NpcClient_ch3\Log\Common' = '12 文件 / 最新 2026-12-27 19:27:54'
    '_master\Launcher' = '13 文件 / 最新 2026-12-27 21:43:24（发布签名/清单）'
    'wwwroot\web\gm' = '4 文件 / 最新 2026-12-25 22:36:54'
    '_master\updates' = 'data\local\xml 4 文件 / 最新 2026-12-26 14:02:13'
}
foreach ($s in $subs) {
    $full = Join-Path $ProdRoot $s
    if (Test-Path -LiteralPath $full) {
        AddRow 'Production' $full ('.\' + $s) 'DIR' $WEv[$s] ''
    } else {
        $rows.Add([pscustomobject][ordered]@{
            Scope='Production'; RelPath=('.\' + $s); Type='DIR'; Owner='NOT_PRESENT'; Protected=''; ExplicitACE=''
            AuthenticatedUsers=''; Everyone=''; Users=''; Administrators=''; SYSTEM=''; AppPool=''; SqlService=''; OtherIdentities=''
            RuntimeRole='NOT_PRESENT'; RequiredAccess='未配置'; TargetACLClass='T8_ADMIN_ARCHIVE'; WriteEvidence=''; LastWriteTime=''
            Note='目录不存在（组件未启用该日志目录）'
        })
    }
}

# 聚合行（Everyone 显式弱授权）
$d4 = Import-Csv -LiteralPath (Join-Path $Ev 'E04_explicit_ace_dirs.csv')
$f4 = Import-Csv -LiteralPath (Join-Path $Ev 'E04_explicit_ace_files.csv')
$evDirs = @($d4 | Where-Object { $_.Explicit -match 'Everyone=FullControl' })
$evFiles = @($f4 | Where-Object { $_.Explicit -match 'Everyone=FullControl' })
$rows.Add([pscustomobject][ordered]@{
    Scope='Production'; RelPath='[AGG] Everyone=FullControl 显式授权（目录）'; Type='AGGREGATE'
    Owner='—'; Protected='False(全部)'; ExplicitACE=("$($evDirs.Count) 个目录")
    AuthenticatedUsers='同时继承 D:\ 的 AU:Modify'; Everyone='E:FullControl(None/None)'
    Users=''; Administrators=''; SYSTEM=''; AppPool=''; SqlService=''; OtherIdentities=''
    RuntimeRole='CROSS_CUTTING'; RequiredAccess='无任何组件需要 Everyone 全控'
    TargetACLClass='T9_REMOVE_WEAK_ACE'; WriteEvidence=''
    LastWriteTime=''; Note='GameServer64_ch1 866 + _bak 2；必须删除该显式 ACE'
})
$rows.Add([pscustomobject][ordered]@{
    Scope='Production'; RelPath='[AGG] Everyone=FullControl 显式授权（文件）'; Type='AGGREGATE'
    Owner='—'; Protected='False(全部)'; ExplicitACE=("$($evFiles.Count) 个文件")
    AuthenticatedUsers='同时继承 D:\ 的 AU:Modify'; Everyone='E:FullControl(None/None)'
    Users=''; Administrators=''; SYSTEM=''; AppPool=''; SqlService=''; OtherIdentities=''
    RuntimeRole='CROSS_CUTTING'; RequiredAccess='无'
    TargetACLClass='T9_REMOVE_WEAK_ACE'; WriteEvidence=''
    LastWriteTime=''; Note='GameServer64_ch1 24,918 + _bak 532'
})

# 树外依赖（数据库与上级目录）
foreach ($x in @(
    @{ p='D:\';           n='D:\ 卷根（继承源头）'; r='INHERIT_SOURCE' },
    @{ p='D:\G22_CENTER'; n='项目根'; r='PROJECT_ROOT' },
    @{ p='D:\G22_CENTER\01_Server'; n='服务端根'; r='SERVER_ROOT' },
    @{ p='D:\g22\_db';    n='SQL 数据目录'; r='DB_DIR' },
    @{ p='D:\g22\_db\g22'; n='SQL 数据子目录'; r='DB_DIR' },
    @{ p='D:\g22\_attach'; n='SQL 附加库目录'; r='DB_DIR' }
)) {
    $cls = switch ($x.r) {
        'DB_DIR' { @('DB_RW','SQL 服务写入（mdf/ldf）','T10_DB_SERVICE_RW') }
        default  { @('ANCESTOR','继承来源层','T0_ANCESTOR_UNCHANGED') }
    }
    $row = [ordered]@{
        Scope = 'OutOfTree'; RelPath = $x.p; Type = 'DIR'
        Owner=''; Protected=''; ExplicitACE=''; AuthenticatedUsers=''; Everyone=''; Users=''; Administrators=''; SYSTEM=''
        AppPool=''; SqlService=''; OtherIdentities=''
        RuntimeRole=$cls[0]; RequiredAccess=$cls[1]; TargetACLClass=$cls[2]
        WriteEvidence=''; LastWriteTime=''; Note=$x.n
    }
    try {
        $h = AclDesc $x.p
        $row.Owner=$h.Owner; $row.Protected=$h.Protected; $row.ExplicitACE=$h.Explicit
        $row.AuthenticatedUsers=$h.AU; $row.Everyone=$h.EV; $row.Users=$h.US; $row.Administrators=$h.AD
        $row.SYSTEM=$h.SY; $row.AppPool=$h.AP; $row.SqlService=$h.SQ; $row.OtherIdentities=$h.Others
    } catch { $row.Owner = 'BLOCKED_ACL_READ' }
    $rows.Add([pscustomobject]$row)
}

$rows | Export-Csv -LiteralPath (Join-Path $OutDir 'ACL_INVENTORY.csv') -NoTypeInformation -Encoding UTF8

# ---------- SERVICE_IDENTITY.csv ----------
$svc = New-Object System.Collections.Generic.List[object]
function AddSvc($T,$N,$Acc,$Evd,$Det,$St,$Conf) { $svc.Add([pscustomobject]@{ SubjectType=$T; Subject=$N; Account=$Acc; Evidence=$Evd; Details=$Det; State=$St; Confidence=$Conf }) }
AddSvc 'InteractiveSession' '当前登录会话（桌面 youyou）' 'DESKTOP-IAI62H7\youyou' 'whoami /groups; query user' 'Administrators 组 deny-only；完整性 Medium(S-1-16-8192)；会话 2 自 2026-12-23 22:15 起处于 Disc 状态' 'DISCONNECTED' 'HIGH'
AddSvc 'Launcher' '00_一键启动全部.bat -> _start_all.ps1' 'DESKTOP-IAI62H7\youyou' 'BAT 内容 + _start_all.ps1 源码 + 文件 Owner 全为 youyou' '以登录会话令牌启动全部 12 个进程；日志重定向到 _logs；未使用 runas/服务包装' 'NOT_RUNNING_NOW' 'HIGH'
AddSvc 'GameProcess' 'XMLDB / LoginServer / Messenger / Authenticator / Auction / Coordinator / CashShop / GameServer ch1+house / NpcClient ch1-3' 'DESKTOP-IAI62H7\youyou' 'Win32_Process 匹配数=0（当前未运行）；文件 Owner=youyou；_logs 与各 Log 目录最新写入=youyou' '全部为交互式用户子进程，非服务；当前无进程 → 运行时令牌属 NOT TESTED（按配置与文件 Owner 推断为 youyou 中完整性）' 'NOT_RUNNING' 'MEDIUM（推断）/NOT TESTED（运行时令牌）'
AddSvc 'WindowsService' 'RCClient / RCServer' 'LocalSystem' 'Win32_Service StartName' 'Both Stopped, Manual，PathName 指向 D:\g22\server_yd\...（已不存在的旧路径）→ 陈旧注册，无实际作用' 'STOPPED' 'HIGH'
AddSvc 'WindowsService' 'MSSQL$SQLEXPRESS' 'NT Service\MSSQL$SQLEXPRESS' 'Win32_Service StartName' 'Running；数据库物理文件位于 D:\g22\_db、D:\g22\_attach（Production 之外）' 'RUNNING' 'HIGH'
AddSvc 'IISAppPool' 'G22Ranking / DefaultAppPool / G22Web（HTTP.sys 队列，18085）' 'IIS APPPOOL\G22Ranking（显式 ACE 旁证）' 'netsh http show servicestate + E04 显式 ACE' '3 个队列均 Active 但 attached=0（无 w3wp 进程）；applicationHost.config 读取被拒 → 应用池身份仅由 ACL 旁证确认' 'IDLE' 'MEDIUM（旁证）/配置读取 BLOCKED'
AddSvc 'ScheduledTask' 'G22_SPACE_MAINT / G22_V2_完整性检查 / G22_V2_每周复盘 / G22_V2_每日整理 / G22_数据库每日备份 / G22_数据库索引维护 / G22_每日维护' 'youyou' 'Get-ScheduledTask Principal.UserId' '均 Ready，动作指向 05_Tools\Scripts\_tools 与 03_Project_Memory\自动化脚本' 'READY' 'HIGH'
AddSvc 'ScheduledTask' 'G22_DB_DailyBackup / G22_内存采样' 'youyou' 'Get-ScheduledTask' 'Disabled' 'DISABLED' 'HIGH'
AddSvc 'SyncAgent' '天翼云盘 7.4.1.0（ecloud）' 'DESKTOP-IAI62H7\youyou（推断：用户级安装、日志在 %APPDATA%）' 'Uninstall 注册表项 + %APPDATA%\ecloud\syncdiskDatabase\syncdiskRepoDB.db' '同步仓库 repoName=G22_CENTER，localPath=D:/G22_CENTER，repoId=3350448，userId=36a8fe20…；createTime=2026-12-23 13:51:30；当前 syncStatus=0/switchStatus=0（已关闭）' 'NOT_RUNNING' 'MEDIUM（本地库证据）/进程身份 NOT TESTED'
$svc | Export-Csv -LiteralPath (Join-Path $OutDir 'SERVICE_IDENTITY.csv') -NoTypeInformation -Encoding UTF8

# ---------- WRITE_DEPENDENCY_MATRIX.csv ----------
$wd = New-Object System.Collections.Generic.List[object]
function AddW($T,$C,$A,$E,$ET,$C2,$Act) { $wd.Add([pscustomobject]@{ TargetPath=$T; Consumer=$C; AccessMode=$A; Evidence=$E; EvidenceType=$ET; Confidence=$C2; ActiveNow=$Act }) }
AddW '_logs' '_start_all.ps1（Start-Process 重定向）' 'Create/Write/Delete(改名 .log->.log.old)' '38 文件，12-27 19:28:06 最新；脚本 Move-Item $out ($out+".old")' 'ObservedFile+Config' 'HIGH' 'Yes(脚本级)'
AddW '_logs\*.log' '各游戏进程 stdout/stderr' 'Write/Append' 'CH1.log 144,367 B / HOUSE.log 142,675 B / NpcClient_ch*.log ~1.1 MB' 'ObservedFile' 'HIGH' 'Yes'
AddW 'GameServer64_ch1\cache\script_cache' 'GameServer(ch1)' 'Create/Write/Delete' '26,887 文件，最新 12-27 15:25:58；含 mint@cache.xml' 'ObservedFile' 'HIGH' 'Yes'
AddW 'GameServer64_house\cache\script_cache' 'GameServer(house)' 'Create/Write/Delete' '53,738 文件，最新 12-27 15:26:53' 'ObservedFile' 'HIGH' 'Yes'
AddW 'GameServer64_ch1\data\db' 'GameServer(ch1) + 运维改写' 'Write(NpcInfo.xml 重生成)/Read(其余)' 'NpcInfo.xml 1,078,254 B 12-27 14:57:55；NPC.xml 12-27 12:20:32' 'ObservedFile' 'MEDIUM（无法区分进程与人工）' 'Yes'
AddW 'GameServer64_house\data\db' 'GameServer(house) + 运维改写' 'Write/Read' 'NpcInfo.xml 12-27 14:57:55；NPC.xml 12-27 12:56:02' 'ObservedFile' 'MEDIUM' 'Yes'
AddW 'GameServer64_ch1\Log' 'GameServer(ch1)' 'Create/Write' '10 文件，最新 12-27 19:22:47（Log20261227.noti）' 'ObservedFile' 'HIGH' 'Yes'
AddW 'GameServer64_house\Log' 'GameServer(house)' 'Create/Write' '8 文件，最新 12-27 15:27:50' 'ObservedFile' 'HIGH' 'Yes'
AddW 'GameServer64_ch1\Dump' 'GameServer(ch1)' 'Create/Write' '3 文件（12-24 00:38:40）' 'ObservedFile' 'MEDIUM' 'Unknown'
AddW 'LoginServer64\BLOG' 'LoginServer' 'Create(按日目录)/Write' '8,861 文件；20261223~20261227 目录' 'ObservedFile' 'HIGH' 'Yes'
AddW 'LoginServer64\Log' 'LoginServer' 'Create/Write' '8 文件，最新 12-27 19:28:05' 'ObservedFile' 'HIGH' 'Yes'
AddW 'LoginServer64\IPAUTHLOG' 'LoginServer' 'Create/Write' '2 文件，12-27 19:22:42' 'ObservedFile' 'HIGH' 'Yes'
AddW 'LoginServer64\INVALIDIPAUTHLOG' 'LoginServer' 'Create/Write' '目录存在（清空日志.bat 引用）' 'Config' 'MEDIUM' 'Unknown'
AddW 'LoginServer64\IPCHECKLOG' 'LoginServer' 'Create/Write' '目录存在（清空日志.bat 引用）' 'Config' 'MEDIUM' 'Unknown'
AddW 'LoginServer64\CharacterDBLog' 'LoginServer' 'Create/Write' '目录存在（清空日志.bat 引用）' 'Config' 'MEDIUM' 'Unknown'
AddW 'NpcClient_ch1\Log\*' 'ClientD(npc001)' 'Create/Write' '8 文件，最新 12-27 19:27:47' 'ObservedFile' 'HIGH' 'Yes'
AddW 'NpcClient_ch2\Log\*' 'ClientD(npc002)' 'Create/Write' '75 文件（Common/Error/Default/Network/PacketCnt/CSAuthModule）' 'ObservedFile' 'HIGH' 'Yes'
AddW 'NpcClient_ch3\Log\*' 'ClientD(npc003)' 'Create/Write' '76 文件，最新 12-27 19:27:54' 'ObservedFile' 'HIGH' 'Yes'
AddW 'Coordinator64\log / Log' 'Coordinator' 'Create/Write' '目录存在但 0 文件（本轮启动未落日志）' 'ObservedDir' 'LOW' 'Unknown'
AddW 'AuctionServer\Log' 'Auction' 'Create/Write' '_logs\Auction.log 730 B（重定向），组件内 Log 0 文件' 'ObservedFile' 'MEDIUM' 'Yes(_logs)'
AddW 'DB_XMLServer\Log / log' 'XMLDB' 'Create/Write' '0 文件；_logs\XMLDB.err.log 1,275 B' 'ObservedFile' 'MEDIUM' 'Yes(_logs)'
AddW 'aura\log' 'aura' 'Create/Write' '0 文件（清空日志.bat 引用该路径）' 'Config' 'LOW' 'Unknown'
AddW 'Redis-x64-3.2.100（工作目录）' 'redis-server.exe' 'Create/Write(dump.rdb)' 'dump.rdb 91 B，mtime 2024-06-19（无新写入）' 'ObservedFile' 'LOW' 'Unknown'
AddW 'publish（CashShop 工作目录）' 'MabinogiCashShop.exe' 'Write?' '_logs\CashShop.log 357 B；组件目录无 Log 子目录' 'ObservedFile' 'LOW' 'Unknown'
AddW 'MessengerServer' 'MabiMessengerServer.exe' 'Write?' '无 Log 目录、无 _logs 文件（消息服曾启动）' 'AbsenceEvidence' 'LOW' 'Unknown'
AddW 'Authenticator' 'Authenticator_Console.exe' 'Write?' '无 Log 目录、无 _logs 文件' 'AbsenceEvidence' 'LOW' 'Unknown'
AddW 'wwwroot（IIS 内容根）' 'IIS / G22Web / G22Ranking 应用池' 'Read' 'ports: HTTP://*:18085/ 、/GUILD/ 、/REGISTER/ 、/RANKING/' 'Config(netsh)' 'MEDIUM' 'Yes(HTTP.sys 注册)'
AddW '排行榜服务器代码\MabinogiRankingWeb\publish' 'IIS APPPOOL\G22Ranking' 'Read+Execute' '32 个目录显式 ACE：IIS APPPOOL\G22Ranking=ReadAndExecute' 'ObservedACL' 'HIGH' 'Unknown'
AddW '_master\Launcher + _master\updates' '发布/更新工具（G22 侧脚本，人工执行）' 'Create/Write/Delete' '13 文件最新 12-27 21:43:24（files.txt.sig）；updates\data\local\xml 12-26' 'ObservedFile' 'MEDIUM' 'Unknown'
AddW '_master\updates（经 wwwroot\web\updates 联接）' 'IIS（更新下载）' 'Read' 'ReparsePoint: wwwroot\web\updates -> _master\updates' 'ObservedFS' 'HIGH' 'Yes'
AddW 'D:\g22\_db、D:\g22\_attach（树外）' 'MSSQL$SQLEXPRESS' 'Write(mdf/ldf)/Read' '显式 ACE：NT SERVICE\MSSQL$SQLEXPRESS=FullControl；服务 Running' 'ObservedACL+Service' 'HIGH' 'Yes'
AddW 'Production 全树' '天翼云盘 ecloud（同步仓库 G22_CENTER）' 'Create/Delete/Write（同步语义）' '18 个“XXX的冲突文件”落于 data\db、cache\script_cache、_master\Launcher、wwwroot\web\china；repoDB 绑定 D:/G22_CENTER' 'ObservedFile+DB' 'MEDIUM（存在同步写入）/删除链 BLOCKED' 'No(当前未运行, switchStatus=0)'
AddW 'Production 根' '手工维护（编辑器/复制/改名）' 'Create/Write/Delete' '根级 33 文件 12-24 21:30 前后被改写' 'ObservedFile' 'MEDIUM' 'Unknown'
$wd | Export-Csv -LiteralPath (Join-Path $OutDir 'WRITE_DEPENDENCY_MATRIX.csv') -NoTypeInformation -Encoding UTF8

'构建完成: ACL_INVENTORY=' + $rows.Count + ' SERVICE_IDENTITY=' + $svc.Count + ' WRITE_DEPENDENCY=' + $wd.Count
'Everyone 目录=' + $evDirs.Count + ' Everyone 文件=' + $evFiles.Count

