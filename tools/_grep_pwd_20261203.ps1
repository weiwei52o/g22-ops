$p='D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
$lines=$t -split "`r?`n"
$i=0
$out=@()
foreach($l in $lines){
  $i++
  if($l -match '改密|原始密码|新密码|新密码|Password|密码'){ $out += ("$i : " + $l.Trim()) }
}
$out | Select-Object -First 100 | ForEach-Object { Write-Output $_ }
