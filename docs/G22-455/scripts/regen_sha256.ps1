# G22-455 regen_sha256.ps1  重算交付目录 SHA256SUMS（不含 CHECK.log 与 SHA256SUMS.txt 自身）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-455'
)
$ErrorActionPreference = 'Stop'
$exclude = @('CHECK.log', 'SHA256SUMS.txt')
$files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Force |
    Where-Object { $_.Name -notin $exclude } |
    Sort-Object { $_.FullName.Substring($Root.Length + 1).ToLowerInvariant() })
$lines = @()
foreach ($f in $files) {
    $rel = $f.FullName.Substring($Root.Length + 1).Replace('\', '/')
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $lines += ('{0}  {1}' -f $h, $rel)
}
$out = Join-Path $Root 'SHA256SUMS.txt'
[IO.File]::WriteAllText($out, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ('WROTE SHA256SUMS.txt entries=' + $lines.Count)
