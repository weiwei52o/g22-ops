$wd = 'D:\g22\_newshop\server\LoginServer64'
$exe = Join-Path $wd 'LoginServer2.exe'
$single = 'setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09'
Start-Process -FilePath $exe -ArgumentList $single -WorkingDirectory $wd -WindowStyle Hidden -RedirectStandardOutput 'D:\g22\_logs\LStestB.log' -RedirectStandardError 'D:\g22\_logs\LStestB.err.log'
