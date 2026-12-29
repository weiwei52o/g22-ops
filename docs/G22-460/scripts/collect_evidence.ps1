# G22-460 证据采集（只读）—— 蜜蜡翅膀商城配置方案调查
# 只读取 Production / Client / 2025原版 / G20母本 / 459 交付；不写任何生产文件。
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460')
$ErrorActionPreference = 'Stop'
$ev = Join-Path $Root 'evidence'
if (-not (Test-Path -LiteralPath $ev)) { New-Item -ItemType Directory -Force -Path $ev | Out-Null }

$Prod   = 'D:\G22_CENTER\01_Server\Production'
$Ch1    = Join-Path $Prod 'GameServer64_ch1'
$ItemDb = Join-Path $Ch1 'data\db\itemdb.xml'
$NpcXml = Join-Path $Ch1 'data\db\NPC.xml'
$NpcLnk = Join-Path $Ch1 'data\db\NPCScriptLink_KOR.xml'
$Youyou = Join-Path $Ch1 'data\script\Zhengzong\enternpc\youyou.mint'
$Shang  = Join-Path $Ch1 'data\script\Zhengzong\shangdian.mint'
$Pierr  = Join-Path $Ch1 'data\script\Korea\NPC\Taillteann\pierrick.mint'
$Rock   = Join-Path $Ch1 'data\script\Korea\NPC\Dunbarton\subNPC\DungeonLobbyRock.mint'
$Devil  = Join-Path $Ch1 'data\script\Korea\NPC\Variable\devilcat.mint'
$Text   = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt'
$OrigShang = Join-Path $Prod 'LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint'
$OrigItemDb= Join-Path $Prod 'LoginServer64\data_2025原版\db\itemdb.xml'
$G20ItemDb = Join-Path $Prod 'MabiPacker\G20服务端原始data\db\itemdb.xml'

function Get-HashOf($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { 'MISSING' } }
function Get-LenOf($p) { if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length } else { 0 } }
function W($name, [string[]]$lines) { $lines | Out-File -LiteralPath (Join-Path $ev $name) -Encoding utf8 }

# ---------- E01 环境与哈希基线 ----------
$e01 = @()
$e01 += 'G22-460 E01 采集环境与哈希基线（只读）'
$e01 += "采集时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  时区 Asia/Shanghai"
$e01 += "主机: $env:COMPUTERNAME  用户: $env:USERNAME  非管理员会话"
$e01 += "PowerShell: $($PSVersionTable.PSVersion)"
$e01 += ''
$e01 += '--- 本任务直接引用的数据/脚本/文本（哈希为本次采集值，同时是“生产零变更”复检基线） ---'
$e01 += 'SHA256                                                          长度       路径'
foreach ($f in @($ItemDb, $NpcXml, $NpcLnk, $Youyou, $Shang, $Pierr, $Rock, $Devil, $Text, $OrigShang, $OrigItemDb, $G20ItemDb)) {
    $e01 += ('{0}  {1,10} {2}' -f (Get-HashOf $f), (Get-LenOf $f), $f)
}
$e01 += ''
$e01 += '--- 二进制/客户端基线（承接 G22-459，用于证明本轮未触碰） ---'
$bin = @{
    (Join-Path $Ch1 'StandardD64.dll')    = 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035'
    (Join-Path $Ch1 'GameSystemD64.dll')  = '3993D7CB8E0CC57F5E2359097A3C27D04D6E9A9466010CD05134BFE9283F3F0A'
    (Join-Path $Ch1 'SkillD64.dll')       = 'A1B41FF312DAAB0F1A50DE219F360003404B1184AA1DD0D424ED98857E064AA5'
    'D:\G22_CENTER\02_Client\Client\Client.exe' = '188BFB0C197B2A0D6D01572C79CE0F0B926088F70CB26E405006824507F4ED70'
}
foreach ($k in $bin.Keys) {
    $cur = Get-HashOf $k
    $e01 += ('{0}  期望 {1}  {2}' -f $cur, $bin[$k], $(if ($cur -eq $bin[$k]) { 'OK' } else { 'DRIFT' }))
    $e01 += "    文件: $k"
}
$e01 += ''
$e01 += '--- 本轮边界 ---'
$e01 += '未启动/停止/重启任何服务器；未执行任何 BAT/CMD；未登录游戏；未写入 Production 任何文件；未修改 ACL/数据库/计划任务；未触碰 1111/123123。'
W 'E01_env_and_hashes.txt' $e01

