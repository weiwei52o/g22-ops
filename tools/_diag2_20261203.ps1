$ErrorActionPreference='Continue'
Write-Output '=== A. 外观/换造型相关文件当前状态 ==='
$files=@(
 'D:\MabinogiPotato\data\db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml',
 'D:\MabinogiPotato\data\db\layout\newcharacter2renewal.xml',
 'D:\MabinogiPotato\data\db\layout2\newcharacter2renewal.xml'
)
foreach($f in $files){
  if(Test-Path -LiteralPath $f){
    $h=(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
    Write-Output ("  {0}  {1}B  {2}" -f (Split-Path $f -Leaf), (Get-Item -LiteralPath $f).Length, $h.Substring(0,16))
  } else { Write-Output ("  缺失: " + $f) }
}
Write-Output ''
Write-Output '=== B. 清单里这几条 ==='
$ft=[IO.File]::ReadAllLines('D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt',[Text.Encoding]::UTF8)
$ft | Where-Object { $_ -like '*appearancechangeframe*' -or $_ -like '*newcharacter2renewal*' -or $_ -like '*newcharacter/*' } | ForEach-Object { Write-Output ('  ' + $_) }

Write-Output ''
Write-Output '=== C. 创建宠物界面的卡面图标检查 ==='
$pet='D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
$t=[IO.File]::ReadAllText($pet,[Text.Encoding]::Unicode)
$pets=[regex]::Matches($t,'<Pet\s[^>]*/>')
Write-Output ('宠物条目: ' + $pets.Count)
$ok=0;$empty=@();$miss=@();$qmark=0
foreach($m in $pets){
  $s=$m.Value
  $id=[regex]::Match($s,'ID\s*=\s*"(\d+)"').Groups[1].Value
  $ci=[regex]::Match($s,'Card_Icon\s*=\s*"([^"]*)"')
  $ct=[regex]::Match($s,'Card_Texture\s*=\s*"([^"]*)"').Groups[1].Value
  if($ct -like '*qmark*'){ $qmark=$qmark+1 }
  if(-not $ci.Success -or [string]::IsNullOrWhiteSpace($ci.Groups[1].Value)){ $empty += $id; continue }
  $icon=$ci.Groups[1].Value
  $p=if($icon -like 'data/*'){ Join-Path 'D:\MabinogiPotato' ($icon.Replace('/','\')) } else { Join-Path 'D:\MabinogiPotato\data\gfx\image' $icon }
  if(Test-Path -LiteralPath $p){ $ok=$ok+1 } else { $miss += ($id+' '+$icon) }
}
Write-Output ("有图 $ok / Card_Icon 为空 $($empty.Count) / 图标文件不存在 $($miss.Count) / 卡面是问号(qmark) $qmark")
Write-Output ('空图标 ID: ' + (($empty | Select-Object -First 60) -join ','))
Write-Output ('缺文件: ' + (($miss | Select-Object -First 15) -join ' | '))
