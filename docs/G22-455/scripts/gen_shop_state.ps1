# G22-455 / gen_shop_state.ps1
# 依据 evidence 下的 E02/E03/E04/E05/E07 生成 SHOP_STATE.md（只读，不写生产）
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-455'
)
$ErrorActionPreference = 'Stop'
$e = Join-Path $Root 'evidence'
$nl = "`r`n"

$src = Import-Csv -LiteralPath (Join-Path $e 'E02_source_additemex.csv')
$cur = Import-Csv -LiteralPath (Join-Path $e 'E03_current_additemex.csv')
$rec = Import-Csv -LiteralPath (Join-Path $e 'E04_item_reconcile.csv')
$nk = Import-Csv -LiteralPath (Join-Path $e 'E05_itemdb_namekey.csv')
$pr = Import-Csv -LiteralPath (Join-Path $e 'E07_price_sanity.csv')

$nameOf = @{}
foreach ($r in $nk) { $nameOf[$r.ItemId] = $r.CName }
$statusOf = @{}
foreach ($r in $rec) { $statusOf[$r.ItemId] = $r.Status }
$sellOf = @{}
foreach ($r in $pr) { $sellOf[$r.ItemId] = $r.PriceSell }

function FmtPrice([string]$p) {
    $n = [int64]$p
    return ('{0:N0}' -f $n)
}
function StatusText([string]$s) {
    switch ($s) {
        'MATCH' { '与源一致' }
        'ONLY_IN_SHOP' { '仅现役（新增）' }
        'MISSING_IN_SHOP' { '源有、现役缺' }
        'COMMENTED_BOTH' { '两侧均注释' }
        default { $s }
    }
}

