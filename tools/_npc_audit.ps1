<#
  G22 NPC 完整性体检（只读）
  用法: powershell -ExecutionPolicy Bypass -File "D:\g22\_tools\_npc_audit.ps1" [-Json]
  八项检查：刷出/脚本链接/空OnTalk/商店tab/文本键/名字键/悬空链接/运行期报错
#>
param([switch]$Json)
$ErrorActionPreference='SilentlyContinue'
$srv='D:\g22\_newshop\server\GameServer64_ch1'
$cli='D:\MabinogiPotato'
$R=[ordered]@{}

# --- 基础数据 ---
$npcXml=[IO.File]::ReadAllText("$srv\data\db\NPC.xml",[Text.Encoding]::Unicode)
$linkXml=[IO.File]::ReadAllText("$srv\data\db\NPCScriptLink_KOR.xml",[Text.Encoding]::Unicode)
$infoXml=[IO.File]::ReadAllText("$srv\data\db\NpcInfo.xml",[Text.Encoding]::Unicode)

$spawn=@{}   # name -> group
foreach($g in [regex]::Matches($npcXml,'<npcgroup\s+([^>]*)>([\s\S]*?)</npcgroup>')){
  $a=$g.Groups[1].Value; if($a -notmatch 'use="true"'){ continue }
  $gn=[regex]::Match($a,'name="([^"]*)"').Groups[1].Value
  foreach($m in [regex]::Matches($g.Groups[2].Value,'<npc\s+name="([^"]+)"')){ if(-not $spawn.ContainsKey($m.Groups[1].Value)){$spawn[$m.Groups[1].Value]=$gn} }
}
$link=@{}
foreach($m in [regex]::Matches($linkXml,'<npc\s+name="([^"]+)"\s+script="([^"]+)"')){ $link[$m.Groups[1].Value]=$m.Groups[2].Value }

$R['1_被刷出的NPC数'] = $spawn.Count
$R['2_脚本链接条目数'] = $link.Count

