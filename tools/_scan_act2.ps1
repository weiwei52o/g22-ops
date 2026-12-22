$ErrorActionPreference='Continue'
$f='D:\g22\_unpack\client\470_SQ\db\layout2\equipmentcollection\firstlayer\AppearanceChangeTab.xml'
$txt=[System.IO.File]::ReadAllText($f,[System.Text.Encoding]::Unicode)
$lines=$txt -split "`r?`n"
$i=0
$out=@()
foreach($l in $lines){
  $i++
  if($l -match 'haircolor|appearancechangeframe|SelectColorFrame|Scene|Frame name|AppearWidth'){ $out += ("{0}: {1}" -f $i, $l.Trim()) }
}
$out