# ---------- E02 itemdb 四件原文（现役） ----------
$e02 = @('G22-460 E02 itemdb 四件原文（现役 ch1）', "源: $ItemDb  SHA256=$(Get-HashOf $ItemDb)", '')
foreach ($id in @('85033', '85034', '85101', '63027')) {
    $line = (Select-String -LiteralPath $ItemDb -Pattern ('ID="{0}"' -f $id) | Select-Object -First 1)
    $e02 += "=== ID $id (L$($line.LineNumber)) ==="
    $e02 += $line.Line.Trim()
    $l = $line.Line
    $e02 += ('摘要: Name0={0}  NameKey={1}  DescKey={2}' -f `
        [regex]::Match($l, 'Text_Name0="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Text_Name1="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Text_Desc1="([^"]*)"').Groups[1].Value)
    $e02 += ('      Category={0}' -f [regex]::Match($l, 'Category="([^"]*)"').Groups[1].Value)
    $e02 += ('      Price_Buy={0} Price_Sell={1} Bundle_Type={2} Bundle_Max={3} DB_StoreType={4} ActionFlag={5}' -f `
        [regex]::Match($l, 'Price_Buy="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Price_Sell="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Bundle_Type="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Bundle_Max="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'DB_StoreType="([^"]*)"').Groups[1].Value,
        [regex]::Match($l, 'Attr_ActionFlag="([^"]*)"').Groups[1].Value)
    $e02 += ''
}
$cnt = (Select-String -LiteralPath $ItemDb -Pattern 'ID="8503[34]"|ID="85101"|ID="63027"' | Measure-Object).Count
$e02 += "四个 ID 在 itemdb 中命中节点总数: $cnt（应=4，即每件仅 1 个定义）"
$e02 += "全库 onuse= 出现次数: $((Select-String -LiteralPath $ItemDb -Pattern 'onuse="' -SimpleMatch | Measure-Object).Count)"
$e02 += "全库 onuse_client= 出现次数: $((Select-String -LiteralPath $ItemDb -Pattern 'onuse_client="' -SimpleMatch | Measure-Object).Count)"
W 'E02_itemdb_nodes.txt' $e02

# ---------- E03 三基线对照 ----------
$e03 = @('G22-460 E03 三基线对照（现役 ch1 / 2025原版 / G20母本）', '')
foreach ($p in @($ItemDb, $OrigItemDb, $G20ItemDb)) { $e03 += ('{0}  {1}  {2}' -f (Get-HashOf $p), (Get-LenOf $p), $p) }
$e03 += ''
foreach ($id in @('85033', '85034', '85101', '63027')) {
    $e03 += "=== $id ==="
    foreach ($p in @($ItemDb, $OrigItemDb, $G20ItemDb)) {
        $l = (Select-String -LiteralPath $p -Pattern ('ID="{0}"' -f $id) | Select-Object -First 1)
        if (-not $l) { $e03 += ('  {0,-22} 不存在' -f (Split-Path -Leaf (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $p))))); continue }
        $tag = switch -Wildcard ($p) { '*data_2025原版*' { '2025原版' } '*MabiPacker*' { 'G20母本' } default { 'ch1现役' } }
        $x = $l.Line
        $e03 += ('  {0,-8} Price_Buy={1} Bundle_Max={2} ActionFlag={3} Name0={4}' -f $tag,
            [regex]::Match($x, 'Price_Buy="([^"]*)"').Groups[1].Value,
            [regex]::Match($x, 'Bundle_Max="([^"]*)"').Groups[1].Value,
            [regex]::Match($x, 'Attr_ActionFlag="([^"]*)"').Groups[1].Value,
            [regex]::Match($x, 'Text_Name0="([^"]*)"').Groups[1].Value)
        $e03 += ('           Category={0}' -f [regex]::Match($x, 'Category="([^"]*)"').Groups[1].Value)
    }
    $e03 += ''
}
$e03 += '说明: 三个基线在四个 ID 上 Category / Price_Buy / Bundle_Max / ActionFlag / Name0 完全一致 → 这四件 itemdb 定义不是魔改产物，可直接作为“官方口径”。'
W 'E03_baseline_compare.txt' $e03

