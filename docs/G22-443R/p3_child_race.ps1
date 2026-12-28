# P3 并发子进程：复刻 mem.ps1 Get-NextId 的原始算法（只操作临时副本，不碰正式台账）
param([Parameter(Mandatory)][string]$Reg, [string]$Prefix = 'CHG', [Parameter(Mandatory)][string]$Tag, [int]$SleepMs = 400, [string]$LockFile = '')
$ErrorActionPreference = 'Stop'
function Get-NextIdLocal([string]$reg, [string]$prefix) {
  $d = Get-Date -Format 'yyyyMMdd'
  $max = 0
  if (Test-Path -LiteralPath $reg) {
    foreach ($line in (Get-Content -LiteralPath $reg -Encoding utf8)) {
      if (-not $line.Trim()) { continue }
      try {
        $o = $line | ConvertFrom-Json
        if ($o.id -like "$prefix-$d-*") {
          $n = [int]($o.id.Substring($o.id.LastIndexOf('-') + 1))
          if ($n -gt $max) { $max = $n }
        }
      } catch { }
    }
  }
  return ('{0}-{1}-{2:D3}' -f $prefix, $d, ($max + 1))
}
$lock = $null
if ($LockFile) {
  # 候选修复方案：命名互斥体保护“读-算-写”整段
  $lock = New-Object Threading.Mutex($false, "Global\G22_MemId_$([IO.Path]::GetFileNameWithoutExtension($LockFile))")
  $null = $lock.WaitOne(30000)
}
try {
  $id = Get-NextIdLocal $Reg $Prefix
  Start-Sleep -Milliseconds $SleepMs
  $entry = [ordered]@{ id = $id; tag = $Tag; time = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') }
  [IO.File]::AppendAllText($Reg, (($entry | ConvertTo-Json -Compress) + "`n"), (New-Object Text.UTF8Encoding($false)))
  "TAG=$Tag ID=$id"
} finally {
  if ($lock) { $lock.ReleaseMutex(); $lock.Dispose() }
}
