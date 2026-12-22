Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WEnum {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  public static string Dump(uint target) {
    var sb = new StringBuilder();
    EnumWindows((h, l) => {
      uint pid; GetWindowThreadProcessId(h, out pid);
      if (pid == target && IsWindowVisible(h)) {
        var t = new StringBuilder(1024); GetWindowTextW(h, t, 1024);
        if (t.Length > 0) sb.AppendLine("[" + h + "] " + t.ToString());
      }
      return true;
    }, IntPtr.Zero);
    return sb.ToString();
  }
}
"@
$p = Get-Process -Name Client -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ '没有运行中的 Client' } else { "pid=$($p.Id)"; [WEnum]::Dump([uint32]$p.Id) }
