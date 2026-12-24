# G22-316 阶段B：函数级规则扫描（只读）
# R1 先发后扣：同一函数内 give 首次出现早于 take，且函数内存在数量/货币检查
# R2 无检查扣除：函数内有 take，但 take 之前没有任何 GetItemNo*/HasMoney/GetItemCount 检查
# R3 无条件发放入口：OnTalk 系函数里直接 give，且函数内无任何 quest/flag/keyword 状态写入
param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',
      [string]$OutDir='D:\G22_CENTER\06_Documentation\G22-316\_work')
$ErrorActionPreference='Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function Read-Mint([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 try{return (New-Object System.Text.UTF8Encoding($false,$true)).GetString($b)}catch{return [Text.Encoding]::GetEncoding(949).GetString($b)}}

$giveRe  = '(?<![\w.])(AddItem|AddItemEx|AddItemWithEffect|AddItemBundle|AddItemExWithLog|AddItemBundleWithLog|RcvItem|RcvItemWithRewardView|GiveItem|GenerateAndDropItem|AddItemToGachaponRewardExWithLog)\s*\('
$takeRe  = '(?<![\w.])(RemoveItemCls|RemoveItem|DestroyItem|DecreaseItemBundleCount|DecreaseMoney|TakeItem)\s*\('
$checkRe = 'GetItemNoWithClassId|GetItemNoInPocket|GetItemCount|GetMoney|HasMoney|GetItemNumber|GetItemNum|GetItemListInPocket'
$stateRe = 'AddKeyword|SetKeyword|RemoveKeyword|AddGameQuest|CompleteQuest|ForceCompleteQuest|SetQuestFlag|AddQuest|SetFlag|SetValue|SetTimer'
$funcRe  = '^\s*(?:server|client|public|private|protected|static|void|int|string|bool|float|item|character|long|short|byte|double)[\w\s\*]*?\b(\w+)\s*\([^;]*\)\s*$'

$rows=@(); $funcCount=0; $fileCount=0
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $fileCount++
  $t=Read-Mint $f.FullName
  $lines=$t -split "`n"
  # 函数边界：出现形如 “server void X(...)” 且下一行是 “{” 的位置
  $starts=@()
  for($i=0;$i -lt $lines.Count;$i++){
    if($lines[$i] -match '^\s*(server|client|public|private|void|int|string|bool|item|character)\b' -and $lines[$i] -match '\(\s*[^\)]*\)\s*$'){ $starts+=$i }
  }
  if($starts.Count -eq 0){ continue }
  for($s=0;$s -lt $starts.Count;$s++){
    $from=$starts[$s]; $to=($(if($s+1 -lt $starts.Count){$starts[$s+1]-1}else{$lines.Count-1}))
    $funcCount++
    $body=($lines[$from..$to] -join "`n")
    $fname=($lines[$from] -replace '.*\b(\w+)\s*\(.*','$1')
    $give=[regex]::Match($body,$giveRe); $take=[regex]::Match($body,$takeRe)
    if(-not $give.Success -and -not $take.Success){ continue }
    $check=[regex]::Match($body,$checkRe)
    $state=[regex]::Match($body,$stateRe)
    $hit=''
    if($give.Success -and $take.Success -and $give.Index -lt $take.Index -and $check.Success){ $hit='R1' }
    elseif($take.Success -and -not $check.Success){ $hit='R2' }
    elseif($give.Success -and $fname -match 'OnTalk|OnSelect|OnButton|Talk' -and -not $state.Success){ $hit='R3' }
    if($hit -ne ''){
      $gl=$from + ([regex]::Matches($body.Substring(0,$give.Index),"`n").Count) + 1
      $tl=$from + ([regex]::Matches($body.Substring(0,$take.Index),"`n").Count) + 1
      $rows+=[pscustomobject]@{规则=$hit;文件=$f.FullName.Replace("$Root\",'');函数=$fname;起始行=$from+1;函数行数=$to-$from+1;发奖行=$(if($give.Success){$gl}else{0});扣减行=$(if($take.Success){$tl}else{0})}
    }
  }
}
$csv="$OutDir\rule_hits.csv"
$rows|Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
"文件数: $fileCount  函数数: $funcCount  命中: $($rows.Count)"
$rows|Group-Object 规则|ForEach-Object{"{0}: {1}" -f $_.Name,$_.Count}
"--- R1 目录分布 ---"
$rows|Where-Object 规则 -eq 'R1'|Group-Object {($_.文件 -split '\\')[0]}|Sort-Object Count -Descending|ForEach-Object{"{0,-12}{1}" -f $_.Name,$_.Count}
"--- R2 目录分布 ---"
$rows|Where-Object 规则 -eq 'R2'|Group-Object {($_.文件 -split '\\')[0]}|Sort-Object Count -Descending|ForEach-Object{"{0,-12}{1}" -f $_.Name,$_.Count}
"--- R3 目录分布 ---"
$rows|Where-Object 规则 -eq 'R3'|Group-Object {($_.文件 -split '\\')[0]}|Sort-Object Count -Descending|ForEach-Object{"{0,-12}{1}" -f $_.Name,$_.Count}