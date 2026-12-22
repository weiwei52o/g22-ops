$ErrorActionPreference='Continue'
$paths = @(
 'D:\g22\_newshop\server\wwwroot\web\updates\data\db\layout\newcharacter\selectcolor.xml',
 'D:\g22\_newshop\server\wwwroot\web\updates\data\db\layout2\newcharacter\selectcolor.xml',
 'D:\MabinogiPotato\data\db\layout\newcharacter\selectcolor.xml',
 'D:\MabinogiPotato\data\db\layout2\newcharacter\selectcolor.xml',
 'D:\g22\_extract_client\Mabinogi\data\db\layout\newcharacter\selectcolor.xml',
 'D:\g22\_extract_client\Mabinogi\data\db\layout2\newcharacter\selectcolor.xml'
)
foreach($p in $paths){
  if(Test-Path -LiteralPath $p){
    $h=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $len=(Get-Item -LiteralPath $p).Length
    $t=[IO.File]::ReadAllText($p)
    $m=[regex]::Match($t,'name="ColorList"[^>]*y="(\d+)"')
    Write-Output ("{0}`n    {1}B  sha={2}`n    ColorList y={3}  ({4})" -f $p,$len,$h.Substring(0,16),$m.Groups[1].Value,(Get-Item -LiteralPath $p).LastWriteTime)
  } else { Write-Output ("MISSING  " + $p) }
}
Write-Output "=== files.txt 里的 selectcolor 条目 ==="
Select-String -LiteralPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt' -Pattern 'selectcolor' | ForEach-Object { Write-Output ('  ' + $_.Line) }
