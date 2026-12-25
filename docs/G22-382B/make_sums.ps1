# 生成 G22-382B SHA256SUMS.txt（排除自清单、重写型 CHECK_SELFCHECK/GIT_STATUS）
$ErrorActionPreference = 'Stop'
$root = '<DEPLOY-ROOT>\G22-382B'
$skip = @('SHA256SUMS.txt', 'CHECK_SELFCHECK.txt', 'GIT_STATUS.txt')
$files = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $skip -notcontains $_.Name } | Sort-Object FullName
$rows = foreach ($f in $files) {
  $rel = $f.FullName.Substring($root.Length + 1)
  '{0}  {1}' -f (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash, $rel
}
$rows | Set-Content -LiteralPath (Join-Path $root 'SHA256SUMS.txt') -Encoding ascii
"项数=" + $rows.Count
$rows
