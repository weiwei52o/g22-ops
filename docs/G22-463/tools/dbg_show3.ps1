$cand2='D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\prop_event.mint'
$b2=[IO.File]::ReadAllBytes($cand2)
$t2=[Text.Encoding]::Unicode.GetString($b2,2,$b2.Length-2)
$f0b=$t2.IndexOf('server void OnExchangeWishToGift')
$lines=$t2.Substring($f0b,6400).Split([string[]]@("`r`n"),[StringSplitOptions]::None)
Write-Host '===== 12..26 ====='
for($i=12;$i -le 26;$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
Write-Host '===== 94..112 ====='
for($i=94;$i -le 112;$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
Write-Host '===== 178..192 ====='
for($i=178;$i -le 192;$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
Write-Host '===== 260..276 ====='
for($i=260;$i -le 276;$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
