# G22-454 regen_sha256.ps1  重算交付目录 SHA256SUMS（排除 CHECK.log 与 SHA256SUMS.txt）
param(
  [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-454'
)
$ErrorActionPreference = 'Stop'
$out = Join-Path $Root 'SHA256SUMS.txt'
$files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force |
  Where-Object { $_.Name -notin @('CHECK.log','SHA256SUMS.txt') } |
  Sort-Object { $_.FullName.Substring($Root.Length + 1).Replace('\','/') })
$lines = foreach ($f in $files) {
  $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
  $rel = $f.FullName.Substring($Root.Length + 1)
  "$h  $rel"
}
$lines | Set-Content -LiteralPath $out -Encoding UTF8
"REGEN: files=$($files.Count) -> $out"
"REGEN_TIME = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
