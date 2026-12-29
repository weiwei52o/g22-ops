# G22-455 / collect_evidence.ps1
# 只读采集：环境边界、NPC 外观/名称键、@enter 残留、脚本来源与哈希、服务状态。
param(
    [string]$Prod = 'D:\G22_CENTER\01_Server\Production',
    [string]$Client = 'D:\G22_CENTER\02_Client\Client',
    [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-455\evidence'
)
$ErrorActionPreference = 'Stop'
$nl = "`r`n"

function W([string]$name, [string[]]$lines) {
    $p = Join-Path $OutDir $name
    [IO.File]::WriteAllText($p, (($lines -join $nl) + $nl), (New-Object Text.UTF8Encoding($false)))
    Write-Output ("WROTE " + $name + " lines=" + $lines.Count)
}
function Sha([string]$p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { 'MISSING' } }

$ch1 = Join-Path $Prod 'GameServer64_ch1'
$db = Join-Path $ch1 'data\db'
$scr = Join-Path $ch1 'data\script'
$youyou = Join-Path $scr 'Zhengzong\enternpc\youyou.mint'
$shangdian = Join-Path $scr 'Zhengzong\shangdian.mint'

# ---------- E01 环境与边界 ----------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB' }
$ports = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 11000,11001,11002,11020,11021,21000,21001,12000,12001 }
$e01 = @(
    'G22-455 执行环境与边界（只读取证）',
    ('生成时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')),
    ('主机: ' + $env:COMPUTERNAME + '  用户: ' + $env:USERNAME),
    ('PowerShell: ' + $PSVersionTable.PSVersion.ToString()),
    ('IsInRole(Administrator) = ' + $isAdmin),
    ('生产根: ' + $Prod),
    '',
    '[本轮动作边界]',
    '  未执行任何 .bat；未启动/停止任何服务；未写入生产目录；未改 ACL；未改数据库；',
    '  未触碰账号 1111 / 123123；未启动天翼云盘；未改 Git 历史、未移动既有 tag。',
    '',
    '[服务进程]',
    $(if ($procs) { ($procs | ForEach-Object { '  PID=' + $_.Id + ' ' + $_.ProcessName }) -join $nl } else { '  NO_SERVER_PROCESS（无 GameServer/Coordinator/LoginServer/NpcClient/Auction/XMLDB 进程）' }),
    '',
    '[监听端口 11000/11001/11002/11020/11021/21000/21001/12000/12001]',
    $(if ($ports) { ($ports | ForEach-Object { '  ' + $_.LocalAddress + ':' + $_.LocalPort }) -join $nl } else { '  NONE_LISTENING' })
)
W 'E01_env_boundary.txt' $e01

# ---------- E08 现役 youyou.mint 全文 ----------
$t = [IO.File]::ReadAllText($youyou, [Text.Encoding]::Unicode)
$lines = $t -split "`r`n"
$dump = @('现役 youyou.mint: ' + $youyou, 'size=' + (Get-Item -LiteralPath $youyou).Length + '  mtime=' + (Get-Item -LiteralPath $youyou).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + '  sha256=' + (Sha $youyou), '')
for ($i = 0; $i -lt $lines.Count; $i++) { $dump += ('{0,4}: {1}' -f ($i + 1), $lines[$i]) }
W 'E08_youyou_mint_dump.txt' $dump

# ---------- E09 历史原版（含 @enter） ----------
$orig = 'D:\G22_CENTER\03_Project_Memory\_backups\20261223_125918\youyou.mint'
$o = @('历史备份（改造前原版，含「进入回忆」入口）: ' + $orig)
if (Test-Path -LiteralPath $orig) {
    $o += 'size=' + (Get-Item -LiteralPath $orig).Length + '  mtime=' + (Get-Item -LiteralPath $orig).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + '  sha256=' + (Sha $orig)
    $o += ''
    $ol = ([IO.File]::ReadAllText($orig, [Text.Encoding]::Unicode)) -split "`r`n"
    for ($i = 0; $i -lt $ol.Count; $i++) { $o += ('{0,4}: {1}' -f ($i + 1), $ol[$i]) }
} else { $o += 'MISSING' }
W 'E09_youyou_original_1512B.txt' $o

