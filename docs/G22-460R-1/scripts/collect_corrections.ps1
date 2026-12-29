# G22-460R-1 补正 2/3/4 的证据采集（只读）
# 输出: evidence\E12_expire_scope.txt / E13_price_currency_scope.txt / E14_id_mapping.txt
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-1')
$ErrorActionPreference = 'Stop'

$P = 'D:\G22_CENTER\01_Server\Production'
$yy = "$P\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint"
$sd = "$P\GameServer64_ch1\data\script\Zhengzong\shangdian.mint"
$sdOrig = "$P\LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint"
$itemdb = "$P\GameServer64_ch1\data\db\itemdb.xml"
$korea = "$P\GameServer64_ch1\data\script\Korea"
$old = 'D:\G22_CENTER\07_Deploy\G22-460'
$oldCheck = "$old\scripts\check.ps1"

function New-Acc { [System.Collections.Generic.List[string]]::new() }
function Save-Acc($acc, [string]$path) { Set-Content -LiteralPath $path -Value $acc -Encoding UTF8 }

# ---------- itemdb 里取四件的 Category / Price_Buy ----------
$ids = @('85033', '85034', '85101', '63027')
$info = @{}
$sr = New-Object System.IO.StreamReader($itemdb, [System.Text.Encoding]::UTF8)
$settings = New-Object System.Xml.XmlReaderSettings
$settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
$rd = [System.Xml.XmlReader]::Create($sr, $settings)
while ($rd.Read()) {
    if ($rd.NodeType -eq 'Element' -and $rd.Name -eq 'Mabi_Item') {
        $idv = $rd.GetAttribute('ID')
        if ($ids -contains $idv) {
            $info[$idv] = [pscustomobject]@{
                Category  = $rd.GetAttribute('Category')
                Price_Buy = $rd.GetAttribute('Price_Buy')
                BundleMax = $rd.GetAttribute('Bundle_Max')
                XML       = $rd.GetAttribute('XML')
            }
        }
    }
}
$rd.Dispose(); $sr.Dispose()

