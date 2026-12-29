param(
    [string]$ScriptPath = 'D:\G22_CENTER\04_Repository\g22-ops\tools\watch_ch01.ps1',
    [string]$LogFile = 'D:\G22_CENTER\07_Deploy\G22-331R-1\logs\TEST_331R1.log'
)
# G22-331R-1 offline regression tests for watch_ch01.ps1
# Read-only: no process is started / stopped / killed, no server is touched,
# no production file is written. Dot-sourcing only loads functions.

$ErrorActionPreference = 'Stop'
$script:pass = 0
$script:fail = 0
$script:lines = @()
function Say { param([string]$t) $script:lines += $t; Write-Host $t }
function Assert-True {
    param([string]$Id, [string]$Desc, [bool]$Cond)
    if ($Cond) { $script:pass++; Say ("PASS  {0}  {1}" -f $Id, $Desc) }
    else { $script:fail++; Say ("FAIL  {0}  {1}" -f $Id, $Desc) }
}
function Fake-Proc {
    param([int]$Id, [string]$Name = 'GameServer64', [string]$Path = '', [string]$CommandLine = '')
    [pscustomobject]@{ Id = $Id; ProcessName = $Name; Path = $Path; CommandLine = $CommandLine; Proc = $null }
}
$CH1P = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\GameServer64.exe'
$HOUSEP = 'D:\G22_CENTER\01_Server\Production\GameServer64_house\GameServer64.exe'

Say ("# G22-331R-1 watch_ch01 regression, script = " + $ScriptPath)
Say ("# host PowerShell = " + $PSVersionTable.PSVersion.ToString())
Say ("# started = " + (Get-Date -Format 's'))

# ---- T1 syntax parse ----
$tokens = $null; $errs = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($ScriptPath, [ref]$tokens, [ref]$errs)
Assert-True 'T1' 'script parses with 0 syntax errors' (@($errs).Count -eq 0)
if (@($errs).Count -gt 0) { foreach ($e in $errs) { Say ('   parse error: ' + $e.Message) } }

# ---- T2 no legacy junction path dependency ----
$text = Get-Content -LiteralPath $ScriptPath -Raw
Assert-True 'T2a' 'no literal D:\g22\_tools\watch_ch01.ps1 anywhere' (-not ($text -match [regex]::Escape('D:\g22\_tools\watch_ch01.ps1')))
$legacyAssign = @($text -split "`n" | Where-Object { $_ -match '^\s*\$Log\s*=' -and ($_ -match '_tools|_newshop|server_yd') })
Assert-True 'T2b' 'no $Log assignment depends on _tools/_newshop/server_yd' ($legacyAssign.Count -eq 0)
Assert-True 'T2c' 'no Stop-Process / Start-Process / Kill in file' (-not ($text -match '(?i)\b(Stop-Process|Start-Process|taskkill)\b'))

