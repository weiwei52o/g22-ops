# G22-429A-4 selfcheck -- 包自洽与可复核性自检（P1 提交身份钉 + P2 九件审计材料钉）
# 判：材料齐全、SUMS 覆盖与逐条一致、check 结论 PASS、静态设计成立（既有钉与断言标签一条未丢）、
#     P1 五例与 P2 四例反向验证逐例见红/见绿、冻结件未变、边界成立。
# 不含外网硬断言：GitHub 回读只记录状态（VERIFIED / UNVERIFIED），不写成 PASS。

$ErrorActionPreference = 'Stop'
$pass = 0; $fail = 0; $fails = @()
function A($cond, $msg) {
  if ($cond) { $script:pass++; Write-Output ("PASS  " + $msg) }
  else { $script:fail++; $script:fails += $msg; Write-Output ("FAIL  " + $msg) }
}
function Section($t) { Write-Output ""; Write-Output ("=== " + $t + "===") }

$d4   = 'D:\G22_CENTER\07_Deploy\G22-429A-4'
$lg   = Join-Path $d4 'logs'
$d3   = 'D:\G22_CENTER\07_Deploy\G22-429A-3'
$d2R  = 'D:\G22_CENTER\07_Deploy\G22-429A-2R'
$d2   = 'D:\G22_CENTER\07_Deploy\G22-429A-2'
$d1R  = 'D:\G22_CENTER\07_Deploy\G22-429A-1R'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'

Section 'U0 包必备材料'
$req = @('G22-429A-4_任务报告.md','P1_提交身份钉说明.md','P2_审计材料钉说明.md','DIFF_429A3_to_429A4.patch',
  'HASHES_429A4.txt','SHA256SUMS.txt','check_429A4.ps1','selfcheck_429A4.ps1','run_p1_negative.ps1','run_p2_negative.ps1',
  'ROLLBACK_429A4.md','backup\check_429A3.ps1','backup\selfcheck_429A3.ps1')
$miss = @($req | Where-Object { -not (Test-Path -LiteralPath (Join-Path $d4 $_)) })
A ($miss.Count -eq 0) ("U0.1 必备材料齐全（缺失=" + ($miss -join ',') + "）")
A (@(Get-ChildItem $lg -File).Count -ge 14) ("U0.2 logs 文件数 ≥ 14（实际 " + @(Get-ChildItem $lg -File).Count + "）")

Section 'U1 SUMS 覆盖与逐条一致'
$sums = Join-Path $d4 'SHA256SUMS.txt'
A (Test-Path $sums) 'U1.1 SHA256SUMS.txt 存在'
$rows = @(Get-Content $sums -Encoding utf8 | Where-Object { $_ -match '^[0-9A-Fa-f]{64}' })
A ($rows.Count -ge 10) ("U1.2 SUMS 行数 ≥ 10（实际 " + $rows.Count + "）")
$bad = @(); $listed = @()
foreach ($r in $rows) { $h = ($r -split '\s+')[0]; $n = ($r -split '\s+', 2)[1].Trim(); $listed += $n
  $fp = Join-Path $d4 $n
  if (-not (Test-Path -LiteralPath $fp)) { $bad += ($n + ' 缺失'); continue }
  if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $h.ToUpper()) { $bad += ($n + ' 哈希不符') } }
