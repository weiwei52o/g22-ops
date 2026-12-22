param(
    [string]$Official = 'D:\MabinogiG22\G22\G22',
    [string]$Ours     = 'D:\g22\_newshop\server',
    [string]$OutDir   = 'D:\g22\_logs\official_cmp'
)

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$comps = @('GameServer64_ch1','Coordinator64','LoginServer64','NpcClient_ch1','AuctionServer','DB_XMLServer','MessengerServer','Authenticator','MabiOpTool')

$summary = @()
foreach ($c in $comps) {
    $oRoot = Join-Path $Official $c
    $uRoot = Join-Path $Ours $c
    if (-not (Test-Path $oRoot)) { $summary += [pscustomobject]@{Comp=$c;Status='官方包无此组件';Missing=0;Extra=0;Size=0;Hash=0}; continue }
    if (-not (Test-Path $uRoot)) { $summary += [pscustomobject]@{Comp=$c;Status='我们无此组件';Missing=0;Extra=0;Size=0;Hash=0}; continue }

    $oFiles = Get-ChildItem $oRoot -Recurse -File -ErrorAction SilentlyContinue
    $uFiles = Get-ChildItem $uRoot -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
        [pscustomobject]@{ rel = $_.FullName.Substring($uRoot.Length).TrimStart('\'); len = $_.Length; full = $_.FullName }
    }
    $uMap = @{}
    foreach ($f in $uFiles) { $uMap[$f.rel.ToLower()] = $f }
    $oMap = @{}
    foreach ($f in $oFiles) { $oMap[$f.FullName.Substring($oRoot.Length).TrimStart('\').ToLower()] = $f }

    $missing = New-Object System.Collections.Generic.List[string]
    $extra   = New-Object System.Collections.Generic.List[string]
    $sizeDif = New-Object System.Collections.Generic.List[string]
    $hashDif = New-Object System.Collections.Generic.List[string]

    foreach ($k in $oMap.Keys) {
        if (-not $uMap.ContainsKey($k)) { $missing.Add($oMap[$k].FullName.Substring($oRoot.Length).TrimStart('\')) ; continue }
        $of = $oMap[$k]; $uf = $uMap[$k]
        if ($of.Length -ne $uf.len) { $sizeDif.Add(("{0}`t{1}`t{2}" -f $of.FullName.Substring($oRoot.Length).TrimStart('\'), $of.Length, $uf.len)); continue }
        if ($of.Length -eq 0) { continue }
        $oh = (Get-FileHash -LiteralPath $of.FullName -Algorithm SHA256).Hash
        $uh = (Get-FileHash -LiteralPath $uf.full -Algorithm SHA256).Hash
        if ($oh -ne $uh) { $hashDif.Add(("{0}`t{1}" -f $of.FullName.Substring($oRoot.Length).TrimStart('\'), $oh)) }
    }
    foreach ($k in $uMap.Keys) { if (-not $oMap.ContainsKey($k)) { $extra.Add($uMap[$k].rel) } }

    $missing | Set-Content -LiteralPath (Join-Path $OutDir "$c.missing_in_ours.txt") -Encoding utf8
    $extra   | Set-Content -LiteralPath (Join-Path $OutDir "$c.extra_in_ours.txt") -Encoding utf8
    $sizeDif | Set-Content -LiteralPath (Join-Path $OutDir "$c.size_diff.txt") -Encoding utf8
    $hashDif | Set-Content -LiteralPath (Join-Path $OutDir "$c.hash_diff.txt") -Encoding utf8

    $summary += [pscustomobject]@{
        Comp = $c; Status = 'ok'
        Official = $oMap.Count; Ours = $uMap.Count
        Missing = $missing.Count; Extra = $extra.Count; Size = $sizeDif.Count; Hash = $hashDif.Count
    }
}
$summary | Format-Table -AutoSize | Out-String -Width 200 | Tee-Object -FilePath (Join-Path $OutDir 'summary.txt')