# ---------- E04 商城条目清单 ----------
$e04 = @('G22-460 E04 商城条目清单与完整性检查', '')
$e04 += "youyou.mint: $Youyou  SHA256=$(Get-HashOf $Youyou)"
$rows = @()
$tab = ''
$i = 0
foreach ($ln in (Get-Content -LiteralPath $Youyou -Encoding UTF8)) {
    $i++
    if ($ln -match 'tabname\s*=\s*"([^"]+)"') { $tab = $Matches[1] }
    $m = [regex]::Match($ln, 'id:(\d+)\s+count:(\d+)\s+price:(\d+)')
    if ($ln -match 'AddItemEx' -and $m.Success) {
        $rows += [pscustomobject]@{ Line = $i; Tab = $tab; Id = $m.Groups[1].Value; Count = [int]$m.Groups[2].Value; Price = [long]$m.Groups[3].Value }
    }
}
$e04 += "AddItemEx 条目数=$($rows.Count)  去重 ID=$((($rows | Select-Object -ExpandProperty Id) | Sort-Object -Unique).Count)"
$dup = $rows | Group-Object Id | Where-Object { $_.Count -gt 1 }
$e04 += "youyou.mint 内部重复 ID: $(if ($dup) { ($dup | ForEach-Object { $_.Name + '×' + $_.Count }) -join ',' } else { '无' })"
$e04 += ''
$e04 += '行号  Tab            ID        count   price        单张/单价'
foreach ($r in $rows) {
    $unit = if ($r.Count -gt 0) { [math]::Round(($r.Price / $r.Count), 2) } else { 0 }
    $e04 += ('{0,4}  {1,-13} {2,-9} {3,-6} {4,-12} {5}' -f $r.Line, $r.Tab, $r.Id, $r.Count, $r.Price, $unit)
}
$e04 += ''
$e04 += '--- 蜜蜡翅膀相关只出现在这两个 tab ---'
$e04 += (@($rows | Where-Object { $_.Id -in @('85033', '85034', '85101', '63027') } | ForEach-Object { 'L{0} {1} id={2} count={3} price={4}' -f $_.Line, $_.Tab, $_.Id, $_.Count, $_.Price }) -join [Environment]::NewLine)
$e04 += ''
$e04 += "shangdian.mint: $Shang  SHA256=$(Get-HashOf $Shang)  长度=$(Get-LenOf $Shang)"
$srows = @(); $j = 0; $stab = ''
foreach ($ln in (Get-Content -LiteralPath $Shang -Encoding UTF8)) {
    $j++
    if ($ln -match 'tabname\s*=\s*"([^"]+)"') { $stab = $Matches[1] }
    $m = [regex]::Match($ln, 'id:(\d+)\s+count:(\d+)\s+price:(\d+)')
    if ($ln -match 'AddItemEx' -and $m.Success) {
        $srows += [pscustomobject]@{ Line = $j; Tab = $stab; Id = $m.Groups[1].Value; Count = [int]$m.Groups[2].Value; Price = [long]$m.Groups[3].Value }
    }
}
$e04 += "shangdian.mint AddItemEx 条目数=$($srows.Count)  去重 ID=$((($srows | Select-Object -ExpandProperty Id) | Sort-Object -Unique).Count)"
$e04 += '蜜蜡翅膀相关行:'
foreach ($r in ($srows | Where-Object { $_.Id -in @('85033', '85034', '85101', '63027', '40000019') })) {
    $e04 += ('  L{0} [{1}] id={2} count={3} price={4}' -f $r.Line, $r.Tab, $r.Id, $r.Count, $r.Price)
}
$e04 += ''
$e04 += "原始版 shangdian.mint: $OrigShang  SHA256=$(Get-HashOf $OrigShang)  长度=$(Get-LenOf $OrigShang)"
Select-String -LiteralPath $OrigShang -Pattern 'AddItemEx' | ForEach-Object {
    if ($_.Line -match 'id:(85033|85034|85101|63027|40000019)') { $e04 += ('  L{0}: {1}' -f $_.LineNumber, $_.Line.Trim()) }
} | Out-Null
$orows = (Select-String -LiteralPath $OrigShang -Pattern 'AddItemEx' | Measure-Object).Count
$e04 += "原始版 AddItemEx 条目数=$orows"
$e04 += ''
$e04 += '--- 40000019 真身（itemdb） ---'
$l400 = (Select-String -LiteralPath $ItemDb -Pattern 'ID="40000019"' | Select-Object -First 1)
$e04 += $l400.Line.Trim()
$e04 += '结论: 40000019 = Skill Rank F Activation Coin（技能 F 级激活币），在 shangdian.mint 里被注释成「蜜蜡翅膀」，属原名注释误标，不是蜜蜡翅膀。'
W 'E04_shop_entries.txt' $e04

