# G22-460 证据/产物清单生成（EVIDENCE_MANIFEST.csv）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460')
$ErrorActionPreference = 'Stop'

$rows = @()
function Add($id, $rel, $source, $note) {
    $full = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $full)) { throw "清单项缺失: $rel" }
    $script:rows += [pscustomobject]@{
        id     = $id
        path   = $full
        sha256 = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
        source = $source
        note   = $note
    }
}

$ev = 'evidence'
Add 'E01' "$ev\E01_env_and_hashes.txt"        '本机只读采集' '环境、关键件与二进制哈希基线'
Add 'E02' "$ev\E02_itemdb_nodes.txt"          'Production itemdb 只读' '85033/85034/85101/63027 节点原文与摘要'
Add 'E03' "$ev\E03_baseline_compare.txt"      '三基线只读' 'ch1 / 2025原版 / G20母本 四件对照'
Add 'E04' "$ev\E04_shop_entries.txt"          'youyou.mint + shangdian.mint 只读' '75/62 条条目、重复检查、40000019 真身'
Add 'E05' "$ev\E05_price_matrix.txt"          'itemdb + youyou.mint 只读' 'warp 家族 86 ID 价格分布与全店校准'
Add 'E06' "$ev\E06_official_scripts.txt"      '官方 NPC 脚本只读' 'pierrick 注释块、63736/expire 实证、发放渠道'
Add 'E07' "$ev\E07_client_text.txt"           '客户端 ItemDB.china.txt 只读' '名称与描述文本'
Add 'E08' "$ev\E08_459_inherited.txt"         'G22-459 交付只读' '功能结论原文摘录（不改写）'
Add 'E09' "$ev\E09_duplicate_matrix.txt"      '全生产 mint 只读' '85033/85034/85101/63027 交叉引用与同名冲突'
Add 'E10' "$ev\E10_npc_and_shop.txt"          'NPC.xml + NPCScriptLink_KOR.xml 只读' '四个 NPC 落位与商店实例名'

Add 'S01' 'scripts\collect_evidence.ps1' '本任务产物' '证据采集脚本（可重跑）'
Add 'S02' 'scripts\check.ps1'            '本任务产物' '门禁自检 31 项'
Add 'S03' 'scripts\selfcheck.ps1'        '本任务产物' '交付自检 10 项'
Add 'S04' 'scripts\run_check.ps1'        '本任务产物' '迭代执行 + 写 CHECK.log + 刷清单'
Add 'S05' 'scripts\make_manifest.ps1'    '本任务产物' '证据/产物清单生成'

Add 'D01' 'REPORT.md'           '本任务产物' '调查结论与推荐方案'
Add 'D02' 'ITEM_COMPARISON.md'  '本任务产物' '三件商品及同类对照'
Add 'D03' 'BLOCKER_MATRIX.md'   '本任务产物' 'BLK-01..BLK-12'
Add 'D04' 'ROLLBACK.md'         '本任务产物' '只读任务，无生产回滚 + 产物清理'
# 清单自身与 SHA256SUMS.txt 由 SHA256SUMS.txt 覆盖，不做自哈希（避免循环依赖）

$csv = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
$rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
"EVIDENCE_MANIFEST.csv 已生成: $($rows.Count) 行"
$rows | ForEach-Object { '{0}  {1,10}  {2}' -f $_.id, (Get-Item -LiteralPath $_.path).Length, $_.note }
