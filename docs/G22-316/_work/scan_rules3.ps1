# G22-316 阶段B3：精细化规则（发奖后有无空值判定 / 扣钱有无余额判定 / 扣除有无数量判定）
param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',
      [string]$OutDir='D:\G22_CENTER\06_Documentation\G22-316\_work')
$ErrorActionPreference='Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function Read-Mint([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 try{return (New-Object System.Text.UTF8Encoding($false,$true)).GetString($b)}catch{return [Text.Encoding]::GetEncoding(949).GetString($b)}}

$giveRe  = '\.(AddItem|AddItemEx|AddItemWithEffect|AddItemBundle|AddItemExWithLog|GiveItem|RcvItem|RcvItemWithRewardView)\s*\('
$takeRe  = '\.(RemoveItemCls|RemoveItem|DestroyItem|DecreaseItemBundleCount|DecreaseMoney|TakeItem)\s*\('
$checkRe = '\.(GetItemNoWithClassId|GetItemNoInPocket|GetItemCount|GetMoney|HasMoney|GetItemNumber|GetItemNum)\s*\('
$sigRe   = '^\s*(server|client)\s+[^\{;]*?(\w+)\s*\('

$rows=@(); $stat=@{R1a=0;R1b=0;R2=0;R5=0;R6=0}
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $lines=(Read-Mint $f.FullName) -split "`n"
  for($i=0;$i -lt $lines.Count;$i++){
    $m=[regex]::Match($lines[$i],$sigRe); if(-not $m.Success){continue}
    $j=$i; $guard=0
    while($j -lt $lines.Count -and $lines[$j] -notmatch '\{'){ $j++; $guard++; if($guard -gt 3){break} }
    if($j -ge $lines.Count -or $lines[$j] -notmatch '\{'){continue}
    $depth=0;$end=$j;$started=$false
    for($k=$j;$k -lt $lines.Count;$k++){
      $depth += ([regex]::Matches($lines[$k],'\{')).Count - ([regex]::Matches($lines[$k],'\}')).Count
      if($depth -gt 0){$started=$true}
      if($started -and $depth -le 0){$end=$k;break}
    }
    $body=($lines[$j..$end] -join "`n"); $fname=$m.Groups[2].Value
    $give=[regex]::Match($body,$giveRe); $take=[regex]::Match($body,$takeRe)
    if(-not $give.Success -and -not $take.Success){continue}
    $gLine = if($give.Success){$lines[$j + ([regex]::Matches($body.Substring(0,$give.Index),"`n")).Count]} else {''}
    $tLine = if($take.Success){$lines[$j + ([regex]::Matches($body.Substring(0,$take.Index),"`n")).Count]} else {''}
    $rel="$($f.FullName.Replace("$Root\",''))|$fname|$($j+1)"
    if($give.Success -and $take.Success -and $give.Index -lt $take.Index){
      # 取发奖语句里的接收变量名
      $var=$null
      if($gLine -match '(\w+)\s*=\s*[\w\.]*\.(AddItem|AddItemEx|GiveItem|RcvItem)\w*\s*\('){$var=$matches[1]}
      $seg=$body.Substring($give.Index, [Math]::Min($take.Index-$give.Index+40,$body.Length-$give.Index))
      $hasNull = ($seg -match 'IsNull\(\)') -or ($seg -match '==\s*null') -or ($seg -match '!\s*null')
      if($hasNull){$stat.R1b++; $rows+=[pscustomobject]@{规则='R1b-已判空';文件=$rel;发奖=$gLine.Trim();扣减=$tLine.Trim()}}
      else {$stat.R1a++; $rows+=[pscustomobject]@{规则='R1a-未判空';文件=$rel;发奖=$gLine.Trim();扣减=$tLine.Trim()}}
    }
    if($take.Success -and -not $give.Success -and -not $check.Success){
      $stat.R2++; $rows+=[pscustomobject]@{规则='R2-无检查扣除';文件=$rel;发奖='';扣减=$tLine.Trim()}
    }
    if($body -match '\.DecreaseMoney\s*\(' -and $body -notmatch '\.(HasMoney|GetMoney)\s*\('){
      $stat.R5++; $rows+=[pscustomobject]@{规则='R5-扣钱无余额判定';文件=$rel;发奖='';扣减=(($body -split "`n" | Where-Object {$_ -match 'DecreaseMoney'}) -join ' ; ')}
    }
  }
}
$rows|ForEach-Object{[pscustomobject]@{规则=$_.规则;文件=$_.文件;发奖=$_.发奖;扣减=$_.扣减}}|Export-Csv -LiteralPath "$OutDir\rule_hits3.csv" -NoTypeInformation -Encoding utf8
$stat.GetEnumerator()|Sort-Object Name|ForEach-Object{"{0,-8}{1}" -f $_.Key,$_.Value}