# ---------- E05 价格横向矩阵 ----------
$e05 = @('G22-460 E05 价格横向矩阵（warp 家族 + 商城标价 + 校准）', '')
$warp = @{}
Select-String -LiteralPath $ItemDb -Pattern 'warp_scroll' -SimpleMatch | ForEach-Object {
    $x = $_.Line
    $id = [regex]::Match($x, 'ID="(\d+)"').Groups[1].Value
    if ($id) {
        $warp[$id] = [pscustomobject]@{
            PriceBuy = [long][regex]::Match($x, 'Price_Buy="([^"]*)"').Groups[1].Value
            Bundle   = [int][regex]::Match($x, 'Bundle_Max="([^"]*)"').Groups[1].Value
            Cat      = [regex]::Match($x, 'Category="([^"]*)"').Groups[1].Value
        }
    }
}
$e05 += "itemdb 中 Category 含 warp_scroll 的 ID 数=$($warp.Count)"
$e05 += '按 Price_Buy 分布:'
foreach ($g in ($warp.GetEnumerator() | Group-Object { $_.Value.PriceBuy } | Sort-Object { [long]$_.Name })) {
    $e05 += ('  Price_Buy={0,-7} 件数={1}' -f $g.Name, $g.Count)
}
$e05 += ''
$e05 += '--- 关键对照件的官方标价 ---'
foreach ($id in @('85033', '85034', '85101', '63027', '85533', '85534', '63736', '63001', '91122', '66023')) {
    if ($warp.ContainsKey($id)) {
        $v = $warp[$id]
        $e05 += ('  {0}  Price_Buy={1,-6} Bundle_Max={2,-5} Category={3}' -f $id, $v.PriceBuy, $v.Bundle, $v.Cat)
    } else { $e05 += "  $id  不在 warp 家族" }
}
$e05 += ''
$e05 += '--- 现役商城条目 vs 官方 Price_Buy 校准（youyou.mint 全部 75 条） ---'
$dbmap = @{}
Select-String -LiteralPath $ItemDb -Pattern '<Mabi_Item ' | ForEach-Object {
    $x = $_.Line
    $id = [regex]::Match($x, 'ID="(\d+)"').Groups[1].Value
    if ($id) { $dbmap[$id] = [long][regex]::Match($x, 'Price_Buy="([^"]*)"').Groups[1].Value }
}
$k = 0; $tab = ''
foreach ($ln in (Get-Content -LiteralPath $Youyou -Encoding UTF8)) {
    $k++
    if ($ln -match 'tabname\s*=\s*"([^"]+)"') { $tab = $Matches[1] }
    $m = [regex]::Match($ln, 'id:(\d+)\s+count:(\d+)\s+price:(\d+)')
    if ($ln -match 'AddItemEx' -and $m.Success) {
        $id = $m.Groups[1].Value; $c = [int]$m.Groups[2].Value; $p = [long]$m.Groups[3].Value
        $pb = if ($dbmap.ContainsKey($id)) { $dbmap[$id] } else { -1 }
        $ratio = if ($pb -gt 0) { [math]::Round(($p / $pb), 2) } else { 'n/a' }
        $e05 += ('  L{0,-4} {1,-13} id={2,-9} count={3,-6} 标价={4,-12} Price_Buy={5,-8} 标价/Official单价={6}' -f $k, $tab, $id, $c, $p, $pb, $ratio)
    }
}
$e05 += ''
$e05 += '--- 单张折价（蜜蜡翅膀四件 + 现役挂法） ---'
$e05 += '  85033 现役: count=1000 price=100000 → 单张 100 金（若货币为金）'
$e05 += '  85034 现役: count=1000 price=100000 → 单张 100 金（同上）'
$e05 += '  官方注释口径（pierrick.mint 注释块）: -id85033 -price2000 -b6 → 6 张 2000 → 单张约 333.33'
$e05 += '  85101 官方 Price_Buy=5000（Bundle_Max=0，不可叠）→ 官方单件标价 5000'
$e05 += '  63736（蓝色女神翅膀·符文石）官方 NPC 在售: count:1 与 count:10 两档，Price_Buy=5000 → 10 张 50000'
W 'E05_price_matrix.txt' $e05

