$ErrorActionPreference = 'Continue'
$gs = 'D:\g22\_newshop\server\GameServer64_ch1'
$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
$out = "D:\g22\_logs\gs_start_$ts.log"
$timing = "D:\g22\_logs\gs_timing_$ts.txt"
$done = "D:\g22\_logs\gs_timing_$ts.DONE"

$p = Get-Process -Name 'GameServer(x64)' -ErrorAction SilentlyContinue
if ($p) { $p | Stop-Process -Force; Start-Sleep -Seconds 3 }

$t0 = Get-Date
$argsStr = 'setting:"file://data/features.xml=Regular, China"'
$proc = Start-Process -FilePath "$gs\GameServer(x64).exe" -ArgumentList $argsStr -WorkingDirectory $gs -RedirectStandardOutput $out -RedirectStandardError "$out.err" -PassThru

$seen = 0
$lastWs = 0
$deadline = $t0.AddSeconds(1200)
"$([DateTime]::Now.ToString('HH:mm:ss'))	START pid=$($proc.Id)" | Out-File $timing -Encoding UTF8

while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 1
    $elapsed = [int]((Get-Date) - $t0).TotalSeconds
    if (Test-Path $out) {
        $lines = @(Get-Content $out -Encoding Default -ErrorAction SilentlyContinue)
        if ($lines.Count -gt $seen) {
            for ($i = $seen; $i -lt $lines.Count; $i++) {
                $l = $lines[$i].Trim()
                if ($l -ne '') { "$elapsed	$l" | Out-File $timing -Append -Encoding UTF8 }
            }
            $seen = $lines.Count
        }
    }
    $cur = Get-Process -Id $proc.Id -ErrorAction SilentlyContinue
    if (-not $cur) { "$elapsed	PROCESS_EXIT" | Out-File $timing -Append -Encoding UTF8; break }
    $ws = [int]($cur.WorkingSet64 / 1MB)
    if ([math]::Abs($ws - $lastWs) -ge 300) { "$elapsed	[WS] $ws MB" | Out-File $timing -Append -Encoding UTF8; $lastWs = $ws }
    if ($seen -ge 1) {
        $all = (Get-Content $out -Raw -Encoding Default -ErrorAction SilentlyContinue)
        if ($all -match 'ready' -and $elapsed -gt 5) { "$elapsed	MARK_READY" | Out-File $timing -Append -Encoding UTF8; break }
    }
}
"$([DateTime]::Now.ToString('HH:mm:ss'))	TOTAL $([int]((Get-Date)-$t0).TotalSeconds)s" | Out-File $timing -Append -Encoding UTF8
'DONE' | Out-File $done -Encoding UTF8
