$log = 'D:\g22\_audit\portscan_probe.log'
"===== START " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " =====" | Out-File -LiteralPath $log -Encoding UTF8
$ports = @(80, 443, 8000, 8001, 8080, 8081, 8088, 8090, 9000)
$listeners = @()
foreach ($p in $ports) {
    try {
        $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $p)
        $l.Start()
        $listeners += [pscustomobject]@{ Port = $p; L = $l }
        ("LISTEN OK " + $p) | Out-File -LiteralPath $log -Append -Encoding UTF8
    } catch {
        ("LISTEN FAIL " + $p + " : " + $_.Exception.Message) | Out-File -LiteralPath $log -Append -Encoding UTF8
    }
}
"---- ready ----" | Out-File -LiteralPath $log -Append -Encoding UTF8
$end = (Get-Date).AddSeconds(900)
while ((Get-Date) -lt $end) {
    foreach ($item in $listeners) {
        if ($item.L.Pending()) {
            $c = $item.L.AcceptTcpClient()
            $remote = ""
            try { $remote = $c.Client.RemoteEndPoint.ToString() } catch { }
            $head = ""
            try {
                $c.ReceiveTimeout = 1500
                $s = $c.GetStream()
                $buf = New-Object byte[] 4096
                $n = 0
                try { $n = $s.Read($buf, 0, 4096) } catch { }
                if ($n -gt 0) {
                    $txt = [System.Text.Encoding]::ASCII.GetString($buf, 0, $n)
                    $lines = $txt -split "`r`n"
                    $first = ""
                    if ($lines.Count -gt 0) { $first = $lines[0] }
                    $hostline = ""
                    foreach ($ln in $lines) { if ($ln -like 'Host:*') { $hostline = $ln } }
                    $head = $first + " | " + $hostline
                    $resp = "HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: 44`r`nConnection: close`r`n`r`n<html><body>probe ok</body></html>"
                    $rb = [System.Text.Encoding]::ASCII.GetBytes($resp)
                    try { $s.Write($rb, 0, $rb.Length); $s.Flush() } catch { }
                } else {
                    $head = "(connected, no plaintext read)"
                }
            } catch {
                $head = "READFAIL " + $_.Exception.Message
            }
            ((Get-Date -Format 'HH:mm:ss.fff') + " | PORT " + $item.Port + " | FROM " + $remote + " | " + $head) | Out-File -LiteralPath $log -Append -Encoding UTF8
            $c.Close()
        }
    }
    Start-Sleep -Milliseconds 90
}
foreach ($item in $listeners) { try { $item.L.Stop() } catch { } }
"===== END " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " =====" | Out-File -LiteralPath $log -Append -Encoding UTF8
