$ErrorActionPreference='Continue'
$f='D:\g22\_unpack\client\470_SQ\db\layout2\newcharacter\renewal\appearanceframerenewal.xml'
$txt=[System.IO.File]::ReadAllText($f,[System.Text.Encoding]::Unicode)
"长度: $($txt.Length)"
$lines=$txt -split "`r?`n"
$i=0
$out=@()
foreach($l in $lines){
  $i++
  if($l -match 'SelectColor|ColorTag|Preview|AppearanceChange|RecommendGoods|import file|ViewBox2'){ $out += ("{0}: {1}" -f $i, $l.Trim()) }
}
$out | Select-Object -First 45
