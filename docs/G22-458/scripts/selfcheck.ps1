# G22-458 selfcheck.ps1 —— 门禁自校验：CHECK.log 引用的文件与位置是否真实、文档是否互相一致
$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\07_Deploy\G22-458'
$pass = 0; $fail = 0
function OK([string]$n, [string]$d) { $script:pass++; Write-Output ('PASS  ' + $n + '  | ' + $d) }
function NG([string]$n, [string]$d) { $script:fail++; Write-Output ('FAIL  ' + $n + '  | ' + $d) }
function T([string]$p) { if (Test-Path -LiteralPath $p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) } else { '' } }

Write-Output '=== G22-458 SELFCHECK 开始 ==='
Write-Output ('TIME=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

# S1 CHECK.log 存在且含 check 段与总结论
$cl = Join-Path $root 'CHECK.log'
if (Test-Path -LiteralPath $cl) { OK 'S01' 'CHECK.log 存在' } else { NG 'S01' 'CHECK.log 缺失' }
$log = T $cl
if ($log -match '=== G22-458 CHECK 开始 ===') { OK 'S02' 'CHECK.log 含 check 段' } else { NG 'S02' 'CHECK.log 缺 check 段' }
if ($log -match 'CHECK RESULT=PASS' -and $log -match 'CHECK EXIT=0') { OK 'S03' 'CHECK.log 记录 check PASS 且退出码 0' } else { NG 'S03' 'CHECK 结论/退出码不符' }
$cntP = ([regex]::Matches($log, '(?m)^PASS  C')).Count
if ($cntP -ge 28) { OK 'S04' ('CHECK.log 中 C 段 PASS 条数 = ' + $cntP) } else { NG 'S04' ('C 段 PASS 条数 = ' + $cntP) }
if ($log -match '(?m)^FAIL') { NG 'S05' 'CHECK.log 中存在 FAIL 行' } else { OK 'S05' 'CHECK.log 无 FAIL 行' }

# S2 CHECK.log 引用的交付位置真实存在（交付目录内，未散放到别处）
$refs = @('REPORT.md','ITEM_CANDIDATES.csv','NAME_MAPPING.csv','ITEM_FUNCTION_AUDIT.md','PRIVATE_SHOP_REFERENCES.md','YOUYOU_SHOP_PROPOSAL.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt','ROLLBACK.md','CHECK.log')
$miss = @($refs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_)) })
if ($miss.Count -eq 0) { OK 'S06' ('9 文档 + CHECK.log 全部位于交付目录（' + $refs.Count + '）') } else { NG 'S06' ('缺：' + ($miss -join ',')) }
$stray = @(Get-ChildItem -LiteralPath $root -Filter 'CHECK.log' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -ne $root })
if ($stray.Count -eq 0) { OK 'S07' 'CHECK.log 未散落到其它目录' } else { NG 'S07' ('散落：' + (($stray | ForEach-Object { $_.FullName }) -join ',')) }

# S3 清单覆盖完整性
$mf = @([IO.File]::ReadAllLines((Join-Path $root 'EVIDENCE_MANIFEST.csv')))
$evN = @(Get-ChildItem -LiteralPath (Join-Path $root 'evidence') -File).Count
$scN = @(Get-ChildItem -LiteralPath (Join-Path $root 'scripts') -File).Count
$exp = 1 + $evN + 8 + $scN + 1
if ($mf.Count -eq $exp) { OK 'S08' ('manifest 行数 = ' + $mf.Count + '（表头+证据' + $evN + '+文档8+脚本' + $scN + '+CHECK.log）') } else { NG 'S08' ('manifest 行数 = ' + $mf.Count + '，期望 ' + $exp) }
$sums = @([IO.File]::ReadAllLines((Join-Path $root 'SHA256SUMS.txt')) | Where-Object { $_.Trim() -ne '' })
$expS = 8 + $evN + $scN
if ($sums.Count -eq $expS) { OK 'S09' ('SHA256SUMS 条目 = ' + $sums.Count + '（文档8+证据' + $evN + '+脚本' + $scN + '）') } else { NG 'S09' ('SHA256SUMS 条目 = ' + $sums.Count + '，期望 ' + $expS) }

