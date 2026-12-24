# G22-316 阶段B2：函数级规则扫描（花括号匹配版，只读）
param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',
      [string]$OutDir='D:\G22_CENTER\06_Documentation\G22-316\_work')
$ErrorActionPreference='Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function Read-Mint([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 try{return (New-Object System.Text.UTF8Encoding($false,$true)).GetString($b)}catch{return [Text.Encoding]::GetEncoding(949).GetString($b)}}

$giveRe  = '\.(AddItem|AddItemEx|AddItemWithEffect|AddItemBundle|AddItemExWithLog|AddItemBundleWithLog|RcvItem|RcvItemWithRewardView|GiveItem|GenerateAndDropItem)\s*\('
$takeRe  = '\.(RemoveItemCls|RemoveItem|DestroyItem|DecreaseItemBundleCount|DecreaseMoney|TakeItem)\s*\('
$checkRe = '\.(GetItemNoWithClassId|GetItemNoInPocket|GetItemCount|GetMoney|HasMoney|GetItemNumber|GetItemNum|GetItemListInPocket)\s*\('
$stateRe = '\.(AddKeyword|SetKeyword|AddGameQuest|CompleteQuest|ForceCompleteQuest|SetQuestFlag|AddQuest|SetFlag|SetValue)\s*\('
$sigRe   = '^\s*(server|client)\s+[^\{;]*?(\w+)\s*\('

$rows=@(); $funcCount=0; $fileCount=0
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $fileCount++
  $lines=(Read-Mint $f.FullName) -split "`n"
  for($i=0;$i -lt $lines.Count;$i++){
    $m=[regex]::Match($lines[$i],$sigRe)
    if(-not $m.Success){continue}
    # 找函数体的 '{'
    $j=$i; while($j -lt $lines.Count -and $lines[$j] -notmatch '\{'){ $j++; if($j-$i -gt 3){break} }
    if($j -ge $lines.Count -or $lines[$j] -notmatch '\{'){continue}
    $depth=0; $end=$j; $started=$false
    for($k=$j;$k -lt $lines.Count;$k++){
      $depth += ([regex]::Matches($lines[$k],'\{')).Count - ([regex]::Matches($lines[$k],'\}')).Count
      if($depth -gt 0){$started=$true}
      if($started -and $depth -le 0){$end=$k;break}
    }
    $funcCount++
    $body=($lines[$j..$end] -join "`n")
    $fname=$m.Groups[2].Value
    $give=[regex]::Match($body,$giveRe); $take=[regex]::Match($body,$takeRe)
    if(-not $give.Success -and -not $take.Success){continue}
    $check=[regex]::Match($body,$checkRe); $state=[regex]::Match($body,$stateRe)
    $hit=@()
    if($give.Success -and $take.Success -and $give.Index -lt $take.Index -and $check.Success){ $hit+='R1' }
    if($take.Success -and -not $check.Success){ $hit+='R2' }
    if($give.Success -and $fname -match 'OnTalk|OnSelect|OnButton|Talk' -and -not $state.Success){ $hit+='R3' }
    if($give.Success -and $state.Success -and $give.Index -lt $state.Index -and $fname -notmatch 'OnTalk'){ $hit+='R4' }
    foreach($h in $hit){
      $gl=0; if($give.Success){$gl=$j + ([regex]::Matches($body.Substring(0,$give.Index),"`n")).Count + 1}
      $tl=0; if($take.Success){$tl=$j + ([regex]::Matches($body.Substring(0,$take.Index),"`n")).Count + 1}
      $sl=0; if($state.Success){$sl=$j + ([regex]::Matches($body.Substring(0,$state.Index),"`n")).Count + 1}
      $rows+=[pscustomobject]@{规则=$h;文件=$f.FullName.Replace("$Root\",'');函数=$fname;函数行=$j+1;发奖行=$gl;扣减行=$tl;状态行=$sl;长度=$end-$j+1}
    }
  }
}
$rows|Export-Csv -LiteralPath "$OutDir\rule_hits2.csv" -NoTypeInformation -Encoding utf8
"文件数: $fileCount  函数数: $funcCount  命中条目: $($rows.Count)"
$rows|Group-Object 规则|Sort-Object Name|ForEach-Object{"{0}: {1}" -f $_.Name,$_.Count}
foreach($r in 'R1','R2','R3','R4'){
 "--- $r 目录分布 ---"
 $rows|Where-Object 规则 -eq $r|Group-Object {($_.文件 -split '\\')[0]}|Sort-Object Count -Descending|Select-Object -First 8|ForEach-Object{"{0,-12}{1}" -f $_.Name,$_.Count}
}