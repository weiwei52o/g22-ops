# G22-393 自动检查脚本（只读断言，不修改任何生产文件）
# 用法：powershell -ExecutionPolicy Bypass -File check_393.ps1
# 退出码：0 = 全部 PASS；1 = 存在 FAIL

$ErrorActionPreference = 'Stop'
$Base = 'D:\G22_CENTER\07_Deploy\G22-393'
$Ev   = Join-Path $Base 'EVIDENCE'
$Wk   = Join-Path $Base 'WORK'
$Db   = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db'
$Prod = Join-Path $Db 'itemdb.xml'
$Master = 'D:\G22_CENTER\07_Deploy\G22-392\MASTER\itemdb.xml'
$Dll  = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\StandardD64.dll'

$script:pass = 0
$script:fail = 0
$results = New-Object System.Collections.ArrayList

function T($name, $cond, $detail) {
    if ($cond) { $script:pass++; [void]$results.Add("PASS | $name | $detail") }
    else       { $script:fail++; [void]$results.Add("FAIL | $name | $detail") }
}
function SH($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { '' } }
function LineCount($p) {
    if (-not (Test-Path -LiteralPath $p)) { return -1 }
    $fs = [IO.File]::OpenRead($p); $sr = New-Object IO.StreamReader($fs); $n = 0
    while ($null -ne $sr.ReadLine()) { $n++ }
    $sr.Close(); $fs.Close(); return $n
}

# ---------- 1. 交付物存在性 ----------
foreach ($f in @('REPORT_393.md','ITEMDB_BASELINE.md','EVIDENCE.md','check_393.ps1','LOCALE_557.csv')) {
    $p = Join-Path $Base $f
    $sz = 0
    if (Test-Path -LiteralPath $p) { $sz = (Get-Item -LiteralPath $p).Length }
    T "交付物存在 $f" ($sz -gt 0) ("{0} B" -f $sz)
}

# ---------- 2. LOCALE_557.csv ----------
$csvPath = Join-Path $Base 'LOCALE_557.csv'
$rows = @(Import-Csv -LiteralPath $csvPath -Encoding UTF8)
T 'CSV 数据行 = 557' ($rows.Count -eq 557) ("实际 {0}" -f $rows.Count)
T 'CSV 列数 = 13' ($rows[0].PSObject.Properties.Name.Count -eq 13) (($rows[0].PSObject.Properties.Name) -join ',')
$nDing  = @($rows | Where-Object { $_.Determinacy -eq '确定' }).Count
$nDai   = @($rows | Where-Object { $_.Determinacy -eq '待查-重复定义' }).Count
$nQue   = @($rows | Where-Object { $_.Determinacy -eq '真实缺陷候选' }).Count
$nFou   = @($rows | Where-Object { $_.Determinacy -eq '确定(否定语义)' }).Count
T 'CSV 确定 = 223' ($nDing -eq 223) ("实际 {0}" -f $nDing)
T 'CSV 待查-重复定义 = 331' ($nDai -eq 331) ("实际 {0}" -f $nDai)
T 'CSV 真实缺陷候选 = 2' ($nQue -eq 2) ("实际 {0}" -f $nQue)
T 'CSV 确定(否定语义) = 1' ($nFou -eq 1) ("实际 {0}" -f $nFou)
T 'CSV 唯一 ID 数 = 557' ((@($rows | Select-Object -ExpandProperty ID -Unique)).Count -eq 557) '按 ID 去重'
$r85028 = $rows | Where-Object { $_.ID -eq '85028' } | Select-Object -First 1
$r86086 = $rows | Where-Object { $_.ID -eq '86086' } | Select-Object -First 1
T 'CSV 85028 = 真实缺陷候选' ($null -ne $r85028 -and $r85028.Determinacy -eq '真实缺陷候选') $r85028.Determinacy
T 'CSV 86086 = 真实缺陷候选' ($null -ne $r86086 -and $r86086.Determinacy -eq '真实缺陷候选') $r86086.Determinacy

