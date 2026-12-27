# G22-429A-4 / P2 反向验证执行器
# 四例：P2D1 删除一件、P2M1 修改一件（追加 1 字节）、P2R1 同名文件替换、P2OK 九件原样（控制组）
# 全部在 2R 交付目录的隔离副本上做变异；2R 原始目录只读，从未写入。
$ErrorActionPreference = 'Stop'
$d4  = 'D:\G22_CENTER\07_Deploy\G22-429A-4'
$lg  = Join-Path $d4 'logs'
$sb  = Join-Path $d4 '_sandbox'
$git = 'C:\Program Files\Git\cmd\git.exe'
$src = 'D:\G22_CENTER\04_Repository\g22-ops'
$src2R = 'D:\G22_CENTER\07_Deploy\G22-429A-2R'
$ck  = Join-Path $d4 'check_429A4.ps1'

if (-not (Test-Path -LiteralPath $sb)) { New-Item -ItemType Directory -Path $sb -Force | Out-Null }
$repoP2 = Join-Path $sb 'repo_p2'
if (Test-Path -LiteralPath $repoP2) { Remove-Item -LiteralPath $repoP2 -Recurse -Force }
& $git clone --no-hardlinks --local --quiet $src $repoP2 2>&1 | Out-Null
$rows = @()

function New-AudCopy([string]$name) {
  $p = Join-Path $sb $name
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
  New-Item -ItemType Directory -Path $p -Force | Out-Null
  Copy-Item -Path (Join-Path $src2R '*') -Destination $p -Force
  return $p
}
function Run-Case([string]$name, [string]$desc, [scriptblock]$mutate, [string]$expect) {
  $p = New-AudCopy $name
  & $mutate $p
  $out = & $ck -Repo $repoP2 -Sandbox -AuditDir $p 2>&1
  $code = $LASTEXITCODE
  $txt = ($out | Out-String)
  [IO.File]::WriteAllText((Join-Path $lg ($name + '.log')), ($desc + "`r`nCASE=" + $name + "  AuditDir=" + $p + "  期望=" + $expect + "`r`n`r`n" + $txt + "`r`nEXIT=" + $code + "`r`n"), (New-Object Text.UTF8Encoding($false)))
  $hit = @($txt -split "`r?`n" | Where-Object { $_ -like 'FAIL  *' } | ForEach-Object { ($_ -replace '^FAIL\s+', '').Split(' ')[0] })
  $script:rows += [pscustomobject]@{ Case=$name; Expect=$expect; Exit=$code; Result=$(if ($code -eq 0) { 'PASS' } else { 'FAIL' }); FailedAssertions=($hit -join ','); AuditDir=$p }
  Write-Output ("[" + $name + "] 期望=" + $expect + " 实际EXIT=" + $code + " 命中FAIL=" + ($hit -join ','))
}

Run-Case 'P2D1' '删除九件之一 DOC_FIX_429A2R.md' {
  param($p)
  Remove-Item -LiteralPath (Join-Path $p 'DOC_FIX_429A2R.md') -Force
} 'FAIL D2.1'

Run-Case 'P2M1' '在 REPORT_429A2R.md 末尾追加一个字节（内容被改）' {
  param($p)
  $f = Join-Path $p 'REPORT_429A2R.md'
  [IO.File]::AppendAllText($f, ' ', (New-Object Text.UTF8Encoding($false)))
} 'FAIL D2.5'

Run-Case 'P2R1' '用同名但内容不同的文件替换 NETWORK_INCIDENT_2R.md' {
  param($p)
  $f = Join-Path $p 'NETWORK_INCIDENT_2R.md'
  [IO.File]::WriteAllText($f, "# 同名替换件（内容与原版不同）`r`n", (New-Object Text.UTF8Encoding($false)))
} 'FAIL D2.7'

Run-Case 'P2OK' '九件原样复制、逐字节不改（控制组，必须 PASS）' {
  param($p)
  # 不做任何修改
} 'PASS EXIT=0'

$rows | Export-Csv -LiteralPath (Join-Path $lg 'P2_SUMMARY.csv') -NoTypeInformation -Encoding utf8
$rows | Format-Table -AutoSize | Out-String -Width 220
Write-Output ('P2 反向验证完成：' + $rows.Count + ' 例；见 logs\P2_SUMMARY.csv')
Write-Output '--- 2R 原始目录只读复核（应仍为九件原值）---'
foreach ($n in 'DOC_FIX_429A2R.md','GATE_AUDIT_429A2R.md','MUTATION_AUDIT_429A2R.md','NORMALIZE_AUDIT_429A2R.md','REPORT_429A2R.md','MIRROR_429A2R.md','NETWORK_INCIDENT_2R.md','repro_t8_13.ps1','HASHES_429A2R.txt') {
  $fp = Join-Path $src2R $n
  Write-Output ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash + '  ' + $n)
}
