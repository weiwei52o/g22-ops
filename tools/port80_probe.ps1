$log = 'D:\g22\_audit\port80_probe.log'
"===== START " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " =====" | Out-File -LiteralPath $log -Encoding UTF8
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, 80)
try { $listener.Start() } catch {
    "BIND FAIL: " + $_.Exception.Message | Out-File -LiteralPath $log -Append -Encoding UTF8
    exit
}
"LISTENING on 0.0.0.0:80" | Out-File -LiteralPath $log -Append -Encoding UTF8
$end = (Get-Date).AddSeconds(420)
while ((Get-Date) -lt $end) {
    if ($listener.Pending()) {
        $c = $listener.AcceptTcpClient()
        try {
            $c.ReceiveTimeout = 3000
            $s = $c.GetStream()
            $buf = New-Object byte[] 8192
            $n = $s.Read($buf, 0, 8192)
            $req = [System.Text.Encoding]::ASCII.GetString($buf, 0, $n)
            $lines = $req -split "`r`n"
            $first = ""
            if ($lines.Count -gt 0) { $first = $lines[0] }
            $hostline = ""
            foreach ($ln in $lines) { if ($ln -like 'Host:*') { $hostline = $ln } }
            $remote = ""
            try { $remote = $c.Client.RemoteEndPoint.ToString() } catch { }
            ((Get-Date -Format 'HH:mm:ss.fff') + " | FROM " + $remote + " | " + $first + " | " + $hostline) | Out-File -LiteralPath $log -Append -Encoding UTF8
            $resp = "HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: 44`r`nConnection: close`r`n`r`n<html><body>probe ok</body></html>"
            $rb = [System.Text.Encoding]::ASCII.GetBytes($resp)
            try { $s.Write($rb, 0, $rb.Length); $s.Flush() } catch { }
        } catch {
            ((Get-Date -Format 'HH:mm:ss.fff') + " | READFAIL " + $_.Exception.Message) | Out-File -LiteralPath $log -Append -Encoding UTF8
        }
        $c.Close()
    }
    Start-Sleep -Milliseconds 120
}
$listener.Stop()
"===== END " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " =====" | Out-File -LiteralPath $log -Append -Encoding UTF8
