$ErrorActionPreference='Continue'
$b='http://rd.343499.xyz:18085'
$v=(Invoke-WebRequest -Uri "$b/Launcher/version.txt" -UseBasicParsing).Content.Trim()
Write-Output ('version.txt = ' + $v)
$m=(Invoke-WebRequest -Uri "$b/Launcher/files.txt" -UseBasicParsing).Content
$lines=[regex]::Matches($m,'(?m)^data/db/layout2?/newcharacter/selectcolor\.xml\|\d+\|[0-9a-f]{64}')
foreach($x in $lines){ Write-Output ('  清单: ' + $x.Value) }
foreach($rel in @('data/db/layout/newcharacter/selectcolor.xml','data/db/layout2/newcharacter/selectcolor.xml')){
  $tmp=[IO.Path]::GetTempFileName()
  Invoke-WebRequest -Uri ("$b/updates/" + $rel) -OutFile $tmp -UseBasicParsing
  $h=(Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower()
  $len=(Get-Item $tmp).Length
  $t=[IO.File]::ReadAllText($tmp)
  $y=[regex]::Match($t,'name="ColorList"[^>]*y="(\d+)"').Groups[1].Value
  Write-Output ("  线上 $rel : $len B  sha=" + $h.Substring(0,16) + "  ColorList y=$y")
  Remove-Item $tmp -Force
}
$sig=(Invoke-WebRequest -Uri "$b/Launcher/files.txt.sig" -UseBasicParsing).Content.Length
Write-Output ('files.txt.sig 线上长度: ' + $sig)