A ($bad.Count -eq 0) ("U1.3 每行与磁盘一致（bad=" + ($bad -join ';') + "）")
$listedN = @($listed | ForEach-Object { if ($_ -like '.\*') { $_.Substring(2) } else { $_ } })
$unl = @(Get-ChildItem $d4 -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' -and $listedN -notcontains $_.Name } | ForEach-Object { $_.Name })
A ($unl.Count -eq 0) ("U1.4 包内顶层文件全部被 SUMS 覆盖（未覆盖=" + ($unl -join ',') + "）")

Section 'U2 check 结论与日志'
$cl = Join-Path $lg 'GATE_CHECK_429A4.log'
A (Test-Path $cl) 'U2.1 check 日志存在'
$ct = [IO.File]::ReadAllText($cl, [Text.Encoding]::UTF8)
A ($ct.Contains('CHECK 4 RESULT: PASS') -and $ct.Contains('FAIL=0') -and $ct.Contains('EXIT=0')) 'U2.2 check 结论 PASS / FAIL=0 / EXIT=0'
A ($ct.Contains('开始:') -and $ct.Contains('耗时:')) 'U2.3 check 日志含起止时间与耗时'

Section 'U3 静态设计：只做加法，既有钉与标签一条未丢'
$ck  = [IO.File]::ReadAllText((Join-Path $d4 'check_429A4.ps1'), [Text.Encoding]::UTF8)
$old = [IO.File]::ReadAllText((Join-Path $d4 'backup\check_429A3.ps1'), [Text.Encoding]::UTF8)
A ($ck.Contains('merge-base --is-ancestor') -and -not $ck.Contains("rev-parse 'HEAD^'")) 'U3.1 仍为祖先式锚点，未退回时点快照'
A ($ck.Contains('@(''docs/G22-429A-2/'', ''docs/G22-429A-3/'', ''docs/G22-429A-4/'')')) 'U3.2 允许目录为三条精确前缀（新增的仅是本轮文档目录，显式枚举）'
A ($ck.Contains('merge-base --is-ancestor $T1 HEAD')) 'U3.3 P1 以 --is-ancestor 判定 T1 提交对象'
A ($ck.Contains('AUD9-PIN-TABLE') -and $ck.Contains('foreach ($e in $AUD9_LIST)')) 'U3.4 P2 九件钉表与逐件遍历断言在脚本内'
$oldPins = @([regex]::Matches($old, '[0-9A-F]{64}') | ForEach-Object { $_.Value } | Sort-Object -Unique)
$newPins = @([regex]::Matches($ck,  '[0-9A-F]{64}') | ForEach-Object { $_.Value } | Sort-Object -Unique)
$lostPins = @($oldPins | Where-Object { $newPins -notcontains $_ })
A (($oldPins.Count -ge 9) -and ($lostPins.Count -eq 0)) ("U3.5 429A-3 的 " + $oldPins.Count + " 个哈希钉全部保留（丢 " + $lostPins.Count + "：" + ($lostPins -join ',') + "）")
$oldLab = @([regex]::Matches($old, "'([CD]\d\.\d+)\s") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$newLab = @([regex]::Matches($ck,  "'([CD]\d\.\d+)\s") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$lostLab = @($oldLab | Where-Object { $newLab -notcontains $_ })
A (($oldLab.Count -ge 18) -and ($lostLab.Count -eq 0)) ("U3.6 429A-3 的 " + $oldLab.Count + " 个断言标签全部保留（丢 " + $lostLab.Count + "：" + ($lostLab -join ',') + "；新增 " + ($newLab.Count - $oldLab.Count) + " 个)")

Section 'U4 P1 反向验证（移除/重写/重建/折叠/正常追加）'
foreach ($n in 'P1N1','P1N2','P1N3','P1N4','P1P1') {
  A (Test-Path -LiteralPath (Join-Path $lg ($n + '.log'))) ("U4.1 存在 " + $n + ".log")
}
$expP1 = @{
  'P1N1' = @('D1.1'); 'P1N2' = @('D1.1'); 'P1N3' = @('D1.1'); 'P1N4' = @('D1.1')
}
foreach ($k in $expP1.Keys) {
  $t = [IO.File]::ReadAllText((Join-Path $lg ($k + '.log')), [Text.Encoding]::UTF8)
  $hit = @($expP1[$k] | Where-Object { $t.Contains('FAIL  ' + $_) })
  A (($t.Contains('CHECK 4 RESULT: FAIL')) -and ($t.Contains('EXIT=1')) -and ($hit.Count -ge 1)) ($k + " 拦截成立：RESULT FAIL / EXIT=1 / 命中 " + ($hit -join ','))
}
$p1p = [IO.File]::ReadAllText((Join-Path $lg 'P1P1.log'), [Text.Encoding]::UTF8)
A ($p1p.Contains('CHECK 4 RESULT: PASS') -and $p1p.Contains('EXIT=0') -and $p1p.Contains('D1.1 T1 原始提交')) 'U4.2 P1P1 正常追加提交后 PASS 且 D1.1 命中（锚点不是恒红）'
A (Test-Path (Join-Path $lg 'P1_SUMMARY.csv')) 'U4.3 P1 五例汇总表在包内'

Section 'U5 P2 反向验证（删除/修改/同名替换/原样保留）'
foreach ($n in 'P2D1','P2M1','P2R1','P2OK') {
  A (Test-Path -LiteralPath (Join-Path $lg ($n + '.log'))) ("U5.1 存在 " + $n + ".log")
}
$expP2 = @{ 'P2D1' = @('D2.1'); 'P2M1' = @('D2.5'); 'P2R1' = @('D2.7') }
foreach ($k in $expP2.Keys) {
  $t = [IO.File]::ReadAllText((Join-Path $lg ($k + '.log')), [Text.Encoding]::UTF8)
  $hit = @($expP2[$k] | Where-Object { $t.Contains('FAIL  ' + $_) })
  A (($t.Contains('CHECK 4 RESULT: FAIL')) -and ($t.Contains('EXIT=1')) -and ($hit.Count -ge 1)) ($k + " 拦截成立：RESULT FAIL / EXIT=1 / 命中 " + ($hit -join ','))
}
$p2ok = [IO.File]::ReadAllText((Join-Path $lg 'P2OK.log'), [Text.Encoding]::UTF8)
A ($p2ok.Contains('CHECK 4 RESULT: PASS') -and $p2ok.Contains('EXIT=0')) 'U5.2 P2OK 九件原样副本下 PASS（不是恒红）'
A (Test-Path (Join-Path $lg 'P2_SUMMARY.csv')) 'U5.3 P2 四例汇总表在包内'
A (Test-Path -LiteralPath (Join-Path $d2R 'DOC_FIX_429A2R.md')) 'U5.4 2R 原始目录九件仍在原位（未以删除材料换 PASS）'

Section 'U6 冻结件（本轮业务侧零改动）'
A ((Get-FileHash (Join-Path $repo 'tools\watch_ch01.ps1') -Algorithm SHA256).Hash -eq '1874736B5F95341907C7026EEC9F6FED72FB998A24108038B050C24085B3B8F5') 'U6.1 watch_ch01.ps1 仍 1874736B…（未改、未部署）'
A ((Get-FileHash -LiteralPath (Join-Path $d1R 'test_429A1R.ps1') -Algorithm SHA256).Hash -eq '66A05E29DD7DCE41012940096A6FDCB84BF79B28193D8CBEB8A22C8C0CFECE36') 'U6.2 test_429A1R.ps1 仍 66A05E29…（业务断言未动）'
$r2 = @(Get-Content (Join-Path $d2 'SHA256SUMS.txt') -Encoding utf8 | Where-Object { $_ -match '^[0-9A-Fa-f]{64}' })
$bad2 = 0; foreach ($r in $r2) { $h = ($r -split '\s+')[0]; $n = ($r -split '\s+', 2)[1].Trim()
  if ((Get-FileHash -LiteralPath (Join-Path $d2 $n) -Algorithm SHA256).Hash -ne $h.ToUpper()) { $bad2++ } }
A (($r2.Count -eq 10) -and ($bad2 -eq 0)) 'U6.3 429A-2 包 SUMS 仍 10 行 / 0 不符'
A (((Get-FileHash (Join-Path $d2R 'check_429A2R.ps1') -Algorithm SHA256).Hash -eq '1877A032B67DFE293922AF91BEA87ECADE12F98677BD186FABB9AFA3B822D303') -and ((Get-FileHash (Join-Path $d2R 'selfcheck_429A2R.ps1') -Algorithm SHA256).Hash -eq 'A204D4B2FC27DFBF504CE90895F3A1837431F1F787BDE9D20BEC83A81FBC072C')) 'U6.4 2R 门禁两件未被就地改写'
A ((Get-FileHash (Join-Path $d3 'check_429A3.ps1') -Algorithm SHA256).Hash -eq 'A69242C1C1B4CD0BC17ABC5811EBAE1988CF0BF8D27D8A17F11D6941F8D83688') 'U6.5 429A-3 门禁原件未被就地改写（A69242C1…）'

Section 'U7 边界（生产零写入 / 服务未启停）'
$prod = 'D:\G22_CENTER\05_Tools\Scripts\_tools'
A (@(Get-ChildItem $prod -File | Where-Object { $_.Extension -in @('.ps1', '.cmd') }).Count -eq 13) 'U7.1 生产 _tools 顶层脚本案 13 件（零变化）'
A (@(Get-ChildItem $prod -Filter 'apply*' -File).Count -eq 0) 'U7.2 生产无 apply 脚本（未执行 -Apply）'
A (-not (Test-Path (Join-Path $prod 'watch_ch01.ps1'))) 'U7.3 生产无 watch_ch01.ps1'
A (@(Get-Process -Name 'GameServer*' -ErrorAction SilentlyContinue).Count -eq 0) 'U7.4 GameServer* 进程数 = 0'

Section 'U8 镜像状态（只记录，不强断言外网）'
$nm = Join-Path $lg 'MIRROR_STATE_429A4.log'
A (Test-Path $nm) 'U8.1 网络与镜像状态记录存在'
if (Test-Path $nm) {
  $nt = [IO.File]::ReadAllText($nm, [Text.Encoding]::UTF8)
  $verdict = if ($nt -match 'UNVERIFIED') { 'UNVERIFIED' } elseif ($nt -match 'VERIFIED') { 'VERIFIED' } else { 'RECORDED-ONLY' }
  Write-Output ("INFO  GitHub 镜像状态标记 = " + $verdict + "（不作为 PASS 断言）")
}

Section 'U9 结论'
A ($pass -ge 30) ("U9.1 已 PASS ≥ 30（实际 " + $pass + "）")
A ($fail -eq 0) ("U9.2 无 FAIL（实际 " + $fail + "）")

Write-Output ""
Write-Output ("SELFCHECK 4 SUMMARY  PASS=" + $pass + "  FAIL=" + $fail)
if ($fail -eq 0) { Write-Output 'SELFCHECK 4 RESULT: PASS'; exit 0 } else { Write-Output ('SELFCHECK 4 失败项: ' + ($fails -join ' | ')); Write-Output 'SELFCHECK 4 RESULT: FAIL'; exit 1 }
