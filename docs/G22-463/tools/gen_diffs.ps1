# 生成可读 unified diff：comReward 为 UTF-8；prop_event 为 UTF-16LE，先转 UTF-8 临时件再 diff（字节级以 SHA256 为准）
$ErrorActionPreference='Stop'
$Task='D:\G22_CENTER\07_Deploy\G22-463'
$Prod='D:\G22_CENTER\01_Server\Production'
$git='C:\Program Files\Git\cmd\git.exe'
$tmp=Join-Path $Task 'tools\_tmp_utf8'
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
$pairs=@(
  @{Srv='ch1';Rel='data\script\dungeon2\comReward.mint';Name='comReward';Enc='utf8'},
  @{Srv='ch1';Rel='data\script\Event\prop_event.mint';Name='prop_event';Enc='utf16'},
  @{Srv='house';Rel='data\script\dungeon2\comReward.mint';Name='comReward';Enc='utf8'},
  @{Srv='house';Rel='data\script\Event\prop_event.mint';Name='prop_event';Enc='utf16'}
)
foreach($p in $pairs){
  $srvDir = if($p.Srv -eq 'ch1'){'GameServer64_ch1'}else{'GameServer64_house'}
  $orig = Join-Path (Join-Path $Prod $srvDir) $p.Rel
  $cand = Join-Path $Task ("candidate\$($p.Srv)\$($p.Name).mint")
  if($p.Enc -eq 'utf16'){
    $bo=[IO.File]::ReadAllBytes($orig); $bc=[IO.File]::ReadAllBytes($cand)
    $to=[Text.Encoding]::Unicode.GetString($bo,2,$bo.Length-2)
    $tc=[Text.Encoding]::Unicode.GetString($bc,2,$bc.Length-2)
    $origU=Join-Path $tmp "$($p.Name).$($p.Srv).orig.utf8.txt"; $candU=Join-Path $tmp "$($p.Name).$($p.Srv).cand.utf8.txt"
    [IO.File]::WriteAllText($origU,$to,[Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($candU,$tc,[Text.UTF8Encoding]::new($false))
    $a=$origU; $b=$candU
  } else { $a=$orig; $b=$cand }
  $out = Join-Path $Task ("diffs\$($p.Name).$($p.Srv).diff")
  & $git diff --no-index --no-color --unified=6 -- $a $b | Out-File -LiteralPath $out -Encoding utf8
  $n=(Get-Item -LiteralPath $out).Length
  Write-Host ($p.Name + '.' + $p.Srv + ' -> ' + $n + ' bytes')
}
Remove-Item -LiteralPath $tmp -Recurse -Force
