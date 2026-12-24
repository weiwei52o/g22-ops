# 单参数 RemoveItemCls（清空该 id 全部数量）扫描：与随后发放数量不匹配的风险面
param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',
      [string]$OutDir='D:\G22_CENTER\06_Documentation\G22-316\_work')
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function Read-Mint([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 try{return (New-Object System.Text.UTF8Encoding($false,$true)).GetString($b)}catch{return [Text.Encoding]::GetEncoding(949).GetString($b)}}
$rows=@()
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $lines=(Read-Mint $f.FullName) -split "`n"
  for($i=0;$i -lt $lines.Count;$i++){
    if($lines[$i] -match '\.RemoveItemCls\s*\(\s*(\d+)\s*\)'){
      $rows+=[pscustomobject]@{文件=$f.FullName.Replace("$Root\",'');行=$i+1;物品=$matches[1];上下文=$lines[$i].Trim()}
    }
  }
}
$rows|Export-Csv -LiteralPath "$OutDir\removeitem_singlearg.csv" -NoTypeInformation -Encoding utf8
"单参数 RemoveItemCls 命中: $($rows.Count)"
$rows|Group-Object {($_.文件 -split '\\')[0]}|Sort-Object Count -Descending|ForEach-Object{"{0,-12}{1}" -f $_.Name,$_.Count}
'--- 自定义域(Zhengzong/FieldQuest/Event/FieldEvent)明细 ---'
$rows|Where-Object {$_.文件 -match '^(Zhengzong|FieldQuest|Event|FieldEvent)\\'}|ForEach-Object{"{0}:{1} id={2}  {3}" -f $_.文件,$_.行,$_.物品,$_.上下文}