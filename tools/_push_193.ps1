$ErrorActionPreference='Stop'
$master='D:\MabinogiPotato\package\470_SQ.pack'
$online='D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
$new=$master + '.new'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'

Copy-Item -LiteralPath $master -Destination "$master.orig_$stamp" -Force
Copy-Item -LiteralPath $online -Destination "$online.orig_$stamp" -Force
Move-Item -LiteralPath $new -Destination $master -Force
Copy-Item -LiteralPath $master -Destination $online -Force

$size=(Get-Item -LiteralPath $master).Length
$sha=(Get-FileHash -LiteralPath $master -Algorithm SHA256).Hash.ToLower()
"包大小: $size  sha: $sha"

$man='D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
Copy-Item -LiteralPath $man -Destination "$man.bak_pack193_$stamp" -Force
$lines=Get-Content -LiteralPath $man
$replaced=0
$out=@()
foreach($l in $lines){
  if($l -match '^package/470_SQ\.pack\|'){
    $out += "package/470_SQ.pack|$size|$sha"
    $replaced++
  } else { $out += $l }
}
Set-Content -LiteralPath $man -Value $out -Encoding UTF8
"替换行数: $replaced  清单总行: $($out.Count)"
Set-Content -LiteralPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' -Value '1.2.93' -Encoding UTF8 -NoNewline
& (Get-Command pwsh).Source -NoProfile -File 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest $man -Version '1.2.93' -Write
"STAMP=$stamp"
