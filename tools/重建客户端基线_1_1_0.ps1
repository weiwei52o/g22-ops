# -*- coding: utf-8 -*-
# G22 客户端基线切换：以当前本机目录（新商城版）重建线上清单 v1.1.0
param([switch]$Write)
$ErrorActionPreference='Stop'
$CLI='D:\MabinogiPotato'
$WEB='D:\g22\_newshop\server\wwwroot\web'
$FILES=Join-Path $WEB 'Launcher\files.txt'; $VERF=Join-Path $WEB 'Launcher\version.txt'
$UPD=Join-Path $WEB 'updates'; $SIGNER='D:\g22\_tools\launcher_signing\签名更新清单.ps1'
$rows=@(Import-Csv 'D:\Tools\_new_manifest_rows.csv')
$drop=@('server.txt','settings.dat','features.xml.compiled','BlackCipher/BlackCall.log','BlackCipher/BlackCipher.log','BlackCipher/NGClient.log')
$rows=@($rows | Where-Object { $drop -notcontains $_.Path -and $_.Path -notlike '*.log' })
"清单条目：$($rows.Count) ; 合计 $([math]::Round((($rows | Measure-Object {[int64]$_.Len} -Sum).Sum/1GB),2)) GB"
function Get-SortKey([string]$s){ $sb=New-Object Text.StringBuilder ($s.Length*5); foreach($ch in $s.ToCharArray()){[void]$sb.Append(([int][char]$ch).ToString('D5'))}; $sb.ToString() }
$pairs=New-Object System.Collections.ArrayList
foreach($r in $rows){ [void]$pairs.Add([pscustomobject]@{K=(Get-SortKey $r.Path);V=('{0}|{1}|{2}' -f $r.Path,[int64]$r.Len,($r.Sha.ToLower()))}) }
$arr=@(($pairs | Sort-Object K) | ForEach-Object {$_.V})
$hdr=@('# G22 update manifest  format: relative_path|byte_size|sha256','# baseline: client v1.1.0 (new-shop clean layout)','# ---------------------------------------------------------------')
$txt=($hdr -join "`r`n")+"`r`n"+(($arr -join "`r`n"))+"`r`n"
$bad=@($txt.Split("`r`n") | Where-Object {$_.Trim().Length -gt 0 -and -not $_.StartsWith('#') -and -not $_.Contains('|')})
if($bad.Count -gt 0){ throw "裸行自检失败 $($bad.Count)" }
if(-not $Write){ "（预演）files.txt 将写入 $($rows.Count) 条"; return }
# 只上传清单内且 updates 缺失/不一致的文件
$oldMap=@{}; foreach($ln in ([IO.File]::ReadAllLines($FILES,[Text.Encoding]::UTF8) | Where-Object {$_ -and -not $_.StartsWith('#')})){ $p=$ln.Split('|'); $oldMap[$p[0]]=$p[2] }
$up=0
foreach($r in $rows){
  $dst=Join-Path $UPD ($r.Path.Replace('/','\'))
  $need=$true
  if((Test-Path -LiteralPath $dst) -and $oldMap.ContainsKey($r.Path) -and $oldMap[$r.Path] -eq $r.Sha.ToLower()){
    if((Get-Item -LiteralPath $dst).Length -eq [int64]$r.Len){ $need=$false }
  }
  if($need){
    $dd=[IO.Path]::GetDirectoryName($dst); if(-not (Test-Path -LiteralPath $dd)){ New-Item -ItemType Directory -Force -Path $dd | Out-Null }
    $src=Join-Path $CLI ($r.Path.Replace('/','\'))
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $up++
  }
}
"补传文件 $up 个"
$ts=Get-Date -Format 'yyyyMMdd_HHmmss'
Copy-Item -LiteralPath $FILES ($FILES+'.bak_v110_'+$ts) -Force
Copy-Item -LiteralPath $VERF ($VERF+'.bak_v110_'+$ts) -Force
[IO.File]::WriteAllText($FILES,$txt,(New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText($VERF,'1.1.0',(New-Object Text.UTF8Encoding($false)))
"files.txt $((Get-Item -LiteralPath $FILES).Length) B ; version 1.1.0"
& $SIGNER -Manifest $FILES -Version '1.1.0' -Write
"完成"