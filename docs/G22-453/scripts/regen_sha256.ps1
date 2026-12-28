# G22-453 REGEN_SHA256 — 只读重算交付目录哈希清单
# 用法: powershell -NoProfile -File regen_sha256.ps1
# 仅写 D:\G22_CENTER\07_Deploy\G22-453\SHA256SUMS.txt；不动任何其它文件
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-453'
$Out  = Join-Path $Root 'SHA256SUMS.txt'
$Skip = @('SHA256SUMS.txt','CHECK.log')

if (-not (Test-Path -LiteralPath $Root)) { "ROOT_MISSING=$Root"; exit 2 }

$files = Get-ChildItem -LiteralPath $Root -Recurse -File |
    Where-Object { $Skip -notcontains $_.Name -and $Skip -notcontains (Split-Path $_.DirectoryName -Leaf) } |
    Sort-Object FullName

$lines = New-Object System.Collections.Generic.List[string]
foreach ($f in $files) {
    $rel = $f.FullName.Substring($Root.Length + 1).Replace('\','/')
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLower()
    $lines.Add("$h  $rel")
}
Set-Content -LiteralPath $Out -Value $lines -Encoding ASCII
"REGEN_OK files=$($files.Count) out=$Out"
exit 0