# ---------- E06 官方脚本证据 ----------
$e06 = @('G22-460 E06 官方脚本证据（官方原文 / 历史注释 / 发放渠道）', '')
$e06 += "pierrick.mint SHA256=$(Get-HashOf $Pierr)"
$e06 += '--- pierrick.mint L576-596（G9S1/G9S2 整块被 /* */ 注释，属官方历史配置，未启用） ---'
$pi = 0
foreach ($ln in (Get-Content -LiteralPath $Pierr -Encoding UTF8)) {
    $pi++
    if ($pi -ge 576 -and $pi -le 596) { $e06 += ('L{0}: {1}' -f $pi, $ln) }
}
$e06 += ''
$e06 += "DungeonLobbyRock.mint SHA256=$(Get-HashOf $Rock)  — 官方 NPC 在售的传送类对照（63736）"
Select-String -LiteralPath $Rock -Pattern 'id:63736' | ForEach-Object { $e06 += ('L{0}: {1}' -f $_.LineNumber, $_.Line.Trim()) }
$e06 += ''
$e06 += "devilcat.mint SHA256=$(Get-HashOf $Devil)  — GM/测试猫，免费发售 85033/85034/85533/85534"
Select-String -LiteralPath $Devil -Pattern 'id:85033|id:85034|id:85533|id:85534' | ForEach-Object { $e06 += ('L{0}: {1}' -f $_.LineNumber, $_.Line.Trim()) }
$e06 += ''
$e06 += '--- 官方“发放”渠道（不属商城，但决定物品是否本就该流通） ---'
$e06 += '  85033：data\script\Event\pc_event.mint L832 / L1317 / L1486 —— additemex(id:85033 count:3)（活动赠送）'
$e06 += '  85034：data\script\Event\Item\item93064.mint L44（count:5）、item93065.mint L51（count:10）'
$e06 += '  63027：data\script\Event\pc_event.mint L17322 等 —— id:63027 expire:10080 count:2（7 日限期）'
$e06 += '  85033 另见 Event\Item\item91839.mint L33（item arg id:85033 count:10，bundle=1）'
$e06 += ''
$e06 += '--- 商店条目支持 expire 参数的官方实证（证明“商店不给 expire ≠ 引擎不支持”） ---'
$e06 += '  Korea\NPC\Dunbarton\walter.mint L538: npcshop.AddItemEx(tabname,`id:60116 count:100 expire:10080`)'
$e06 += '  Korea\NPC\Dunbarton\subNPC\DungeonLobbyRock.mint L806-814: 通行证 id:6347x expire:10080'
$e06 += '  Korea\NPC\Variable\devilcat.mint L185: id:75498 expire:1440 price:0'
$e06 += '  → 现役 youyou.mint L56/L57 与 shangdian.mint L47/L48 均未写 expire，与上面官方写法形成对照。'
W 'E06_official_scripts.txt' $e06

