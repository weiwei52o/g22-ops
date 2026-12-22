Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WEnum2 {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc cb, IntPtr l);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  static string Txt(IntPtr h){ var t=new StringBuilder(2048); GetWindowTextW(h,t,2048); return t.ToString(); }
  static string Cls(IntPtr h){ var c=new StringBuilder(256); GetClassNameW(h,c,256); return c.ToString(); }
  public static string Dump(uint target){
    var sb=new StringBuilder();
    EnumWindows((h,l)=>{
      uint pid; GetWindowThreadProcessId(h,out pid);
      if(pid==target){
        sb.AppendLine("TOP ["+Cls(h)+"] "+Txt(h));
        EnumChildWindows(h,(c,ll)=>{ sb.AppendLine("    CH ["+Cls(c)+"] "+Txt(c)); return true; }, IntPtr.Zero);
      }
      return true;
    }, IntPtr.Zero);
    return sb.ToString();
  }
}
"@
$p = Get-Process -Name Client -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ '没有运行中的 Client' } else { [WEnum2]::Dump([uint32]$p.Id) }
