$ErrorActionPreference='Stop'
$lines=[IO.File]::ReadAllLines('<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log')
$out=@()
$i=0
foreach($l in $lines){ $i++; if($l -notmatch '\|\s*([a-z]+)\s*\|\s*([^|]+)\|'){ $out += ("行{0}: 字段数={1} 形态: {2}" -f $i, ($l -split '\|').Count, ($l -replace 'ip=.*$','ip=<ip>')) } }
$out | Set-Content -LiteralPath '<DEPLOY-ROOT>\G22-382B\EVIDENCE\03-authlog-unparsed-shape.txt' -Encoding utf8
