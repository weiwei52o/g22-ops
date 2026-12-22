param([int]$TargetPid)

Add-Type -Namespace W2 -Name U -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
[DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr hWnd, out int pid);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder sb, int max);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, System.Text.StringBuilder sb, int max);
[DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, int wParam, int lParam);
[DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr hParent, EnumChildProc cb, IntPtr lParam);
public delegate bool EnumChildProc(IntPtr hWnd, IntPtr lParam);
'@

$found = New-Object System.Collections.ArrayList
$cb = [W2.U+EnumWindowsProc]{
    param($h, $l)
    $p = 0
    [W2.U]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    if ($p -eq $TargetPid) {
        $sb = New-Object System.Text.StringBuilder 256
        [W2.U]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq '#32770') { $null = $found.Add($h) }
    }
    return $true
}
[W2.U]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
if ($found.Count -eq 0) { Write-Output 'NO DIALOG'; exit }

$h = $found[0]
Write-Output ('dialog hwnd=' + $h)
$kids = New-Object System.Collections.ArrayList
$cb2 = [W2.U+EnumChildProc]{
    param($ch, $l)
    $sb = New-Object System.Text.StringBuilder 256
    [W2.U]::GetClassName($ch, $sb, 256) | Out-Null
    $sb2 = New-Object System.Text.StringBuilder 256
    [W2.U]::GetWindowText($ch, $sb2, 256) | Out-Null
    Write-Output ('  child cls=' + $sb.ToString() + ' text=' + $sb2.ToString())
    $null = $kids.Add([pscustomobject]@{ H = $ch; Cls = $sb.ToString(); Text = $sb2.ToString() })
    return $true
}
[W2.U]::EnumChildWindows($h, $cb2, [IntPtr]::Zero) | Out-Null

$btn = $kids | Where-Object { $_.Cls -eq 'Button' -and ($_.Text -match '是|Yes|&Y') } | Select-Object -First 1
if ($btn) {
    [W2.U]::SendMessage($btn.H, 0x00F5, 0, 0) | Out-Null
    Write-Output ('CLICKED ' + $btn.Text)
} else {
    [W2.U]::SendMessage($h, 0x0111, 6, 0) | Out-Null
    Write-Output 'SENT WM_COMMAND IDYES'
}
