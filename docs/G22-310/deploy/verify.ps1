$ErrorActionPreference='Stop'
$root='D:\G22_CENTER'
$h=(Import-Csv (Join-Path $root '07_Deploy\G22-310\MANIFEST.csv'))[0]
$dst=Join-Path $root $h.目标文件
if(-not(Test-Path -LiteralPath $dst)){ 'VERIFY FAIL 文件缺失'; exit 1 }
$got=(Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper()
if($got -ne $h.SHA256){ 'VERIFY FAIL 哈希不符 ' + $got; exit 1 }
'VERIFY OK  ' + $got + '  ' + (Get-Item -LiteralPath $dst).Length + ' B'