# --- 悬空链接 ---
$deadLink=@()
foreach($k in $link.Keys){
  $p=Join-Path $srv ($link[$k] -replace '/','\')
  if(-not (Test-Path -LiteralPath $p)){
    $sp = $spawn.ContainsKey($k) -or $spawn.ContainsKey('_'+$k)
    $deadLink += [pscustomobject]@{NPC=$k;Script=$link[$k];已在场景中=$sp}
  }
}
$R['3_悬空脚本链接'] = @{ 总数=$deadLink.Count; 其中已刷出=@($deadLink|Where-Object{$_.已在场景中}).Count; 明细=$deadLink }

# --- 有效脚本集合 ---
$paths=@{}
foreach($k in $link.Keys){
  if(-not ($spawn.ContainsKey($k) -or $spawn.ContainsKey('_'+$k))){ continue }
  $p=Join-Path $srv ($link[$k] -replace '/','\')
  if(Test-Path -LiteralPath $p){ if(-not $paths.ContainsKey($p)){$paths[$p]=@()}; $paths[$p]+=$k }
}
$R['4_在场NPC脚本文件数'] = $paths.Count

# --- 空 OnTalk ---
$emptyTalk=@()
foreach($p in $paths.Keys){
  $tx=[IO.File]::ReadAllText($p)
  $ms=[regex]::Matches($tx,'OnTalk\s*\([^)]*\)[^{]*\{')
  if($ms.Count -eq 0){ continue }
  $last=$ms[$ms.Count-1]; $i=$last.Index+$last.Length
  $d=1; $j=$i
  while($j -lt $tx.Length -and $d -gt 0){ if($tx[$j] -eq '{'){$d++} elseif($tx[$j] -eq '}'){$d--}; $j++ }
  $body=$tx.Substring($i,$j-$i-1)
  $body=($body -replace '(?m)//[^\r\n]*','') -replace '(?s)/\*.*?\*/',''
  if($body.Trim().Length -lt 30){ $emptyTalk += [pscustomobject]@{脚本=$p.Replace("$srv\data\script\",'');体长=$body.Trim().Length;NPC=(($paths[$p]|Select-Object -First 2)-join ',')} }
}
$R['5_OnTalk空壳'] = $emptyTalk

# --- 商店 tab 文本键 ---
$txt=@{}
foreach($line in [IO.File]::ReadLines("$cli\data\local\script\npc.china.txt")){ $i=$line.IndexOf("`t"); if($i -gt 0){ $txt[$line.Substring(0,$i)]=$line.Substring($i+1) } }
$R['6_客户端NPC文本键数'] = $txt.Count
$badTab=@()
foreach($f in (Get-ChildItem "$srv\data\script" -Recurse -File -Filter '*.mint')){
  $tx=[IO.File]::ReadAllText($f.FullName)
  if($tx.IndexOf('AddTab(') -lt 0){ continue }
  foreach($m in [regex]::Matches($tx,'AddTab\s*\(\s*\["([^"]+)"\]')){
    $k=$m.Groups[1].Value -replace '^npc\.',''
    if(-not $txt.ContainsKey($k)){ $badTab += [pscustomobject]@{脚本=$f.Name;Key=$k} }
  }
}
$R['7_商店tab缺文本键'] = $badTab

# --- NPC 名字键（UTF-16 客户端表）---
$u=[Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes("$cli\data\local\xml\npcinfo.china.txt"))
$nameKeys=New-Object 'System.Collections.Generic.HashSet[string]'
foreach($line in ($u -split "`r?`n")){ $i=$line.IndexOf("`t"); if($i -gt 0){ [void]$nameKeys.Add($line.Substring(0,$i)) } }
$missName=@()
foreach($m in [regex]::Matches($infoXml,'<NpcInfo\s+([^/>]*)/>')){
  $a=$m.Groups[1].Value
  $gn=[regex]::Match($a,'GeneralName="([^"]*)"').Groups[1].Value
  $dn=[regex]::Match($a,'DisplayNameType="([^"]*)"').Groups[1].Value
  $num=[regex]::Match($a,'xml\.npcinfo\.(\d+)').Groups[1].Value
  if(-not $gn -or -not $num){ continue }
  if($nameKeys.Contains($num)){ continue }
  $inScene = $spawn.ContainsKey($gn) -or $spawn.ContainsKey('_'+$gn)
  $missName += [pscustomobject]@{NPC=$gn;键=$num;显示=$dn;已在场景中=$inScene}
}
$R['8_NPC名字键缺失'] = @{ 总数=$missName.Count; 其中已刷出=@($missName|Where-Object{$_.已在场景中}).Count; 明细=$missName }

# --- 运行期报错（近3天）---
$hits=@()
foreach($d in @("$srv\Log\Common")){
  foreach($f in (Get-ChildItem $d -File | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-3) })){
    $h=Select-String -LiteralPath $f.FullName -Pattern 'File load failed|script.*not found|compile' | Select-Object -First 20
    foreach($x in $h){ $hits += [pscustomobject]@{文件=$f.Name;行=$x.Line.Trim()} }
  }
}
$R['9_运行期脚本加载报错'] = $hits

if($Json){ $R | ConvertTo-Json -Depth 6 }
else {
  Write-Host ''
  Write-Host '=============== G22 NPC 完整性体检 ===============' -ForegroundColor Cyan
  "被刷出 NPC: $($R['1_被刷出的NPC数'])   脚本链接: $($R['2_脚本链接条目数'])   在场脚本文件: $($R['4_在场NPC脚本文件数'])"
  "悬空链接: $($R['3_悬空脚本链接'].总数)（其中已刷出 $($R['3_悬空脚本链接'].其中已刷出)）"
  "OnTalk 空壳: $(@($R['5_OnTalk空壳']).Count)"
  "商店 tab 缺文本键: $(@($R['7_商店tab缺文本键']).Count)"
  "NPC 名字键缺失: $($R['8_NPC名字键缺失'].总数)（其中已刷出 $($R['8_NPC名字键缺失'].其中已刷出)）"
  "近3天脚本加载报错: $(@($R['9_运行期脚本加载报错']).Count) 条"
  if(@($R['8_NPC名字键缺失'].明细 | Where-Object {$_.已在场景中}).Count -gt 0){
    Write-Host '--- 已刷出但名字键缺失 ---' -ForegroundColor Yellow
    $R['8_NPC名字键缺失'].明细 | Where-Object {$_.已在场景中} | Format-Table -AutoSize
  }
  if(@($R['9_运行期脚本加载报错']).Count -gt 0){
    Write-Host '--- 加载报错 ---' -ForegroundColor Yellow
    $R['9_运行期脚本加载报错'] | Select-Object -First 10 | Format-Table -AutoSize
  }
  Write-Host ''
}