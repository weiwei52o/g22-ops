# G22-383 部署后 只读证据（需管理员）：日志、状态文件、目录 ACL、站点配置中 dlzip 相关
$ErrorActionPreference = 'Stop'
$d = '<DEPLOY-ROOT>\G22-383'
$s = '<JUNCTION-SERVER>\server_gmsecret'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$L = New-Object System.Collections.Generic.List[string]
function W($t){ $script:L.Add([string]$t) }
W "G22-383 部署后只读证据  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
W ''
W '==== _gm_auth.log ===='
$lg = Join-Path $s '_gm_auth.log'
$i = Get-Item -LiteralPath $lg
$lines = @(Get-Content -LiteralPath $lg)
W ("  大小={0} B  行数={1}  SHA256={2}" -f $i.Length, $lines.Count, (Get-FileHash -LiteralPath $lg -Algorithm SHA256).Hash)
W '  --- 末 6 行 ---'
$lines | Select-Object -Last 6 | ForEach-Object { W ("    " + $_) }
W '  --- 敏感字段扫描 ---'
$raw = [IO.File]::ReadAllText($lg)
foreach ($k in @('pass','Pass','cookie','Cookie','token','Token','pwd','pwd=','Wangxin')) {
  $n = ([regex]::Matches($raw, [regex]::Escape($k))).Count
  W ("    '{0}' 出现 {1} 次" -f $k, $n)
}
W '  --- 每行字段结构（应为 时间|tag|事件|ip=…）---'
$sum = @{}
foreach ($ln in $lines) { if ($ln -match '^[^|]+\|([a-z\-]+)\|') { $k = $matches[1]; if ($sum.ContainsKey($k)) { $sum[$k]++ } else { $sum[$k] = 1 } } }
foreach ($k in $sum.Keys) { W ("    tag={0} x{1}" -f $k, $sum[$k]) }
$badField = @($lines | Where-Object { $_ -notmatch '^[0-9\-: ]+\|[a-z\-]+\|[a-z\-:]+.*ip=' })
W ("    不含 ip= 或格式异常行数={0}" -f $badField.Count)
W ''
W '==== state.tsv ===='
$st = Join-Path $s '_gmfail\state.tsv'
if (Test-Path -LiteralPath $st) {
  $si = Get-Item -LiteralPath $st
  W ("  存在 {0} B  行数={1}  SHA256={2}" -f $si.Length, @(Get-Content -LiteralPath $st).Count, (Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash)
} else { W '  不存在（空状态）' }
W '  状态目录内容：'
Get-ChildItem -LiteralPath (Join-Path $s '_gmfail') -Force | ForEach-Object { W ("    {0}  {1} B" -f $_.Name, $_.Length) }
W ''
W '==== ACL（部署后终态）===='
(& icacls (Join-Path $s '_gmfail') 2>&1) | ForEach-Object { W ("  " + $_) }
W ''
W '==== 站点配置中 dlzip 相关（解释 403 是否既有）===='
$wc = '<SERVER-ROOT>\wwwroot\web\web.config'
if (Test-Path -LiteralPath $wc) {
  $x = [IO.File]::ReadAllText($wc)
  W ("  web.config {0} B" -f (Get-Item -LiteralPath $wc).Length)
  foreach ($pat in @('authorization', 'deny', 'dlzip', '<location', 'requestFiltering', 'hiddenSegments')) {
    W ("    含 '{0}' = {1}" -f $pat, ($x -match [regex]::Escape($pat)))
  }
} else { W '  web.config 不存在' }
$dlz = '<SERVER-ROOT>\wwwroot\web\gm\dlzip.aspx'
$zx = [IO.File]::ReadAllText($dlz)
W ("  dlzip.aspx 内出现 403/Forbidden = {0} / {1}" -f ($zx -match '403'), ($zx -match 'Forbidden'))
W ''
W '==== 服务与应用池（只读）===='
$w3 = Get-Service W3SVC
W ("  W3SVC={0}" -f $w3.Status)
$appcmd = Join-Path $env:windir 'system32\inetsrv\appcmd.exe'
W ("  " + ("$(& $appcmd list apppool /text:name,state 2>&1)").Trim())
$L -join "`r`n" | Set-Content -LiteralPath (Join-Path $d "EVIDENCE\10-post-deploy-readonly_$stamp.txt") -Encoding utf8
