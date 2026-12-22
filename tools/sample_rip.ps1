#requires -version 5
$ErrorActionPreference='Stop'
Add-Type -Language CSharp -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Ripsampler {
  [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenThread(uint acc, bool inh, uint tid);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern uint SuspendThread(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern int ResumeThread(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool GetThreadContext(IntPtr h, IntPtr ctx);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr h);

  [StructLayout(LayoutKind.Explicit, Size=0x4D0)]
  public struct Ctx {
    [FieldOffset(0x30)] public uint ContextFlags;
    [FieldOffset(0xF8)] public ulong Rip;
    [FieldOffset(0x98)] public ulong Rsp;
  }

  public static ulong[] Sample(int pid, uint tid, int count, int delayMs) {
    IntPtr hThread = OpenThread(0x0008 | 0x0002 | 0x0040, false, tid); // GET_CONTEXT|SUSPEND_RESUME|QUERY_INFORMATION
    if (hThread == IntPtr.Zero) throw new Exception("OpenThread failed: " + Marshal.GetLastWin32Error());
    var ctx = new Ctx();
    IntPtr buf = Marshal.AllocHGlobal(0x4D0);
    var res = new ulong[count];
    for (int i = 0; i < count; i++) {
      SuspendThread(hThread);
      Marshal.StructureToPtr(ctx, buf, false);
      ctx.ContextFlags = 0x00100007; // CONTEXT_AMD64|CONTROL|INTEGER|SEGMENTS|FLOATINGPOINT
      Marshal.StructureToPtr(ctx, buf, false);
      if (!GetThreadContext(hThread, buf)) throw new Exception("GetThreadContext failed: " + Marshal.GetLastWin32Error());
      Marshal.PtrToStructure<Ctx>(buf).Rip.ToString();
      ctx = Marshal.PtrToStructure<Ctx>(buf);
      res[i] = ctx.Rip;
      ResumeThread(hThread);
      System.Threading.Thread.Sleep(delayMs);
    }
    Marshal.FreeHGlobal(buf);
    CloseHandle(hThread);
    return res;
  }
}
"@

$gpid = [int]$args[0]
$gtid = [uint32]$args[1]
$n    = if($args.Count -gt 2){[int]$args[2]}else{200}

$mods = (Get-Process -Id $gpid).Modules | ForEach-Object {
  [pscustomobject]@{ ModuleName=$_.ModuleName; Base=[uint64]([int64]$_.BaseAddress); Size=[uint64]$_.ModuleMemorySize }
} | Sort-Object Base
$rips = [Ripsampler]::Sample($gpid, $gtid, $n, 2)

$rows = foreach($r in $rips){
  $addr = [uint64]$r
  $hit = $mods | Where-Object { $_.Base -le $addr -and ($_.Base + $_.Size) -gt $addr } | Select-Object -First 1
  if($hit){
    [pscustomobject]@{ Mod=$hit.ModuleName; Off=[uint64]($addr - $hit.Base); Addr=('0x{0:X}' -f $addr) }
  } else {
    [pscustomobject]@{ Mod='<private>'; Off=0; Addr=('0x{0:X}' -f $addr) }
  }
}
$rows | Group-Object Mod,Off | Sort-Object Count -Descending | Select-Object -First 15 Count,@{n='位置';e={ ($_.Group[0].Mod) + '+0x' + ([uint64]$_.Group[0].Off).ToString('X') }} | Format-Table -AutoSize