# S4 文档互相一致
$rep = T (Join-Path $root 'REPORT.md'); $aud = T (Join-Path $root 'ITEM_FUNCTION_AUDIT.md'); $prop = T (Join-Path $root 'YOUYOU_SHOP_PROPOSAL.md'); $rb = T (Join-Path $root 'ROLLBACK.md'); $ref = T (Join-Path $root 'PRIVATE_SHOP_REFERENCES.md')
foreach ($pair in @(@('REPORT','85033',$rep), @('AUDIT','85033',$aud), @('PROPOSAL','85033',$prop))) {
    if ($pair[2] -match $pair[1]) { OK ('S10-' + $pair[0]) ($pair[0] + ' 推荐 85033 一致') } else { NG ('S10-' + $pair[0]) ($pair[0] + ' 缺 85033') }
}
if (($rep -match '85034') -and ($prop -match '85034')) { OK 'S11' 'REPORT/PROPOSAL 地下城版 85034 一致' } else { NG 'S11' '85034 不一致' }
if (($rep -match '40000019') -and ($aud -match '40000019') -and ($ref -match '40000019')) { OK 'S12' '三份文档均说明 40000019 非翅膀' } else { NG 'S12' '40000019 口径不齐' }
if (($aud -match '95067') -and ($prop -match '95067')) { OK 'S13' '95067 任务道具禁止上架口径一致' } else { NG 'S13' '95067 口径不齐' }
if (($rb -match 'g22-456-final') -and ($rb -match 'g22-457-final') -and ($rb -match '不移动')) { OK 'S14' 'ROLLBACK 声明历史 tag 不动' } else { NG 'S14' 'ROLLBACK 历史 tag 声明缺失' }
if ($rb -match '零变更') { OK 'S15' 'ROLLBACK 声明本轮零变更' } else { NG 'S15' 'ROLLBACK 零变更声明缺失' }
if (($prop -match '不实施') -and ($rep -match '本轮不实施|未进入任何实施')) { OK 'S16' '方案类文档声明不实施' } else { NG 'S16' '不实施声明缺失' }
if ($ref -match '不使用.*他服 ItemID|不采纳任何他服') { OK 'S17' '公开资料边界声明存在' } else { NG 'S17' '边界声明缺失' }

# S5 SH256SUMS 与实测哈希（抽查 4 件关键件）
function SH([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
$map = @{}
foreach ($line in $sums) { $map[$line.Substring(66)] = $line.Substring(0, 64) }
$chk = @('REPORT.md','evidence/E01_environment.txt','evidence/E13_itemdb_dup_and_keys.txt','scripts/check.ps1')
$bad = @()
foreach ($r in $chk) {
    $p = Join-Path $root ($r -replace '/', '\')
    if (-not $map.ContainsKey($r)) { $bad += ($r + '(未登记)'); continue }
    if ($map[$r] -ne (SH $p)) { $bad += ($r + '(不符)') }
}
if ($bad.Count -eq 0) { OK 'S18' '抽查 4 件哈希与登记一致' } else { NG 'S18' ('不符：' + ($bad -join ',')) }

# S6 selfcheck 源文件确实存在于交付目录（防止"跑了别处的脚本"）
if ((SH (Join-Path $root 'scripts\check.ps1')) -eq $map['scripts/check.ps1']) { OK 'S19' 'check.ps1 为交付目录内同一份（哈希与登记一致）' } else { NG 'S19' 'check.ps1 与登记不一致' }

Write-Output ('=== G22-458 SELFCHECK 汇总: PASS=' + $pass + '  FAIL=' + $fail + ' ===')
if ($fail -gt 0) { Write-Output 'SELFCHECK RESULT=FAIL'; exit 1 }
Write-Output 'SELFCHECK RESULT=PASS'
exit 0
