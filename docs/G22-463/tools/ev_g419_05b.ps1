$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$out=New-Object System.Collections.Generic.List[string]
function W($s){ $script:out.Add($s); Write-Host $s }
$prod='D:\G22_CENTER\01_Server\Production'
$files=@(
 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\FieldQuestServer.xml',
 'D:\G22_CENTER\01_Server\Production\LoginServer64\data\db\FieldQuestServer.xml',
 'D:\G22_CENTER\01_Server\Production\LoginServer64\data_2025原版\db\FieldQuestServer.xml',
 'D:\G22_CENTER\01_Server\Production\MabiPacker\G20服务端原始data\db\fieldquestserver.xml'
)
foreach($f in $files){
  W ('===== ' + $f + ' =====')
  if(-not (Test-Path -LiteralPath $f)){ W 'MISSING'; continue }
  $ln=[IO.File]::ReadAllLines($f)
  $n=0
  for($i=0;$i -lt $ln.Length;$i++){
    if($ln[$i] -match 'Sequence="[^"]*;"'){ $n++; W ('  L' + ($i+1) + ': ' + $ln[$i].Trim()) }
  }
  W ('  Sequence 尾分号行数=' + $n + '  总行=' + $ln.Length)
  # zone1/zone2 行原文
  $z=$ln | Where-Object { $_ -match '<QuestZone ID="(1|2)"' }
  foreach($x in $z){ W ('  ZONE: ' + $x.Trim()) }
}
[IO.File]::WriteAllLines((Join-Path $ev 'G419-05_SEQUENCE_SEMICOLON.txt'),$out,[Text.UTF8Encoding]::new($false))