# ---------- E10 @enter / Move 残留 ----------
$cur = $lines
$resLines = @('「进入回忆」入口残留核查', '')
$resLines += '[现役 youyou.mint]'
$mEnter = @($cur | Select-String -Pattern '@enter' -SimpleMatch)
$mMove = @($cur | Where-Object { $_ -match 'player\.Move\(' })
$mBtnEnter = @($cur | Where-Object { $_ -match "title='进入回忆'" })
$resLines += '  @enter 命中 = ' + $mEnter.Count
$resLines += '  player.Move( 命中 = ' + $mMove.Count
$resLines += "  title='进入回忆' 命中 = " + $mBtnEnter.Count
$resLines += '  按钮清单（OnTalk 内 title= 取值）:'
$cur | Where-Object { $_ -match "title='" } | ForEach-Object { $m = [regex]::Matches($_, "title='([^']+)'"); foreach ($x in $m) { $resLines += '    title=' + $x.Groups[1].Value + '  <=  ' + $_.Trim() } }
$resLines += ''
$resLines += '[历史原版（E09）对照]'
if (Test-Path -LiteralPath $orig) {
    $ol2 = ([IO.File]::ReadAllText($orig, [Text.Encoding]::Unicode)) -split "`r`n"
    foreach ($x in @($ol2 | Select-String -Pattern '@enter', 'player.Move(' -SimpleMatch)) { $resLines += '  ' + $x.Line.Trim() }
}
$resLines += ''
$resLines += '[其它 Zhengzong 脚本中的 @enter（不作为本 NPC 残留，仅登记）]'
$other = Get-ChildItem -LiteralPath (Join-Path $scr 'Zhengzong') -Recurse -File -Filter *.mint -ErrorAction SilentlyContinue |
Where-Object { $_.FullName -ne $youyou } |
ForEach-Object { $m = Select-String -LiteralPath $_.FullName -Pattern '@enter' -SimpleMatch -ErrorAction SilentlyContinue; if ($m) { '  ' + $_.FullName + ' hits=' + $m.Count } }
if ($other) { $resLines += $other } else { $resLines += '  none' }
W 'E10_enter_residue.txt' $resLines

# ---------- E11 NPC 外观与名称键 ----------
$npcLines = [IO.File]::ReadAllLines((Join-Path $db 'NPC.xml'), [Text.Encoding]::Unicode)
$ap = @('幽幽 NPC 外观与名称键取证', '')
foreach ($nm in @('_youyou', '_wushi', '_xinshou', '_shangdian01', '_shangdian02', '_shangdian03')) {
    for ($i = 0; $i -lt $npcLines.Count; $i++) {
        if ($npcLines[$i] -match ('<npc name="' + [regex]::Escape($nm) + '"')) {
            $ap += '==== ' + $nm + '  (NPC.xml L' + ($i + 1) + ')'
            for ($j = $i; $j -lt [Math]::Min($i + 14, $npcLines.Count); $j++) { $ap += ('  {0,6}: {1}' -f ($j + 1), $npcLines[$j].Trim()) }
            break
        }
    }
}
$ap += ''
$ap += '==== NpcInfo.xml 关键行'
foreach ($id in @('7300', '7301', '7302', '7303', '7348')) {
    $ln = Select-String -LiteralPath (Join-Path $db 'NpcInfo.xml') -Pattern ('NpcInfo ID="' + $id + '"') -Encoding utf8
    foreach ($x in $ln) { $ap += ('  L{0}: {1}' -f $x.LineNumber, $x.Line.Trim()) }
}
$ap += ''
$ap += '==== Race 10001（_youyou 使用的 race）'
$raceLine = (Select-String -LiteralPath (Join-Path $db 'Race.xml') -Pattern 'Race ID="10001"' -Encoding utf8).Line
foreach ($k in @('Race ID="[^"]*"', 'ClassName="[^"]*"', 'Gender="\d"', 'Appearance="\d"', 'DefaultMesh="[^"]*"', 'Framework="[^"]*"', 'StringID="[^"]*"', 'Equipment="\w+"', 'EquipmentVisible="\w+"')) {
    $m = [regex]::Match($raceLine, $k); $ap += '  ' + $m.Value
}
$ap += ''
$ap += '==== 娜儿（Nao）race 全集'
foreach ($x in (Select-String -LiteralPath (Join-Path $db 'Race.xml') -Pattern 'ClassName="Nao_[^"]*"' -Encoding utf8)) {
    $m = [regex]::Match($x.Line, 'Race ID="(\d+)" ClassName="([^"]*)"'); $ap += ('  ID=' + $m.Groups[1].Value + '  ' + $m.Groups[2].Value)
}
$ap += ''
$ap += '==== _youyou 三件外观道具（itemdb）'
foreach ($id in @('2200418', '2400190', '2120300')) {
    $l = (Select-String -LiteralPath (Join-Path $db 'itemdb.xml') -Pattern ('ID="' + $id + '"') -Encoding utf8).Line
    $k = [regex]::Match($l, 'Text_Name1="_LT\[([^\]]+)\]"')
    $n0 = [regex]::Match($l, 'Text_Name0="([^"]*)"')
    $keyTxt = $(if ($k.Success) { $k.Groups[1].Value } else { '(无 Text_Name1)' })
    $ap += ('  ' + $id + '  key=' + $keyTxt + '  name0=' + $n0.Groups[1].Value)
}
$ap += ''
$ap += '==== 客户端 npcinfo.china.txt（' + (Join-Path $Client 'data\local\xml\npcinfo.china.txt') + '）'
$np = Join-Path $Client 'data\local\xml\npcinfo.china.txt'
if (Test-Path -LiteralPath $np) {
    $ap += '  size=' + (Get-Item -LiteralPath $np).Length + '  sha256=' + (Sha $np)
    foreach ($x in (Select-String -LiteralPath $np -Pattern '^10033\t', '^10034\t', '^469\t' -Encoding utf8)) { $ap += ('  L{0}: {1}' -f $x.LineNumber, $x.Line.Trim()) }
    $hitYou = Select-String -LiteralPath $np -Pattern '幽幽' -Encoding utf8
    $ap += '  「幽幽」在该表命中数 = ' + $(if ($hitYou) { @($hitYou).Count } else { 0 })
} else { $ap += '  MISSING' }
$ap += ''
$ap += '==== 名称字面量风险评估'
$ap += '  7348 的 LocalName 为字面量「幽幽」；引用文档：docs\G22-322B（把 7348 列为“已生效实例”）；'
$ap += '  同时 docs\G22-322\知识_洛奇pack等长原地补丁与本地化名称表.md §5 记载“字面量中文不会被客户端解析、会回落到该 NPC 默认名（本轮表现为娜儿）”。'
$ap += '  两种口径冲突 → 实机显示必须以截图判定（本轮 NOT TESTED）。'
W 'E11_npc_appearance.txt' $ap

