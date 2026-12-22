# 校验补丁看板：确认线上清单、updates 文件、发布母本三方都还是「修好之后」的版本
param([switch]$Quiet)
$ErrorActionPreference='Stop'
$WEB='D:\g22\_newshop\server\wwwroot\web'
$MAN='D:\g22\_newshop\server\_master\Launcher\files.txt'
$UPD='D:\g22\_newshop\server\_master\updates'
$MASTER='D:\MabinogiPotato'
$BOARD='D:\g22\_tools\补丁看板.txt'

$map=@{}
foreach($ln in [IO.File]::ReadAllLines($MAN,[Text.Encoding]::UTF8)){
  if(-not $ln -or $ln.StartsWith('#')){ continue }
  $p=$ln.Split('|'); $map[$p[0]]=@{Len=[int64]$p[1];Hash=$p[2]}
}

$fail=0; $pass=0
foreach($ln in [IO.File]::ReadAllLines($BOARD,[Text.Encoding]::UTF8)){
  if(-not $ln -or $ln.StartsWith('#')){ continue }
  $p=$ln.Split('|'); $rel=$p[0]; $want=$p[1]; $note=if($p.Count -ge 3){$p[2]}else{''}
  $state='OK'
  $manHash = if($map.ContainsKey($rel)){ $map[$rel].Hash } else { '(清单无此条)' }
  if($manHash -ne $want){ $state='FAIL-清单' }
  $u=Join-Path $UPD ($rel.Replace('/','\'))
  $uHash = if(Test-Path -LiteralPath $u){ (Get-FileHash -LiteralPath $u -Algorithm SHA256).Hash.ToLower() } else { '(线上无文件)' }
  if($uHash -ne $want -and $state -eq 'OK'){ $state='FAIL-updates' }
  $m=Join-Path $MASTER ($rel.Replace('/','\'))
  $mHash = if(Test-Path -LiteralPath $m){ (Get-FileHash -LiteralPath $m -Algorithm SHA256).Hash.ToLower() } else { '(母本无文件)' }
  $mTag = if($mHash -eq $want){ '母本OK' } else { '母本不一致' }
  if($state -eq 'OK'){ $pass++ } else { $fail++ }
  if(-not $Quiet){ Write-Output ("[{0}] {1}`n     期望 {2}`n     清单 {3}`n     线上 {4}`n     母本 {5}  {6}" -f $state,$rel,$want.Substring(0,16),($manHash -replace '^(.{16}).*','$1'),($uHash -replace '^(.{16}).*','$1'),($mHash -replace '^(.{16}).*','$1'),$mTag) }
}

Write-Output ''
Write-Output ("补丁看板：通过 $pass / 失败 $fail")

# 附加预警：清单与母本的总体差异（排除已知设计不同的条目）
$SKIP=@('package/','G22Launcher.exe','root/','ijlxx.ini','data/db/urls.xml','data/local/xml/Race.china.txt','data/local/xml/PCCardDescription.china.txt')
$diff=0
foreach($k in $map.Keys){
  $skipIt=$false
  foreach($s in $SKIP){ if($k.StartsWith($s)){ $skipIt=$true; break } }
  if($skipIt){ continue }
  $m=Join-Path $MASTER ($k.Replace('/','\'))
  if(-not (Test-Path -LiteralPath $m)){ continue }
  if((Get-Item -LiteralPath $m).Length -gt 20MB){ continue }
  $h=(Get-FileHash -LiteralPath $m -Algorithm SHA256).Hash.ToLower()
  if($h -ne $map[$k].Hash){ $diff++ }
}
Write-Output ("预警：清单与发布母本仍有 $diff 条内容不一致（排除启动器/包/urls 等已知项），这些可能是更早就被清单重建回退掉的补丁，需要逐条按台账判断后分批补推。")
if($fail -gt 0){ exit 1 }
