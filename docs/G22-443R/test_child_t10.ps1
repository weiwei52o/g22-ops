# T10 子进程：以 FileShare.None 独占目标文件，模拟“目标是他人打开/被占用”
param([Parameter(Mandatory)][string]$Target, [int]$HoldMs = 6000, [Parameter(Mandatory)][string]$ReadyFile)
$ErrorActionPreference = 'Stop'
$fs = [IO.File]::Open($Target, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
[IO.File]::WriteAllText($ReadyFile, "locked pid=$PID", (New-Object Text.UTF8Encoding($false)))
Start-Sleep -Milliseconds $HoldMs
$fs.Close()
