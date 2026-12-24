# G22-310 apply：把只读检查工具投放到 05_Tools（不影响运行中的服务端）
$ErrorActionPreference='Stop'
$root='D:\G22_CENTER'
$pkg=Join-Path $root '07_Deploy\G22-310'
$dst=Join-Path $root '05_Tools\Scripts\_tools\g22_deepcheck.ps1'
$src=Join-Path $pkg 'payload\g22_deepcheck.ps1'
$want='32A0CCEA60291A7BE16C54E834CD7BDC987581C76546DED902F18E103ECB472E'
$bkDir=Join-Path $root ('_backups\20261224_G22-310')
if(-not(Test-Path -LiteralPath $bkDir)){ New-Item -ItemType Directory -Path $bkDir -Force|Out-Null }
if(Test-Path -LiteralPath $dst){
  $old=(Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper()
  if($old -ne $want){
    Copy-Item -LiteralPath $dst -Destination (Join-Path $bkDir 'g22_deepcheck.ps1.bak') -Force
    '已备份旧版 → _backups\20261224_G22-310\g22_deepcheck.ps1.bak'
  }
}
Copy-Item -LiteralPath $src -Destination $dst -Force
$got=(Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper()
if($got -ne $want){ throw ('哈希不符: ' + $got) }
'APPLY OK  ' + $got