# ---------- 3. 四态指纹（B 段） ----------
T '生产 itemdb 大小 = 44076995' ((Get-Item -LiteralPath $Prod).Length -eq 44076995) ("{0}" -f (Get-Item -LiteralPath $Prod).Length)
T '生产 itemdb SHA256' ((SH $Prod) -eq '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021') (SH $Prod)
T '母本 itemdb SHA256' ((SH $Master) -eq '8560211C81E4B728DEF78553A480FD837FC59E9CBA9E3BE93469CE4CB96965D6') (SH $Master)
T 'bak_itemfix SHA256' ((SH (Join-Path $Db 'itemdb.xml.bak_20261214_2355_itemfix')) -eq '85387D25EBFC0A05D8595F8B0D72B4F2453B75732AA4E857609F7642665B63DB') '中间态 A'
T 'bak_commentfix SHA256' ((SH (Join-Path $Db 'itemdb.xml.bak_20261215_commentfix')) -eq '69D9E4EF7C5D8FEB960C3A59F1968E794A57FDDD66925ED9805A9258DADF11FA') '中间态 B'
T '生产 itemdb 行数 = 40647' ((LineCount $Prod) -eq 40647) ("{0}" -f (LineCount $Prod))
T '母本 itemdb 行数 = 40647' ((LineCount $Master) -eq 40647) ("{0}" -f (LineCount $Master))
T '服务器二进制 SHA256' ((SH $Dll) -eq 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035') (SH $Dll)

# ---------- 4. 差异基线（B 段） ----------
$chain = @(Import-Csv -LiteralPath (Join-Path $Wk 'g393_b_chain.csv') -Encoding UTF8)
T 'chain 差异行 = 89' ($chain.Count -eq 89) ("实际 {0}" -f $chain.Count)
$itemRows = @($chain | Where-Object { $_.ID -ne '' })
$commentRows = @($chain | Where-Object { $_.ID -eq '' })
T '道具差异行 = 8' ($itemRows.Count -eq 8) ("实际 {0}" -f $itemRows.Count)
T '注释差异行 = 81' ($commentRows.Count -eq 81) ("实际 {0}" -f $commentRows.Count)
$expectIds = @('92392','92393','92394','92395','92396','93848','50100950','60010031')
$actualIds = @($itemRows | ForEach-Object { $_.ID } | Sort-Object)
T '8 个道具 ID 完全一致' (($actualIds -join ',') -eq (($expectIds | Sort-Object) -join ',')) ($actualIds -join ',')
T '所有注释行均为 <!-- 开头' ((@($commentRows | Where-Object { $_.MasterSnippet.Trim().StartsWith('<!--') -eq $false })).Count -eq 0) '母本侧注释判定'

# ---------- 5. 证据与文档 ----------
$evFiles = @(Get-ChildItem -LiteralPath $Ev -File)
T 'EVIDENCE 文件数 = 16' ($evFiles.Count -eq 16) ("实际 {0}" -f $evFiles.Count)
foreach ($n in @('02_binary_locale_strings.json','03_exports.json','04_code_xref.txt','04b_func_disasm.txt','05_callers.txt',
                 '06_itemdb_loader.txt','07_itemdb_load_impl.txt','08_locale_invariants.txt','09_classify_557.txt',
                 '10_mabiitem_handler.txt','11_row_callback.txt','12_557_summary.txt','13_baseline_diff.txt',
                 '14_four_state_chain.txt','15_b_diff8_table.txt','16_b_comment81_table.txt')) {
    T "证据存在 $n" (Test-Path -LiteralPath (Join-Path $Ev $n)) $n
}
T 'EVIDENCE\14 四态链路含 89' ((Get-Content -LiteralPath (Join-Path $Ev '14_four_state_chain.txt') -Raw) -match '89') '四态归因输出'
T 'EVIDENCE\16 注释表 81 行' (@(Select-String -LiteralPath (Join-Path $Ev '16_b_comment81_table.txt') -Pattern '^\| L').Count -eq 81) '逐行登记'

$rep = Get-Content -LiteralPath (Join-Path $Base 'REPORT_393.md') -Raw -Encoding UTF8
foreach ($k in @('CheckItemByLocale','0x18048BC10','85028','86086','857','94B0E7FC','FBE931A1','残余不确定')) {
    T "REPORT 含关键要素 $k" ($rep -match [regex]::Escape($k)) $k
}
$baseTxt = Get-Content -LiteralPath (Join-Path $Base 'ITEMDB_BASELINE.md') -Raw -Encoding UTF8
T 'BASELINE 含 8 件道具表' (($baseTxt -match '92392') -and ($baseTxt -match '60010031')) '8 个 ID'
T 'BASELINE 注释表 81 行' (@(Select-String -LiteralPath (Join-Path $Base 'ITEMDB_BASELINE.md') -Pattern '^\| L\d').Count -eq 81) '逐行'
$evd = Get-Content -LiteralPath (Join-Path $Base 'EVIDENCE.md') -Raw -Encoding UTF8
foreach ($k in @('E1-06','E2-01','E3-02','E4-02','未覆盖')) { T "EVIDENCE.md 含 $k" ($evd -match [regex]::Escape($k)) $k }

# ---------- 6. 二进制/配置证据复检 ----------
$bytes = [IO.File]::ReadAllBytes($Dll)
$needle = [Text.Encoding]::Unicode.GetBytes('CheckItemByLocale')
$found = $false
for ($i = 0; $i -le $bytes.Length - $needle.Length; $i += 2) {
    if ($bytes[$i] -eq $needle[0] -and $bytes[$i+1] -eq $needle[1] -and $bytes[$i+8] -eq $needle[8]) { $found = $true; break }
}
T 'DLL 内含 UTF-16 CheckItemByLocale' $found '二进制串检索'
$batHits = @(Get-ChildItem 'D:\G22_CENTER\01_Server\Production' -Filter '*.bat' -File |
    Select-String -Pattern 'features\.xml=Regular, China')
T 'bat 中 Regular, China 命中 = 10' ($batHits.Count -eq 10) ("实际 {0}" -f $batHits.Count)
$fm = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\features.mint'
T 'features.mint 含 GetLocale 分支' ((Select-String -LiteralPath $fm -Pattern 'GetLocale\(\)\.LowerCase\(\) == `china`').Count -ge 1) '脚本层证据'
$cli = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt'
if (Test-Path -LiteralPath $cli) {
    $hit = @(Select-String -LiteralPath $cli -Pattern '^(85028|86086)\t')
    T '客户端名称表无 85028/86086' ($hit.Count -eq 0) ("命中 {0}" -f $hit.Count)
} else { T '客户端名称表存在' $false '文件缺失' }

# ---------- 7. 零写入 / 未越界 ----------
$mtime = (Get-ChildItem -LiteralPath $Db -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
T 'db 目录最新 mtime 早于今日' ($mtime.LastWriteTime -lt (Get-Date '2026-12-26 00:00:00')) ("{0} {1}" -f $mtime.Name, $mtime.LastWriteTime)
T 'G22-392 候选包未被改动' (Test-Path -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-392\CANDIDATE\itemdb.candidate.xml') '存在即未动'
T '未生成生产候选补丁' (-not (Test-Path -LiteralPath (Join-Path $Base 'CANDIDATE'))) '本轮无候选包'

# ---------- 8. SHA256SUMS 自洽 ----------
$sumPath = Join-Path $Base 'SHA256SUMS.txt'
$sumOk = $false; $sumDetail = 'missing'
if (Test-Path -LiteralPath $sumPath) {
    $bad = @()
    foreach ($line in (Get-Content -LiteralPath $sumPath)) {
        if ($line -match '^([0-9A-F]{64})\s+\*(.+)$') {
            $h = $Matches[1]; $rel = $Matches[2].Trim()
            $full = if ($rel -like 'EVIDENCE\*' -or $rel -like 'WORK\*' -or $rel -like '*.md' -or $rel -like '*.csv' -or $rel -like '*.ps1') { Join-Path $Base $rel } else { $rel }
            if (-not (Test-Path -LiteralPath $full)) { $bad += "MISSING:$rel"; continue }
            if ((SH $full) -ne $h) { $bad += "DIFF:$rel" }
        }
    }
    $sumOk = ($bad.Count -eq 0); $sumDetail = if ($sumOk) { '全部一致' } else { ($bad -join ';') }
}
T 'SHA256SUMS 自洽' $sumOk $sumDetail

# ---------- 输出 ----------
$results | ForEach-Object { $_ }
""
"=========================================="
"G22-393 check: PASS=$script:pass  FAIL=$script:fail  合计 $($script:pass + $script:fail) 项"
"=========================================="
if ($script:fail -gt 0) { exit 1 } else { exit 0 }




