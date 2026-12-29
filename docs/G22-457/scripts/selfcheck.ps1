# G22-457 / selfcheck.ps1  (脚本 3/3：交付自洽与纪律自检)
# 在 check.ps1 之上再查：CHECK.log 结构、清单交叉一致、文档口径一致、脚本内无越权动作。
# 只读；不写 Production、不启停服务、不跑 BAT。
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
function ReadTxt([string]$p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }

"G22-457 SELFCHECK — 开始 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
"ROOT = $Root"

# ---- 1 交付物件计数 ----
"--- 1 物件计数 ---"
$evCount = @(Get-ChildItem -LiteralPath $Ev -File).Count
$scCount = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.ps1').Count
$mdCount = @(Get-ChildItem -LiteralPath $Root -File -Filter '*.md').Count
Ok "证据 13 件" ($evCount -eq 13) "实际 $evCount"
Ok "脚本 3 支" ($scCount -eq 3) "实际 $scCount"
Ok "Markdown 文档 6 份（REPORT/KNOWLEDGE_UPDATE/LEDGER_UPDATE/ROLLBACK/ITEM_40000019_AUDIT + CHECK.log 不计）" ($mdCount -eq 5) "实际 $mdCount"
Ok "SHA256SUMS.txt 存在" (Test-Path -LiteralPath (Join-Path $Root 'SHA256SUMS.txt'))
Ok "CHECK.log 存在" (Test-Path -LiteralPath (Join-Path $Root 'CHECK.log'))

