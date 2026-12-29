# G22-457 / check.ps1  (脚本 2/3：交付完整性门禁)
# 只做只读核对：文件齐全、SHA256SUMS 全匹配、关键证据断言成立、Production 与客户端 pack 零变化。
# 不写 Production、不启停服务、不跑 BAT、不建测试服。
# 退出码：0 = 全部 PASS；非 0 = FAIL 条数。
param(
    [string]$Root = (Split-Path $PSScriptRoot -Parent)
)
$ErrorActionPreference = 'Stop'
$Root = [IO.Path]::GetFullPath($Root)
$Ev   = Join-Path $Root 'evidence'
$fail = 0; $pass = 0; $skip = 0
function Ok([string]$n, [bool]$cond, [string]$detail = '') {
    if ($cond) { $script:pass++; "PASS  $n" + $(if ($detail) { "  [$detail]" } else { '' }) }
    else       { $script:fail++; "FAIL  $n" + $(if ($detail) { "  [$detail]" } else { '' }) }
}
function Na([string]$n, [string]$why) { $script:skip++; "NOT TESTED  $n  [$why]" }
function SH([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function ReadTxt([string]$p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }

"G22-457 CHECK — 开始 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"ROOT = $Root"
"PWsh = $($PSVersionTable.PSVersion)"

# ---- 1 文档齐全（10 份）----
"--- 1 交付文档 ---"
$docs = @('REPORT.md','KNOWLEDGE_UPDATE.md','LEDGER_UPDATE.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt','ROLLBACK.md','CHECK.log','ITEM_40000019_AUDIT.md','NAME_MAPPING.csv','B_EVIDENCE_MANIFEST.csv')
foreach ($d in $docs) { Ok ("文档存在: $d") (Test-Path -LiteralPath (Join-Path $Root $d)) }

# ---- 2 13 件证据 + 3 支脚本 ----
"--- 2 证据与脚本 ---"
$evList = @('E01_environment.txt','E02_git_baseline.txt','E03_mem_baseline.txt','E04_mint_current_hash.txt','E05_backup_456_manifest.txt','E06_mint_additemex_count.txt','E07_shop_40000019_source.txt','E08_itemdb_40000019_node.txt','E09_itemdb_copies_identical.txt','E10_gfx1_item_book_001_i.txt','E11_gfx2_item_checkbook_03.txt','E12_pack470_sq00443_probe.txt','E13_name_texts.txt')
foreach ($e in $evList) { Ok ("证据存在: $e") (Test-Path -LiteralPath (Join-Path $Ev $e)) }
foreach ($s in @('collect_evidence.ps1','check.ps1','selfcheck.ps1')) { Ok ("脚本存在: $s") (Test-Path -LiteralPath (Join-Path $PSScriptRoot $s)) }
$evCount = @(Get-ChildItem -LiteralPath $Ev -File).Count
Ok ("证据件数 = 13（实际 $evCount）") ($evCount -eq 13)
$scCount = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.ps1').Count
Ok ("脚本支数 = 3（实际 $scCount）") ($scCount -eq 3)

# ---- 3 SHA256SUMS 全匹配 ----
"--- 3 SHA256SUMS 校验 ---"
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
Ok 'SHA256SUMS.txt 存在' (Test-Path -LiteralPath $sumFile)
if (Test-Path -LiteralPath $sumFile) {
    $rows = @(Get-Content -LiteralPath $sumFile -Encoding UTF8 | Where-Object { $_ -match '^[0-9A-Fa-f]{64}\s+' })
    Ok ("SHA256SUMS 条目数 = 24（实际 $($rows.Count)）") ($rows.Count -eq 24)
    $bad = @()
    foreach ($r in $rows) {
        $h = ($r -split '\s+')[0]; $rel = ($r -split '\s+',2)[1].Trim()
        $p = Join-Path $Root $rel
        if (-not (Test-Path -LiteralPath $p)) { $bad += "MISSING:$rel"; continue }
        if ((SH $p) -ne $h.ToUpper()) { $bad += "MISMATCH:$rel" }
    }
    Ok "SHA256SUMS 全部匹配" ($bad.Count -eq 0) (($bad | Select-Object -First 3) -join ';')
}

# ---- 4 关键证据断言（B 包否证链）----
"--- 4 关键证据断言 ---"
$e8 = ReadTxt (Join-Path $Ev 'E08_itemdb_40000019_node.txt')
Ok 'E08: Text_Name1 = _LT[xml.itemdb.sq00443]' ($e8 -match 'Text_Name1="_LT\[xml\.itemdb\.sq00443\]"')
Ok 'E08: Text_Name0 = Skill Rank F Activation Coin' ($e8 -match 'Text_Name0="Skill Rank F Activation Coin"')
Ok 'E08: 节点唯一（NODE_HITS = 1）' ($e8 -match 'NODE_HITS = 1')
$e13 = ReadTxt (Join-Path $Ev 'E13_name_texts.txt')
Ok 'E13: sq00443 文本为「全技能F级印章」' ($e13 -match 'sq00443\s+全技能F级印章')
Ok 'E13: sq00456 为激活描述（萌新接待员）' ($e13 -match 'sq00456\s+交给\[萌新接待员\]NPC可以激活对应技能等级')
Ok 'E13: 蜜蜡翅膀存在独立数字键条目' ($e13 -match '1164\s+蜜蜡翅膀')
$e12 = ReadTxt (Join-Path $Ev 'E12_pack470_sq00443_probe.txt')
Ok 'E12: 470 包内 sq00443 命中 L96105' ($e12 -match 'L96105: sq00443')
Ok 'E12: 470 包 SHA256 = 126FE3C8…F016A（包未被改动）' ($e12 -match '126FE3C8E0140FF3D083E7551ED38B8BC0E3192903F17A66D6BBCADEF1FF016A')
$e9 = ReadTxt (Join-Path $Ev 'E09_itemdb_copies_identical.txt')
Ok 'E09: 八份副本节点文本全一致' ((@($e9 -split "`r?`n" | Where-Object { $_ -match 'NODE_EQUALS_REF = True' }).Count) -eq 8)
Ok 'E09: 每份副本 ID 计数为 1（无重复 ID）' ((@($e9 -split "`r?`n" | Where-Object { $_ -match 'NODE_COUNT = 1$' }).Count) -eq 8)
$e6 = ReadTxt (Join-Path $Ev 'E06_mint_additemex_count.txt')
Ok 'E06: 现役 AddItemEx = 75 条' ($e6 -match 'ADDITEMEX_COUNT = 75')
Ok 'E06: 现役 AddTab = 4 条' ($e6 -match 'ADDTAB_COUNT = 4')
Ok 'E06: 现役 youyou.mint 未收录 40000019（0 命中）' ($e6 -match 'ADDITEMEX_40000019_HITS = 0')
$e7 = ReadTxt (Join-Path $Ev 'E07_shop_40000019_source.txt')
Ok 'E07: 源 shangdian.mint L46 有 40000019（count:1 price:100000，注释 //蜜蜡翅膀）' ($e7 -match 'SOURCE L46:.*id:40000019 count:1 price:100000.*蜜蜡翅膀')
Ok 'E07: 现役 40000019 命中 0' ($e7 -match 'ACTIVE_40000019_HITS = 0')
foreach ($t in @(@('E10_gfx1_item_book_001_i.txt','gfx\char\item\mesh\item_book_001_i.pmg'), @('E11_gfx2_item_checkbook_03.txt','gfx\image2\inven\item\item_checkbook_03.dds'))) {
    $c = ReadTxt (Join-Path $Ev $t[0])
    Ok ("{0}: 当前 pack 内 FOUND {1}" -f $t[0].Split('_')[0], $t[1]) (($c -match [regex]::Escape($t[1])) -and ($c -match 'RESULT = FOUND'))
}

# ---- 5 Production 与客户端零变化 ----
"--- 5 生产与客户端零变化 ---"
$mintCh1 = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$mintHouse = 'D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'
$expectMint = '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF'
Ok 'youyou.mint(ch1) 仍为 91377D44…62FEF/13,880 B' (((SH $mintCh1) -eq $expectMint) -and ((Get-Item -LiteralPath $mintCh1).Length -eq 13880))
Ok 'youyou.mint(house) 仍为 91377D44…62FEF/13,880 B' (((SH $mintHouse) -eq $expectMint) -and ((Get-Item -LiteralPath $mintHouse).Length -eq 13880))
$itemdb = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml'
Ok 'itemdb.xml(ch1) 前 12 位 = 94B0E7FCA750（未改）' ((SH $itemdb).Substring(0,12) -eq '94B0E7FCA750')
$p470 = 'D:\G22_CENTER\02_Client\Client\package\470_SQ.pack'
Ok '470_SQ.pack 大小 = 433,536,262（未改）' ((Get-Item -LiteralPath $p470).Length -eq 433536262)
Ok 'gfx1_SQ.pack 大小 = 3,676,964,215（未改）' ((Get-Item -LiteralPath 'D:\G22_CENTER\02_Client\Client\package\gfx1_SQ.pack').Length -eq 3676964215)
Ok 'gfx2_SQ.pack 大小 = 1,397,780,876（未改）' ((Get-Item -LiteralPath 'D:\G22_CENTER\02_Client\Client\package\gfx2_SQ.pack').Length -eq 1397780876)
Ok 'Production 目录不是 Git 仓库（未 git init）' (-not (Test-Path -LiteralPath 'D:\G22_CENTER\01_Server\Production\.git'))
$newshop = Get-Item -LiteralPath 'D:\g22\_newshop\server' -Force -ErrorAction SilentlyContinue
Ok 'D:\g22\_newshop\server 仍为 Junction → Production' ($newshop -and $newshop.LinkType -eq 'Junction')

# ---- 6 台账登记（A 包落地结果）----
"--- 6 台账登记 ---"
$events = 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl'
$evt = @(Get-Content -LiteralPath $events -Encoding UTF8 | Where-Object { $_ -match 'CHG-20261229-001|FAIL-20261229-001|TEST-20261229-001' })
Ok '事件流含 CHG/FAIL/TEST-20261229-001 三条' ($evt.Count -eq 3)
Ok 'CHG-20261229-001 携带 G22-456 任务号' ((@($evt | Where-Object { $_ -match 'CHG-20261229-001' -and $_ -match 'G22-456' }).Count) -eq 1)
$hashJson = ReadTxt 'D:\G22_CENTER\03_Project_Memory\_registry\hashes.json'
$shaNew = '91377d4481a0b67b2f1cea844562a4d73d52fa7d58b77e4793aa6660b8962fef'
$shaCnt = @([regex]::Matches($hashJson, $shaNew)).Count
Ok 'hashes.json 已把两条 mint 登记为新哈希（计数 2）' (($shaCnt -eq 2) -and ($hashJson -match 'youyou\.mint')) "计数 $shaCnt"

# ---- 7 未测试项如实标注 ----
"--- 7 口径纪律 ---"
Na '游戏内购买与点券扣除' '本轮只读，不上架不实测'
Na '商城界面名称/图标实机呈现' '本轮只读，未进游戏'
Na '服务启停与登录可用性' '禁止启停服务'
Na 'BAT 执行与备份部署' '禁止执行 BAT'
$rep = ReadTxt (Join-Path $Root 'REPORT.md')
Ok 'REPORT.md 未把实机项写成 PASS' (-not ($rep -match '游戏内购买.*PASS'))
Ok 'REPORT.md 含 NOT TESTED 明示' ($rep -match 'NOT TESTED')

"--- 汇总 ---"
"PASS = $pass  FAIL = $fail  NOT TESTED = $skip"
"G22-457 CHECK — 结束 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
exit $fail