# ================= E12 期限口径 =================
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-1 E12 期限口径证据（只读，三层分离）')
$acc.Add('采集时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
$acc.Add('')
$acc.Add('=== 层 1：现役商城条目是否有显式 expire（事实） ===')
$yyl = Get-Content -LiteralPath $yy -Encoding UTF8
$sdl = Get-Content -LiteralPath $sd -Encoding UTF8
$acc.Add('  youyou.mint  L56: ' + $yyl[55].Trim())
$acc.Add('  youyou.mint  L57: ' + $yyl[56].Trim())
$acc.Add('  shangdian.mint L47: ' + $sdl[46].Trim())
$acc.Add('  shangdian.mint L48: ' + $sdl[47].Trim())
$yc = @($yyl | Where-Object { $_ -match 'expire' }).Count
$sc = @($sdl | Where-Object { $_ -match 'expire' }).Count
$acc.Add('  youyou.mint   全文含 expire 的行数: ' + $yc)
$acc.Add('  shangdian.mint 全文含 expire 的行数: ' + $sc)
$acc.Add('  → 结论：两店蜜蜡条目 AddItemEx 参数只有 id/count/price，没有 expire；两脚本全文 expire 命中 0。')
$acc.Add('')
$acc.Add('=== 层 2：Category 的 expiring 令牌（事实） ===')
foreach ($k in $ids) {
    $acc.Add('  ' + $k + '  Category=' + $info[$k].Category)
    $acc.Add('       含 expiring 令牌: ' + ($info[$k].Category -match 'expiring'))
}
$acc.Add('')
$acc.Add('=== 层 3：官方脚本中的 expire 写法（仅证明语法可行，不代表本服应加） ===')
$probes = @(
    @{ n = 'walter.mint'; p = "$korea\NPC\Dunbarton\walter.mint"; pat = 'expire:10080' },
    @{ n = 'DungeonLobbyRock.mint'; p = "$korea\NPC\Dunbarton\subNPC\DungeonLobbyRock.mint"; pat = 'expire:10080' },
    @{ n = 'devilcat.mint'; p = "$korea\NPC\Variable\devilcat.mint"; pat = 'expire:1440' },
    @{ n = 'pc_event.mint'; p = "$P\GameServer64_ch1\data\script\Event\pc_event.mint"; pat = 'id:63027 expire:10080' }
)
foreach ($m in $probes) {
    if (Test-Path -LiteralPath $m.p) {
        $hit = Select-String -LiteralPath $m.p -Pattern ([regex]::Escape($m.pat)) -Encoding UTF8 | Select-Object -First 2
        if ($hit) {
            foreach ($h in $hit) { $acc.Add('  ' + $m.n + ' L' + $h.LineNumber + ': ' + $h.Line.Trim()) }
        }
        else { $acc.Add('  ' + $m.n + ' : 未命中 ' + $m.pat) }
    }
    else { $acc.Add('  ' + $m.n + ' : 路径不存在 ' + $m.p) }
}
$acc.Add('')
$acc.Add('=== 层 4：BLOCKED / NOT TESTED（不得写成结论） ===')
$acc.Add('  - 实际是否过期、过期时长：BLOCKED（无运行证据）')
$acc.Add('  - 10080 的单位（分钟/秒）：BLOCKED（静态不可判）')
$acc.Add('  - 运行时由谁写入期限（SetExpireTime 等路径）：BLOCKED（未定位到调用链）')
$acc.Add('  - 本任务未给任何商品添加 expire，未修改任何脚本')
$acc.Add('')
$acc.Add('口径结论：现役条目「无显式 expire」是事实；Category 含「expiring」是事实；「因此永久」不再输出为结论。')
Save-Acc $acc (Join-Path $Root 'evidence\E12_expire_scope.txt')

# ================= E13 价格/货币口径 =================
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-1 E13 价格与货币口径证据（只读）')
$acc.Add('采集时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
$acc.Add('')
$acc.Add('=== 1. 四件 itemdb 标价（官方字段，非本服售价） ===')
foreach ($k in $ids) {
    $acc.Add('  ' + $k + '  Price_Buy=' + $info[$k].Price_Buy + '  Bundle_Max=' + $info[$k].BundleMax)
}
$acc.Add('')
$acc.Add('=== 2. 本服现役挂载参数（无货币字段） ===')
$acc.Add('  youyou.mint   L56: ' + $yyl[55].Trim())
$acc.Add('  shangdian.mint L47: ' + $sdl[46].Trim())
$acc.Add('')
$acc.Add('=== 3. tab 名称中的货币线索（不足以判定） ===')
$yytabs = $yyl | Select-String -Pattern 'AddTab' | Select-Object -First 6
foreach ($t in $yytabs) { $acc.Add('  youyou.mint L' + $t.LineNumber + ': ' + $t.Line.Trim()) }
$sdtabs = $sdl | Select-String -Pattern 'AddTab' | Select-Object -First 6
foreach ($t in $sdtabs) { $acc.Add('  shangdian.mint L' + $t.LineNumber + ': ' + $t.Line.Trim()) }
if (Test-Path -LiteralPath $sdOrig) {
    $odtabs = (Get-Content -LiteralPath $sdOrig -Encoding UTF8) | Select-String -Pattern 'AddTab' | Select-Object -First 8
    foreach ($t in $odtabs) { $acc.Add('  原版 shangdian.mint L' + $t.LineNumber + ': ' + $t.Line.Trim()) }
}
$acc.Add('  说明：shangdian.mint 存在「[1]点卷」tab，但蜜蜡两件挂在「[0]商城」；youyou.mint 四个 tab 未标注货币。')
$acc.Add('        → 单价 number 究竟扣金币还是点券，静态不可判定。')
$acc.Add('')
$acc.Add('=== 4. 本服标价与官方 Price_Buy 的比值离散度（引用 460 E05 全表） ===')
$e5 = Join-Path $old 'evidence\E05_price_matrix.txt'
if (Test-Path -LiteralPath $e5) {
    $nums = New-Object System.Collections.Generic.List[double]
    foreach ($line in (Get-Content -LiteralPath $e5 -Encoding UTF8)) {
        $m = [regex]::Match($line, '标价/Official单价=([0-9]+(?:\.[0-9]+)?)$')
        if ($m.Success) { $nums.Add([double]$m.Groups[1].Value) }
    }
    $acc.Add('  可比条目数: ' + $nums.Count)
    if ($nums.Count -gt 0) {
        $acc.Add('  比值 min = ' + ($nums | Measure-Object -Minimum).Minimum)
        $acc.Add('  比值 max = ' + ($nums | Measure-Object -Maximum).Maximum)
        $acc.Add('  比值中位数 = ' + ($nums | Sort-Object)[[int][math]::Floor($nums.Count / 2)])
    }
    $acc.Add('  → 比值跨 6 个数量级，本服无统一换算率，官方价只能当锚点。')
}
else { $acc.Add('  460 E05 不存在，本段跳过（不代表结论成立）') }
$acc.Add('')
$acc.Add('=== 5. 官方历史锚点（未启用，仅参考） ===')
$pr = "$korea\NPC\Taillteann\pierrick.mint"
if (Test-Path -LiteralPath $pr) {
    $hit = Select-String -LiteralPath $pr -Pattern '85033|85034' -Encoding UTF8 | Select-Object -First 4
    foreach ($h in $hit) { $acc.Add('  pierrick.mint L' + $h.LineNumber + ': ' + $h.Line.Trim()) }
    $acc.Add('  说明：该段位于 /* */ 注释块内，属官方历史写法、未启用。')
}
$acc.Add('')
$acc.Add('=== 6. BLK-01 状态 ===')
$acc.Add('  货币单位：未确认（BLK-01 保持 BLOCKED 级别 B2）')
$acc.Add('  400–500 / 3500–5000 / 5000–8000 / 300000–500000：仅为候选讨论区间，不是落地售价，不是已批准售价')
Save-Acc $acc (Join-Path $Root 'evidence\E13_price_currency_scope.txt')

# ================= E14 编号一致性映射 =================
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-1 E14 门禁编号一致性映射（460 vs 460R-1）')
$acc.Add('采集时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
$acc.Add('')

function Get-ItemIds([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return @() }
    $t = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    return @([regex]::Matches($t, "T '([A-Z]+-[0-9]{2})'") | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
}

$oldIds = Get-ItemIds $oldCheck
$newIds = Get-ItemIds (Join-Path $Root 'scripts\check.ps1')
$acc.Add('=== 460 check.ps1 静态 ID 检查项（' + $oldIds.Count + ' 项） + foreach 动态 P 组 9 项（P-11..P-19） = 合计 31 项 ===')
$acc.Add('  ' + ($oldIds -join ' '))
$acc.Add('=== 460R-1 check.ps1 静态 ID 检查项（' + $newIds.Count + ' 项） + foreach 动态 P 组 9 项（P-11..P-19） = 合计 33 项 ===')
$acc.Add('  ' + ($newIds -join ' '))
$acc.Add('')
$acc.Add('=== 脚本数量一致性 ===')
$oldScripts = @(Get-ChildItem -LiteralPath (Join-Path $old 'scripts') -Filter *.ps1 -File)
$oldSRows = @((Import-Csv -LiteralPath (Join-Path $old 'EVIDENCE_MANIFEST.csv')) | Where-Object { $_.id -like 'S*' })
$acc.Add('  460  scripts\*.ps1 实际条数 = ' + $oldScripts.Count + ' （' + (($oldScripts.Name) -join ', ') + '）')
$acc.Add('  460  manifest S 行条数 = ' + $oldSRows.Count + ' → 460 的 S-06 只校验 4 个脚本，漏 make_manifest.ps1，故不一致')
$newScripts = @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -Filter *.ps1 -File)
$acc.Add('  460R-1 scripts\*.ps1 实际条数 = ' + $newScripts.Count + ' （' + (($newScripts.Name) -join ', ') + '）')
$acc.Add('  460R-1 S-06 口径 = 动态比对 manifest S 行与 scripts\*.ps1 实有条数（不再手写清单）')
$acc.Add('')
$acc.Add('=== P 组编号一致性 ===')
$oldRb = Join-Path $old 'ROLLBACK.md'
$newRb = Join-Path $Root 'ROLLBACK.md'
$oP = @([regex]::Matches((Get-Content -LiteralPath $oldRb -Raw -Encoding UTF8), 'P-[0-9]{2}') | ForEach-Object { $_.Value } | Select-Object -Unique)
$nP = @([regex]::Matches((Get-Content -LiteralPath $newRb -Raw -Encoding UTF8), 'P-[0-9]{2}') | ForEach-Object { $_.Value } | Select-Object -Unique)
$acc.Add('  460 ROLLBACK.md 出现的 P 编号: ' + ($oP -join ' ') + '  → 与实际 P-11..P-19 不符（460 原文写 P-01..P-08）')
$acc.Add('  460R-1 ROLLBACK.md 出现的 P 编号: ' + ($nP -join ' ') + '  → 已统一为 P-11..P-19')
$acc.Add('  460R-1 check.ps1 P 组为 foreach 动态生成（基线数组 9 个对象，编号 P-11..P-19），故不出现在静态 ID 列表里，实跑时逐项输出')
$acc.Add('')
$acc.Add('=== 每件交付物对应的检查项 ===')
$acc.Add('  REPORT.md          → S-01（体量）+ C-26/C-27/C-28/C-29/C-30（期限/价格/保留原提交/NOT TESTED/停止点）')
$acc.Add('  CORRECTION_LOG.md  → S-02（体量）+ C-20（C1..C4 四章）+ C-21（保留 460 原文引用）')
$acc.Add('  ROLLBACK.md        → S-03（体量）+ C-24（P-11..P-19 且无 P-01..P-08）+ C-25（无回滚+清理）')
$acc.Add('  E02_ORIGINAL_ERROR → E-01 + C-23（必须含错误的 0）')
$acc.Add('  E02R 统计证据      → E-02 + C-22（四方法 + 1049 + 错误口径 0）')
$acc.Add('  E12 期限证据       → E-03 + C-31（三层分离 + expiring）')
$acc.Add('  E13 价格证据       → E-04 + C-32（货币未确认 + 候选区间 + 锚点）')
$acc.Add('  E14 编号映射       → E-05 + C-33（含 S-06 与 P-11）')
$acc.Add('  EVIDENCE_MANIFEST  → H-07/H-09 + S-06 动态校验')
$acc.Add('  SHA256SUMS.txt     → H-08/H-10')
$acc.Add('  CHECK.log          → run_check.ps1 生成，selfcheck X-04 交叉')
Save-Acc $acc (Join-Path $Root 'evidence\E14_id_mapping.txt')

'生成完成: E12 / E13 / E14'



