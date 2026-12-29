param(
    [string]$Root = 'D:\G22_CENTER',
    [string]$LogFile = 'D:\G22_CENTER\07_Deploy\G22-331R-1\logs\REHEARSE_ROLLBACK_331R1.log'
)
# G22-331R-1 rollback rehearsal. All work happens in %TEMP% sandboxes.
# Production is only read (dry-run branch); no file in production is written.

$ErrorActionPreference = 'Stop'
$lines = @()
function Say { param([string]$t) $script:lines += $t; Write-Host $t }
$pass = 0; $fail = 0
function Assert-True {
    param([string]$Id, [string]$Desc, [bool]$Cond)
    if ($Cond) { $script:pass++; Say ("PASS  {0}  {1}" -f $Id, $Desc) }
    else { $script:fail++; Say ("FAIL  {0}  {1}" -f $Id, $Desc) }
}
$back = 'D:\G22_CENTER\07_Deploy\G22-331R-1\scripts\rollback_331R1.ps1'
$prodFile = Join-Path $Root '05_Tools\Scripts\_tools\watch_ch01.ps1'
$beforeFile = Join-Path $Root '07_Deploy\G22-331R-1\BACKUP\watch_ch01.ps1_before'
$pwsh = (Get-Process -Id $PID).Path
Say ('# rollback rehearsal, started ' + (Get-Date -Format 's'))

# S1: pre-task state = file absent -> rollback deletes it
$sb1 = Join-Path $env:TEMP ('g22_331r1_rb1_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $sb1 -Force | Out-Null
Copy-Item -LiteralPath $prodFile -Destination (Join-Path $sb1 'watch_ch01.ps1')
$out1 = & $pwsh -NoProfile -File $back -TargetDir $sb1 -BackupDir (Join-Path $sb1 '_nobak') -Apply 2>&1
$c1 = $LASTEXITCODE
Assert-True 'S1a' 'rollback (no backup) exit 0' ($c1 -eq 0)
Assert-True 'S1b' 'rollback (no backup) removed the sandbox target' (-not (Test-Path -LiteralPath (Join-Path $sb1 'watch_ch01.ps1')))
Say ('   (S1 exit=' + $c1 + ')')

# S2: future re-apply case -> rollback restores backup bytes exactly
$sb2 = Join-Path $env:TEMP ('g22_331r1_rb2_' + [guid]::NewGuid().ToString('N'))
$bak2 = Join-Path $sb2 'bak'
New-Item -ItemType Directory -Path $sb2,$bak2 -Force | Out-Null
Copy-Item -LiteralPath $prodFile -Destination (Join-Path $sb2 'watch_ch01.ps1')
Copy-Item -LiteralPath $beforeFile -Destination (Join-Path $bak2 'watch_ch01.ps1.bak_20260101_000000')
$out2 = & $pwsh -NoProfile -File $back -TargetDir $sb2 -BackupDir $bak2 -Apply 2>&1
$c2 = $LASTEXITCODE
$restored = Join-Path $sb2 'watch_ch01.ps1'
$rh = if (Test-Path -LiteralPath $restored) { (Get-FileHash -LiteralPath $restored -Algorithm SHA256).Hash } else { 'MISSING' }
$bh = (Get-FileHash -LiteralPath $beforeFile -Algorithm SHA256).Hash
Assert-True 'S2a' 'rollback (backup) exit 0' ($c2 -eq 0)
Assert-True 'S2b' 'rollback (backup) restored byte-identical file' ($rh -eq $bh)
Say ('   (S2 exit=' + $c2 + ', restored=' + $rh.Substring(0,16) + ')')

# S3: dry-run against production changes nothing
$hBefore = (Get-FileHash -LiteralPath $prodFile -Algorithm SHA256).Hash
$out3 = & $pwsh -NoProfile -File $back 2>&1
$c3 = $LASTEXITCODE
$hAfter = (Get-FileHash -LiteralPath $prodFile -Algorithm SHA256).Hash
Assert-True 'S3a' 'production dry-run exit 0' ($c3 -eq 0)
Assert-True 'S3b' 'production dry-run left prod file unchanged' ($hBefore -eq $hAfter)

Remove-Item -LiteralPath $sb1,$sb2 -Recurse -Force -ErrorAction SilentlyContinue
Say ('# finished ' + (Get-Date -Format 's'))
Say ('# RESULT  PASS=' + $pass + '  FAIL=' + $fail)
$lines | Set-Content -LiteralPath $LogFile -Encoding UTF8
if ($fail -gt 0) { exit 1 } else { exit 0 }