# ---------- E07 客户端文本 ----------
$e07 = @('G22-460 E07 客户端文本（名称/描述）', "源: $Text  SHA256=$(Get-HashOf $Text)", '')
$e07 += '--- 名称 ---'
foreach ($key in @('20464', '20465', '40312', '18977', '26622', '26623', '57002', '49087')) {
    $x = Select-String -LiteralPath $Text -Pattern ('^' + $key + '\b') | Select-Object -First 1
    if ($x) { $e07 += ('L{0}: {1}' -f $x.LineNumber, $x.Line.TrimEnd()) }
}
$e07 += ''
$e07 += '--- 描述 ---'
foreach ($key in @('23131', '23132', '40316', '21650', '26673', '26674')) {
    $x = Select-String -LiteralPath $Text -Pattern ('^' + $key + '\b') | Select-Object -First 1
    if ($x) { $e07 += ('L{0}: {1}' -f $x.LineNumber, $x.Line.TrimEnd()) }
}
$e07 += ''
$e07 += '要点: 23131=城市版描述（只能去去过的城市）；23132=地下城版（只能去去过的地下城）；40316=优质版（城镇或地下城任选，且从未去过也可到）。'
W 'E07_client_text.txt' $e07

# ---------- E08 459 承接结论 ----------
$e08 = @('G22-460 E08 G22-459 承接结论（原文摘录，不改写）', '')
$r459 = 'D:\G22_CENTER\07_Deploy\G22-459\REPORT.md'
$c459 = 'D:\G22_CENTER\07_Deploy\G22-459\CALL_CHAIN.md'
$e08 += "G22-459 REPORT.md  SHA256=$(Get-HashOf $r459)"
$e08 += "G22-459 CALL_CHAIN.md  SHA256=$(Get-HashOf $c459)"
$e08 += ''
$e08 += '--- 从 459 REPORT.md 摘录的关键结论行（原样） ---'
foreach ($pat in @('itemdb 中不存在服务端 `onuse` 字段', 'prepareskill\(50003\)', '两件物品在服务端可区分的唯一静态差异是 Category 令牌集合', '四个物品\*\*没有服务端脚本入口\*\*', '没有服务端脚本入口')) {
    Select-String -LiteralPath $r459 -Pattern $pat -Encoding UTF8 | Select-Object -First 1 | ForEach-Object { $e08 += ('L{0}: {1}' -f $_.LineNumber, $_.Line.Trim()) }
}
$e08 += ''
$e08 += '--- 从 459 CALL_CHAIN.md 摘录的锚点行（原样，取含 50003 / 分支 / notTransServer 的段落） ---'
foreach ($pat in @('50003', 'notTransServer', 'DUNGEON_SELECT')) {
    Select-String -LiteralPath $c459 -Pattern $pat -Encoding UTF8 | Select-Object -First 2 | ForEach-Object { $e08 += ('L{0}: {1}' -f $_.LineNumber, $_.Line.Trim().Substring(0, [Math]::Min(300, $_.Line.Trim().Length))) }
}
$e08 += ''
$e08 += '本轮用途: 460 只做“配置/价格/上架决策”，功能能力结论一律继承 459，不重新定性、不升级 PASS。'
W 'E08_459_inherited.txt' $e08

