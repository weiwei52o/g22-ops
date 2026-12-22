param(
  [string]$ProcName = 'Client',
  [string]$OutFile = 'D:\g22\_audit\client_mem_urls.txt'
)
$ErrorActionPreference = 'Continue'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class MemScan {
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern int VirtualQueryEx(IntPtr h, IntPtr addr, out MEMORY_BASIC_INFORMATION64 mbi, IntPtr len);
  [DllImport("kernel32.dll")]
  public static extern bool CloseHandle(IntPtr h);

  [StructLayout(LayoutKind.Sequential)]
  public struct MEMORY_BASIC_INFORMATION64 {
    public UInt64 BaseAddress;
    public UInt64 AllocationBase;
    public UInt32 AllocationProtect;
    public UInt32 __alignment1;
    public UInt64 RegionSize;
    public UInt32 State;
    public UInt32 Protect;
    public UInt32 Type;
    public UInt32 __alignment2;
  }
}
"@

$proc = Get-Process -Name $ProcName -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Output "NO_PROCESS:$ProcName"; exit 1 }
Write-Output ("PID=" + $proc.Id + " 模块=" + $proc.MainModule.FileName)
if (-not $proc.MainModule) { }

$h = [MemScan]::OpenProcess(0x0410, $false, $proc.Id)
if ($h -eq [IntPtr]::Zero) { Write-Output ("OpenProcess failed: " + [Runtime.InteropServices.Marshal]::GetLastWin32Error()); exit 1 }

$lines = New-Object System.Collections.Generic.List[string]
$hits = 0
$needles = @('http://', 'https://', 'dungeonboard', 'luoqi', 'mabinogi.com')
$maxAddr = [UInt64]0x7FFFFFFF
$addr = [UInt64]0x0
$sz = [Runtime.InteropServices.Marshal]::SizeOf([type][MemScan+MEMORY_BASIC_INFORMATION64])

while ($addr -lt $maxAddr) {
  $mbi = New-Object MemScan+MEMORY_BASIC_INFORMATION64
  $r = [MemScan]::VirtualQueryEx($h, [IntPtr][Int64]$addr, [ref]$mbi, [IntPtr]$sz)
  if ($r -eq 0) { break }
  $base = $mbi.BaseAddress
  $size = $mbi.RegionSize
  if ($size -eq 0) { break }

  $readable = ($mbi.State -eq 0x1000) -and (($mbi.Protect -band 0xFF) -ne 0x01) -and (($mbi.Protect -band 0x100) -eq 0)
  if ($readable -and $size -le 64MB) {
    $buf = New-Object byte[] $size
    $got = [IntPtr]::Zero
    $ok = [MemScan]::ReadProcessMemory($h, [IntPtr][Int64]$base, $buf, [IntPtr][Int64]$size, [ref]$got)
    if ($ok -and $got.ToInt64() -gt 0) {
      $n = $got.ToInt64()
      $ascii = [System.Text.Encoding]::Latin1.GetString($buf, 0, $n)
      foreach ($nd in $needles) {
        $idx = 0
        while ($true) {
          $i = $ascii.IndexOf($nd, $idx, [StringComparison]::Ordinal)
          if ($i -lt 0) { break }
          $st = [Math]::Max(0, $i - 40)
          $len = [Math]::Min(160, $ascii.Length - $st)
          $snippet = $ascii.Substring($st, $len) -replace '[^\x20-\x7E]', '.'
          $va = $base + [UInt64]$i
          $lines.Add(("VA=0x{0:X8} [{1}] {2}" -f $va, $nd, $snippet))
          $hits++
          $idx = $i + $nd.Length
          if ($hits -gt 4000) { break }
        }
        if ($hits -gt 4000) { break }
      }
    }
  }
  if ($hits -gt 4000) { break }
  $next = $base + $size
  if ($next -le $addr) { break }
  $addr = $next
}

[MemScan]::CloseHandle($h) | Out-Null
$lines | Set-Content -LiteralPath $OutFile -Encoding UTF8
Write-Output ("命中 " + $hits + " 条，已写 " + $OutFile)
