# G22-429A-4 check -- 在 429A-3 祖先锚点基础上，补 P1（固定 T1 原始提交身份）与 P2（2R 九件审计材料哈希钉）
# 变更来源：G22-429A-3R 复核报告 §5（P1）/§7（P2），只做加法，不改任何既有业务断言
# 相对 429A-3 的四处改动（逐项可解释，见 P1/P2 修复说明）：
#   1) 新增 $T1 = d900334…（T1 原始提交完整 SHA），D1 段以 --is-ancestor 判定其仍为 HEAD 祖先，
#      并用「父提交位置钉 + 提交主题钉 + tree 钉」锁定提交身份，不以文件存在/同名/相似替代。
#   2) 新增 $AUD9 九件审计材料哈希钉表，来源为 2R 原始交付目录 HASHES_429A2R.txt（D2.10 交叉核验来源）。
#   3) $ALLOWED 由两条显式扩为三条，新增 'docs/G22-429A-4/'（本轮 P1/P2 整改文档目录，仍为精确前缀白名单）。
#   4) 其余 C0–C6 段断言全部保留；-AuditDir 仅供隔离副本反向验证指向变异目录，默认指向 2R 原始目录。
# 沙箱：-Sandbox 只降级一条远端基线断言，跳过清单必须恰好 1 条（由 C6.2 反向自检）。

param(
  [string]$Repo = 'D:\G22_CENTER\04_Repository\g22-ops',
  [switch]$Sandbox,
  [string]$AuditDir = 'D:\G22_CENTER\07_Deploy\G22-429A-2R'
)
$sw4 = [Diagnostics.Stopwatch]::StartNew()
Write-Output ("开始: " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + "  仓库=" + $Repo + "  Sandbox=" + [bool]$Sandbox + "  AuditDir=" + $AuditDir)

$ErrorActionPreference = 'Stop'
$pass = 0; $fail = 0; $fails = @(); $skipped = @()
function A($cond, $msg) {
  if ($cond) { $script:pass++; Write-Output ("PASS  " + $msg) }
  else { $script:fail++; $script:fails += $msg; Write-Output ("FAIL  " + $msg) }
}
function Section($t) { Write-Output ""; Write-Output ("=== " + $t + "===") }

$git     = 'C:\Program Files\Git\cmd\git.exe'
$CANON   = 'D:\G22_CENTER\04_Repository\g22-ops'
$d4      = 'D:\G22_CENTER\07_Deploy\G22-429A-4'
$d3      = 'D:\G22_CENTER\07_Deploy\G22-429A-3'
$d2R     = 'D:\G22_CENTER\07_Deploy\G22-429A-2R'
$d2      = 'D:\G22_CENTER\07_Deploy\G22-429A-2'
$d1R     = 'D:\G22_CENTER\07_Deploy\G22-429A-1R'
$lg      = Join-Path $d4 'logs'
$BASE    = '02cc48eb8bc383220195dd1e5260abbfdb3d1d3d'
$ANCHOR3 = '541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc'
$T1      = 'd9003349adab472dc4bf073514017a229bac7064'          # REQUIRED-T1-ANCHOR
$T1_TREE = '93902d4514907a6c00e0810896ea906d8fd10459'
$T1_SUBJ = 'docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）'
$DOC_OLD = '0153951A91F87F31164B9DF7935C1AFB87B79C80D92A05A0DD4BD7B6A8560902'
$ALLOWED = @('docs/G22-429A-2/', 'docs/G22-429A-3/', 'docs/G22-429A-4/')
$AUD9_LIST = @(                                                          # AUD9-PIN-TABLE
  @('DOC_FIX_429A2R.md',          '1BA64376B790EF6D10A8597F7B259751A1632FE5FD2C231B0EFD4B166AB90DBA'),
  @('GATE_AUDIT_429A2R.md',       'EF4708CFF7AADCD07FF32B07A63BB52D13B58967D009105DA6F56E04E0B67A3D'),
  @('MUTATION_AUDIT_429A2R.md',   '51F39950367C56A583C44D733841D828009A9051E757C0C99BE7ECA525543104'),
  @('NORMALIZE_AUDIT_429A2R.md',  '2F995BA99AFCBFA7278625640655B34110146E598A0D4DDDF17A0151ED2F7727'),
  @('REPORT_429A2R.md',           '442654B86EDEDF91FC19BE15FABB8C5781E3E1F290F7D62BA7307C280AD3475B'),
  @('MIRROR_429A2R.md',           '87DE2EE85928C43E114AD4C2CE4F914F658945C7F473FBBFD4B807026D05EE01'),
  @('NETWORK_INCIDENT_2R.md',     'C1F479E9F3263A388C44DC6A04F91EC97BD63CA235F8855017591CDF757411E0'),
  @('repro_t8_13.ps1',            'BFBBF4FDA39D9D374630060FF4CE761B8A4B3CB4F906BAF6FF756DAF9A1100B9'),
  @('HASHES_429A2R.txt',          'A3C22F4431BBD2C45EC4F0D2AFC44461127C87DF281E277122771B4211A538A8')
)
$SELF    = $MyInvocation.MyCommand.Path

