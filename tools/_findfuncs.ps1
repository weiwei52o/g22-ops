param([string[]]$Names)
$ErrorActionPreference='Stop'
$f='D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$txt=[IO.File]::ReadAllText($f,[Text.Encoding]::UTF8)
$lines=$txt -split "`r`n"
foreach($n in $Names){
  $idx=@()
  for($i=0;$i -lt $lines.Count;$i++){
    if($lines[$i] -match ("\b(private|internal|public|static|protected).*\s"+[regex]::Escape($n)+"\s*\(")){ $idx += $i }
  }
  foreach($i in $idx){
    Write-Output ("---- "+$n+" defLine="+($i+1)+" : "+$lines[$i].Trim())
    $depth=0; $started=$false; $j=$i
    while($j -lt $lines.Count){
      $depth += ([regex]::Matches($lines[$j],'{')).Count - ([regex]::Matches($lines[$j],'}')).Count
      if($lines[$j].Contains('{')){ $started=$true }
      if($started -and $depth -le 0){ break }
      $j++
    }
    Write-Output ("     endLine="+($j+1)+"  span="+($j-$i+1))
  }
}
