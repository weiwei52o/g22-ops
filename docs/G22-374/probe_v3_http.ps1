# G22-374 无副作用 GET 探针：只发 GET，不带任何业务参数，不做登录/POST
# 覆盖 127.0.0.1 / [::1] / 本机 LAN IP 三个来源对三个页面的 GET
param(
  [string[]]$Pages = @('default.aspx','dl.aspx','dlzip.aspx'),
  [string]$OutFile = 'D:\G22_CENTER\07_Deploy\G22-374\EVIDENCE\04-http-get.txt'
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Net.Http
$port = 18085
$lan = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.1.*' -and $_.IPAddress -ne '192.168.1.1' } | Select-Object -First 1).IPAddress
$hosts = @()
$hosts += @{ tag = '127.0.0.1'; base = "http://127.0.0.1:$port" }
$hosts += @{ tag = '::1'; base = "http://[::1]:$port" }
if ($lan) { $hosts += @{ tag = $lan; base = "http://${lan}:$port" } }

$lines = New-Object System.Collections.Generic.List[string]
function L($s) { $lines.Add([string]$s); Write-Host $s }

$handler = New-Object System.Net.Http.HttpClientHandler
$handler.AllowAutoRedirect = $false
$handler.UseProxy = $false
$cli = New-Object System.Net.Http.HttpClient($handler)
$cli.Timeout = [TimeSpan]::FromSeconds(30)

L ("=== G22-374 无副作用 GET 探针  " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " ===")
L ("来源集合: " + (($hosts | ForEach-Object { $_.tag }) -join ', '))
L ""
foreach ($h in $hosts) {
  foreach ($pg in $Pages) {
    $url = $h.base + '/gm/' + $pg
    $st = ''; $len = 0; $nre = 'n/a'; $note = ''
    try {
      $r = $cli.GetAsync($url).GetAwaiter().GetResult()
      $body = $r.Content.ReadAsStringAsync().GetAwaiter().GetResult()
      $st = [int]$r.StatusCode
      $len = $body.Length
      if ($body -match 'NullReferenceException') { $nre = 'YES(500黄页)' }
      elseif ($st -eq 200) { $nre = 'NO' }
      if ($st -eq 200 -and $body -match '<form') { $note = '含登录表单' }
      if ($len -le 20) { $note = ($note + ' 正文=' + $body.Trim()).Trim() }
    } catch {
      $st = 'ERR'; $note = $_.Exception.Message
    }
    L ("{0,-12} /gm/{1,-14} HTTP={2,-4} len={3,-7} NRE={4,-12} {5}" -f $h.tag, $pg, $st, $len, $nre, $note)
  }
}
L ""
# 站点存活对照
try {
  $r = $cli.GetAsync("http://127.0.0.1:$port/version.txt").GetAwaiter().GetResult()
  $b = $r.Content.ReadAsStringAsync().GetAwaiter().GetResult()
  L ("站点存活对照 /version.txt => HTTP=" + [int]$r.StatusCode + " body=" + $b.Trim())
} catch { L ("站点存活对照 /version.txt => ERR " + $_.Exception.Message) }
try {
  $r = $cli.GetAsync("http://127.0.0.1:$port/gm/").GetAwaiter().GetResult()
  $b = $r.Content.ReadAsStringAsync().GetAwaiter().GetResult()
  L ("/gm/ 目录 => HTTP=" + [int]$r.StatusCode + " len=" + $b.Length)
} catch { L ("/gm/ 目录 => ERR " + $_.Exception.Message) }

$cli.Dispose()
$lines -join "`r`n" | Set-Content -LiteralPath $OutFile -Encoding UTF8