Section 'C0 运行口径（规范仓库 / 沙箱白名单）'
$isCanon = ([IO.Path]::GetFullPath($Repo).TrimEnd('\') -eq $CANON)
A (($isCanon -and -not $Sandbox) -or ((-not $isCanon) -and $Sandbox)) ("C0.1 运行口径合法：规范仓库不带 -Sandbox，隔离克隆必须带 -Sandbox（Repo=" + $Repo + "，Sandbox=" + $Sandbox + "）")
$selfTxt = [IO.File]::ReadAllText($SELF, [Text.Encoding]::UTF8)
A ($selfTxt.Contains('SANDBOX-SKIP-ALLOWLIST')) 'C0.2 沙箱跳过项以显式白名单常量表达（可静态核对）'
A ($selfTxt.Contains('--is-ancestor') -and $selfTxt.Contains('BASE..HEAD')) 'C0.3 脚本内使用祖先判定与区间范围判定，而非等值快照'
A ($selfTxt.Contains('REQUIRED-T1-ANCHOR') -and $selfTxt.Contains('AUD9-PIN-TABLE')) 'C0.4 P1 提交身份钉与 P2 九件钉表在脚本内以显式常量表达'

Section 'C1 单调锚点：历史基线 + 本轮锚点 + 全区间范围'
& $git -C $Repo merge-base --is-ancestor $BASE HEAD 2>$null
A ($LASTEXITCODE -eq 0) 'C1.1 02cc48e 仍是 HEAD 的祖先（历史基线存在，归档链未被改写/强推）'
& $git -C $Repo merge-base --is-ancestor $ANCHOR3 HEAD 2>$null
A ($LASTEXITCODE -eq 0) ("C1.2 ANCHOR3（" + $ANCHOR3.Substring(0,7) + "）是 HEAD 的祖先（长期锚点成立）")
$head = (& $git -C $Repo rev-parse HEAD).Trim()
A ($head -ne $BASE) 'C1.3 HEAD 未退回到历史基线（提交确实向前推进）'
$st = @(& $git -C $Repo status --porcelain)
$trackedMod = @($st | Where-Object { -not $_.StartsWith('??') })
$untracked  = @($st | Where-Object { $_.StartsWith('??') })
A ($trackedMod.Count -eq 0) ("C1.4 已跟踪文件无未提交修改（" + $trackedMod.Count + " 行）")
A ($untracked.Count -eq 0) ("C1.5 无未跟踪文件（" + $untracked.Count + " 行）")
$cnt = [int]((& $git -C $Repo rev-list --count HEAD).Trim())
A ($cnt -ge 226) ("C1.6 提交数 ≥ 226（单调下限，实际 " + $cnt + "）")
$rangeNames = @(& $git -C $Repo -c core.quotePath=false log --name-only --format= ($BASE + '..HEAD') 2>$null | Where-Object { $_ -ne '' } | Sort-Object -Unique)
$viol = @(); foreach ($n in $rangeNames) { $ok = $false; foreach ($p in $ALLOWED) { if ($n.StartsWith($p)) { $ok = $true } }; if (-not $ok) { $viol += $n } }
A (($rangeNames.Count -ge 1) -and ($viol.Count -eq 0)) ("C1.7 02cc48e..HEAD 全部提交只动允许目录（文件 " + $rangeNames.Count + " 个，越界 " + $viol.Count + " 个：[" + ($viol -join ';') + "]）")
$headNames = @(& $git -C $Repo -c core.quotePath=false show --name-only --format= HEAD | Where-Object { $_ -ne '' })
$hv = @(); foreach ($n in $headNames) { $ok = $false; foreach ($p in $ALLOWED) { if ($n.StartsWith($p)) { $ok = $true } }; if (-not $ok) { $hv += $n } }
A (($headNames.Count -ge 1) -and ($hv.Count -eq 0)) ("C1.8 HEAD 只动允许目录（" + $headNames.Count + " 个，越界 " + $hv.Count + "）")
$dels = @(& $git -C $Repo -c core.quotePath=false log --diff-filter=D --name-only --format= ($BASE + '..HEAD') 2>$null | Where-Object { $_ -ne '' })
A ($dels.Count -eq 0) ("C1.9 02cc48e..HEAD 无任何删除（实际 " + $dels.Count + "：" + ($dels -join ';') + "）")
$anSubj = (& $git -C $Repo log -1 --format=%s $ANCHOR3).Trim()
A ($anSubj.Contains('G22-429A-3')) ("C1.10 ANCHOR3 提交主题含 G22-429A-3（实际：" + $anSubj + "）")
if ($Sandbox) {
  $skipped += 'C1.11 远端 origin/main == HEAD'
  Write-Output ("INFO  C1.11 跳过（沙箱模式，SANDBOX-SKIP-ALLOWLIST 白名单第 1/1 项）：远端基线不参与判定")
} else {
  $orim = ((& $git -C $Repo ls-remote origin refs/heads/main) -join ' ')
  A ($orim.StartsWith($head)) 'C1.11 Gitea origin/main == HEAD'
}
A ($selfTxt.Contains('SANDBOX-SKIP-ALLOWLIST') -and (@([regex]::Matches($selfTxt, "skipped \+= '")).Count -eq 1)) 'C1.12 脚本内只有一处跳过注入点（跳过面不可扩散）'

Section 'D1 P1：T1 原始提交身份必须仍为 HEAD 祖先（提交身份，不是文件名/内容相似）'
& $git -C $Repo merge-base --is-ancestor $T1 HEAD 2>$null
A ($LASTEXITCODE -eq 0) ("D1.1 T1 原始提交（" + $T1.Substring(0,7) + "）仍是 HEAD 的祖先（锚点之后的末端提交身份未被静默移除/改写）")
$t1Parent = ''
try { $t1Parent = ((& $git -C $Repo rev-parse ($T1 + '^') 2>$null) -join '').Trim() } catch { $t1Parent = '' }
A ($t1Parent -eq $ANCHOR3) ("D1.2 T1 的父提交 == ANCHOR3（位置钉：T1 必须紧贴 ANCHOR3，实际 " + $(if ($t1Parent.Length -ge 7) { $t1Parent.Substring(0,7) } else { $t1Parent }) + "）")
$t1Subj = ''
try { $t1Subj = ((& $git -C $Repo log -1 --format=%s $T1 2>$null) -join ' ').Trim() } catch { $t1Subj = '' }
A ($t1Subj -eq $T1_SUBJ) ("D1.3 T1 提交主题逐字匹配（提交身份钉，实际：" + $t1Subj + "）")
$t1Tree = ''
try { $t1Tree = ((& $git -C $Repo rev-parse ($T1 + '^{tree}') 2>$null) -join '').Trim() } catch { $t1Tree = '' }
A ($t1Tree -eq $T1_TREE) ("D1.4 T1 提交 tree == 93902d45…（内容级身份钉，实际 " + $(if ($t1Tree.Length -ge 8) { $t1Tree.Substring(0,8) } else { $t1Tree }) + "…）")
$t1Use = @([regex]::Matches($selfTxt, '\$T1\b')).Count
A (($t1Use -ge 3) -and ($selfTxt.Contains('merge-base --is-ancestor $T1 HEAD'))) ("D1.5 P1 判定基于 " + '$T1' + " 提交对象（引用 " + $t1Use + " 处），而非文件存在性/同名/内容相似")
$patT1File = 'Test' + '-Path[^\r\n]*T1_'
A (-not ($selfTxt -match $patT1File)) 'D1.6 脚本内不存在「以 T1 文档文件是否存在」替代提交身份判定的写法'

Section 'D2 P2：2R 九件审计材料存在且哈希匹配（钉来源：HASHES_429A2R.txt）'
A ($AUD9_LIST.Count -eq 9) ("D2.0 审计材料钉表条数 = 9（实际 " + $AUD9_LIST.Count + "；删条目即失败）")
A (Test-Path -LiteralPath $AuditDir) ("D2.0b 审计材料根目录存在（" + $AuditDir + "）")
$audHashSrc = @()
foreach ($srcName in 'HASHES_429A2R.txt', 'SHA256SUMS.txt') {
  $hsPath = Join-Path $AuditDir $srcName
  if (Test-Path -LiteralPath $hsPath) {
    $audHashSrc += @(Get-Content -LiteralPath $hsPath -Encoding utf8 | ForEach-Object { $_.Trim() } |
      ForEach-Object { if ($_ -match '^([0-9A-Fa-f]{64})') { $Matches[1].ToUpper() } })
  }
}
$i = 0
foreach ($e in $AUD9_LIST) {
  $i++
  $n = $e[0]; $h = $e[1]
  $fp = Join-Path $AuditDir $n
  if (-not (Test-Path -LiteralPath $fp)) { A $false ("D2." + $i + " " + $n + " 存在（缺失）"); continue }
  $got = (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash
  A ($got -eq $h) ("D2." + $i + " " + $n + " = " + $h.Substring(0,8) + "…（实际 " + $got.Substring(0,8) + "…）")
}
$srcMiss = @($AUD9_LIST | Where-Object { $audHashSrc -notcontains $_[1] } | ForEach-Object { $_[0] })
A (($audHashSrc.Count -ge 9) -and ($srcMiss.Count -eq 0)) ("D2.10 九件钉值均在 2R 的 HASHES_429A2R.txt / SHA256SUMS.txt 中出现（来源可追溯，缺失 " + $srcMiss.Count + "：" + ($srcMiss -join ',') + "）")
$trustRoot = Join-Path $AuditDir 'SHA256SUMS.txt'
$trustHash = if (Test-Path -LiteralPath $trustRoot) { (Get-FileHash -LiteralPath $trustRoot -Algorithm SHA256).Hash } else { '' }
A ($trustHash -eq '2CF4EE57AC168264A5362FC7B5FBE281C7ADB041332ED2DB10A0826690E0086C') 'D2.12 2R SUMS 本身 = 2CF4EE57…（钉值信任根未被替换）'
$patDots = 'Test' + '-Path[^\r\n]*' + '\.\.'
A (-not ($selfTxt -match $patDots)) 'D2.11 审计材料路径不含上级目录穿越（只按目录内文件名定位）'

Section 'C2 历史与包冻结'
$psi = New-Object Diagnostics.ProcessStartInfo $git
$psi.Arguments = '-C "' + $Repo + '" show "' + $BASE + ':docs/G22-429A-2/G22-429A-2_复核材料说明.md"'
$psi.RedirectStandardOutput = $true; $psi.UseShellExecute = $false
$tmpb = Join-Path $env:TEMP ('docold4_' + [guid]::NewGuid().ToString('N').Substring(0,6) + '.bin')
$proc = [Diagnostics.Process]::Start($psi)
$fs = [IO.File]::Create($tmpb); $proc.StandardOutput.BaseStream.CopyTo($fs); $fs.Close(); $proc.WaitForExit()
$oldHash = (Get-FileHash $tmpb -Algorithm SHA256).Hash
Remove-Item $tmpb -Force
A ($oldHash -eq $DOC_OLD) ("C2.1 02cc48e 版 429A-2 文档内容 SHA256 = 0153951A…（实际 " + $oldHash.Substring(0,8) + "…）")
$docNow = Join-Path $Repo 'docs\G22-429A-2\G22-429A-2_复核材料说明.md'
A ((Get-FileHash $docNow -Algorithm SHA256).Hash -eq 'B99F0F891A2B0EB8116B656CBB4033E28B7675CAE9E42EBE0520E6CE743646E2') 'C2.2 现役 429A-2 复核材料未被改写（B99F0F89…）'
$s2 = Join-Path $d2 'SHA256SUMS.txt'
A ((Get-FileHash $s2 -Algorithm SHA256).Hash -eq 'EEF9070FB4968FDB368D14AAF9EA510C2E100B2EFFDF014AA469E149CB8131EA') 'C2.3 429A-2 包 SUMS 文件哈希未被改写（EEF9070F…）'
$r2 = @(Get-Content $s2 -Encoding utf8 | Where-Object { $_ -match '^[0-9A-Fa-f]{64}' })
$badA2 = @(); foreach ($r in $r2) { $h = ($r -split '\s+')[0]; $n = ($r -split '\s+', 2)[1].Trim()
  $fp = Join-Path $d2 $n
  if (-not (Test-Path -LiteralPath $fp)) { $badA2 += ($n + ' 缺失'); continue }
  if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $h.ToUpper()) { $badA2 += ($n + ' 哈希不符') } }
A (($r2.Count -eq 10) -and ($badA2.Count -eq 0)) ("C2.4 429A-2 包 SUMS 仍 10 行且逐条一致（bad=" + ($badA2 -join ';') + "）")
A (@(Get-ChildItem $d2 -File).Count -ge 11) ("C2.5 429A-2 包文件数 ≥ 11（实际 " + @(Get-ChildItem $d2 -File).Count + "）")
A (@(Get-ChildItem (Join-Path $Repo 'docs\G22-429A-3') -File -Filter *.md).Count -ge 2) 'C2.6 仓库 docs/G22-429A-3/ 至少 2 份 md（锚点目录确实存在）'
A (Test-Path (Join-Path $d1R 'test_429A1R.ps1')) 'C2.7 1R 业务测试件仍在原位（未搬迁/未删除）'

Section 'C3 保护强度不降低（哈希钉 + 断言数）'
A ((Get-FileHash (Join-Path $Repo 'tools\watch_ch01.ps1') -Algorithm SHA256).Hash -eq '1874736B5F95341907C7026EEC9F6FED72FB998A24108038B050C24085B3B8F5') 'C3.1 tools/watch_ch01.ps1 = 1874736B…（业务脚本零改动）'
A ((Get-FileHash (Join-Path $d1R 'test_429A1R.ps1') -Algorithm SHA256).Hash -eq '66A05E29DD7DCE41012940096A6FDCB84BF79B28193D8CBEB8A22C8C0CFECE36') 'C3.2 test_429A1R.ps1 = 66A05E29…（业务断言零改动）'
A ((Get-FileHash (Join-Path $d1R 'check_429A1R.ps1') -Algorithm SHA256).Hash -eq '1DF2CD3A3DA66488F771FD8A1894B4C35E920645789EB69D7529C773381A73A4') 'C3.3 check_429A1R.ps1 = 1DF2CD3A…'
A ((Get-FileHash (Join-Path $d1R 'selfcheck_429A1R.ps1') -Algorithm SHA256).Hash -eq '3E99C15E8DD716C1817FF639062DD74E2D2B99EC7F2FCE37A861D2696DB3D2BC') 'C3.4 selfcheck_429A1R.ps1 = 3E99C15E…'
A ((Get-FileHash (Join-Path $d2 'check_429A2.ps1') -Algorithm SHA256).Hash -eq '255CB0787F69008F7A06B4FC2F6E07737964B9F12E5F38E1B8B0039A71E2515A') 'C3.5 check_429A2.ps1 = 255CB078…'
A ((Get-FileHash (Join-Path $d2 'selfcheck_429A2.ps1') -Algorithm SHA256).Hash -eq 'CB2816EB9BB2063F6BF0BE7D983056958C90B54055C3125075676965040F6940') 'C3.6 selfcheck_429A2.ps1 = CB2816EB…'
A (((Get-FileHash (Join-Path $d2R 'check_429A2R.ps1') -Algorithm SHA256).Hash -eq '1877A032B67DFE293922AF91BEA87ECADE12F98677BD186FABB9AFA3B822D303') -and ((Get-FileHash (Join-Path $d2R 'selfcheck_429A2R.ps1') -Algorithm SHA256).Hash -eq 'A204D4B2FC27DFBF504CE90895F3A1837431F1F787BDE9D20BEC83A81FBC072C')) 'C3.7 2R 两件门禁未被就地改写（1877A032… / A204D4B2…）'
$oldTxt = [IO.File]::ReadAllText((Join-Path $d3 'backup_2R\check_429A2R.ps1'), [Text.Encoding]::UTF8)
$pins = @([regex]::Matches($oldTxt, '[0-9A-F]{64}') | ForEach-Object { $_.Value } | Sort-Object -Unique)
$lost = @($pins | Where-Object { -not $selfTxt.Contains($_) })
A (($pins.Count -ge 9) -and ($lost.Count -eq 0)) ("C3.8 2R 门禁的 " + $pins.Count + " 个哈希钉全部保留（缺失 " + $lost.Count + "：" + ($lost -join ',') + "）")
A ((Test-Path -LiteralPath (Join-Path $d2R 'PRE_FIX_selfcheck_429A2.ps1')) -and ((Get-FileHash (Join-Path $d2R 'PRE_FIX_selfcheck_429A2.ps1') -Algorithm SHA256).Hash -eq 'D62A283B896AE4AD856179BD9482A06688AF085F770FAC3DE94C08BE62966BAC')) 'C3.10 PRE_FIX_selfcheck_429A2.ps1 仍 D62A283B…（2R 修复前副本未被替换）'
A ($pass -ge 20) ("C3.9 已 PASS ≥ 20（加后续断言总数 ≥ 46，实际已 " + $pass + "）")

Section 'C4 429A-3 / 429A-4 材料'
foreach ($f in 'G22-429A-3_任务报告.md', 'ANCHOR_DESIGN_429A3.md', 'ANCHOR_TEST_429A3.md', 'ROLLBACK_429A3.md') {
  A (Test-Path -LiteralPath (Join-Path $d3 $f)) ("C4.1 材料存在：" + $f)
}
$des = [IO.File]::ReadAllText((Join-Path $d3 'ANCHOR_DESIGN_429A3.md'), [Text.Encoding]::UTF8)
A ($des.Contains('祖先') -and $des.Contains('允许') -and $des.Contains('沙箱')) 'C4.2 设计文档含祖先锚点、允许范围、沙箱口径三要素'
$tst = [IO.File]::ReadAllText((Join-Path $d3 'ANCHOR_TEST_429A3.md'), [Text.Encoding]::UTF8)
A ((@('N0','N1','N2','N3','N4','N5','T1') | Where-Object { -not $tst.Contains($_) }).Count -eq 0) 'C4.3 测试文档覆盖 N0–N5 与 T1'
$nlogs = @(Get-ChildItem $lg -File -ErrorAction SilentlyContinue)
A ($nlogs.Count -ge 1) ("C4.4 logs 目录已建立且有内容（实际 " + $nlogs.Count + " 份）")
A (Test-Path (Join-Path $d4 'SHA256SUMS.txt')) 'C4.5 SHA256SUMS 在 429A-4 包内'
A (Test-Path (Join-Path $d4 'HASHES_429A4.txt')) 'C4.6 哈希清单在 429A-4 包内'
A (Test-Path (Join-Path $d3 'backup_2R\check_429A2R.ps1')) 'C4.7 2R 门禁备份件在 429A-3 包内（可回滚）'
A (Test-Path (Join-Path $d4 'backup\check_429A3.ps1')) 'C4.8 429A-3 原始门禁备份件在 429A-4 包内（本轮改前基线）'

Section 'C5 边界：生产零写入、服务未启停'
$prod = 'D:\G22_CENTER\05_Tools\Scripts\_tools'
$prodScripts = @(Get-ChildItem $prod -File | Where-Object { $_.Extension -in @('.ps1', '.cmd') });
A ($prodScripts.Count -eq 13) ("C5.1 生产 _tools 顶层脚本案 = 13（实际 " + $prodScripts.Count + "；health\ 子目录为每日维护自动输出，单列不混算）")
A (-not (Test-Path (Join-Path $prod 'watch_ch01.ps1'))) 'C5.2 生产无 watch_ch01.ps1（未部署）'
A (-not (Test-Path (Join-Path $prod 'apply_429A1.ps1'))) 'C5.3 生产目录无 apply 脚本（未执行 -Apply）'
$j1 = (Get-Item 'D:\g22\_tools' -ErrorAction SilentlyContinue).Target
$j2 = (Get-Item 'D:\g22\_newshop\server' -ErrorAction SilentlyContinue).Target
A (($j1 -eq 'D:\G22_CENTER\05_Tools\Scripts\_tools') -and ($j2 -eq 'D:\G22_CENTER\01_Server\Production')) 'C5.4 两条 Junction 目标未变'
A (@(Get-Process -Name 'GameServer*' -ErrorAction SilentlyContinue).Count -eq 0) 'C5.5 GameServer* 进程数 = 0（未启停服务）'
$TS = [datetime]'2026-12-27 09:00:00'
$mods = @()
foreach ($d in 'D:\G22_CENTER\05_Tools', 'D:\G22_CENTER\01_Server\Production') {
  $mods += @(Get-ChildItem $d -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { ($_.LastWriteTime -gt $TS) -and ($_.FullName -notlike '*\05_Tools\Scripts\_tools\health\*') })
}
A ($mods.Count -eq 0) ("C5.6 生产目录自 09:00 起零写入（排除 _tools\health\ 每日维护自动输出；命中 " + $mods.Count + " 个：" + (($mods | ForEach-Object { $_.Name }) -join ';') + "）")

Section 'C6 沙箱口径自检与结论'
A ($skipped.Count -eq $(if ($Sandbox) { 1 } else { 0 })) ("C6.1 跳过项数量符合口径（Sandbox=" + $Sandbox + "，跳过 " + $skipped.Count + " 条：" + ($skipped -join ';') + "）")
if ($Sandbox) { A ($skipped[0].StartsWith('C1.11')) 'C6.2 唯一跳过项是远端基线 C1.11，范围/哈希/洁净度断言一条未跳' }
else { A ($skipped.Count -eq 0) 'C6.2 非沙箱运行不得跳过任何断言' }
A ($pass -ge 50) ("C6.3 已 PASS ≥ 50（含本段即总数 ≥ 58，实际已 " + $pass + "）")

Write-Output ""
$sw4.Stop(); Write-Output ("耗时: " + [math]::Round($sw4.Elapsed.TotalSeconds,2) + "s"); Write-Output ("结束: " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Output ("CHECK 4 SUMMARY  PASS=" + $pass + "  FAIL=" + $fail)
if ($fail -eq 0) { Write-Output 'CHECK 4 RESULT: PASS'; exit 0 } else { Write-Output ('CHECK 4 失败项: ' + ($fails -join ' | ')); Write-Output 'CHECK 4 RESULT: FAIL'; exit 1 }
