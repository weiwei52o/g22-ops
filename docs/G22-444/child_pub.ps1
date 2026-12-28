#Requires -Version 7.0
# G22-444 P0 故障注入子进程：normal=正常发布；partial=写到一半挂起等被杀；kill-after-data=写完数据不提交
param(
  [Parameter(Mandatory)][string]$GuardPath,
  [Parameter(Mandatory)][string]$Target,
  [string]$Content = 'CHILD-CONTENT',
  [ValidateSet('normal','partial','kill-after-data')][string]$Mode = 'normal'
)
$ErrorActionPreference = 'Stop'
. $GuardPath
Set-GuardLog2 (Join-Path (Split-Path -Parent $Target) 'guard.log')
switch ($Mode) {
  'normal' {
    $r = Write-GuardText2 -Path $Target -Content $Content -ForceGenPublish
    "RESULT $($r.Method) $($r.Gen) $($r.SHA256)"
  }
  'partial' {
    $dir = Split-Path -Parent $Target; $leaf = Split-Path -Leaf $Target
    $sid = 'Global\G22_GuardGen_' + ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($Target.ToLowerInvariant()))) -replace '-', '').Substring(0, 16)
    $mtx = New-Object Threading.Mutex($false, $sid); [void]$mtx.WaitOne(15000)
    $seq = New-GuardSeq $Target
    $newPath = Join-Path $dir ($leaf + '.' + $seq + '.new')
    [void]$mtx.ReleaseMutex(); $mtx.Dispose()
    $bytes = [Text.Encoding]::UTF8.GetBytes($Content)
    $half = [int]($bytes.Length / 2)
    $fs = [IO.File]::Create($newPath)
    $fs.Write($bytes, 0, $half); $fs.Flush($true)
    "READY $newPath $half"
    Start-Sleep -Seconds 60
    $fs.Dispose()
  }
  'kill-after-data' {
    $dir = Split-Path -Parent $Target; $leaf = Split-Path -Leaf $Target
    $seq = New-GuardSeq $Target
    $newPath = Join-Path $dir ($leaf + '.' + $seq + '.new')
    [IO.File]::WriteAllText($newPath, $Content, (New-Object Text.UTF8Encoding($false)))
    "DATA-ONLY $newPath"
  }
}