$o='D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\07-authlog-read.txt'
$l=New-Object System.Collections.Generic.List[string]
$sec='D:\g22\_newshop\server\server_gmsecret'
$l.Add('=== _gm_auth.log 内容（管理员侧读取，仅结果列）')
$lg=Join-Path $sec '_gm_auth.log'
if(Test-Path -LiteralPath $lg){ Get-Content -LiteralPath $lg | ForEach-Object { $l.Add($_) } } else { $l.Add('不存在') }
$l.Add('')
$l.Add('=== CodegenDir 兜底日志 g22_gm_auth.log')
$cg='C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root'
Get-ChildItem -LiteralPath $cg -Recurse -Filter 'g22_gm_auth.log' -ErrorAction SilentlyContinue | ForEach-Object { $l.Add($_.FullName); Get-Content -LiteralPath $_.FullName | ForEach-Object { $l.Add('  '+$_) } }
$l.Add('')
$l.Add('=== 池身份能否读 gm.allow.txt（以 DefaultAppPool 令牌实测不便，改看文件本身与继承）')
foreach($n in 'gm.allow.txt','gm.pass','_gm_auth.log'){
  $p=Join-Path $sec $n
  $l.Add(("{0,-14} 存在={1} {2} B" -f $n,(Test-Path -LiteralPath $p),$(if(Test-Path -LiteralPath $p){(Get-Item -LiteralPath $p).Length}else{0})))
}
$l.Add('')
$l.Add('=== 目录与文件 ACE（含继承标志）')
(& icacls $sec 2>&1) | ForEach-Object { $l.Add($_) }
$l -join "`r`n" | Set-Content -LiteralPath $o -Encoding UTF8