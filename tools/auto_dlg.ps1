param([int]$TargetPid, [string]$Mode = 'key')

Add-Type -Namespace W5 -Name U -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
[DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr hWnd, out int pid);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder sb, int max);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, int msg, int wParam, int lParam);
[DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, int wParam, int lParam);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
[DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr hDlg, int id);
'@

$dlg = [IntPtr]::Zero
$cb = [W5.U+EnumWindowsProc]{
    param($h, $l)
    $p = 0
    [W5.U]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    if ($p -eq $TargetPid) {
        $sb = New-Object System.Text.StringBuilder 256
        [W5.U]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq '#32770') { $script:dlg = $h }
    }
    return $true
}
[W5.U]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
if ($dlg -eq [IntPtr]::Zero) { Write-Output 'NO DIALOG'; exit }

Write-Output ('dlg=' + $dlg)
if ($Mode -eq 'key') {
    [W5.U]::ShowWindow($dlg, 5) | Out-Null
    [W5.U]::SetForegroundWindow($dlg) | Out-Null
    Start-Sleep -Milliseconds 500
    [W5.U]::PostMessage($dlg, 0x0100, 13, 0) | Out-Null
    [W5.U]::PostMessage($dlg, 0x0102, 13, 0) | Out-Null
    Write-Output 'KEY POSTED'
} elseif ($Mode -eq 'yes') {
    $btn = [W5.U]::GetDlgItem($dlg, 6)
    Write-Output ('btn id6=' + $btn)
    [W5.U]::SendMessage($dlg, 0x0111, 6, $btn.ToInt64()) | Out-Null
    Write-Output 'WM_COMMAND IDYES SENT'
} else {
    $btn = [W5.U]::GetDlgItem($dlg, 6)
    [W5.U]::SendMessage($btn, 0x00F5, 0, 0) | Out-Null
    Write-Output 'BM_CLICK SENT'
}
