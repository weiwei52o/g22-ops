$ErrorActionPreference='Stop'
$d='D:\g22\_logs\official_cmp'
$csvMod = Join-Path 'D:\G22_PROJECT_MEMORY' '12_魔改清单_被改动文件_20261127.csv'
$csvGap = Join-Path 'D:\G22_PROJECT_MEMORY' '12_魔改清单_差异汇总_20261127.csv'

function Categorize($p){
  switch -regex ($p){
    'data\\db\\itemdb\.xml'                { return '数据库-道具表' }
    'data\\db\\monster\.xml'               { return '数据库-怪物表' }
    'data\\db\\NPC\.xml'                   { return '数据库-NPC布点' }
    'data\\db\\DungeonDB3\.xml'            { return '数据库-副本定义' }
    'data\\db\\ItemDropType\.xml'          { return '数据库-掉落表' }
    'data\\db\\'                           { return '数据库-其他' }
    'data\\local\\code\\'                  { return '中文本地化-界面字符串' }
    'data\\local\\xml\\'                   { return '中文本地化-数据文本' }
    'data\\local\\'                        { return '中文本地化-其他' }
    'data\\script\\dungeon2\\'             { return '脚本-副本' }
    'data\\script\\Event\\Item\\'          { return '脚本-活动道具奖励' }
    'data\\script\\FieldQuest\\'           { return '脚本-野外BOSS' }
    'data\\script\\Puzzle\\'               { return '脚本-谜题' }
    'data\\script\\Zhengzong\\'            { return '脚本-商店/系统' }
    'data\\script\\Korea\\NPC\\Variable\\Event' { return '脚本-活动NPC副本' }
    'data\\world\\'                        { return '地图-区域刷怪布点' }
    '\.dll$'                               { return '二进制-DLL' }
    'serial\.key$'                         { return '二进制-授权文件' }
    'ServerInfo\.ini$'                     { return '配置-服务端ini' }
    default                                { return '其他' }
  }
}

# ---- A. 被改动文件（去重：同一相对路径只算一条，但保留出现的组件）----
$mod=@{}
foreach($c in @('GameServer64_ch1','Coordinator64','LoginServer64','NpcClient_ch1','AuctionServer','DB_XMLServer','Authenticator','MessengerServer','MabiOpTool')){
  foreach($t in @('size_diff','hash_diff')){
    $f=Join-Path $d ($c + '.' + $t + '.txt'); if(-not(Test-Path $f)){continue}
    foreach($l in (Get-Content $f)){
      $p=$l -split "`t"; $rel=$p[0]
      if($rel -match '^(Log|BLOG|IPAUTHLOG|cache)\\|\.i64$|\.nam$|\.til$|副本|\.bak|frida|UnSafengine|UserNofify'){continue}
      if(-not $mod.ContainsKey($rel)){ $mod[$rel]=[pscustomobject]@{Path=$rel;Off=$p[1];Ours=$p[2];Kind=$t;Comps=@($c)} }
      else { $mod[$rel].Comps += $c }
    }
  }
}
$rowsA=New-Object System.Collections.Generic.List[string]
$rowsA.Add('相对路径,类型,官方字节,我方字节,分类,出现组件数')
foreach($k in ($mod.Keys | Sort-Object)){
  $v=$mod[$k]
  $rowsA.Add(($v.Path+','+$v.Kind+','+$v.Off+','+$v.Ours+','+(Categorize $v.Path)+','+$v.Comps.Count))
}
$rowsA | Set-Content $csvMod -Encoding UTF8
'被改动文件（去重）: ' + $mod.Count + ' -> ' + $csvMod

# ---- B. 差异汇总（按目录聚合，不逐条列）----
$gap=@{}
foreach($c in @('GameServer64_ch1','Coordinator64','LoginServer64','NpcClient_ch1','AuctionServer','DB_XMLServer')){
  foreach($t in @('extra_in_ours','missing_in_ours')){
    $f=Join-Path $d ($c + '.' + $t + '.txt'); if(-not(Test-Path $f)){continue}
    foreach($l in (Get-Content $f)){
      $p=$l -split "`t"; $rel=$p[0]
      if($rel -match '^(Log|BLOG|IPAUTHLOG|cache|LogQuery)\\|\.log$|\.i64$|\.id0$|\.id1$|\.nam$|\.til$|\.b00$|副本|\.bak|frida|UnSafengine|\.zip$|UserNofify|mclist|\.tmp$|\.dmp$|\.pdb$'){continue}
      $dir=if($rel -match '\\'){ ($rel -split '\\')[0..1] -join '\' }else{ '(根)' }
      $key=$t+'|'+$dir
      if(-not $gap.ContainsKey($key)){ $gap[$key]=0 }
      $gap[$key]++
    }
  }
}
$rowsB=New-Object System.Collections.Generic.List[string]
$rowsB.Add('类型,目录,文件数')
foreach($k in ($gap.Keys | Sort-Object @{e={$gap[$_]};Descending=$true})){
  $rowsB.Add(($k -split '\|')[0] + ',' + ($k -split '\|')[1] + ',' + $gap[$k])
}
$rowsB | Set-Content $csvGap -Encoding UTF8
'差异汇总行数: ' + $gap.Count + ' -> ' + $csvGap
'--- 汇总前12 ---'
$rowsB | Select-Object -Skip 1 -First 12 | ForEach-Object { $_ }
