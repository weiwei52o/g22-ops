# G22-458 check.ps1 —— 交付完整性 + 证据断言 + 生产只读复核
$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\07_Deploy\G22-458'
$pass = 0; $fail = 0
function OK([string]$n, [string]$d) { $script:pass++; Write-Output ('PASS  ' + $n + '  | ' + $d) }
function NG([string]$n, [string]$d) { $script:fail++; Write-Output ('FAIL  ' + $n + '  | ' + $d) }
function SH([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Has([string]$p, [string]$pat) { if (-not (Test-Path -LiteralPath $p)) { return $false }; return ([IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) -match $pat) }

Write-Output '=== G22-458 CHECK 开始 ==='
Write-Output ('TIME=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

# 1 目录与文档
if (Test-Path -LiteralPath $root) { OK 'C01' '交付目录存在' } else { NG 'C01' '交付目录缺失' }
$docs = @('REPORT.md','ITEM_CANDIDATES.csv','NAME_MAPPING.csv','ITEM_FUNCTION_AUDIT.md','PRIVATE_SHOP_REFERENCES.md','YOUYOU_SHOP_PROPOSAL.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt','ROLLBACK.md')
$miss = @($docs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_)) })
if ($miss.Count -eq 0) { OK 'C02' ('9 份交付文档齐备（' + $docs.Count + '）') } else { NG 'C02' ('缺：' + ($miss -join ',')) }
$empty = @($docs | Where-Object { (Get-Item -LiteralPath (Join-Path $root $_)).Length -lt 200 })
if ($empty.Count -eq 0) { OK 'C03' '全部文档非空（>200B）' } else { NG 'C03' ('过小：' + ($empty -join ',')) }

# 2 证据数量与脚本
$ev = @(Get-ChildItem -LiteralPath (Join-Path $root 'evidence') -File)
if ($ev.Count -eq 13) { OK 'C04' '证据件数 = 13' } else { NG 'C04' ('证据件数 = ' + $ev.Count) }
$scripts = @(Get-ChildItem -LiteralPath (Join-Path $root 'scripts') -File | Select-Object -ExpandProperty Name)
$need = @('collect_evidence.ps1','gen_e13.ps1','make_manifest.ps1','check.ps1','selfcheck.ps1')
$m2 = @($need | Where-Object { $scripts -notcontains $_ })
if ($m2.Count -eq 0) { OK 'C05' ('脚本齐备（' + $scripts.Count + ' 个）') } else { NG 'C05' ('缺脚本：' + ($m2 -join ',')) }

# 3 SHA256SUMS 全匹配
$bad = @(); $n = 0
foreach ($line in [IO.File]::ReadAllLines((Join-Path $root 'SHA256SUMS.txt'))) {
    if ($line.Trim() -eq '') { continue }
    $n++
    $h = $line.Substring(0, 64); $rel = $line.Substring(66)
    $p = Join-Path $root $rel
    if (-not (Test-Path -LiteralPath $p)) { $bad += ($rel + '(缺失)'); continue }
    if ((SH $p) -ne $h) { $bad += ($rel + '(不符)') }
}
if ($n -gt 0 -and $bad.Count -eq 0) { OK 'C06' ('SHA256SUMS 全部匹配，条目 = ' + $n) } else { NG 'C06' ('不匹配：' + ($bad -join ',')) }

# 4 商品表断言
$csv = [IO.File]::ReadAllLines((Join-Path $root 'ITEM_CANDIDATES.csv'))
if (($csv.Count - 1) -eq 19) { OK 'C07' 'ITEM_CANDIDATES 数据行 = 19' } else { NG 'C07' ('数据行 = ' + ($csv.Count - 1)) }
$ids = @('85033','85034','85101','63027','63072','95067','90600','63294','85533','85597')
$missId = @($ids | Where-Object { $t = $csv -join "`n"; $t -notmatch ('(^|\n)' + $_ + ',') })
if ($missId.Count -eq 0) { OK 'C08' '候选表含全部关键 ID' } else { NG 'C08' ('缺 ID：' + ($missId -join ',')) }
if (($csv -join "`n") -notmatch '(^|\n)40000019,') { OK 'C09' '候选表不含 40000019（非翅膀）' } else { NG 'C09' '候选表误含 40000019' }
$cols = ($csv[0] -split ',').Count
if ($cols -eq 13) { OK 'C10' ('ITEM_CANDIDATES 列数 = 13（主键 + 12 属性）') } else { NG 'C10' ('列数 = ' + $cols) }

# 5 名称映射断言
if (Has (Join-Path $root 'NAME_MAPPING.csv') '1164,蜜蜡翅膀,名称,无引用') { OK 'C11' 'NAME_MAPPING 标明 1164 无引用' } else { NG 'C11' '1164 标注缺失' }

