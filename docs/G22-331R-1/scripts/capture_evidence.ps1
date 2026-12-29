param(
    [string]$Root = 'D:\G22_CENTER',
    [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-331R-1\evidence'
)
# G22-331R-1 read-only evidence capture. Writes only into the delivery dir.
$ErrorActionPreference = 'Stop'
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = Join-Path $Root '04_Repository\g22-ops'

# E03 process snapshot (observation only)
$p = @()
$p += '# G22-331R-1 process snapshot (read-only observation)'
$p += ('# taken = ' + (Get-Date -Format 's'))
$gs = @(Get-CimInstance Win32_Process -Filter "Name LIKE 'GameServer%'" -ErrorAction SilentlyContinue)
$p += ('GameServer* count = ' + $gs.Count)
foreach ($g in $gs) { $p += ('PID ' + $g.ProcessId + ' | ' + $g.ExecutablePath) }
$p += ('pwsh count = ' + @(Get-Process pwsh -ErrorAction SilentlyContinue).Count)
$p | Set-Content -LiteralPath (Join-Path $OutDir 'E03_PROCESSES_SNAPSHOT.txt') -Encoding UTF8

# E04 deprecated bat + production absence
$bat = Join-Path $repo 'server_root\_deprecated\10_频道进度监视.bat'
$b = @()
$b += '# G22-331R-1 retired launcher status'
$b += ('deprecated bat exists = ' + (Test-Path -LiteralPath $bat))
$b += ('deprecated bat SHA256 = ' + (Get-FileHash -LiteralPath $bat -Algorithm SHA256).Hash)
$b += ('deprecated bat bytes = ' + (Get-Item -LiteralPath $bat).Length)
$b += ('production root copy exists = ' + (Test-Path -LiteralPath (Join-Path $Root '01_Server\Production\10_频道进度监视.bat')))
$b += ('production ch1 copy exists = ' + (Test-Path -LiteralPath (Join-Path $Root '01_Server\Production\GameServer64_ch1\10_频道进度监视.bat')))
$b += ('05_Tools copy exists = ' + (Test-Path -LiteralPath (Join-Path $Root '05_Tools\Scripts\_tools\10_频道进度监视.bat')))
$b += '--- bat content ---'
$b += (Get-Content -LiteralPath $bat -Raw)
$b | Set-Content -LiteralPath (Join-Path $OutDir 'E04_RETIRED_BAT_STATUS.txt') -Encoding UTF8

# E05 git refs / head
$g = @()
$g += '# G22-331R-1 git refs snapshot'
$g += ('taken = ' + (Get-Date -Format 's'))
$g += ('HEAD = ' + (& $git -C $repo rev-parse HEAD))
$g += ('branch = ' + (& $git -C $repo rev-parse --abbrev-ref HEAD))
$g += '--- tags (name | object) ---'
$g += @(& $git -C $repo for-each-ref --format='%(refname:short) | %(objectname)' refs/tags)
$g | Set-Content -LiteralPath (Join-Path $OutDir 'E05_GIT_REFS.txt') -Encoding UTF8

# E06 production key-file hashes (P-11..P-19 baseline from G22-460R-2)
$P = @(
    @('P-11', 'GameServer64_ch1\data\db\itemdb.xml', '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021'),
    @('P-12', 'GameServer64_ch1\data\db\NPC.xml', '456B33A6B0D96EAFB55F3AB4BA596EB3F56F34F9970BB3C84EC58A08F796B5EE'),
    @('P-13', 'GameServer64_ch1\data\db\NPCScriptLink_KOR.xml', '771C96F1DE77098E447048EB0AE18FE2181EF2D0E37EB9B0D4EE8F902D65C444'),
    @('P-14', 'GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint', '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF'),
    @('P-15', 'GameServer64_ch1\data\script\Zhengzong\shangdian.mint', '7F5E94AE6FE8E4CE2C7F8B2AF76ABED55ACF6A81F4D02D21E83F6082C7127DBB'),
    @('P-18', 'GameServer64_ch1\StandardD64.dll', 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035')
)
$e = @()
$e += '# G22-331R-1 production P-group hash check (baseline = G22-460R-2)'
$e += ('taken = ' + (Get-Date -Format 's'))
foreach ($row in $P) {
    $f = Join-Path (Join-Path $Root '01_Server\Production') $row[1]
    $h = if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } else { 'MISSING' }
    $e += ('{0} | {1} | {2} | {3}' -f $row[0], $row[1], $h, $(if ($h -eq $row[2]) { 'SAME' } else { 'DIFF' }))
}
$extra = @(
    @('P-16', 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt', '7446FC66497856BAC162B6E7A9FF42C8E97670444712439069DDFD6D089BE926'),
    @('P-17', 'D:\G22_CENTER\01_Server\Production\LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint', 'BE8664E44D2C8B951E9932247397D47C19C034FAADBBBC2251FB39C0FFFF528B'),
    @('P-19', 'D:\G22_CENTER\02_Client\Client\Client.exe', '188BFB0C197B2A0D6D01572C79CE0F0B926088F70CB26E405006824507F4ED70')
)
foreach ($row in $extra) {
    $h = if (Test-Path -LiteralPath $row[1]) { (Get-FileHash -LiteralPath $row[1] -Algorithm SHA256).Hash } else { 'MISSING' }
    $e += ('{0} | {1} | {2} | {3}' -f $row[0], $row[1], $h, $(if ($h -eq $row[2]) { 'SAME' } else { 'DIFF' }))
}
$e | Set-Content -LiteralPath (Join-Path $OutDir 'E06_PROD_P_HASHES.txt') -Encoding UTF8

Write-Host '[capture] evidence written to ' + $OutDir
exit 0
