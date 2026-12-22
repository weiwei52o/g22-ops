$out='D:\g22\_backups\unlink_server_yd_20261206_2045_iis.txt'
Remove-Item $out -Force -ErrorAction SilentlyContinue
$appcmd="$env:SystemRoot\System32\inetsrv\appcmd.exe"
$newPath='D:\g22\_newshop\server\排行榜服务器代码\MabinogiRankingWeb\publish'
"--- 改前 ---" | Out-File $out -Append -Encoding utf8
& $appcmd list vdir "mabinogi-web/ranking/" 2>&1 | Out-File $out -Append -Encoding utf8
"--- 执行 set vdir ---" | Out-File $out -Append -Encoding utf8
& $appcmd set vdir "mabinogi-web/ranking/" "-physicalPath:$newPath" 2>&1 | Out-File $out -Append -Encoding utf8
"--- 改后 ---" | Out-File $out -Append -Encoding utf8
& $appcmd list vdir "mabinogi-web/ranking/" 2>&1 | Out-File $out -Append -Encoding utf8