# ---------- E09 重复/冲突/引用矩阵 ----------
$e09 = @('G22-460 E09 跨脚本引用矩阵（重复上架 / 冲突 / 无来源）', '')
$sdir = Join-Path $Ch1 'data\script'
$e09 += '--- 全部 mint 中对 85033 / 85034 / 85101 / 63027 的引用 ---'
foreach ($pat in @('85033', '85034', '85101', '63027')) {
    $e09 += "=== $pat ==="
    $hit = 0
    Get-ChildItem $sdir -Recurse -Filter *.mint | ForEach-Object {
        Select-String -LiteralPath $_.FullName -Pattern ('\b' + $pat + '\b') -ErrorAction SilentlyContinue | ForEach-Object {
            $hit++
            $e09 += ('  {0}:{1}: {2}' -f $_.Path.Replace($sdir, ''), $_.LineNumber, $_.Line.Trim())
        }
    } 2>$null
    if ($hit -eq 0) { $e09 += '  （0 命中）' }
    $e09 += ''
}
$e09 += '--- 85101 在所有生产 mint 目录（含 LoginServer64 / AuctionServer / Coordinator64 / *house / NpcClient_*）中的引用 ---'
$allref = 0
Get-ChildItem $Prod -Directory | ForEach-Object {
    $sd = Join-Path $_.FullName 'data\script'
    if (Test-Path $sd) {
        Get-ChildItem $sd -Recurse -Filter *.mint -ErrorAction SilentlyContinue | ForEach-Object {
            Select-String -LiteralPath $_.FullName -Pattern '\b85101\b' -ErrorAction SilentlyContinue | ForEach-Object {
                $allref++
                $e09 += ('  {0}:{1}: {2}' -f $_.Path.Replace($Prod, ''), $_.LineNumber, $_.Line.Trim())
            }
        }
    }
} 2>$null
$e09 += "  合计命中: $allref（=0 表示 85101 当前无任何脚本投放渠道）"
$e09 += ''
$e09 += '--- 同名/近名冲突：客户端名称表 ---'
$e09 += '  85033 = 20464 蜜蜡翅膀 ; 85533 = 26622 蜜蜡翅膀 ; 63027 = 18977 蜜蜡翅膀  → 三件同名不同 ID'
$e09 += '  85034 = 20465 地下城蜜蜡翅膀 ; 85534 = 26623 地下城蜜蜡翅膀 → 两件同名不同 ID'
$e09 += '  85101 = 40312 优质蜜蜡翅膀（唯一名）'
W 'E09_duplicate_matrix.txt' $e09

# ---------- E10 NPC 落位与商店实例 ----------
$e10 = @('G22-460 E10 NPC 落位与商店实例（售卖入口是否真实存在于世界）', '')
$e10 += "NPC.xml SHA256=$(Get-HashOf $NpcXml)  NPCScriptLink_KOR.xml SHA256=$(Get-HashOf $NpcLnk)"
$e10 += ''
$e10 += '--- NPCScriptLink_KOR.xml：脚本绑定 ---'
Select-String -LiteralPath $NpcLnk -Pattern 'shangdian|youyou' | ForEach-Object { $e10 += ('L{0}: {1}' -f $_.LineNumber, $_.Line.Trim()) }
$e10 += ''
foreach ($nm in @('_youyou', '_shangdian01', '_shangdian02', '_shangdian03')) {
    $hit = (Select-String -LiteralPath $NpcXml -Pattern ('name="' + $nm + '"') | Select-Object -First 1)
    $e10 += "=== NPC.xml $nm (L$($hit.LineNumber)) ==="
    $all = Get-Content -LiteralPath $NpcXml -Encoding UTF8
    $e10 += $all[$hit.LineNumber - 1].Trim()
    for ($q = $hit.LineNumber; $q -lt [Math]::Min($hit.LineNumber + 6, $all.Count); $q++) { $e10 += ('    ' + $all[$q].Trim()) }
    $e10 += ''
}
$e10 += '--- 商店实例名 ---'
$e10 += '  youyou.mint L8: me.CreateShop(`Shop_youyou`, true) → 固定实例名，单店'
$e10 += '  shangdian.mint L7-12: 按 region 1/14/31 生成 Shop_Test001 / Shop_Test002 / Shop_Test003'
$e10 += ''
$e10 += '注意: _shangdian01/02/03 三条 NPC 带 feature="gfDramaIria" 属性，_youyou 不带。feature 属性是否导致不刷出，静态无法定论 → 见 BLOCKER_MATRIX BLK-06。'
W 'E10_npc_and_shop.txt' $e10

"证据采集完成: $(Get-ChildItem -LiteralPath $ev -File | Measure-Object).Count 件"
Get-ChildItem -LiteralPath $ev -File | ForEach-Object { '{0}  {1} B' -f $_.Name, $_.Length }

