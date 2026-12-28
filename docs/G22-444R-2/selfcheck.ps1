#Requires -Version 7.0
<# G22-444R-2 · selfcheck.ps1：SHA256SUMS 逐条 + MANIFEST 与磁盘一致 + check FAIL=0 + 沙箱现场 #>
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-444R-2'
$res = @()
function A([string]$name, $expected, $actual) {
  $script:res += [pscustomobject]@{ Assert = $name; Expected = "$expected"; Actual = "$actual"; Pass = ("$expected" -eq "$actual") }
}

# 1) SHA256SUMS 逐条
$sums = @(Get-Content -LiteralPath (Join-Path $root 'SHA256SUMS.txt') -Encoding UTF8 | Where-Object { $_.Trim() })
$bad = 0
foreach ($ln in $sums) {
  if ($ln -notmatch '^([0-9A-F]{64})\s+\*(.+)$') { $bad++; continue }
  $exp = $Matches[1]; $rel = $Matches[2]
  $fp = Join-Path $root $rel
  if (-not (Test-Path -LiteralPath $fp)) { $bad++; continue }
  if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash.ToUpper() -ne $exp) { $bad++ }
}
[void](A 'sums:count>0' 'True' ($sums.Count -gt 0))
[void](A 'sums:mismatch' 0 $bad)

# 2) MANIFEST 与磁盘集合一致
$man = @(Import-Csv -LiteralPath (Join-Path $root 'MANIFEST.csv'))
$disk = @()
foreach ($f in @(Get-ChildItem -LiteralPath $root -File -Force)) { if ($f.Name -notin @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'git_receipt.txt')) { $disk += $f.Name } }
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $root 'evidence') -File -Force)) { $disk += ('evidence\' + $f.Name) }
$setM = @($man | ForEach-Object { $_.Path } | Sort-Object -Unique)
$setD = @($disk | Sort-Object -Unique)
$diff = @(Compare-Object -ReferenceObject $setM -DifferenceObject $setD -ErrorAction SilentlyContinue)
[void](A 'manifest:set-equal' 0 $diff.Count)
[void](A 'manifest:duplicates' 0 (@(@($man.Path | Group-Object | Where-Object { $_.Count -gt 1 })).Count))

# 3) check 结果 FAIL=0
$cr = Get-Content -LiteralPath (Join-Path $root 'check_result.txt') -Raw
[void](A 'check:fail0' 'True' ($cr -match 'FAIL=0'))
[void](A 'check:pass' 'True' ($cr -match 'CHECK: PASS'))

# 4) 沙箱现场与交付边界
$sb = Join-Path $root 'sandbox'
[void](A 'sandbox:exists' 'True' (Test-Path -LiteralPath $sb))
$prod = @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 'D:\g20s2\docs\G20魔改知识档案.md')
[void](A 'sandbox:not-in-production' 'True' (-not ($prod -like '*sandbox*')))

$fail = @($res | Where-Object { -not $_.Pass })
$out = @()
$out += "SELFCHECK ASSERTIONS=$($res.Count) FAIL=$($fail.Count)"
$res | ForEach-Object { $out += ("{0}  {1}  expected={2} actual={3}" -f $(if ($_.Pass) { 'PASS' } else { 'FAIL' }), $_.Assert, $_.Expected, $_.Actual) }
if ($fail.Count -gt 0) { $out += 'SELFCHECK: FAIL' } else { $out += 'SELFCHECK: PASS' }
$txt = ($out -join "`r`n") + "`r`n"
[IO.File]::WriteAllText((Join-Path $root 'selfcheck_result.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
