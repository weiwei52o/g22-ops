$p='D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
$lines=$t -split "`r?`n"
$out=@()
$i=0
foreach($l in $lines){
  $i++
  if($i -ge 5090 -and $i -le 5230){ $out += ("$i : " + $l) }
}
$out | ForEach-Object { Write-Output $_ }
