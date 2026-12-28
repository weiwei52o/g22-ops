#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Mode, [string]$Path, [string]$ContentFile, [int]$BreakSeq = 0)
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\07_Deploy\G22-444R\guard_v3.ps1'
$content = if ($ContentFile) { [IO.File]::ReadAllText($ContentFile, [Text.Encoding]::UTF8) } else { '' }
switch ($Mode) {
  'publish' {
    $r = Write-GuardText3 -Path $Path -Content $content
    [pscustomobject]@{ Mode = $Mode; Method = $r.Method; Seq = $r.Seq; Bytes = $r.Bytes; Sha256 = $r.Sha256; Warnings = ($r.Warnings -join ' | ') } | ConvertTo-Json -Compress
    exit 0
  }
  'partial-new' {
    $enc = New-Object Text.UTF8Encoding($false)
    $inv = @(Get-GuardInventory -Path $Path -Silent)
    $maxSeq = 0; if ($inv.Count -gt 0) { $maxSeq = ($inv | Measure-Object -Property Seq -Maximum).Maximum }
    $seq = [int]$maxSeq + 1
    $wip = [ordered]@{ schema_version = 1; seq = $seq; pid = $PID; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); bytes = $enc.GetByteCount($content); sha256 = '' } | ConvertTo-Json -Compress
    [IO.File]::WriteAllText((Get-GenPath $Path $seq 'wip'), $wip, $enc)
    $b = $enc.GetBytes($content)
    $fs = [IO.File]::Create((Get-GenPath $Path $seq 'new'))
    $fs.Write($b, 0, [int]($b.Length / 2)); $fs.Flush($true)
    [Diagnostics.Process]::GetCurrentProcess().Kill()
    exit 9
  }
  'full-new-no-ok' {
    $enc = New-Object Text.UTF8Encoding($false)
    $inv = @(Get-GuardInventory -Path $Path -Silent)
    $maxSeq = 0; if ($inv.Count -gt 0) { $maxSeq = ($inv | Measure-Object -Property Seq -Maximum).Maximum }
    $seq = [int]$maxSeq + 1
    $b = $enc.GetBytes($content)
    $sha = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b)) -replace '-', '')
    $wip = [ordered]@{ schema_version = 1; seq = $seq; pid = $PID; ts = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'); bytes = $b.Length; sha256 = $sha } | ConvertTo-Json -Compress
    [IO.File]::WriteAllText((Get-GenPath $Path $seq 'wip'), $wip, $enc)
    $fs = [IO.File]::Create((Get-GenPath $Path $seq 'new'))
    $fs.Write($b, 0, $b.Length); $fs.Flush($true)
    [Diagnostics.Process]::GetCurrentProcess().Kill()
    exit 9
  }
  'cleanup-kill' {
    # 模拟清理进程在"已删数据文件、未删标记"之间被强制终止
    [void](Clear-GenReadOnly (Get-GenPath $Path $BreakSeq 'new'))
    [IO.File]::Delete((Get-GenPath $Path $BreakSeq 'new'))
    [Diagnostics.Process]::GetCurrentProcess().Kill()
    exit 9
  }
  default { Write-Error "unknown mode $Mode"; exit 2 }
}
