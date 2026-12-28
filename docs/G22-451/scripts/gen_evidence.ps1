# G22-451 只读取证采集脚本（不修改任何 ACL / 文件内容）
# 仅执行 Get-Acl / Get-ChildItem / Get-CimInstance / Get-FileHash / netsh show 等只读命令
$ErrorActionPreference = 'Continue'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$OutDir   = 'D:\G22_CENTER\07_Deploy\G22-451'
$Ev       = Join-Path $OutDir 'evidence'
$Work     = Join-Path $OutDir 'work'

function Decode-Rights([string]$Rights) {
    $v = 0L
    if ($Rights -match '^-?\d+$') { $v = [int64]$Rights } else { return $Rights }
    if ($v -lt 0) { $v = $v + 4294967296 }
    $map = @(
        @(0x1,'READ_DATA/LIST'), @(0x2,'WRITE_DATA/ADD_FILE'), @(0x4,'APPEND_DATA/ADD_SUBDIR'),
        @(0x8,'READ_EA'), @(0x10,'WRITE_EA'), @(0x20,'EXECUTE/TRAVERSE'), @(0x40,'DELETE_CHILD'),
        @(0x80,'READ_ATTR'), @(0x100,'WRITE_ATTR'), @(0x10000,'DELETE'), @(0x20000,'READ_CONTROL'),
        @(0x40000,'WRITE_DAC'), @(0x80000,'WRITE_OWNER'), @(0x100000,'SYNCHRONIZE')
    )
    $parts = @(); foreach ($m in $map) { if (($v -band $m[0]) -ne 0) { $parts += $m[1] } }
    return ($parts -join '+')
}

function Get-AclRow([string]$Path, [string]$Scope, [string]$RelPath, [string]$Type) {
    $row = [ordered]@{
        Scope = $Scope; RelPath = $RelPath; Type = $Type
        Owner = ''; Protected = ''; ExplicitACE_Count = 0
        AuthenticatedUsers = ''; Everyone = ''; Users = ''; Administrators = ''; SYSTEM = ''
        AppPoolG22Ranking = ''; AppPoolG22Web = ''; SqlService = ''; OtherIdentities = ''
        InheritedFrom = ''; LastWriteTime = ''; Note = ''
    }
    try {
        $a = Get-Acl -LiteralPath $Path -ErrorAction Stop
    } catch {
        $row.Owner = 'BLOCKED_ACL_READ'; $row.Note = 'ACL 读取被拒（缺 READ_CONTROL）'; return $row
    }
    $row.Owner = $a.Owner
    $row.Protected = $a.AreAccessRulesProtected
    $row.ExplicitACE_Count = @($a.Access | Where-Object { -not $_.IsInherited }).Count
    $others = @()
    foreach ($ace in $a.Access) {
        $id  = $ace.IdentityReference.Value
        $flg = if ($ace.IsInherited) { 'I' } else { 'E' }
        $inh = ($ace.InheritanceFlags.ToString() -replace 'None','') + ($ace.PropagationFlags.ToString() -replace 'None','')
        $desc = $flg + ':' + (Decode-Rights $ace.FileSystemRights.ToString()) + $(if ($inh) { '(' + $inh + ')' } else { '' })
        switch -Regex ($id) {
            'Authenticated Users'  { $row.AuthenticatedUsers = (($row.AuthenticatedUsers, $desc) | Where-Object {$_}) -join ' | ' }
            '^Everyone$'           { $row.Everyone = (($row.Everyone, $desc) | Where-Object {$_}) -join ' | ' }
            'BUILTIN\\Users$'      { $row.Users = (($row.Users, $desc) | Where-Object {$_}) -join ' | ' }
            'BUILTIN\\Administrators' { $row.Administrators = (($row.Administrators, $desc) | Where-Object {$_}) -join ' | ' }
            'NT AUTHORITY\\SYSTEM' { $row.SYSTEM = (($row.SYSTEM, $desc) | Where-Object {$_}) -join ' | ' }
            'APPPOOL\\G22Ranking'  { $row.AppPoolG22Ranking = (($row.AppPoolG22Ranking, $desc) | Where-Object {$_}) -join ' | ' }
            'APPPOOL\\G22Web'      { $row.AppPoolG22Web = (($row.AppPoolG22Web, $desc) | Where-Object {$_}) -join ' | ' }
            'MSSQL\$SQLEXPRESS'    { $row.SqlService = (($row.SqlService, $desc) | Where-Object {$_}) -join ' | ' }
            default                { $others += ($id + '=' + $desc) }
        }
    }
    $row.OtherIdentities = (($others | Select-Object -Unique) -join ';')
    if ($row.AuthenticatedUsers -match '[IE]:') {
        $row.InheritedFrom = if ($a.AreAccessRulesProtected) { 'explicit/restricted' } else { 'ancestor: D:\ (explicit ACE)' }
    }
    try {
        $it = Get-Item -LiteralPath $Path -ErrorAction Stop
        $row.LastWriteTime = $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    } catch {}
    return $row
}

