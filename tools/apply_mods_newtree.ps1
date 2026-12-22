$ErrorActionPreference='Stop'
$data="D:\g22\_newshop\server\GameServer64_ch1\data"
$bk="D:\G22_PROJECT_MEMORY\_backups\20261129_port_mods_to_newtree"
New-Item -ItemType Directory -Force $bk | Out-Null

function Read-TextAuto([string]$path){
  $b=[System.IO.File]::ReadAllBytes($path)
  if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){ return @{Text=[System.Text.Encoding]::Unicode.GetString($b);Enc='utf16le'} }
  elseif($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){ return @{Text=[System.Text.Encoding]::UTF8.GetString($b);Enc='utf8bom'} }
  else { return @{Text=[System.Text.Encoding]::UTF8.GetString($b);Enc='utf8'} }
}
function Write-TextAuto([string]$path,$text,[string]$enc){
  switch($enc){
    'utf16le' { [System.IO.File]::WriteAllBytes($path,[System.Text.Encoding]::Unicode.GetBytes($text)) }
    'utf8bom' { $b=[System.Text.Encoding]::UTF8.GetBytes($text); [System.IO.File]::WriteAllBytes($path,([byte[]](0xEF,0xBB,0xBF)+$b)) }
    default   { [System.IO.File]::WriteAllBytes($path,[System.Text.Encoding]::UTF8.GetBytes($text)) }
  }
}

# ---------- 1. CompensationTable：3 条活动配置归零 ----------
$t="$data\db\CompensationTable.xml"
Copy-Item $t "$bk\CompensationTable.xml.orig" -Force
$C=Read-TextAuto $t
$rules=@(
 @{from='<CompensationDesc ID="10002" Item_Drop_Rate_Factor="4" Monster_Exp_Factor="3" Quest_Exp_Factor="2" quest_Money_Factor="1"'.ToLower(); to='x'},
 @{id='10002'; expect='Item_Drop_Rate_Factor="4"'; repl=@(@('Item_Drop_Rate_Factor="4"','Item_Drop_Rate_Factor="1"'),@('Monster_Exp_Factor="3"','Monster_Exp_Factor="1"'),@('Quest_Exp_Factor="2"','Quest_Exp_Factor="1"'))},
 @{id='66666'; expect='Item_Drop_Rate_Factor="10"'; repl=@(@('="10"','="1"'),@('="5"','="1"'),@('="50"','="1"'),@(' start_msg="洛奇日常倍率活动开始了" progress_msg="洛奇日常倍率活动正在火热进行中" end_msg="洛奇日常倍率活动结束了"',' start_msg="" progress_msg="" end_msg=""'))},
 @{id='77777'; expect='Item_Drop_Rate_Factor="15"'; repl=@(@('="15"','="1"'),@('="5"','="1"'),@('="50"','="1"'),@(' start_msg="洛奇全局15倍活动开始了" progress_msg="洛奇全局15倍活动正在火热进行中" end_msg="洛奇全局15倍活动结束了"',' start_msg="" progress_msg="" end_msg=""'))}
)
$text=$C.Text
$changed=0
# 逐条 CompensationDesc 精确处理
$lines=$text -split "`r?`n"
for($i=0;$i -lt $lines.Count;$i++){
  $ln=$lines[$i]
  if($ln -match '<CompensationDesc ID="(10002|66666|77777)"'){
    $id=$Matches[1]
    $new=$ln
    if($id -eq '10002'){
      $new=$new -replace 'Item_Drop_Rate_Factor="\d+"','Item_Drop_Rate_Factor="1"' -replace 'Monster_Exp_Factor="\d+"','Monster_Exp_Factor="1"' -replace 'Quest_Exp_Factor="\d+"','Quest_Exp_Factor="1"'
    } else {
      $new=[regex]::Replace($new,'(Item_Drop_Rate_Factor|Monster_Exp_Factor|Quest_Exp_Factor|Quest_Money_Factor|Arbeit_Exp_Factor|Arbeit_Money_Factor|Money_Drop_Factor|Commerce_Ducat_Factor|Commerce_Exp_Factor|Commerce_Gold_Factor|Skill_Train_Count_Factor|Levelup_Ap_Factor|Explore_Levelup_Ap_Factor)="\d+"','$1="1"')
      $new=[regex]::Replace($new,'(start_msg|progress_msg|end_msg)="[^"]*"','$1=""')
    }
    if($new -ne $ln){ $lines[$i]=$new; $changed++; Write-Output ("  CompensationTable ID=$id 已归零") }
  }
}
$text=$lines -join "`r`n"
if($changed -eq 3){ Write-TextAuto $t $text $C.Enc; Write-Output ("  ✔ 写入 " + $t) } else { Write-Output ("  !! 只改到 " + $changed + " 条，未写入") }