# ---- load functions ----
. $ScriptPath
Assert-True 'T3a' 'functions loaded by dot-source (Select-GameServerProcess)' ($null -ne (Get-Command Select-GameServerProcess -ErrorAction SilentlyContinue))
Assert-True 'T3b' 'Classify-GameServerProcess exists' ($null -ne (Get-Command Classify-GameServerProcess -ErrorAction SilentlyContinue))
Assert-True 'T3c' 'default log path resolves to Production CH1 Log' ((
    Resolve-WatchLogPath) -eq 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\Log')

# ---- T4 no process at all -> WAITING, distinct text ----
$selNone = Select-GameServerProcess -Processes @() -PortOwnerPid 0
$stNone = Resolve-Ch1MonitorState -Ch1Process $selNone -ListenerRecords @() -Port 21020
Assert-True 'T4a' 'empty process list -> Code NONE' ($selNone.Code -eq 'NONE')
Assert-True 'T4b' 'empty process list -> WAITING with "no GameServer* process at all"' (($stNone.Code -eq 'WAITING') -and ($stNone.State -match 'no GameServer\* process at all'))

# ---- T5 HOUSE only -> WAITING, distinct text, HOUSE never selected ----
$houseOnly = @(Fake-Proc -Id 1111 -Path $HOUSEP -CommandLine ('"' + $HOUSEP + '" -p 11031'))
$selH = Select-GameServerProcess -Processes $houseOnly -PortOwnerPid 1111
$stH = Resolve-Ch1MonitorState -Ch1Process $selH -ListenerRecords @() -Port 21020
Assert-True 'T5a' 'HOUSE only -> not selected' ($null -eq $selH.Selected)
Assert-True 'T5b' 'HOUSE only -> HouseCount = 1' ($selH.HouseCount -eq 1)
Assert-True 'T5c' 'HOUSE only -> WAITING text says HOUSE only' ($stH.State -match 'HOUSE only \(1 house process ignored\)')

# ---- T6 CH1 + HOUSE coexistence -> CH1 selected, HOUSE excluded ----
$both = @(
    (Fake-Proc -Id 2222 -Path $HOUSEP -CommandLine ('"' + $HOUSEP + '" -p 11031')),
    (Fake-Proc -Id 3333 -Path $CH1P -CommandLine ('"' + $CH1P + '" -p 21020'))
)
$selBoth = Select-GameServerProcess -Processes $both -PortOwnerPid 3333
Assert-True 'T6a' 'CH1+HOUSE -> CH1 selected (PID 3333)' ($null -ne $selBoth.Selected -and [int]$selBoth.Selected.Id -eq 3333)
Assert-True 'T6b' 'CH1+HOUSE -> Source = path' ($selBoth.Source -eq 'path')

# ---- T7 two CH1 candidates -> MULTI_MATCH, refuses to guess ----
$two = @(
    (Fake-Proc -Id 4444 -Path $CH1P -CommandLine ('"' + $CH1P + '" -p 21020')),
    (Fake-Proc -Id 5555 -Path $CH1P -CommandLine ('"' + $CH1P + '" -p 21020'))
)
$selTwo = Select-GameServerProcess -Processes $two -PortOwnerPid 4444
$stTwo = Resolve-Ch1MonitorState -Ch1Process $selTwo -ListenerRecords @() -Port 21020
Assert-True 'T7a' 'two CH1 -> Code MULTI_MATCH' ($selTwo.Code -eq 'MULTI_MATCH')
Assert-True 'T7b' 'two CH1 -> no Selected (no silent pick)' ($null -eq $selTwo.Selected)
Assert-True 'T7c' 'two CH1 -> state AMBIGUOUS, not ready, lists both PIDs' (($stTwo.Code -eq 'MULTI_MATCH') -and (-not $stTwo.IsReady) -and ($stTwo.State -match '4444,5555'))

# ---- T8 abnormal process (unreadable text, not port owner) -> ignored & reported ----
$abn = @(
    (Fake-Proc -Id 6666 -Path '' -CommandLine ''),
    (Fake-Proc -Id 7777 -Path $CH1P -CommandLine ('"' + $CH1P + '" -p 21020'))
)
$selAbn = Select-GameServerProcess -Processes $abn -PortOwnerPid 7777
Assert-True 'T8a' 'abnormal PID counted, CH1 still selected' ($null -ne $selAbn.Selected -and [int]$selAbn.Selected.Id -eq 7777 -and $selAbn.AbnormalCount -eq 1)
$abnOnly = @((Fake-Proc -Id 6666 -Path '' -CommandLine ''))
$selAbn2 = Select-GameServerProcess -Processes $abnOnly -PortOwnerPid 0
$stAbn2 = Resolve-Ch1MonitorState -Ch1Process $selAbn2 -ListenerRecords @() -Port 21020
Assert-True 'T8b' 'unreadable non-owner only -> WAITING text names abnormal PID' (($stAbn2.Code -eq 'WAITING') -and ($stAbn2.State -match 'abnormal/unreadable PID 6666'))

# ---- T9 port-owner fallback (no path text at all) ----
$ownerOnly = @((Fake-Proc -Id 8888 -Path '' -CommandLine ''))
$selOwn = Select-GameServerProcess -Processes $ownerOnly -PortOwnerPid 8888
Assert-True 'T9' 'port owner with no text -> selected via port-owner' ($null -ne $selOwn.Selected -and $selOwn.Source -eq 'port-owner')

# ---- T10 READY only when listening PID == CH1 PID ----
$recOk = @([pscustomobject]@{ LocalAddress='0.0.0.0'; LocalPort=21020; OwningProcess=7777; PidValid=$true; OwnerStatus='known'; State='Listen' })
$recUnknown = @([pscustomobject]@{ LocalAddress='0.0.0.0'; LocalPort=21020; OwningProcess=0; PidValid=$false; OwnerStatus='unknown'; State='Listen' })
$stOk = Resolve-Ch1MonitorState -Ch1Process $selAbn -ListenerRecords $recOk -Port 21020
$stUnk = Resolve-Ch1MonitorState -Ch1Process $selAbn -ListenerRecords $recUnknown -Port 21020
Assert-True 'T10a' 'listener PID == CH1 PID -> READY' ($stOk.Code -eq 'READY' -and $stOk.IsReady)
Assert-True 'T10b' 'unknown owner (PID 0) -> NOT READY' ($stUnk.Code -eq 'NOT_READY' -and (-not $stUnk.IsReady))

# ---- T11 missing log directory is a hard failure (real run, exit 3) ----
$missing = Join-Path $env:TEMP ('g22_331r1_no_such_log_' + [guid]::NewGuid().ToString('N'))
$pwsh = (Get-Process -Id $PID).Path
$out3 = & $pwsh -NoProfile -File $ScriptPath -LogPath $missing -Loops 1 -PollSeconds 0 2>&1
$code3 = $LASTEXITCODE
$out3Text = (($out3 | ForEach-Object { [string]$_ }) -join "`n")
Assert-True 'T11a' 'missing log dir -> exit code 3' ($code3 -eq 3)
Assert-True 'T11b' 'missing log dir -> [error] message present' ($out3Text -match '\[error\] log directory not found')
Say ('   (T11 captured exit=' + $code3 + ')')

# ---- T12 -AllowMissingLog keeps the explicit non-fatal path (exit 0, no fake 0KB) ----
$out12 = & $pwsh -NoProfile -File $ScriptPath -LogPath $missing -Loops 1 -PollSeconds 0 -AllowMissingLog 2>&1
$code12 = $LASTEXITCODE
$out12Text = (($out12 | ForEach-Object { [string]$_ }) -join "`n")
Assert-True 'T12a' 'AllowMissingLog -> exit code 0' ($code12 -eq 0)
Assert-True 'T12b' 'AllowMissingLog -> [warn] present, not [error]' (($out12Text -match '\[warn\] log directory not found') -and (-not ($out12Text -match '\[error\] log directory not found')))
Say ('   (T12 captured exit=' + $code12 + ')')

# ---- T13 main loop exits 4 on MULTI_MATCH (decision point tested above; end-to-end static) ----
$multiExit = @($text -split "`n" | Where-Object { $_ -match 'exit 4' })
Assert-True 'T13' 'main block contains exit 4 for MULTI_MATCH' ($multiExit.Count -ge 1)

Say ('# finished = ' + (Get-Date -Format 's'))
Say ('# RESULT  PASS=' + $script:pass + '  FAIL=' + $script:fail)
$dir = Split-Path -Parent $LogFile
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$script:lines | Set-Content -LiteralPath $LogFile -Encoding UTF8
if ($script:fail -gt 0) { exit 1 } else { exit 0 }
