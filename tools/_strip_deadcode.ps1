$ErrorActionPreference='Stop'
$f='D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$bak='D:\_backups\20261203_launcher_127\MainForm.cs'
New-Item -ItemType Directory -Force -Path (Split-Path $bak) | Out-Null
Copy-Item -LiteralPath $f -Destination $bak -Force

$txt=[IO.File]::ReadAllText($f,[Text.Encoding]::UTF8)
$lines=[System.Collections.Generic.List[string]]::new()
foreach($l in ($txt -split "`r`n")){ $lines.Add($l) }

function FindSpan([string]$name){
  $def=-1
  for($i=0;$i -lt $lines.Count;$i++){
    if($lines[$i] -match ("\b(private|internal|public|static|protected).*\s"+[regex]::Escape($name)+"\s*\(")){ $def=$i; break }
  }
  if($def -lt 0){ throw "not found: $name" }
  $depth=0; $started=$false; $j=$def
  while($j -lt $lines.Count){
    $depth += ([regex]::Matches($lines[$j],'{')).Count - ([regex]::Matches($lines[$j],'}')).Count
    if($lines[$j].Contains('{')){ $started=$true }
    if($started -and $depth -le 0){ break }
    $j++
  }
  return @($def,$j)
}

$funcs=@('KillAdBalloons','HideAdBalloons','AdHider','BlockAdHosts','ApplyNpsAdPatch','DisableNpsModule','StartVcConnWatch','VcUploadLoop','StartVcHttpProbe','EnsureServerListPatched','EnsureLoginScenePatch')
$ranges=@()
foreach($n in $funcs){
  $s=FindSpan $n
  $ranges += ,@($s[0],$s[1])
  Write-Output ("del func $n : L"+($s[0]+1)+"-L"+($s[1]+1))
}
# 调用点
$callPat=@('EnsureServerListPatched(clientDir);','EnsureLoginScenePatch(clientDir);')
for($i=0;$i -lt $lines.Count;$i++){
  foreach($p in $callPat){
    if($lines[$i].Trim() -eq $p){ $ranges += ,@($i,$i); Write-Output ("del call L"+($i+1)+": "+$p) }
  }
}
# 删除函数后面紧跟的 1 行空行（若存在）
$fixed=@()
foreach($r in $ranges){
  $s=$r[0]; $e=$r[1]
  if($e+1 -lt $lines.Count -and $lines[$e+1].Trim() -eq ''){ $e=$e+1 }
  $fixed += ,@($s,$e)
}
$fixed | Sort-Object -Property @{Expression={$_[0]}} -Descending | ForEach-Object {
  $lines.RemoveRange($_[0], ($_[1]-$_[0]+1))
}
[IO.File]::WriteAllText($f, ($lines -join "`r`n"), (New-Object Text.UTF8Encoding($false)))
Write-Output ("原行数="+(($txt -split "`r`n").Count)+" 新行数="+$lines.Count)
