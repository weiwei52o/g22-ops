$ErrorActionPreference='Stop'
$p='D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
$raw=[IO.File]::ReadAllText($p,[Text.Encoding]::Unicode)
$pets=[regex]::Matches($raw,'(?s)<Pet\s(.*?)/>')
"条目数: $($pets.Count)"
$rows=@()
foreach($m in $pets){
  $a=$m.Groups[1].Value
  $id='';  if($a -match 'ID\s*=\s*"([^"]*)"'){$id=$matches[1]}
  $desc='';if($a -match 'Init_Desc\s*=\s*"([^"]*)"'){$desc=$matches[1]}
  $icon='';if($a -match 'Card_Icon\s*=\s*"([^"]*)"'){$icon=$matches[1]}
  $mesh='';if($a -match 'Card_Mesh\s*=\s*"([^"]*)"'){$mesh=$matches[1]}
  $ai='';  if($a -match 'AI_Normal\s*=\s*"([^"]*)"'){$ai=$matches[1]}
  $rows += [pscustomobject]@{ID=$id;Desc=$desc;Icon=$icon;Mesh=$mesh;AI=$ai}
}
"---- 按 ID 万分段统计 ----"
$rows | Group-Object { [string]([int]$_.ID/10000) } | Sort-Object {[int]$_.Name} | ForEach-Object { "{0}xxxx : {1} 条" -f $_.Name,$_.Count }
"---- Card_Icon 为空 ----"
$blank=$rows|Where-Object{$_.Icon -eq ''}
"空图标: $($blank.Count)"
($blank|Select-Object ID,Desc | Format-Table -AutoSize | Out-String)
"---- 图标文件不存在 ----"
$miss=@()
foreach($r in $rows){ if($r.Icon -ne ''){ $f=($r.Icon -replace '/','\'); $full='D:\MabinogiPotato\'+$f; if(-not (Test-Path -LiteralPath $full -PathType Leaf)){ $miss += $r } } }
"缺文件: $($miss.Count)"
($miss|Select-Object ID,Desc,Icon | Format-Table -AutoSize | Out-String)
$rows | Export-Csv 'D:\g22\_tools\_petrace_list.csv' -NoTypeInformation -Encoding UTF8