# ---------- 2. 其余 5 个文件：按行移植（支持多匹配全替换）----------
$jobs=@(
 @{name='RecordBookQuest'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_RecordBook_RecordBookQuest.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\RecordBook\RecordBookQuest.xml'; tgt="$data\db\RecordBook\RecordBookQuest.xml"},
 @{name='recordbookquest.china'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\local_xml_recordbookquest.china.txt'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\local\xml\recordbookquest.china.txt'; tgt="$data\local\xml\recordbookquest.china.txt"},
 @{name='SkillLevelDescription'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\local_xml_SkillLevelDescription.china.txt'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'; tgt="$data\local\xml\SkillLevelDescription.china.txt"},
 @{name='NPCScriptLink_KOR'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_NPCScriptLink_KOR.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\NPCScriptLink_KOR.xml'; tgt="$data\db\NPCScriptLink_KOR.xml"},
 @{name='NPC.xml'; orig='D:\G22_PROJECT_MEMORY\_backups\20261129_replay_mods_oldtree\db_NPC.xml'; mod='D:\g22\_newshop\server_旧_20261128\GameServer64_ch1\data\db\NPC.xml'; tgt="$data\db\NPC.xml"}
)
foreach($j in $jobs){
  Write-Output ("===== " + $j.name + " =====")
  Copy-Item $j.tgt ("$bk\" + $j.name + ".orig") -Force
  $A=Read-TextAuto $j.orig; $B=Read-TextAuto $j.mod; $C=Read-TextAuto $j.tgt
  $la=$A.Text -split "`r?`n"; $lb=$B.Text -split "`r?`n"
  if($la.Count -ne $lb.Count){ Write-Output "  !! 行数不一致，跳过"; continue }
  $pairs=@(); for($i=0;$i -lt $la.Count;$i++){ if($la[$i] -ne $lb[$i]){ $pairs += ,@($la[$i],$lb[$i]) } }
  $newText=$C.Text; $ok=0; $miss=0; $multiFix=0
  foreach($p in $pairs){
    $b4=$p[0]; $af=$p[1]
    if([string]::IsNullOrWhiteSpace($b4)){ continue }
    $cnt=([regex]::Matches($newText,[regex]::Escape($b4))).Count
    if($cnt -eq 1){ $newText=$newText.Replace($b4,$af); $ok++ }
    elseif($cnt -eq 0){ $miss++ }
    elseif($cnt -gt 1){ $newText=$newText.Replace($b4,$af); $multiFix++ }
  }
  Write-Output ("  差异 " + $pairs.Count + " 处 → 唯一替换 " + $ok + "，重复行全替换 " + $multiFix + "，未找到 " + $miss)
  if($miss -eq 0 -and ($ok + $multiFix) -gt 0){ Write-TextAuto $j.tgt $newText $C.Enc; Write-Output ("  ✔ 写入 " + $C.Enc) }
  else { Write-Output "  × 未写入" }
}
Write-Output ("备份目录: " + $bk)
