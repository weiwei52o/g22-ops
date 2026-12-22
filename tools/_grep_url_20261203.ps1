$files = @('D:\g22\_launcher_src6\G20Launcher\MainForm.cs','D:\g22\_launcher_src6\G20Launcher\Program.cs')
foreach($p in $files){
  $t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
  $lines=$t -split "`r?`n"
  $i=0
  foreach($l in $lines){
    $i++
    if($l -match 'ChangeP|Register/|WebBrowser|Url|url'){ Write-Output ("$([IO.Path]::GetFileName($p)) " + $i + " : " + $l.Trim()) }
  }
}
