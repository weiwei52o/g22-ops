$ErrorActionPreference = 'Stop'
$out = '<DEPLOY-ROOT>\G22-382\EVIDENCE\02-apppool-probe.txt'
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-382 应用池只读探针  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rows.Add("IsAdmin=" + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$appcmd = Join-Path $env:windir 'system32\inetsrv\appcmd.exe'
$tests = @(
  @{ label='site /text:applicationDefaults.applicationPool'; args=@('list','site','mabinogi-web','/text:applicationDefaults.applicationPool') },
  @{ label='app "mabinogi-web/" /text:applicationPool';        args=@('list','app','mabinogi-web/','/text:applicationPool') },
  @{ label='site /text:*applicationPool*';                      args=@('list','site','mabinogi-web','/text:*applicationPool*') }
)
foreach ($t in $tests) {
  $v = & $appcmd @($t.args) 2>&1 | Out-String
  $rows.Add('')
  $rows.Add('---- ' + $t.label + ' ----')
  $rows.Add('[' + $v.Trim() + ']')
}
$rows.Add('')
$rows.Add('---- 站点根应用池（applicationHost.config 直读）----')
$cfg = [IO.File]::ReadAllText((Join-Path $env:windir 'system32\inetsrv\config\applicationHost.config'))
$i = $cfg.IndexOf('name="mabinogi-web"')
if ($i -ge 0) { $rows.Add($cfg.Substring($i, [Math]::Min(400, $cfg.Length - $i))) }
$rows.Add('')
$rows.Add('---- 密钥目录 ACL ----')
$rows.Add((& icacls '<JUNCTION-SERVER>\server_gmsecret' 2>&1 | Out-String).Trim())
$rows.Add('')
$rows.Add('---- _gmfail 是否已存在 ----')
$rows.Add('exists=' + (Test-Path -LiteralPath '<JUNCTION-SERVER>\server_gmsecret\_gmfail'))
$rows -join "`r`n" | Set-Content -LiteralPath $out -Encoding utf8
