$p='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Event\prop_event.mint'
$b=[IO.File]::ReadAllBytes($p)
$t=[Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)
$f0=$t.IndexOf('server void OnExchangeWishToGift')
$region=$t.Substring($f0,6000)
$lines=$region.Split([string[]]@("`r`n"),[StringSplitOptions]::None)
$idx=0
foreach($l in $lines){
  $tl=$l.Trim()
  if($tl.StartsWith('me.DoStript')){
    Write-Host ("idx=$idx len=" + $tl.Length)
    $i=0
    while($i -lt 30 -and $i -lt $tl.Length){
      Write-Host ("  {0}:U+{1:X4}:{2}" -f $i,[int]$tl[$i],$tl[$i])
      $i++
    }
    $pat='me.DoStript(`additemex(id:`*'
    Write-Host ("like=" + ($tl -like $pat))
    $pat2='me.DoStript*'
    Write-Host ("like2=" + ($tl -like $pat2))
    $pat3='*rewardview:true)*'
    Write-Host ("like3=" + ($tl -like $pat3))
    break
  }
  $idx++
}
