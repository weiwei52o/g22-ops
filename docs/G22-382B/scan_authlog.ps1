$ErrorActionPreference = 'Stop'
$root = '<JUNCTION-SERVER>\server_gmsecret'
$lines = [IO.File]::ReadAllLines((Join-Path $root '_gm_auth.log'))
$out = New-Object System.Collections.Generic.List[string]
$out.Add('G22-382 审计日志凭据泄露精扫  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$out.Add('总行数=' + $lines.Count)
$pats = @{
  'CSRF/Token 赋值形状' = 'gm_csrf=[0-9a-fA-F]{8,}'
  'pw/token 赋值形状'   = '(?i)\b(pw|pass|password|token|authorization|bearer)=[^\s|]{2,}'
  '64 位十六进制（口令哈希/密钥）' = '\b[0-9a-f]{64}\b'
  'gm 主 Cookie 名出现'  = '(?i)\bgm_ok\b|\bgm_auth\b|\bgmcsrf\b'
}
foreach ($k in $pats.Keys) {
  $n = ($lines | Where-Object { $_ -match $pats[$k] }).Count
  $out.Add("  [$k] 命中行数=$n")
}
$out.Add('事件名里含 cookie 字样（正常事件，不算泄露）：' + ($lines | Where-Object { $_ -match 'no-cookie|bad-cookie' }).Count)
$out.Add('--- 事件明细（tag :: 事件）')
$lines | ForEach-Object { if ($_ -match '\|\s*([a-z]+)\s*\|\s*([^|]+)\|') { $matches[1] + ' :: ' + $matches[2].Trim() } else { 'unparsed' } } |
  Group-Object | Sort-Object Name | ForEach-Object { $out.Add(('  {0} x  {1}' -f $_.Count, $_.Name)) }
$out.Add('--- 行首尾抽样（脱敏后展示，仅前 3 + 后 3 行，ip 段替换为 <ip>）')
$sample = @($lines | Select-Object -First 3) + @($lines | Select-Object -Last 3)
foreach ($l in $sample) { $out.Add('  ' + ($l -replace 'ip=.*$', 'ip=<ip>')) }
$out -join "`r`n" | Set-Content -LiteralPath '<DEPLOY-ROOT>\G22-382B\EVIDENCE\02-authlog-secret-scan.txt' -Encoding utf8
