$ErrorActionPreference='Stop'
$master='D:\MabinogiPotato\package\470_SQ.pack'
$newf="$master.new"
$upd='D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
$dir='D:\g22\_newshop\server\wwwroot\web\Launcher'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$ver='1.2.90'

Move-Item -LiteralPath $newf -Destination $master -Force
"母本长度=" + (Get-Item -LiteralPath $master).Length
$bk=$upd + '.orig_' + $stamp
Copy-Item -LiteralPath $upd -Destination $bk -Force
"备份线上旧包=" + $bk + " " + (Get-Item -LiteralPath $bk).Length
Copy-Item -LiteralPath $master -Destination $upd -Force
$ui=Get-Item -LiteralPath $upd
$sha=(Get-FileHash -LiteralPath $upd -Algorithm SHA256).Hash.ToLower()
"线上包=" + $ui.Length + " sha=" + $sha
Copy-Item -LiteralPath "$dir\files.txt" -Destination "$dir\files.txt.bak_acf2_$stamp" -Force
Copy-Item -LiteralPath "$dir\files.txt.sig" -Destination "$dir\files.txt.sig.bak_acf2_$stamp" -Force
Copy-Item -LiteralPath "$dir\version.txt" -Destination "$dir\version.txt.bak_acf2_$stamp" -Force
$lines = Get-Content -LiteralPath "$dir\files.txt"
$new = $lines | ForEach-Object { if($_ -match '^package/470_SQ\.pack\|'){ "package/470_SQ.pack|$($ui.Length)|$sha" } else { $_ } }
if(($new | Where-Object { $_ -match '^package/470_SQ\.pack\|' }).Count -ne 1){ throw '清单行数异常' }
Set-Content -LiteralPath "$dir\files.txt" -Value $new -Encoding UTF8
Set-Content -LiteralPath "$dir\version.txt" -Value $ver -Encoding UTF8 -NoNewline
"清单行=" + ($new | Where-Object { $_ -match '^package/470_SQ\.pack\|' })
"STAMP=$stamp"