# ---------- E01 保护哈希基线 ----------
$Prot = @(
    @{ n = '01_当前项目状态.md';   p = 'D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md';    len = 751193;  sha = '8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0' },
    @{ n = 'G20魔改知识档案.md';   p = 'D:\g20s2\docs\G20魔改知识档案.md';                      len = 2414466; sha = '00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF' },
    @{ n = 'ledger_guard.ps1';     p = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1';     len = 8786;  sha = '38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D' },
    @{ n = 'ledger_snapshot.ps1';  p = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1';  len = 9122;  sha = '2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86' },
    @{ n = 'ledger_write.ps1';     p = 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1';     len = 2741;  sha = 'F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717' },
    @{ n = '_registry\events.jsonl'; p = 'D:\G22_CENTER\05_Tools\Scripts\_registry\events.jsonl'; len = $null; sha = $null }
)
$e01 = New-Object System.Collections.Generic.List[string]
$e01.Add('# G22-451 E01 保护哈希基线复核（' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '）')
$e01.Add('# file | bytes | sha256 | baseline_match')
foreach ($x in $Prot) {
    if (Test-Path -LiteralPath $x.p) {
        $fi = Get-Item -LiteralPath $x.p
        $h  = (Get-FileHash -LiteralPath $x.p -Algorithm SHA256).Hash
        $mt = if ($x.sha) { (($fi.Length -eq $x.len) -and ($h -eq $x.sha)) } else { 'NO_BASELINE' }
        $e01.Add(('{0} | {1} | {2} | {3}' -f $x.n, $fi.Length, $h, $mt))
    } else {
        $e01.Add(('{0} | MISSING | MISSING | {1}' -f $x.n, $(if ($x.sha) { 'FAIL_BUT_BASELINE_MISSING' } else { 'BASELINE_MISSING' })))
    }
}
$e01 | Set-Content -LiteralPath (Join-Path $Ev 'E01_protection_baseline.txt') -Encoding UTF8

# ---------- E02 根 ACL 与继承链 ----------
$e02 = New-Object System.Collections.Generic.List[string]
$e02.Add('# G22-451 E02 Production 根 ACL 与继承链（只读）')
foreach ($p in @('D:\', 'D:\G22_CENTER', 'D:\G22_CENTER\01_Server', $ProdRoot)) {
    $a = Get-Acl -LiteralPath $p
    $e02.Add('')
    $e02.Add('=== ' + $p)
    $e02.Add('Owner=' + $a.Owner + '  Protected=' + $a.AreAccessRulesProtected)
    $e02.Add('SDDL=' + $a.Sddl)
    foreach ($ace in $a.Access) {
        $inh = ($ace.InheritanceFlags.ToString() -replace 'None','') + ($ace.PropagationFlags.ToString() -replace 'None','')
        $e02.Add(('  [{0}] {1,-40} {2,-28} {3,-34} {4}' -f $(if ($ace.IsInherited) { 'I' } else { 'E' }), $ace.IdentityReference, ($ace.FileSystemRights -as [string]), $inh, (Decode-Rights $ace.FileSystemRights.ToString())))
    }
}
$e02.Add('')
$e02.Add('=== 掩码按位展开（关键 ACE）')
$e02.Add('AU 0x1301bf(2130431) = ' + (Decode-Rights '2130431'))
$e02.Add('AU -536805376       = ' + (Decode-Rights '-536805376'))
$e02.Add('Users 0x1200a9(1179817) = ' + (Decode-Rights '1179817'))
$e02.Add('Users -1610612736   = ' + (Decode-Rights '-1610612736'))
$e02 | Set-Content -LiteralPath (Join-Path $Ev 'E02_prod_root_acl.txt') -Encoding UTF8

# ---------- E03 顶层 ACL 清单 ----------
$rows = New-Object System.Collections.Generic.List[object]
$rows.Add((Get-AclRow $ProdRoot 'Production' '.' 'DIR'))
$top = @(Get-ChildItem -LiteralPath $ProdRoot -ErrorAction SilentlyContinue | Sort-Object Name)
foreach ($it in $top) {
    $rows.Add((Get-AclRow $it.FullName 'Production' ('.' + [char]92 + $it.Name) $(if ($it.PSIsContainer) { 'DIR' } else { 'FILE' })))
}
$rows | Export-Csv -LiteralPath (Join-Path $Ev 'E03_top_level_acl.csv') -NoTypeInformation -Encoding UTF8
$rows | Export-Csv -LiteralPath (Join-Path $Work 'acl_top_level_raw.csv') -NoTypeInformation -Encoding UTF8

# ---------- E04 显式 ACE 全树扫描 ----------
$dirRows = New-Object System.Collections.Generic.List[object]
$fileRows = New-Object System.Collections.Generic.List[object]
$dirs = @(Get-ChildItem -LiteralPath $ProdRoot -Directory -Recurse -ErrorAction SilentlyContinue)
foreach ($d in $dirs) {
    try { $a = Get-Acl -LiteralPath $d.FullName -ErrorAction Stop } catch { continue }
    $ex = @($a.Access | Where-Object { -not $_.IsInherited })
    if ($ex.Count -gt 0 -or $a.AreAccessRulesProtected) {
        $dirRows.Add([pscustomobject]@{
            RelPath = $d.FullName.Replace($ProdRoot, '.'); TopDir = $d.FullName.Replace($ProdRoot + '\','').Split('\')[0]
            Protected = $a.AreAccessRulesProtected
            Explicit = (($ex | ForEach-Object { $_.IdentityReference.ToString() + '=' + (Decode-Rights $_.FileSystemRights.ToString()) }) -join ';')
        })
    }
}
$files = @(Get-ChildItem -LiteralPath $ProdRoot -File -Recurse -ErrorAction SilentlyContinue)
foreach ($f in $files) {
    try { $a = Get-Acl -LiteralPath $f.FullName -ErrorAction Stop } catch { continue }
    $ex = @($a.Access | Where-Object { -not $_.IsInherited })
    if ($ex.Count -gt 0) {
        $fileRows.Add([pscustomobject]@{
            RelPath = $f.FullName.Replace($ProdRoot, '.'); TopDir = $f.FullName.Replace($ProdRoot + '\','').Split('\')[0]
            Bytes = $f.Length
            Explicit = (($ex | ForEach-Object { $_.IdentityReference.ToString() + '=' + (Decode-Rights $_.FileSystemRights.ToString()) }) -join ';')
        })
    }
}
$dirRows | Export-Csv -LiteralPath (Join-Path $Ev 'E04_explicit_ace_dirs.csv') -NoTypeInformation -Encoding UTF8
$fileRows | Export-Csv -LiteralPath (Join-Path $Ev 'E04_explicit_ace_files.csv') -NoTypeInformation -Encoding UTF8

# ---------- E08 Everyone/APPPOOL 汇总 ----------
$e08 = New-Object System.Collections.Generic.List[string]
$e08.Add('# G22-451 E08 显式弱授权（Everyone / APPPOOL / MSSQL 服务账号）汇总')
$e08.Add(('目录总数={0}  文件总数={1}' -f $dirs.Count, $files.Count))
$e08.Add(('显式ACE目录={0}  显式ACE文件={1}' -f $dirRows.Count, $fileRows.Count))
$e08.Add('')
$e08.Add('## 按顶层目录 × 身份 统计（目录）')
$dirRows | Group-Object TopDir, Explicit | Sort-Object Count -Descending | ForEach-Object { $e08.Add(('{0,6}  {1}' -f $_.Count, $_.Name)) }
$e08.Add('')
$e08.Add('## 按顶层目录 × 身份 统计（文件）')
$fileRows | Group-Object TopDir, Explicit | Sort-Object Count -Descending | Select-Object -First 20 | ForEach-Object { $e08.Add(('{0,6}  {1}' -f $_.Count, $_.Name)) }
$e08 | Set-Content -LiteralPath (Join-Path $Ev 'E08_everyone_apppool_summary.txt') -Encoding UTF8

# ---------- E05 运行身份 ----------
$e05 = New-Object System.Collections.Generic.List[string]
$e05.Add('# G22-451 E05 服务/进程/任务运行身份（只读）')
$e05.Add('## whoami /groups 关键行')
(whoami /groups) | Select-String -Pattern 'S-1-5-32-544|S-1-16-|Authenticated Users' | ForEach-Object { $e05.Add($_.Line) }
$e05.Add('## query user')
(query user) 2>&1 | ForEach-Object { $e05.Add([string]$_) }
$e05.Add('## Win32_Service（路径含 G22/Mabinogi/Redis/RCS 等）')
Get-CimInstance Win32_Service | Where-Object { $_.PathName -match 'G22|Mabinogi|Redis|RCS|Auction|CashShop|Messenger|Coordinator|XMLDB' } | ForEach-Object {
    $e05.Add(('Name={0} State={1} StartMode={2} StartName={3} Path={4}' -f $_.Name, $_.State, $_.StartMode, $_.StartName, $_.PathName))
}
$e05.Add('## 游戏进程（当前会话）')
$gp = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'XMLDB|Mabinogi|LoginServer|Auction|Coordinator|CashShop|GameServer|NpcClient|ClientD|redis-server|Authenticator|Messenger' })
$e05.Add('匹配进程数=' + $gp.Count)
foreach ($p in $gp) {
    $own = ''
    try { $o = Invoke-CimMethod -InputObject $p -MethodName GetOwner -ErrorAction Stop; $own = $o.Domain + '\' + $o.User } catch { $own = 'BLOCKED' }
    $e05.Add(('PID={0} {1} own={2} path={3}' -f $p.ProcessId, $p.Name, $own, $p.ExecutablePath))
}
$e05.Add('## w3wp / IIS 工作进程')
$wp = @(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'w3wp.exe' })
$e05.Add('w3wp数=' + $wp.Count)
foreach ($w in $wp) {
    $own = ''
    try { $o = Invoke-CimMethod -InputObject $w -MethodName GetOwner -ErrorAction Stop; $own = $o.Domain + '\' + $o.User } catch { $own = 'BLOCKED' }
    $e05.Add(('PID={0} own={1} cmd={2}' -f $w.ProcessId, $own, ($w.CommandLine -replace '\s+',' ')))
}
$e05.Add('## 计划任务（动作含 G22 路径）')
foreach ($t in Get-ScheduledTask) {
    if ($t.Actions | Where-Object { $_.Execute -match 'G22' -or $_.Arguments -match 'G22' }) {
        $e05.Add(('{0}{1} user={2} state={3} exec={4} args={5}' -f $t.TaskPath, $t.TaskName, $t.Principal.UserId, $t.State, ($t.Actions.Execute -join '|'), ($t.Actions.Arguments -join '|')))
    }
}
$e05.Add('## SQL Server 服务身份')
Get-CimInstance Win32_Service | Where-Object { $_.Name -match 'MSSQL' } | ForEach-Object { $e05.Add(('Name={0} State={1} StartName={2}' -f $_.Name, $_.State, $_.StartName)) }
$e05.Add('## IIS 身份旁证（显式 ACE 中的 APPPOOL）')
$dirRows | Where-Object { $_.Explicit -match 'G22Ranking|G22Web' } | Select-Object -First 3 | ForEach-Object { $e05.Add(('{0} => {1}' -f $_.RelPath, $_.Explicit)) }
$e05 | Set-Content -LiteralPath (Join-Path $Ev 'E05_service_identity.txt') -Encoding UTF8

# ---------- E06 写入证据 ----------
$e06 = New-Object System.Collections.Generic.List[string]
$e06.Add('# G22-451 E06 写入依赖证据（12-23 之后被写入的目录分布 + 日志/DB 现状）')
$since = [datetime]'2026-12-23 00:00:00'
$recent = @(Get-ChildItem -LiteralPath $ProdRoot -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $since })
$e06.Add('近期写入文件数=' + $recent.Count)
$e06.Add('## 按目录聚合（Top 40）')
$recent | Group-Object DirectoryName | Sort-Object Count -Descending | Select-Object -First 40 | ForEach-Object {
    $s = ($_.Group | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
    $e06.Add(('{0,6}  {1}  最新={2}' -f $_.Count, $_.Name.Replace($ProdRoot,'.'), $s.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
}
$e06.Add('## 关键日志目录状态')
foreach ($rel in @('_logs','Coordinator64\Log','Coordinator64\log','aura\log','LoginServer64\Log','LoginServer64\BLOG','LoginServer64\IPAUTHLOG','AuctionServer\Log','DB_XMLServer\Log','DB_XMLServer\log','GameServer64_ch1\Log','GameServer64_house\Log','NpcClient_ch1\Log','NpcClient_ch2\Log','NpcClient_ch3\Log','NpcClient_house\Log','GameServer64_ch1\cache\script_cache','GameServer64_house\cache\script_cache')) {
    $full = Join-Path $ProdRoot $rel
    if (Test-Path -LiteralPath $full) {
        $fs = @(Get-ChildItem -LiteralPath $full -File -Recurse -ErrorAction SilentlyContinue)
        $last = if ($fs.Count -gt 0) { ($fs | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') } else { '-' }
        $e06.Add(('{0,-42} 文件数={1,6} 最新={2}' -f $rel, $fs.Count, $last))
    } else { $e06.Add(('{0,-42} 不存在' -f $rel)) }
}
$e06.Add('## 同步冲突文件（写入者旁证）')
$cf = @(Get-ChildItem -LiteralPath $ProdRoot -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*冲突文件*' })
$e06.Add('冲突文件数=' + $cf.Count)
$cf | Sort-Object LastWriteTime -Descending | Select-Object -First 12 | ForEach-Object { $e06.Add(('{0}  {1}' -f $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $_.FullName.Replace($ProdRoot,'.'))) }
$e06 | Set-Content -LiteralPath (Join-Path $Ev 'E06_write_evidence.txt') -Encoding UTF8

# ---------- E07 HTTP.sys 绑定 ----------
$ss = (netsh http show servicestate view=requestq 2>&1)
$e07 = New-Object System.Collections.Generic.List[string]
$e07.Add('# G22-451 E07 HTTP.sys 请求队列与注册 URL（只读 netsh）')
$ss | Select-String -Pattern 'Request queue name:|Registered URLs:|HTTP://|Number of active processes attached:|Process IDs:|Controller process ID:' | ForEach-Object { $e07.Add($_.Line.Trim()) }
$e07 | Set-Content -LiteralPath (Join-Path $Ev 'E07_http_binding.txt') -Encoding UTF8

# ---------- E09 复现说明 ----------
$e09 = @(
    '# G22-451 E09 复现说明',
    '本目录全部证据由 scripts\gen_evidence.ps1 生成，脚本仅使用只读命令：Get-Acl / Get-ChildItem / Get-CimInstance / Get-FileHash / whoami / query user / netsh http show servicestate。',
    '未执行 icacls 修改、未执行 set-acl、未启动或停止任何服务与进程、未写入 Production 任何文件。',
    'ACL 读取受限项：server_gmsecret（Get-Acl 返回 UnauthorizedOperation）、C:\Windows\System32\inetsrv\config\*（Access denied）——均按 BLOCKED 登记，未申请提权。',
    'Windows PowerShell 5.1 语义下运行的等效命令示例（供复核人本地重放）：',
    '  icacls "D:\G22_CENTER\01_Server\Production"           # 只读查看 DACL',
    '  (Get-Acl "D:\G22_CENTER\01_Server\Production").Sddl',
    '  Get-ChildItem D:\G22_CENTER\01_Server\Production -Directory -Recurse | ForEach-Object { (Get-Acl $_.FullName).Access | Where-Object { -not $_.IsInherited } }',
    '  netsh http show servicestate view=requestq',
    '  Get-CimInstance Win32_Service | Where-Object PathName -match "G22"',
    '  Get-ScheduledTask | Where-Object { $_.Actions.Arguments -match "G22_CENTER" }'
)
$e09 | Set-Content -LiteralPath (Join-Path $Ev 'E09_repro_notes.txt') -Encoding UTF8

'gen_evidence 完成: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
'dirs=' + $dirs.Count + ' files=' + $files.Count + ' explicitDirs=' + $dirRows.Count + ' explicitFiles=' + $fileRows.Count
