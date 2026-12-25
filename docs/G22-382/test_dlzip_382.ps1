# G22-382 受控最小化生产验证：dlzip 错误 Cookie（回环豁免，不产生计数）
$ErrorActionPreference = 'Stop'
$Ev = '<DEPLOY-ROOT>\G22-382\EVIDENCE'
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-382 dlzip 受控探测  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$stFile = '<JUNCTION-SERVER>\server_gmsecret\_gmfail\state.tsv'
$log = '<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log'
$rows.Add('探测前 state.tsv = ' + (Get-Item -LiteralPath $stFile).Length + ' B；日志行数 = ' + ([IO.File]::ReadAllLines($log)).Count)

function Probe($label, $headers) {
  $u = 'http://<HOST>:<PORT>/gm/dlzip.aspx'
  try {
    $r = Invoke-WebRequest -Uri $u -Headers $headers -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
    $script:rows.Add("  $label -> $([int]$r.StatusCode)  $($r.RawContentLength) B")
  } catch {
    if ($_.Exception.Response) { $script:rows.Add("  $label -> $([int]$_.Exception.Response.StatusCode)") }
    else { $script:rows.Add("  $label -> ERR $($_.Exception.Message.Split([char]10)[0])") }
  }
}
Probe 'A 无 Cookie' @{}
Probe 'B 错误 Cookie (g22dl=deadbeef)' @{ Cookie = 'g22dl=deadbeef' }
Probe 'C 再取无 Cookie（确认仍拒绝）' @{}

$rows.Add('')
$rows.Add('探测后 state.tsv = ' + (Get-Item -LiteralPath $stFile).Length + ' B（回环豁免，应仍为 0）')
$lines = [IO.File]::ReadAllLines($log)
$rows.Add('探测后 日志行数 = ' + $lines.Count)
$rows.Add('末尾 3 行：')
$lines | Select-Object -Last 3 | ForEach-Object { $rows.Add('  ' + $_) }
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $Ev '06-dlzip-controlled-probe.txt') -Encoding utf8
$txt
