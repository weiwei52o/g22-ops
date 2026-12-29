$cand = 'D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\prop_event.mint'
$b=[IO.File]::ReadAllBytes($cand)
$t=[Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)
$f0=$t.IndexOf('server void OnExchangeWishToGift')
$f1=$t.IndexOf('server void OnPutItemCherryTree')
$region=$t.Substring($f0,$f1-$f0)
Write-Host ("LEN=" + $region.Length)
Write-Host ("DoStript=" + ([regex]::Matches($region,'DoStript')).Count + " RcvItemWithRewardView=" + ([regex]::Matches($region,'RcvItemWithRewardView')).Count + " AddItemWithEffect=" + ([regex]::Matches($region,'AddItemWithEffect')).Count)
$lines=$region.Split([string[]]@("`r`n"),[StringSplitOptions]::None)
$idx=0
foreach($l in $lines){
  $tl=$l.Trim()
  if($tl -ne '' -and ($tl.StartsWith('item _gift') -or $tl.StartsWith('if (_gift') -or $tl.StartsWith('me.RemoveItemCls(_itemClassId') -or $tl.StartsWith('me.ShowCaption(["event.prop_event.299"])') -or $tl -eq 'return;' -or $tl -eq '{' -or $tl -eq '}')){
    Write-Host ("{0}: {1}" -f $idx, ($l -replace "`t",'<T>'))
  }
  $idx++
}
