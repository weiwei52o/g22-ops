# G22-460R-2 自检：对门禁自身与清单做一致性检查
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2',
    [string]$LogPath = ''
)
$ErrorActionPreference = 'Stop'
if (-not $LogPath) { $LogPath = Join-Path $Root 'logs\selfcheck_current.log' }

$script:acc = [System.Collections.Generic.List[string]]::new()
$script:pass = 0
$script:fail = 0
function W([string]$t) { $script:acc.Add($t); Write-Output $t }
function Res([string]$id, [bool]$ok, [string]$msg) {
    if ($ok) { $script:pass++ } else { $script:fail++ }
    $tag = if ($ok) { 'PASS' } else { 'FAIL' }
    W ("  [$tag] $id  $msg")
}
function RawText([string]$f) { if (Test-Path -LiteralPath $f) { return (Get-Content -LiteralPath $f -Raw -Encoding UTF8) } else { return '' } }

W '============================================================'
W ('G22-460R-2 自检  ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
W '============================================================'

# X-01 门禁本体存在
$chk = Join-Path $Root 'scripts\check.ps1'
Res 'X-01' ((Test-Path -LiteralPath $chk) -and ((Get-Item -LiteralPath $chk).Length -gt 5000)) 'check.ps1 存在且非空'

# X-02 检查项编号唯一（解析所有 Res '<ID>' 调用）
$chkRaw = RawText $chk
$ids = @([regex]::Matches($chkRaw, "Res\s+'([A-Z]+-[0-9A-Za-z]+)'") | ForEach-Object { $_.Groups[1].Value })
$dup = @($ids | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
Res 'X-02' ($ids.Count -gt 0 -and $dup.Count -eq 0) ('检查项编号条数=' + $ids.Count + ' 重复=' + ($dup -join ','))

# X-03 自检本体存在
Res 'X-03' (Test-Path -LiteralPath (Join-Path $Root 'scripts\selfcheck.ps1')) 'selfcheck.ps1 存在'

# X-04 CHECK.log 存在（缺失时仅提示，写入后复核轮必须真通过）
$cl = Join-Path $Root 'CHECK.log'
if (Test-Path -LiteralPath $cl) { Res 'X-04' $true ('CHECK.log 存在 字节=' + (Get-Item -LiteralPath $cl).Length) }
else { W '  [NOTE] X-04  CHECK.log 尚未生成（首轮生成前跳过，不算通过）' }

# X-05 最新一轮门禁日志无 FAIL（本轮 check 先于本脚本执行，故读最新 round*_check.log，避免"评估上一轮 CHECK.log"的死锁）
$latest = @(Get-ChildItem -LiteralPath (Join-Path $Root 'logs') -Filter 'round*_check.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
if ($latest.Count -eq 0) { W '  [NOTE] X-05  尚无 round*_check.log，跳过' }
else {
    $lastRaw = RawText $latest[-1].FullName
    $ok = $lastRaw.Contains('RESULT: PASS') -and (-not $lastRaw.Contains('[FAIL]'))
    Res 'X-05' $ok ('最新门禁日志 ' + $latest[-1].Name + ' 为 PASS 且无 FAIL 行')
}

# X-06 / X-07 清单与脚本条数一致、哈希条数一致
$rows = @()
$csv = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
if (Test-Path -LiteralPath $csv) { $rows = @(Import-Csv -LiteralPath $csv) }
$sCnt = @($rows | Where-Object { $_.Category -eq 'S' }).Count
$real = @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -Filter *.ps1 -File).Count
Res 'X-06' ($sCnt -eq $real -and $sCnt -gt 0) ('manifest S 行=' + $sCnt + ' scripts 实际=' + $real)

$sumLines = @()
$sm = Join-Path $Root 'SHA256SUMS.txt'
if (Test-Path -LiteralPath $sm) { $sumLines = @(Get-Content -LiteralPath $sm -Encoding UTF8 | Where-Object { $_.Trim() -ne '' }) }
Res 'X-07' ($sumLines.Count -eq $rows.Count -and $sumLines.Count -gt 0) ('SHA256SUMS 条数=' + $sumLines.Count + ' manifest 行数=' + $rows.Count)

# X-08 SHA256SUMS 不含生产路径
$badP = @($sumLines | Where-Object { $_ -match '01_Server|02_Client|Production' })
Res 'X-08' ($badP.Count -eq 0) ('SHA256SUMS 无生产路径条目; 命中=' + ($badP -join ','))

# X-09 REPORT 引用了证据与脚本目录
$rd = RawText (Join-Path $Root 'REPORT.md')
Res 'X-09' ($rd.Contains('evidence\') -and $rd.Contains('scripts\')) 'REPORT.md 引用 evidence\ 与 scripts\ 相对路径'

# X-10 全部脚本经 PowerShell 解析器无语法错误
$synBad = @()
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -Filter *.ps1 -File)) {
    $tk = $null; $er = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tk, [ref]$er)
    if ($er.Count -gt 0) { $synBad += ($f.Name + ': ' + $er[0].Message) }
}
Res 'X-10' ($synBad.Count -eq 0) ('全部脚本语法解析通过; 异常=' + ($synBad -join ' | '))

W ''
W ('SUMMARY PASS=' + $script:pass + ' FAIL=' + $script:fail)
$verdict = if ($script:fail -eq 0) { 'RESULT: PASS' } else { 'RESULT: FAIL' }
W $verdict
$script:acc | Set-Content -LiteralPath $LogPath -Encoding UTF8
if ($script:fail -ne 0) { exit 1 }
exit 0
