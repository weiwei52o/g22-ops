# G22-451 check.ps1 —— 交付件 / 证据 / 只读性门禁（只读，任何断言失败即 exit 1）
$ErrorActionPreference = 'Continue'
$Root     = 'D:\G22_CENTER\07_Deploy\G22-451'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$Log      = Join-Path $Root 'CHECK.log'
$script:pass = 0
$script:fail = 0
$script:lines = New-Object System.Collections.Generic.List[string]

function Assert([string]$Name, [bool]$Ok, [string]$Detail) {
    if ($Ok) { $script:pass++; $script:lines.Add(('PASS  {0,-52} {1}' -f $Name, $Detail)) }
    else     { $script:fail++; $script:lines.Add(('FAIL  {0,-52} {1}' -f $Name, $Detail)) }
}

$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$script:lines.Add('==============================================================')
$script:lines.Add('G22-451 CHECK  ' + $stamp)
$script:lines.Add('范围：只读审计交付门禁；不修改 Production / 不启停服务 / 不执行 BAT')
$script:lines.Add('==============================================================')

# 1 九件交付
$need = @('REPORT.md','ACL_INVENTORY.csv','SERVICE_IDENTITY.csv','WRITE_DEPENDENCY_MATRIX.csv','ACL_TARGET_PLAN.md','RISK_ASSESSMENT.md','ROLLBACK.md','CHECK.log','SHA256SUMS.txt')
foreach ($n in $need) {
    Assert ('交付件存在: ' + $n) (Test-Path -LiteralPath (Join-Path $Root $n)) ''
}
# 2 证据
$needEv = @('E01_protection_baseline.txt','E02_prod_root_acl.txt','E03_top_level_acl.csv','E04_explicit_ace_dirs.csv','E04_explicit_ace_files.csv','E05_service_identity.txt','E06_write_evidence.txt','E07_http_binding.txt','E08_everyone_apppool_summary.txt','E09_repro_notes.txt')
foreach ($n in $needEv) {
    $p = Join-Path $Root ('evidence\' + $n)
    Assert ('证据存在: ' + $n) (Test-Path -LiteralPath $p) $(if (Test-Path -LiteralPath $p) { '' + (Get-Item -LiteralPath $p).Length + ' B' } else { '' })
}

# 3 清单内容
$acl = Import-Csv -LiteralPath (Join-Path $Root 'ACL_INVENTORY.csv')
Assert 'ACL_INVENTORY 行数 >= 120' ($acl.Count -ge 120) ('rows=' + $acl.Count)
$required = @('.','.\server_gmsecret','[AGG] Everyone=FullControl 显式授权（目录）','[AGG] Everyone=FullControl 显式授权（文件）','D:\g22\_db','D:\')
foreach ($r in $required) {
    Assert ('ACL_INVENTORY 含关键行: ' + $r) (@($acl | Where-Object { $_.RelPath -eq $r }).Count -eq 1) ''
}
$cols = @('Scope','RelPath','Type','Owner','Protected','ExplicitACE','AuthenticatedUsers','Everyone','Users','Administrators','SYSTEM','AppPool','SqlService','OtherIdentities','RuntimeRole','RequiredAccess','TargetACLClass','WriteEvidence','LastWriteTime','Note')
$missing = @($cols | Where-Object { $acl[0].PSObject.Properties.Name -notcontains $_ })
Assert 'ACL_INVENTORY 列完整(20)' ($missing.Count -eq 0) ('missing=' + ($missing -join ','))

$svc = Import-Csv -LiteralPath (Join-Path $Root 'SERVICE_IDENTITY.csv')
Assert 'SERVICE_IDENTITY >= 8 行' ($svc.Count -ge 8) ('rows=' + $svc.Count)
$wd = Import-Csv -LiteralPath (Join-Path $Root 'WRITE_DEPENDENCY_MATRIX.csv')
Assert 'WRITE_DEPENDENCY_MATRIX >= 30 行' ($wd.Count -ge 30) ('rows=' + $wd.Count)
Assert 'WRITE_DEPENDENCY 有 Unknown/NOT TESTED 行' (@($wd | Where-Object { $_.ActiveNow -match 'Unknown' }).Count -ge 5) ('unknown=' + @($wd | Where-Object { $_.ActiveNow -match 'Unknown' }).Count)

# 4 保护哈希（5 项必须 MATCH）
$prot = @(
    @{ n='01_当前项目状态.md'; p='D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md'; len=751193;  sha='8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0' },
    @{ n='G20魔改知识档案.md'; p='D:\g20s2\docs\G20魔改知识档案.md'; len=2414466; sha='00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF' },
    @{ n='ledger_guard.ps1'; p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'; len=8786; sha='38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D' },
    @{ n='ledger_snapshot.ps1'; p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1'; len=9122; sha='2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86' },
    @{ n='ledger_write.ps1'; p='D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1'; len=2741; sha='F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717' }
)
foreach ($x in $prot) {
    $ok = $false; $det = ''
    if (Test-Path -LiteralPath $x.p) {
        $fi = Get-Item -LiteralPath $x.p
        $h = (Get-FileHash -LiteralPath $x.p -Algorithm SHA256).Hash
        $ok = ($fi.Length -eq $x.len) -and ($h -eq $x.sha)
        $det = $fi.Length.ToString() + ' / ' + $h.Substring(0,16) + '…'
    } else { $det = 'MISSING' }
    Assert ('保护哈希 MATCH: ' + $x.n) $ok $det
}

# 5 生产未变更（ACL / 结构）
$a = Get-Acl -LiteralPath $ProdRoot
Assert 'Production 继承未被阻断(仍 False)' ($a.AreAccessRulesProtected -eq $false) ('Protected=' + $a.AreAccessRulesProtected)
$sddlNow = $a.Sddl
$e02 = Get-Content -LiteralPath (Join-Path $Root 'evidence\E02_prod_root_acl.txt') -Encoding UTF8
$sddlRec = ($e02 | Where-Object { $_ -like 'SDDL=*' } | Select-Object -Last 1) -replace '^SDDL=',''
Assert 'Production SDDL 与采集时一致' ($sddlNow -eq $sddlRec) $(if ($sddlNow -eq $sddlRec) { 'identical' } else { 'DRIFT' })
$topNow = @(Get-ChildItem -LiteralPath $ProdRoot -ErrorAction SilentlyContinue)
Assert 'Production 顶层条目数仍为 71' ($topNow.Count -eq 71) ('count=' + $topNow.Count)
Assert 'Production 顶层无本轮新增文件' (@($topNow | Where-Object { $_.Name -match 'G22-451|acl_probe|\.bak_acl' }).Count -eq 0) ''

# 6 计划文档关键内容
$plan = Get-Content -LiteralPath (Join-Path $Root 'ACL_TARGET_PLAN.md') -Raw -Encoding UTF8
foreach ($k in @('T1_ADMIN_ENTRY','T3_LOG_RW','T10_DB_SERVICE_RW','/inheritance:r','/remove:g "Everyone"')) {
    Assert ('方案含要素: ' + $k) ($plan.Contains($k)) ''
}
Assert '方案明示未执行' ($plan.Contains('未执行')) ''
$rep = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Raw -Encoding UTF8
Assert '报告含任务号 G22-451' ($rep.Contains('G22-451')) ''
Assert '报告明示发起者 BLOCKED/UNKNOWN' (($rep.Contains('UNKNOWN')) -and ($rep.Contains('BLOCKED'))) ''

# 7 服务状态未变（只读断言）
$sql = Get-CimInstance Win32_Service -Filter "Name='MSSQL`$SQLEXPRESS'" -ErrorAction SilentlyContinue
Assert 'SQL 服务仍 Running' ($sql.State -eq 'Running') ('state=' + $sql.State)
$game = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'XMLDB|GameServer|ClientD|LoginServer|Auction|Coordinator|CashShop|Mabinogi' })
Assert '游戏进程未被本轮启动(0)' ($game.Count -eq 0) ('count=' + $game.Count)

$script:lines.Add('--------------------------------------------------------------')
$script:lines.Add(('RESULT  PASS={0}  FAIL={1}  exit={2}' -f $script:pass, $script:fail, $(if ($script:fail -gt 0) { 1 } else { 0 })))
[IO.File]::AppendAllLines($Log, [string[]]$script:lines, (New-Object System.Text.UTF8Encoding($false)))
$script:lines | ForEach-Object { Write-Host $_ }
if ($script:fail -gt 0) { exit 1 } else { exit 0 }