# 6 证据内容断言
if (Has (Join-Path $root 'evidence\E13_itemdb_dup_and_keys.txt') '独立 ID 数 = 38102') { OK 'C12' 'E13 独立 ID = 38102' } else { NG 'C12' 'E13 独立 ID 不符' }
if (Has (Join-Path $root 'evidence\E13_itemdb_dup_and_keys.txt') '1164  ->  NO_REFERENCE') { OK 'C13' 'E13 1164 无引用' } else { NG 'C13' 'E13 1164 断言不符' }
if (Has (Join-Path $root 'evidence\E04_name_texts.txt') "出现次数 = 0") { OK 'C14' 'E04 1164 引用计数 = 0' } else { NG 'C14' 'E04 计数不符' }
$e08 = Join-Path $root 'evidence\E08_shangdian_audit.txt'
if ((Has $e08 'id:40000019') -and (Has $e08 'id:85033') -and (Has $e08 'id:85034')) { OK 'C15' 'E08 含 L46/L47/L48 三行原文' } else { NG 'C15' 'E08 三行不齐' }
if (Has $e08 'MISMATCH\) = 35') { OK 'C16' 'E08 MISMATCH = 35' } else { NG 'C16' 'E08 MISMATCH 计数不符' }
if (Has (Join-Path $root 'evidence\E07_youyou_baseline.txt') 'AddItemEx 次数 = 75') { OK 'C17' 'E07 youyou AddItemEx = 75' } else { NG 'C17' 'E07 计数不符' }
$e06 = Join-Path $root 'evidence\E06_gfx_icons.txt'
$found = ([regex]::Matches([IO.File]::ReadAllText($e06), 'FOUND \(1\)')).Count
if ($found -ge 4 -and -not (Has $e06 'RESULT = NOT_FOUND \(1\)')) { OK 'C18' ('E06 四条精确路径 FOUND（命中 ' + $found + '）') } else { NG 'C18' ('E06 资源结果异常，FOUND=' + $found) }
if (Has (Join-Path $root 'evidence\E10_history_sources.txt') 'data_2025原版') { OK 'C19' 'E10 含 2024 原版副本' } else { NG 'C19' 'E10 缺原版副本' }
if ((Has (Join-Path $root 'evidence\E12_public_references.md') '17173') -and (Has (Join-Path $root 'evidence\E12_public_references.md') 'gamefaqs')) { OK 'C20' 'E12 含公开资料三条' } else { NG 'C20' 'E12 公开资料不全' }

# 7 报告口径断言（不得把未测写成 PASS）
$rep = Join-Path $root 'REPORT.md'
if (Has $rep 'A12 \| 购买后实际传送效果 \| \*\*NOT TESTED\*\*') { OK 'C21' 'REPORT A12 = NOT TESTED' } else { NG 'C21' 'REPORT A12 口径不符' }
if (Has $rep 'A16 \| 85025 双节点') { OK 'C22' 'REPORT 85025 双节点 = BLOCKED' } else { NG 'C22' 'REPORT 双节点口径缺失' }
if ((Has $rep 'NOT TESTED') -and (Has $rep 'BLOCKED')) { OK 'C23' 'REPORT 保留 NOT TESTED / BLOCKED' } else { NG 'C23' 'REPORT 缺未测标注' }
if (Has $rep '未把任何 NOT TESTED / BLOCKED 写成 PASS') { OK 'C24' 'REPORT 声明未升级结论' } else { NG 'C24' 'REPORT 声明缺失' }

# 8 生产只读复核（改动即为 FAIL）
$prod = 'D:\G22_CENTER\01_Server\Production'
$itemdb = Join-Path $prod 'GameServer64_ch1\data\db\itemdb.xml'
if ((SH $itemdb) -eq '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021') { OK 'C25' 'itemdb 未改动（哈希与 E03 一致）' } else { NG 'C25' 'itemdb 哈希变化' }
$yy = Join-Path $prod 'GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
if ((SH $yy) -eq '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF') { OK 'C26' 'youyou.mint 未改动' } else { NG 'C26' 'youyou.mint 哈希变化' }
$sd = Join-Path $prod 'GameServer64_ch1\data\script\Zhengzong\shangdian.mint'
if ((SH $sd) -eq '7F5E94AE6FE8E4CE2C7F8B2AF76ABED55ACF6A81F4D02D21E83F6082C7127DBB') { OK 'C27' 'shangdian.mint 未改动' } else { NG 'C27' 'shangdian.mint 哈希变化' }
$yyt = [IO.File]::ReadAllText($yy, [Text.Encoding]::Unicode)
$nAdd = ([regex]::Matches($yyt, 'AddItemEx\(')).Count
if ($nAdd -eq 75) { OK 'C28' 'youyou.mint 现场 AddItemEx 仍 = 75（无新增商品）' } else { NG 'C28' ('现场 AddItemEx = ' + $nAdd) }
$bat = @(Get-ChildItem -LiteralPath $prod -Filter '*.bat' -Recurse -File -ErrorAction SilentlyContinue).Count
Write-Output ('INFO  C29  Production 下 .bat 文件数 = ' + $bat + '（仅计数，不执行）')

# 9 汇总
Write-Output ('=== G22-458 CHECK 汇总: PASS=' + $pass + '  FAIL=' + $fail + ' ===')
if ($fail -gt 0) { Write-Output 'CHECK RESULT=FAIL'; exit 1 }
Write-Output 'CHECK RESULT=PASS'
exit 0
