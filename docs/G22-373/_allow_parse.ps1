$o='D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\07b-allow-parse.txt'
$l=New-Object System.Collections.Generic.List[string]
$p='D:\g22\_newshop\server\server_gmsecret\gm.allow.txt'
$raw=[IO.File]::ReadAllText($p)
$l.Add('=== gm.allow.txt 原文（按行，行首标记）')
$i=0
foreach($ln in ($raw -split "`r?`n")){ $i++; $l.Add(("{0}: [{1}]" -f $i,$ln)) }
$l.Add('')
$l.Add('=== 模拟页面 IpAllowed 解析：整串按 , 切分后 Trim')
$toks=($raw.Trim()).Split(',')
$n=0
foreach($t in $toks){ $n++; $tt=$t.Trim(); $l.Add(("{0}: [{1}]  长度={2}" -f $n,$tt,$tt.Length)) }
$l.Add('')
$l.Add('=== 判定 127.0.0.1 是否会被命中')
$hit=$false
foreach($t in $toks){ $tt=$t.Trim(); if($tt.Length -eq 0){continue}
  if($tt.EndsWith('*')){ if('127.0.0.1'.StartsWith($tt.Substring(0,$tt.Length-1))){$hit=$true} }
  elseif([string]::Equals('127.0.0.1',$tt,[StringComparison]::OrdinalIgnoreCase)){$hit=$true} }
$l.Add("127.0.0.1 命中 = $hit")
$hit2=$false
foreach($t in $toks){ $tt=$t.Trim(); if($tt.Length -eq 0){continue}
  if($tt.EndsWith('*')){ if('<LAN-HOST>'.StartsWith($tt.Substring(0,$tt.Length-1))){$hit2=$true} }
  elseif([string]::Equals('<LAN-HOST>',$tt,[StringComparison]::OrdinalIgnoreCase)){$hit2=$true} }
$l.Add("<LAN-HOST> 命中 = $hit2")
$l -join "`r`n" | Set-Content -LiteralPath $o -Encoding UTF8