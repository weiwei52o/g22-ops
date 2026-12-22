$ErrorActionPreference='Stop'
$d='D:\g22\_logs\official_cmp'
$csv=(Join-Path 'D:\G22_PROJECT_MEMORY' '12_魔改清单_20261127.csv')
$rows=New-Object System.Collections.Generic.List[string]
$rows.Add('组件,类型,互相路径,官方字节,我方字节,分类')

$noise='^(Log|BLOG|IPAUTHLOG|cache|LogQuery|CrashDump)\\|\.log$|\.i64$|\.id0$|\.id1$|\.id2$|\.nam$|\.til$|\.b00$|副本|\.bak|frida|UnSafengine|\.zip$|UserNofify|mclist|Texts\.xls|\.tmp$|\.dmp$|\.pdb$|\.ilk$|\.obj$|__ServerInfo'
$assets='data\\(gfx|material|sound|texture|movie|bgm|effect|animation)\\|\.(dds|nif|kf|kmm|wav|mp3|bmp|tga|jpg|png|avi|wmv)$'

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
    'english\.txt$'                        { return '中文本地化-英文表(冗余)' }
    default                                { return '其他' }
  }
}

foreach($c in @('GameServer64_ch1','Coordinator64','LoginServer64','NpcClient_ch1','AuctionServer','DB_XMLServer','Authenticator','MessengerServer','MabiOpTool')){
  foreach($t in @('size_diff','hash_diff','extra_in_ours','missing_in_ours')){
    $f=Join-Path $d ($c + '.' + $t + '.txt')
    if(-not (Test-Path $f)){ continue }
    foreach($l in (Get-Content $f)){
      $p=($l -split "`t")
      $rel=$p[0]
      if($rel -match $noise){ continue }
      if($t -in @('extra_in_ours','missing_in_ours') -and $rel -match $assets){ continue }
      $o=if($p.Count -ge 2){$p[1]}else{''}
      $u=if($p.Count -ge 3){$p[2]}else{''}
      $rows.Add(($c + ',' + $t + ',' + $rel + ',' + $o + ',' + $u + ',' + (Categorize $rel)))
    }
  }
}
$rows | Set-Content $csv -Encoding UTF8
'清单行数: ' + ($rows.Count-1) + ' -> ' + $csv
'--- 按类型 ---'
$rows[1..($rows.Count-1)] | ForEach-Object { ($_ -split ',')[1] } | Group-Object | Sort-Object Count -Descending | ForEach-Object { '{0,5}  {1}' -f $_.Count,$_.Name }
'--- 按分类 ---'
$rows[1..($rows.Count-1)] | ForEach-Object { ($_ -split ',')[-1] } | Group-Object | Sort-Object Count -Descending | ForEach-Object { '{0,5}  {1}' -f $_.Count,$_.Name }
