param([switch]$Apply)

function Read-TextAuto([string]$path){
  $bytes=[System.IO.File]::ReadAllBytes($path)
  if($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE){
    return @{ Text=[System.Text.Encoding]::Unicode.GetString($bytes); Enc='utf16le' }
  } elseif($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF){
    return @{ Text=[System.Text.Encoding]::UTF8.GetString($bytes); Enc='utf8bom' }
  } else {
    return @{ Text=[System.Text.Encoding]::UTF8.GetString($bytes); Enc='utf8' }
  }
}
function Write-TextAuto([string]$path,$text,[string]$enc){
  switch($enc){
    'utf16le' { [System.IO.File]::WriteAllBytes($path,[System.Text.Encoding]::Unicode.GetBytes($text)) }
    'utf8bom' { $b=[System.Text.Encoding]::UTF8.GetBytes($text); [System.IO.File]::WriteAllBytes($path,([byte[]](0xEF,0xBB,0xBF)+$b)) }
    default   { [System.IO.File]::WriteAllBytes($path,[System.Text.Encoding]::UTF8.GetBytes($text)) }
  }
}

$jobs=@(
 @{name='CompensationTable'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_CompensationTable.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\CompensationTable.xml'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\db\CompensationTable.xml'},
 @{name='RecordBookQuest'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_RecordBook_RecordBookQuest.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\RecordBook\RecordBookQuest.xml'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\db\RecordBook\RecordBookQuest.xml'},
 @{name='recordbookquest.china'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\local_xml_recordbookquest.china.txt'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\local\xml\recordbookquest.china.txt'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\recordbookquest.china.txt'},
 @{name='SkillLevelDescription'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\local_xml_SkillLevelDescription.china.txt'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'},
 @{name='NPCScriptLink_KOR'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_NPCScriptLink_KOR.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\NPCScriptLink_KOR.xml'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\db\NPCScriptLink_KOR.xml'},
 @{name='NPC.xml'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_NPC.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\NPC.xml'; tgt='D:\g22\_newshop\server\GameServer64_ch1\data\db\NPC.xml'}
)

foreach($j in $jobs){
  Write-Output ("===== " + $j.name + " =====")
  if(-not (Test-Path $j.orig) -or -not (Test-Path $j.mod) -or -not (Test-Path $j.tgt)){ Write-Output "  缺文件，跳过"; continue }
  $A=Read-TextAuto $j.orig; $B=Read-TextAuto $j.mod; $C=Read-TextAuto $j.tgt
  $la=$A.Text -split "`r?`n"; $lb=$B.Text -split "`r?`n"
  Write-Output ("  行数: 原版 " + $la.Count + " / 魔改 " + $lb.Count + "（目标 " + ($C.Text -split "`r?`n").Count + "）")
  if($la.Count -ne $lb.Count){ Write-Output "  !! 行数不一致，无法按行移植"; continue }
  $pairs=@()
  for($i=0;$i -lt $la.Count;$i++){ if($la[$i] -ne $lb[$i]){ $pairs += ,@($la[$i],$lb[$i]) } }
  Write-Output ("  差异行: " + $pairs.Count + " 处")
  $newText=$C.Text; $ok=0; $miss=0; $multi=0
  foreach($p in $pairs){
    $before=$p[0]; $after=$p[1]
    if([string]::IsNullOrWhiteSpace($before)){ continue }
    $cnt=([regex]::Matches($newText,[regex]::Escape($before))).Count
    if($cnt -eq 1){ $newText=$newText.Replace($before,$after); $ok++ }
    elseif($cnt -eq 0){ $miss++ }
    else { $multi++ }
  }
  Write-Output ("  移植成功 " + $ok + " 处；目标里找不到 " + $miss + " 处；多处匹配 " + $multi + " 处")
  if($miss -gt 0){
    Write-Output "  --- 找不到的差异行样例（前 3）---"
    $shown=0
    foreach($p in $pairs){ if($shown -ge 3){break}; if([string]::IsNullOrWhiteSpace($p[0])){continue}; if(-not $newText.Contains($p[0])){ Write-Output ("    原: " + $p[0].Trim().Substring(0,[Math]::Min(160,$p[0].Trim().Length))); $shown++ } }
  }
  if($Apply -and $ok -gt 0 -and $miss -eq 0 -and $multi -eq 0){
    Write-TextAuto $j.tgt $newText $C.Enc
    Write-Output ("  ✔ 已写入目标文件（" + $C.Enc + "）")
  } elseif($Apply){ Write-Output "  × 未写入（存在未匹配项，需人工核对）" }
}