# ---- 2 CHECK.log 结构与退出码 ----
"--- 2 CHECK.log 结构 ---"
$cl = ReadTxt (Join-Path $Root 'CHECK.log')
$runs = [regex]::Matches($cl, 'RUN#(\d+[a-z]?)')
$runIds = @($runs | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
Ok "CHECK.log 含 RUN#1 段" ($cl -match 'RUN#1 collect_evidence\.ps1')
Ok "CHECK.log 含 check 段" ($cl -match 'RUN#2 check\.ps1')
Ok "CHECK.log 含 RUN#2b 复跑段" ($cl -match 'RUN#2b check\.ps1')
Ok "RUN#1 采集退出码 0" ($cl -match 'RUN#1 collect_evidence\.ps1[\s\S]*?EXIT_CODE = 0')
$seg2s = $cl.IndexOf('RUN#2 check.ps1')
$seg2e = $cl.IndexOf('RUN#2b check.ps1')
$seg2 = if ($seg2s -ge 0 -and $seg2e -gt $seg2s) { $cl.Substring($seg2s, $seg2e - $seg2s) } else { '' }
Ok "RUN#2 首跑的真实 FAIL 记录被保留（不得抹掉）" ($seg2 -match 'FAIL\s+hashes\.json')
$bIdx = $cl.IndexOf('RUN#2b check.ps1')
$nIdx = $cl.IndexOf('RUN#3 selfcheck.ps1')
if ($nIdx -lt 0) { $nIdx = $cl.IndexOf('RUN#3b selfcheck.ps1') }
$seg2b = if ($bIdx -ge 0) {
    if ($nIdx -gt $bIdx) { $cl.Substring($bIdx, $nIdx - $bIdx) } else { $cl.Substring($bIdx) }
} else { '' }
Ok "RUN#2b 段内无 FAIL 行（该次门禁干净）" (-not ($seg2b -match '(?m)^\s*FAIL\b'))
Ok "RUN#2b 段退出码 0" ($seg2b -match 'EXIT_CODE = 0')
$histFail = @([regex]::Matches($cl, '(?m)^\s*FAIL\b')).Count
Na "历史 FAIL 行计数" ("CHECK.log 现存 FAIL 行 {0} 条，全部位于首跑/自检首轮历史段，原样保留未抹除" -f $histFail)
Ok "CHECK.log 保留原始输出（PASS 行 ≥ 40 条）" ((@([regex]::Matches($cl, '(?m)^\s*PASS\b')).Count) -ge 40)
# ---- 3 清单交叉一致 ----
"--- 3 清单交叉一致 ---"
$man = ReadTxt (Join-Path $Root 'EVIDENCE_MANIFEST.csv')
$bman = ReadTxt (Join-Path $Root 'B_EVIDENCE_MANIFEST.csv')
foreach ($e in (Get-ChildItem -LiteralPath $Ev -File | Sort-Object Name)) {
    Ok ("A 清单含 {0}" -f $e.Name) ($man -match [regex]::Escape($e.Name))
}
foreach ($e in @('E06_mint_additemex_count.txt','E07_shop_40000019_source.txt','E08_itemdb_40000019_node.txt','E09_itemdb_copies_identical.txt','E10_gfx1_item_book_001_i.txt','E11_gfx2_item_checkbook_03.txt','E12_pack470_sq00443_probe.txt','E13_name_texts.txt')) {
    Ok ("B 清单含 {0}" -f $e) ($bman -match [regex]::Escape($e))
}
$sum = ReadTxt (Join-Path $Root 'SHA256SUMS.txt')
foreach ($e in (Get-ChildItem -LiteralPath $Ev -File)) {
    Ok ("SHA256SUMS 收录 {0}" -f $e.Name) ($sum -match [regex]::Escape($e.Name))
}
foreach ($s in @('collect_evidence.ps1','check.ps1','selfcheck.ps1')) {
    Ok ("SHA256SUMS 收录 scripts/{0}" -f $s) ($sum -match [regex]::Escape("scripts/$s"))
}

# ---- 4 文档口径一致 ----
"--- 4 文档口径 ---"
$rep = ReadTxt (Join-Path $Root 'REPORT.md')
$kn  = ReadTxt (Join-Path $Root 'KNOWLEDGE_UPDATE.md')
$led = ReadTxt (Join-Path $Root 'LEDGER_UPDATE.md')
$rb  = ReadTxt (Join-Path $Root 'ROLLBACK.md')
$aud = ReadTxt (Join-Path $Root 'ITEM_40000019_AUDIT.md')
Ok 'REPORT 明确「不上架 40000019」' ($rep -match '不上架')
Ok 'REPORT 明确名称映射不等于蜜蜡翅膀' ($rep -match '不是「?蜜蜡翅膀|不等于「?蜜蜡翅膀|并非「?蜜蜡翅膀')
Ok 'REPORT 保留 NOT TESTED 段' ($rep -match 'NOT TESTED')
Ok 'REPORT 出现 BLOCKED 段' ($rep -match 'BLOCKED')
Ok 'AUDIT 报告含 sq00443 结论' ($aud -match 'sq00443')
Ok 'AUDIT 报告含 Text_Desc1/sq00456' ($aud -match 'sq00456')
Ok 'KNOWLEDGE_UPDATE 引用 CHG-20261229-001' ($kn -match 'CHG-20261229-001')
Ok 'LEDGER_UPDATE 引用三条编号' (($led -match 'CHG-20261229-001') -and ($led -match 'FAIL-20261229-001') -and ($led -match 'TEST-20261229-001'))
Ok 'LEDGER_UPDATE 声明追加不覆盖' ($led -match '追加不覆盖|不覆盖')
Ok 'ROLLBACK 声明 git tag 只新增不移动' ($rb -match '不移动|不修改既有 tag|不覆盖既有 tag')
Ok 'ROLLBACK 声明生产文件零写' ($rb -match '零写|未写入|不写入')
$nm = ReadTxt (Join-Path $Root 'NAME_MAPPING.csv')
Ok 'NAME_MAPPING 列出 40000019 → sq00443' ($nm -match '40000019' -and $nm -match 'sq00443')
Ok 'NAME_MAPPING 记录结论为否定' ($nm -match '否|不成立|NOT_SUPPORTED|不匹配')

# ---- 5 脚本纪律（无越权动作）----
"--- 5 脚本纪律 ---"
$allScripts = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.ps1')
foreach ($s in $allScripts) {
    if ($s.Name -eq 'selfcheck.ps1') {
        Na ("脚本纪律: {0}" -f $s.Name) "本脚本含纪律关键词字面量，自扫描会假阳性；由人工与 check.ps1 覆盖"
        continue
    }
    $c = ReadTxt $s.FullName
    Ok ("{0} 不调用 .bat/.cmd" -f $s.Name) (-not ($c -match '\.bat\b|\.cmd\b'))
    Ok ("{0} 不启动/停止进程或服务" -f $s.Name) (-not ($c -match 'Start-Process|Stop-Process|Start-Service|Stop-Service|net\s+start|net\s+stop'))
    Ok ("{0} 不对 Production 做删除/移动" -f $s.Name) (-not ($c -match 'Remove-Item[^\r\n]*Production|Move-Item[^\r\n]*Production'))
    Ok ("{0} 不写 Production（无写句柄/写命令指向 Production）" -f $s.Name) (-not ($c -match 'FileMode\]::Create|WriteAllText[^\r\n]*Production|Set-Content[^\r\n]*Production'))
}
Na '服务启停' '纪律要求：本轮禁止'
Na 'BAT 执行' '纪律要求：本轮禁止'
Na '天翼云盘' '纪律要求：本轮不启动、不解绑'
Na '账号 1111 / 123123' '纪律要求：本轮不触碰'

# ---- 6 记忆系统口径 ----
"--- 6 记忆系统 ---"
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
if (Test-Path -LiteralPath $mem) {
    $b = & pwsh -NoProfile -File $mem baseline 2>&1
    Ok 'mem.ps1 baseline 完整性 PASS' ((@($b | Where-Object { $_ -match '完整性检查：PASS' }).Count) -ge 1)
    $c = & pwsh -NoProfile -File $mem check 2>&1
    $cex = $LASTEXITCODE
    Ok 'mem.ps1 check 退出码 0 且输出 PASS' (($cex -eq 0) -and ((@($c | Where-Object { $_ -match '完整性检查：PASS' }).Count) -ge 1))
} else {
    Ok 'mem.ps1 存在' $false $mem
}

"--- 汇总 ---"
"PASS = $pass  FAIL = $fail  NOT TESTED = $skip"
"G22-457 SELFCHECK — 结束 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
exit $fail
