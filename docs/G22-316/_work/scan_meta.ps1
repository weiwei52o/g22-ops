param([string]$Root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script',[string]$Pattern='IsAccountMetaAvailable')
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
$out=New-Object System.Collections.Generic.List[string]
foreach($f in Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.mint){
  $b=[IO.File]::ReadAllBytes($f.FullName)
  if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){$t=[Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
  elseif($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB){$t=[Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
  else{$t=[Text.Encoding]::UTF8.GetString($b)}
  if($t.Contains($Pattern)){
    $i=0
    foreach($ln in ($t -split "`n")){ $i++; if($ln.Contains($Pattern)){ $out.Add(("{0}:{1}  {2}" -f $f.FullName.Replace("$Root\",''),$i,$ln.Trim())) } }
  }
}
"命中行数: $($out.Count)"
$out