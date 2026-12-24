# 方法词表扫描（CH1 树），抽取含 Item/Money/Gold/Point/Cash/Quest/Flag 的调用名频次
param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',[string]$Out='D:\G22_CENTER\06_Documentation\G22-316\_work\vocab.txt')
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function Read-Mint([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 try{return (New-Object System.Text.UTF8Encoding($false,$true)).GetString($b)}catch{return [Text.Encoding]::GetEncoding(949).GetString($b)}}
$h=@{}
$n=0
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $n++
  $t=Read-Mint $f.FullName
  foreach($m in [regex]::Matches($t,'\.([A-Za-z_]\w{2,40})\s*\(')){
    $k=$m.Groups[1].Value
    if($k -match 'Item|Money|Gold|Point|Cash|Quest|Flag|Reward|Trade|Shop|Purchase|Sell|Buy|Exp|Level|Stat|Delete|Destroy|Remove|Add'){$h[$k]=1+[int]$h[$k]}
  }
}
"文件数: $n"
$h.GetEnumerator()|Sort-Object Value -Descending|ForEach-Object{"{0,-34}{1}" -f $_.Key,$_.Value}|Set-Content -LiteralPath $Out -Encoding utf8
Get-Content -LiteralPath $Out | Select-Object -First 90