$ErrorActionPreference='Stop'
$f='D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
$t=[IO.File]::ReadAllText($f,[Text.Encoding]::Unicode)
$pairs=@(
 @('<CheckBox name="PreviewButton1" title="_LT[xml.layout.1474]" x="0" y="0" width="56" height="22" />','<CheckBox name="PreviewButton1" title="_LT[xml.layout.1474]" x="0" y="0" width="1" height="1" />'),
 @('<CheckBox name="PreviewButton2" title="_LT[xml.layout.1475]" x="0" y="28" width="56" height="22" />','<CheckBox name="PreviewButton2" title="_LT[xml.layout.1475]" x="0" y="0" width="1" height="1" />'),
 @('<CheckBox name="PreviewButton3" title="_LT[xml.layout.1476]" x="0" y="56" width="56" height="22" />','<CheckBox name="PreviewButton3" title="_LT[xml.layout.1476]" x="0" y="0" width="1" height="1" />')
)
foreach($p in $pairs){
  if($t.Contains($p[0])){ $t=$t.Replace($p[0],$p[1]); Write-Output ('  ok ' + $p[0].Substring(0,40)) } else { Write-Output ('  未匹配 ' + $p[0].Substring(0,40)) }
}
$enc=New-Object System.Text.UnicodeEncoding($false,$true)
[IO.File]::WriteAllText($f,$t,$enc)
$fi=Get-Item -LiteralPath $f
$h=(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
Write-Output ('最终: ' + $fi.Length + 'B  ' + $h)

# 同步到 updates 与应用端
$upd='D:\g22\_newshop\server\wwwroot\web\updates\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
Copy-Item -LiteralPath $f -Destination $upd -Force
Copy-Item -LiteralPath $f -Destination 'D:\g22\_extract_client\Mabinogi\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml' -Force
Write-Output ('updates 侧: ' + (Get-Item -LiteralPath $upd).Length + 'B  ' + (Get-FileHash -LiteralPath $upd -Algorithm SHA256).Hash.ToLower())

# 更新清单条目
$mf='D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
$lines=[IO.File]::ReadAllLines($mf,[Text.Encoding]::UTF8)
$hit=$false
for($i=0;$i -lt $lines.Count;$i++){
  if($lines[$i] -like 'data/db/layout2/newcharacter/renewal/newcharacter2renewal.xml|*'){
    $lines[$i]='data/db/layout2/newcharacter/renewal/newcharacter2renewal.xml|'+$fi.Length+'|'+$h
    $hit=$true
  }
}
if(-not $hit){ throw '清单里没有这条，终止' }
[IO.File]::WriteAllLines($mf,$lines,(New-Object System.Text.UTF8Encoding($false)))
Write-Output ('清单新长度: ' + (Get-Item -LiteralPath $mf).Length + 'B  条目数: ' + $lines.Count)
Write-Output ('新清单行: ' + ($lines | Where-Object { $_ -like '*newcharacter2renewal*' }))

# 版本号
[IO.File]::WriteAllText('D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt',"1.2.85`n",(New-Object System.Text.UTF8Encoding($false)))
Write-Output ('version.txt: ' + [IO.File]::ReadAllText('D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt').Trim())
