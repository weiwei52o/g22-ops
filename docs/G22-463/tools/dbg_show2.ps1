$cand='D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\comReward.mint'
$b=[IO.File]::ReadAllBytes($cand)
$t=[Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)
$f0=$t.IndexOf('server void RewardMessage')
$f1=$t.IndexOf('server void AddSaodangData')
$region=$t.Substring($f0,$f1-$f0)
Write-Host '===== comReward 候选函数体 ====='
Write-Host ($region -replace "`t",'    ')
Write-Host ('CRLF=' + ([regex]::Matches($t,"`r`n")).Count + ' bareLF=' + (([regex]::Matches($t,"`n")).Count - ([regex]::Matches($t,"`r`n")).Count))

$cand2='D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\prop_event.mint'
$b2=[IO.File]::ReadAllBytes($cand2)
$t2=[Text.Encoding]::Unicode.GetString($b2,2,$b2.Length-2)
Write-Host ('prop CRLF=' + ([regex]::Matches($t2,"`r`n")).Count + ' bareLF=' + (([regex]::Matches($t2,"`n")).Count - ([regex]::Matches($t2,"`r`n")).Count))
$f0b=$t2.IndexOf('server void OnExchangeWishToGift')
$lines=$t2.Substring($f0b,6400).Split([string[]]@("`r`n"),[StringSplitOptions]::None)
Write-Host '===== prop_event 分支A 尾部上下文 84..98 ====='
for($i=84;$i -le 98;$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
Write-Host '===== prop_event 分支4 尾部上下文 283..312 ====='
for($i=283;$i -le [Math]::Min(312,$lines.Count-1);$i++){ Write-Host ("{0}: {1}" -f $i, ($lines[$i] -replace "`t",'    ')) }
