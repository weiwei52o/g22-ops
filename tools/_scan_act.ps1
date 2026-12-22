$ErrorActionPreference='Continue'
$f='D:\g22\_unpack\client\470_SQ\db\layout2\equipmentcollection\firstlayer\AppearanceChangeTab.xml'
if(!(Test-Path $f)){ Get-ChildItem -LiteralPath 'D:\g22\_unpack\client\470_SQ\db\layout2\equipmentcollection\firstlayer' -Filter '*.xml' | Select-Object Name,Length | Format-Table -AutoSize; exit }
$txt=[System.IO.File]::ReadAllText($f,[System.Text.Encoding]::Unicode)
"长度: $($txt.Length)"
$lines=$txt -split "`r?`n"
$i=0
$out=@()
foreach($l in $lines){
  $i++
  if($l -match 'import|name=|height=|width='){ $out += ("{0}: {1}" -f $i, $l.Trim()) }
}
$out | Select-Object -First 60
