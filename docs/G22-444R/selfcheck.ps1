#Requires -Version 7.0
<# G22-444R · selfcheck.ps1：校验 SHA256SUMS / MANIFEST / check 结果 / 沙箱现场 #>
$ErrorActionPreference = 'Stop'
$R = 'D:\G22_CENTER\07_Deploy\G22-444R'
$out = @()
$bad = 0

# 1 SHA256SUMS 逐条
$sums = @(Get-Content -LiteralPath "$R\SHA256SUMS.txt" -Encoding UTF8 | Where-Object { $_.Trim() })
$mismatch = @()
foreach ($ln in $sums) {
  if ($ln -notmatch '^([0-9A-F]{64})  (.+)$') { $mismatch += "BAD-LINE:$ln"; continue }
  $h = $Matches[1]; $rel = $Matches[2]
  $p = Join-Path $R $rel
  if (-not (Test-Path -LiteralPath $p)) { $mismatch += "MISSING:$rel"; continue }
  if ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $h) { $mismatch += "HASH:$rel" }
}
$out += "SHA256SUMS entries=$($sums.Count) mismatch=$($mismatch.Count)"
if ($mismatch.Count) { $bad++; $out += $mismatch }

# 2 MANIFEST 与磁盘集合一致
$man = @(Import-Csv "$R\MANIFEST.csv")
$exclude = @('MANIFEST.csv', 'SHA256SUMS.txt', 'check_result.txt', 'selfcheck_result.txt', 'mem_check_result.txt', 'mem_selfcheck_result.txt')
$disk = @(Get-ChildItem -LiteralPath $R -Recurse -File | Where-Object { $_.FullName -notlike "*\sandbox\*" -and ($exclude -notcontains $_.Name) } |
          ForEach-Object { $_.FullName.Substring($R.Length + 1) } | Sort-Object)
$manRel = @($man | ForEach-Object { $_.Path } | Sort-Object)
$onlyDisk = @($disk | Where-Object { $manRel -notcontains $_ })
$onlyMan = @($manRel | Where-Object { $disk -notcontains $_ })
$out += "MANIFEST rows=$($man.Count) disk=$($disk.Count) onlyDisk=$($onlyDisk.Count) onlyManifest=$($onlyMan.Count)"
if ($onlyDisk.Count -or $onlyMan.Count) { $bad++; $out += @($onlyDisk | ForEach-Object { "ONLY-DISK:$_" }); $out += @($onlyMan | ForEach-Object { "ONLY-MANIFEST:$_" }) }

# 3 check_result
$cr = @(Get-Content -LiteralPath "$R\check_result.txt" -Encoding UTF8)
$cLine = @($cr | Where-Object { $_ -match '^TOTAL=' })[0]
$out += "check: $cLine"
if ($cLine -notmatch 'FAIL=0$') { $bad++ }

# 4 沙箱现场
$n0 = @(1..8 | ForEach-Object { "T$_" } | Where-Object { Test-Path -LiteralPath (Join-Path $R "sandbox\$_") }).Count
$n1 = @(1..10 | ForEach-Object { "T$_" } | Where-Object { Test-Path -LiteralPath (Join-Path $R "sandbox\$_") }).Count
$out += "sandbox p0=$n0/8 p1=$n1/10"
if ($n0 -ne 8 -or $n1 -ne 10) { $bad++ }

$out += "TOTAL=4 FAIL=$bad"
[IO.File]::WriteAllText((Join-Path $R 'selfcheck_result.txt'), (($out -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
$out
if ($bad -eq 0) { exit 0 } else { exit 1 }