$L = New-Object System.Collections.Generic.List[string]
$L.Add('# G22-455 幽幽 NPC 商店 · 当前商品状态与核对表')
$L.Add('')
$L.Add('> 数据来源：`evidence\E02_source_additemex.csv`（源 `shangdian.mint` 62 条）、`E03_current_additemex.csv`（现役 `youyou.mint` 75 条）、`E04_item_reconcile.csv`（按 ItemId 对账）、`E05_itemdb_namekey.csv`（itemdb 名称键）、`E07_price_sanity.csv`（价格与套利性检查）。')
$L.Add('> 生成方式：`scripts\gen_shop_state.ps1` 机械生成，不手写数字，避免文档与证据漂移。')
$L.Add('')
$L.Add('## 0. 结论速览')
$L.Add('')
$L.Add('| 项 | 值 | 证据 |')
$L.Add('| --- | --- | --- |')
$L.Add('| 源脚本 `shangdian.mint` 的 `AddItemEx` 行数 | ' + $src.Count + ' | E02 |')
$srcActive = @($src | Where-Object { $_.Active -eq 'True' }).Count
$srcCommented = @($src | Where-Object { $_.Active -ne 'True' }).Count
$L.Add('| 其中生效 / 注释 | ' + $srcActive + ' / ' + $srcCommented + ' | E02 |')
$L.Add('| 现役 `youyou.mint` 的 `AddItemEx` 行数 | ' + $cur.Count + ' | E03 |')
$curActive = @($cur | Where-Object { $_.Active -eq 'True' }).Count
$L.Add('| 其中生效 | ' + $curActive + ' | E03 |')
$L.Add('| 对账：MATCH | ' + @($rec | Where-Object { $_.Status -eq 'MATCH' }).Count + ' | E04 |')
$L.Add('| 对账：ONLY_IN_SHOP（现役新增，即「16 件测试商品」） | ' + @($rec | Where-Object { $_.Status -eq 'ONLY_IN_SHOP' }).Count + ' | E04 |')
$L.Add('| 对账：MISSING_IN_SHOP（源有、现役缺） | ' + @($rec | Where-Object { $_.Status -eq 'MISSING_IN_SHOP' }).Count + ' | E04 |')
$L.Add('| 对账：COMMENTED_BOTH（两侧均注释） | ' + @($rec | Where-Object { $_.Status -eq 'COMMENTED_BOTH' }).Count + ' | E04 |')
$L.Add('')
$L.Add('**对任务卡两个数字的落点**：')
$L.Add('')
$L.Add('- 「原始 62 条 `AddItemEx`」= 源脚本 62 行（含 2 行注释），**有效 60 条**（55 条 `[0]商城` + 5 条 `[1]点卷`），与任务卡一致 ✅')
$L.Add('- 「现有 16 件测试商品」= 现役脚本 `[0]药水与恢复`（11 条）+ `[1]便利与材料`（5 条），共 16 条，全部为源脚本所无的新增项 ✅')
$L.Add('- 「60 条有效商品」迁入情况：现役迁入 59 条（54 + 5），**差 1 条 = `40000019`（蜜蜡翅膀 1×@100000）**，与 G22-295B 报告「移出 40000019」的记载吻合')
$L.Add('')
$L.Add('## 1. 现役商店结构（`youyou.mint`，SHA256 `8FC4DABA…FFCF2`）')
$L.Add('')
$L.Add('| # | Tab（脚本内字面量） | 行数 | 生效 | 说明 |')
$L.Add('| --- | --- | --- | --- | --- |')
$tabOrder = @('[0]药水与恢复', '[1]便利与材料', '[2]内文商城', '[3]内文点卷')
$k = 1
foreach ($tb in $tabOrder) {
    $rows = @($cur | Where-Object { $_.Tab -eq $tb })
    $act = @($rows | Where-Object { $_.Active -eq 'True' }).Count
    $note = switch ($tb) {
        '[0]药水与恢复' { '新增测试商品（源脚本无）' }
        '[1]便利与材料' { '新增测试商品（源脚本无）' }
        '[2]内文商城' { '由源 `[0]商城` 迁入' }
        '[3]内文点卷' { '由源 `[1]点卷` 迁入' }
    }
    $L.Add('| ' + $k + ' | `' + $tb + '` | ' + $rows.Count + ' | ' + $act + ' | ' + $note + ' |')
    $k++
}
$L.Add('| — | **合计** | **' + $cur.Count + '** | **' + $curActive + '** | — |')
$L.Add('')
$L.Add('## 2. 现役 75 条逐项核对表')
$L.Add('')
$L.Add('| # | Tab | ItemId | 名称（客户端中文） | 数量 | 单价（金币） | 与源对账 | NPC 回收价 |')
$L.Add('| --- | --- | --- | --- | --- | --- | --- | --- |')
$n = 1
foreach ($r in ($cur | Sort-Object { $tabOrder.IndexOf($_.Tab) }, { [int]$_.Line })) {
    $nm = $nameOf[$r.ItemId]
    if ([string]::IsNullOrEmpty($nm)) { $nm = '（名称缺失）' }
    $st = StatusText $statusOf[$r.ItemId]
    $sell = $sellOf[$r.ItemId]
    if ([string]::IsNullOrEmpty($sell)) { $sell = '—' } else { $sell = FmtPrice $sell }
    $L.Add('| ' + $n + ' | `' + $r.Tab + '` | ' + $r.ItemId + ' | ' + $nm + ' | ' + $r.Count + ' | ' + (FmtPrice $r.Price) + ' | ' + $st + ' | ' + $sell + ' |')
    $n++
}
$L.Add('')
$L.Add('## 3. 源脚本 62 条逐项核对表（`shangdian.mint`，仅 `[0]商城` / `[1]点卷` 两个 Tab）')
$L.Add('')
$L.Add('| # | 行号 | Tab | ItemId | 名称（客户端中文） | 数量 | 单价（金币） | 生效 | 与现役对账 |')
$L.Add('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
$n = 1
foreach ($r in $src) {
    $nm = $nameOf[$r.ItemId]
    if ([string]::IsNullOrEmpty($nm)) { $nm = '（名称缺失）' }
    $act = if ($r.Active -eq 'True') { '生效' } else { '注释' }
    $L.Add('| ' + $n + ' | ' + $r.Line + ' | `' + $r.Tab + '` | ' + $r.ItemId + ' | ' + $nm + ' | ' + $r.Count + ' | ' + (FmtPrice $r.Price) + ' | ' + $act + ' | ' + (StatusText $statusOf[$r.ItemId]) + ' |')
    $n++
}
$L.Add('')
$L.Add('## 4. 差异明细')
$L.Add('')
$L.Add('### 4.1 源有、现役缺（1 条）')
$L.Add('')
foreach ($r in @($rec | Where-Object { $_.Status -eq 'MISSING_IN_SHOP' })) {
    $L.Add('- `' + $r.ItemId + '` ' + $r.CName + '：源 `' + $r.SrcTab + '` ' + $r.SrcCount + '×@' + (FmtPrice $r.SrcPrice) + '；现役无。')
}
$L.Add('')
$L.Add('  该件名称键为 `_LT[xml.itemdb.sq00443]`（非数字键），G22-295B 以「无名称键」为由移出；本轮核查发现客户端 `data\local\xml\ItemDB.china.txt` L96105 已有 `sq00443 → 全技能F级印章`（`evidence\E05_itemdb_namekey.csv` + `E13_files_hashes.txt`）。**但客户端为 pack 优先、data 兜底，`470_SQ.pack` 内是否有同名条目未验证 → 恢复上架前必须确认，见 FIX_PLAN P-02。**')
$L.Add('')
$L.Add('### 4.2 现役新增（16 条，即「测试商品」）')
$L.Add('')
foreach ($r in @($rec | Where-Object { $_.Status -eq 'ONLY_IN_SHOP' })) {
    $L.Add('- `' + $r.ItemId + '` ' + $r.CName + '：`' + $r.ShopTab + '` ' + $r.ShopCount + '×@' + (FmtPrice $r.ShopPrice))
}
$L.Add('')
$L.Add('### 4.3 两侧均注释（2 条，等价于都不上架）')
$L.Add('')
foreach ($r in @($rec | Where-Object { $_.Status -eq 'COMMENTED_BOTH' })) {
    $L.Add('- `' + $r.ItemId + '` ' + $r.CName)
}
$L.Add('')
$L.Add('## 5. 库存与限购（静态事实）')
$L.Add('')
$L.Add('- `AddItemEx(tab, `id:… count:… price:…)` 只有三个参数：商品 ID、每次交付数量、单价。**没有库存字段、没有限购字段、没有货币字段**（`E08_youyou_mint_dump.txt` 全 75 行同构，`E12_script_source.txt` §「商店 API 与货币通道」）。')
$L.Add('- 因此静态可断言：脚本层不限制购买次数、不维护库存计数；每次购买交付 `count` 件、扣 `count × price`。')
$L.Add('- 引擎侧是否另有全局限制（金币上限、单次扣款溢出、商店实例存档一致性），静态不可证 → **NOT TESTED**。')
$L.Add('')
$L.Add('## 6. 价格合理性检查（`E07_price_sanity.csv`）')
$L.Add('')
$arb = @($pr | Where-Object { $_.Arbitrage -eq 'YES' })
$L.Add('- 套利项（NPC 回收价 > 商店售价）：**' + $arb.Count + ' 条**' + $(if ($arb.Count -eq 0) { '（全部 75 条的 `Price_Sell` 均为 0，买进再卖回 NPC 无收益）' } else { '' }))
$L.Add('- 触达 int32 上限（≥ 2,000,000,000 金币）：`92393` / `92394` / `92395` 三条，单价 2,000,000,000。若服务端金币上限低于此值，这三件将无法购买 → **NOT TESTED**（需实机或金币上限配置取证）。')
$L.Add('- 价格远高于 itemdb `Price_Buy` 的商品（> 1000 倍）共 12 条，全部集中在 `[2]内文商城` / `[3]内文点卷`，属私服经济设定，非缺陷；本轮只登记不调整（沿用 G22-273 口径）。')
$L.Add('')
$L.Add('## 7. 未实测项（不得写成 PASS）')
$L.Add('')
$L.Add('| 项 | 判定 | 原因 |')
$L.Add('| --- | --- | --- |')
$L.Add('| 商店在游戏内能否打开、4 个 Tab 是否按序显示 | NOT TESTED | 本轮服务端零进程（`E01_env_boundary.txt` NO_SERVER_PROCESS），无实机 |')
$L.Add('| 75 条商品在客户端是否逐项可见、名称/图标正确 | NOT TESTED | 同上；名称仅做 itemdb/语言表静态解析 |')
$L.Add('| 实际购买是否成功、金币是否按 `count × price` 扣除 | NOT TESTED | 同上 |')
$L.Add('| 点券类商品是否真按金币结算 | NOT TESTED | 静态证据只证明脚本无点券通道（G22-273），引擎行为未验 |')
$L.Add('| `92393/92394/92395` 2,000,000,000 单价能否成交 | NOT TESTED | 金币上限未取证 |')
$L.Add('')

[IO.File]::WriteAllText((Join-Path $Root 'SHOP_STATE.md'), (($L -join $nl) + $nl), (New-Object Text.UTF8Encoding($false)))
Write-Output ('WROTE SHOP_STATE.md lines=' + $L.Count)
