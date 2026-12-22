$web = 'D:\g22\_newshop\server\wwwroot\web'
$cfg = Join-Path $web 'web.config'
Copy-Item $cfg ($cfg + '.bak_mimetest') -Force
$t = [IO.File]::ReadAllText($cfg)

$ins = @'
            <mimeMap fileExtension=".qwe" mimeType="application/octet-stream" />
            <remove fileExtension=".bc" />
            <mimeMap fileExtension=".bc" mimeType="application/octet-stream" />
'@

$anchor = '<mimeMap fileExtension=".xml" mimeType="text/html" />'
$new = $t.Replace($anchor, $anchor + "`r`n" + $ins)
[IO.File]::WriteAllText($cfg, $new, (New-Object Text.UTF8Encoding($false)))

Copy-Item $cfg (Join-Path $web 'zz_probe.qwe') -Force
Copy-Item $cfg (Join-Path $web 'zz_probe.bc') -Force

Start-Sleep -Seconds 3
foreach ($u in @('zz_probe.qwe', 'zz_probe.bc', 'updates/BlackCipher/config.bc', 'updates/features.xml.compiled', 'Launcher/files.txt')) {
    try {
        $r = Invoke-WebRequest ('http://127.0.0.1:18085/' + $u) -Method Head -UseBasicParsing -TimeoutSec 8
        Write-Output ($r.StatusCode.ToString() + '  ' + $r.Headers['Content-Type'] + '  ' + $u)
    }
    catch {
        Write-Output ('ERR  ' + $u)
    }
}
