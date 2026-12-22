$p='D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
$lines=$t -split "`r?`n"
$i=0
foreach($l in $lines){
  $i++
  if($l -match 'self-update|AssemblyVersion|FileVersion|版本比|version remote|version equal'){ Write-Output ("$i : " + $l.Trim()) }
}
