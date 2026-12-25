# G22-381(新)：按原 38 项名单重算 379 清单（保持条目集合不变，仅刷新哈希与字节数）
$ErrorActionPreference = 'Stop'
$dir = '<DEPLOY-ROOT>\G22-379'
$sum = Join-Path $dir 'SHA256SUMS.txt'
$old = Get-Content -LiteralPath $sum -Encoding UTF8 | Where-Object { $_ -match '\S' }
$names = foreach ($l in $old) { ($l -split '\s{2}')[1] }
"原条目数 = " + $names.Count
$rows = New-Object System.Collections.Generic.List[string]
$changed = 0
foreach ($n in $names) {
  $f = Join-Path $dir $n
  if (-not (Test-Path -LiteralPath $f)) { throw "缺文件 $n" }
  $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
  $len = (Get-Item -LiteralPath $f).Length
  $oldLine = $old | Where-Object { ($_ -split '\s{2}')[1] -eq $n } | Select-Object -First 1
  if ($oldLine -notmatch ('^' + $h)) { $changed++; Write-Host ("变化: $n") }
  $rows.Add(('{0}  {1}  ({2} B)' -f $h, $n, $len))
}
$rows -join "`r`n" | Set-Content -LiteralPath $sum -Encoding utf8
"新条目数 = " + $rows.Count + "  变更条目 = " + $changed
'--- 自校验'
$bad = 0
foreach ($l in $rows) { $p = $l -split '\s{2}'; $h = (Get-FileHash -LiteralPath (Join-Path $dir $p[1]) -Algorithm SHA256).Hash; if ($h -ne $p[0]) { Write-Host "MISMATCH $($p[1])"; $bad++ } }
"自校验不符 = $bad"
