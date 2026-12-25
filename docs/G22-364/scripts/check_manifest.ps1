param(
    [Parameter(Mandatory=$true)][string]$Manifest,
    [Parameter(Mandatory=$true)][string]$UpdatesRoot,
    [string]$CsvOut = '',
    # 用于“部署后模拟”：把某个相对路径的实体替换为指定文件再比对（不写生产）
    [string]$OverrideRel = '',
    [string]$OverridePath = ''
)
# 只读：逐条比对清单登记 (size|sha256) 与 updates 实体
$ErrorActionPreference = 'Stop'
$lines = [IO.File]::ReadAllLines($Manifest)
$rows = New-Object System.Collections.Generic.List[object]
$n = 0; $bad = 0
foreach ($ln in $lines) {
    if ([string]::IsNullOrWhiteSpace($ln)) { continue }
    if ($ln.StartsWith('#')) { continue }
    $parts = $ln.Split('|')
    if ($parts.Count -lt 3) { continue }
    $rel = $parts[0]; $size = [int64]$parts[1]; $sha = $parts[2]
    $n++
    $full = Join-Path $UpdatesRoot ($rel -replace '/', '\')
    if ($OverrideRel -ne '' -and $rel -eq $OverrideRel) { $full = $OverridePath }
    if (-not (Test-Path -LiteralPath $full)) {
        $rows.Add([pscustomobject]@{ rel=$rel; status='MISSING'; reg_size=$size; act_size=''; reg_sha=$sha; act_sha='' }); $bad++; continue
    }
    $fi = Get-Item -LiteralPath $full
    if ($fi.Length -ne $size) {
        $rows.Add([pscustomobject]@{ rel=$rel; status='SIZE_DIFF'; reg_size=$size; act_size=$fi.Length; reg_sha=$sha; act_sha='' }); $bad++; continue
    }
    $act = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
    if ($act -ne $sha.ToUpperInvariant()) {
        $rows.Add([pscustomobject]@{ rel=$rel; status='HASH_DIFF'; reg_size=$size; act_size=$fi.Length; reg_sha=$sha; act_sha=$act }); $bad++
    }
}
"entries=$n  mismatches=$bad"
if ($CsvOut -ne '') {
    if ($bad -eq 0) {
        'rel,status,reg_size,act_size,reg_sha,act_sha' | Set-Content -LiteralPath $CsvOut -Encoding utf8
    } else {
        $rows | Export-Csv -LiteralPath $CsvOut -NoTypeInformation -Encoding utf8
    }
}
if ($bad -gt 0) { exit 1 } else { exit 0 }