# ---------- E12 商店实现与脚本来源 ----------
$s12 = @('幽幽商店实现与 shangdian.mint 来源核查', '')
$s12 += '[shangdian.mint 所有现役副本]'
foreach ($p in (Get-ChildItem -LiteralPath $Prod -Recurse -File -Force -Filter 'shangdian.mint' -ErrorAction SilentlyContinue)) {
    $c = @(Select-String -LiteralPath $p.FullName -Pattern 'AddItemEx' -AllMatches).Count
    $s12 += ('  ' + $p.FullName + '  size=' + $p.Length + '  mtime=' + $p.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + '  sha256=' + (Sha $p.FullName) + '  AddItemEx_occurrences=' + $c)
}
$s12 += ''
$s12 += '[youyou.mint 所有副本]'
foreach ($p in (Get-ChildItem -LiteralPath $Prod -Recurse -File -Force -Filter 'youyou.mint' -ErrorAction SilentlyContinue)) {
    $s12 += ('  ' + $p.FullName + '  size=' + $p.Length + '  mtime=' + $p.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + '  sha256=' + (Sha $p.FullName))
}
$s12 += ''
$s12 += '[NPCScriptLink_KOR.xml 绑定]'
foreach ($x in (Select-String -LiteralPath (Join-Path $db 'NPCScriptLink_KOR.xml') -Pattern 'shangdian', 'youyou' -SimpleMatch -Encoding utf8)) { $s12 += ('  L{0}: {1}' -f $x.LineNumber, $x.Line.Trim()) }
$s12 += ''
$s12 += '[data\db 下是否存在 Shop_youyou / Shop_Test 静态条目（证明商店纯脚本实现）]'
$hit = Get-ChildItem -LiteralPath $db -Recurse -File -Force -Include *.xml -ErrorAction SilentlyContinue |
ForEach-Object { $m = Select-String -LiteralPath $_.FullName -Pattern 'Shop_youyou', 'Shop_Test' -SimpleMatch -ErrorAction SilentlyContinue; if ($m) { '  ' + $_.FullName + ' hits=' + $m.Count } }
if ($hit) { $s12 += $hit } else { $s12 += '  none（0 命中）' }
$s12 += ''
$s12 += '[商店 API 与货币通道（静态）]'
$s12 += '  CreateShop(`Shop_youyou`, true) 于 OnLogin；AddTab ×4；AddItemEx 仅 id/count/price 三参数；OpenNPCShop(me) 于 @shop 分支。'
$s12 += '  无 stock/limit/currency 字段 → 无限库存、无购买次数限制；价格一律按金币 price 结算（「[3]内文点卷」只是 tab 名，不是点券扣款通道）。'
$s12 += '  参考：docs\G22-273（“AddItemEx 仅 3 个参数，货币全部为金币”）。'
W 'E12_script_source.txt' $s12

# ---------- E13 涉及文件哈希 ----------
$files = @(
    $youyou,
    (Join-Path $Prod 'GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'),
    $shangdian,
    (Join-Path $Prod 'GameServer64_house\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'Coordinator64\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'AuctionServer\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'LoginServer64\data\script\Zhengzong\shangdian.mint'),
    (Join-Path $Prod 'LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint'),
    (Join-Path $db 'NPC.xml'),
    (Join-Path $Prod 'GameServer64_house\data\db\NPC.xml'),
    (Join-Path $db 'NpcInfo.xml'),
    (Join-Path $db 'NPCScriptLink_KOR.xml'),
    (Join-Path $db 'itemdb.xml'),
    (Join-Path $Prod '_master\updates\data\local\xml\ItemDB.china.txt'),
    (Join-Path $Client 'data\local\xml\ItemDB.china.txt'),
    $np
)
$h13 = @('G22-455 涉及文件哈希清单', '')
foreach ($p in $files) {
    if (Test-Path -LiteralPath $p) {
        $i = Get-Item -LiteralPath $p
        $h13 += ('{0}`tsize={1}`tmtime={2}`tsha256={3}' -f $p, $i.Length, $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), (Sha $p))
    } else { $h13 += ('{0}`tMISSING' -f $p) }
}
W 'E13_files_hashes.txt' $h13
