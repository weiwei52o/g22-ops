# G22-373 只读 HTTP 探测（无参数 GET，零业务动作）
$ErrorActionPreference = 'Continue'
$urls = @(
  'http://127.0.0.1:18085/index.aspx',
  'http://127.0.0.1:18085/version.txt',
  'http://127.0.0.1:18085/gm/',
  'http://127.0.0.1:18085/gm/default.aspx',
  'http://127.0.0.1:18085/gm/dl.aspx',
  'http://127.0.0.1:18085/gm/dlzip.aspx',
  'http://127.0.0.1:18085/gm/RechargeAdmin.aspx',
  'http://rd.343499.xyz:18085/gm/default.aspx'
)
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("G22-373 只读 HTTP 探测  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$h = New-Object System.Net.Http.HttpClientHandler
$h.AllowAutoRedirect = $false
$c = New-Object System.Net.Http.HttpClient($h)
$c.Timeout = [TimeSpan]::FromSeconds(25)
foreach ($u in $urls) {
  try {
    $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Get, $u)
    $resp = $c.SendAsync($req).GetAwaiter().GetResult()
    $code = [int]$resp.StatusCode
    $body = $resp.Content.ReadAsStringAsync().GetAwaiter().GetResult()
    $lines.Add(("{0}`r`n  code={1}  len={2}" -f $u, $code, $body.Length))
    $loc = $resp.Headers.Location
    if ($loc) { $lines.Add("  Location=" + $loc) }
    foreach ($sc in $resp.Headers.GetValues('Set-Cookie') ) { $lines.Add("  Set-Cookie=" + $sc) }
    if ($body.Length -gt 0) { $one = ($body -replace "`r?`n", ' '); $lines.Add("  body[0..300]=" + $one.Substring(0, [Math]::Min(300, $one.Length))) }
  } catch {
    $lines.Add(("{0}`r`n  异常: {1}" -f $u, $_.Exception.Message))
  }
}
$lines -join "`r`n" | Set-Content -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\05b-http-probe.txt' -Encoding UTF8
$lines -join "`r`n"
