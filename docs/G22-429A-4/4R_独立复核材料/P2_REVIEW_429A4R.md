# G22-429A-4R / 第四部分：P2 独立复核材料（2R 九件审计材料哈希钉）

核对对象：`check_429A4.ps1` 的 D2 段（第 113–139 行）
九件材料根目录：`D:\G22_CENTER\07_Deploy\G22-429A-2R`（默认 `-AuditDir`，见 check 第 14 行）

## 1. 九件审计材料的完整路径与原始 SHA256

| # | 完整路径 | 字节 | SHA256 |
|---|---|---|---|
| 1 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\DOC_FIX_429A2R.md` | 7,072 | `1BA64376B790EF6D10A8597F7B259751A1632FE5FD2C231B0EFD4B166AB90DBA` |
| 2 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\GATE_AUDIT_429A2R.md` | 5,353 | `EF4708CFF7AADCD07FF32B07A63BB52D13B58967D009105DA6F56E04E0B67A3D` |
| 3 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\MUTATION_AUDIT_429A2R.md` | 3,658 | `51F39950367C56A583C44D733841D828009A9051E757C0C99BE7ECA525543104` |
| 4 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\NORMALIZE_AUDIT_429A2R.md` | 4,954 | `2F995BA99AFCBFA7278625640655B34110146E598A0D4DDDF17A0151ED2F7727` |
| 5 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\REPORT_429A2R.md` | 7,119 | `442654B86EDEDF91FC19BE15FABB8C5781E3E1F290F7D62BA7307C280AD3475B` |
| 6 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\MIRROR_429A2R.md` | 2,611 | `87DE2EE85928C43E114AD4C2CE4F914F658945C7F473FBBFD4B807026D05EE01` |
| 7 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\NETWORK_INCIDENT_2R.md` | 2,698 | `C1F479E9F3263A388C44DC6A04F91EC97BD63CA235F8855017591CDF757411E0` |
| 8 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\repro_t8_13.ps1` | 1,796 | `BFBBF4FDA39D9D374630060FF4CE761B8A4B3CB4F906BAF6FF756DAF9A1100B9` |
| 9 | `D:\G22_CENTER\07_Deploy\G22-429A-2R\HASHES_429A2R.txt` | 4,009 | `A3C22F4431BBD2C45EC4F0D2AFC44461127C87DF281E277122771B4211A538A8` |

机器可读副本：`EVIDENCE\2R\NINE_FILES_429A2R.csv`

## 2. 原始清单与清单自身哈希 = 信任根

- 原始清单文件：`D:\G22_CENTER\07_Deploy\G22-429A-2R\SHA256SUMS.txt`（1,425 B）
- 清单**自身** SHA256：`2CF4EE57AC168264A5362FC7B5FBE281C7ADB041332ED2DB10A0826690E0086C`
- 副本：`EVIDENCE\2R\SHA256SUMS_2R_original.txt`
- 本轮复核结果：逐行重算该清单覆盖的 10 个文件，**0 不符**（2026-12-27 11:0x 实测）。

## 3. 信任根来自 2R 原始交付包，不是本轮新造

证明链（可由复核人独立重跑）：

1. 九件钉值在 `check_429A4.ps1` 第 42–52 行的 `$AUD9_LIST` 中硬编码，逐条与第 1 节的路径/哈希一致；
2. 这 9 个哈希值**全部出现在 2R 自己的 `HASHES_429A2R.txt` / `SHA256SUMS.txt` 中**——由断言 **D2.10** 自动核验（`$audHashSrc` 从 `AuditDir` 下的这两个文件里抽取全部 64 位哈希，再要求九件钉值逐一命中，缺失即红）；
3. 2R 清单文件本身另由 **D2.12** 钉住（`2CF4EE57…`），即"清单不可被替换后再自洽"；
4. 因此不存在"本轮重新生成一套基准来替代原始基准"的路径：换掉任一原件→D2.n 红；连清单一起换→D2.12 红；删掉九件中的一件→D2.n 红 + D2.10 缺失计数上升。

## 4. D2 段完整断言上下文（第 113–139 行，逐字）

```text
# check_429A4.ps1 第 113–139 行（D2 = P2 段，逐字复制带行号）

 113: Section 'D2 P2：2R 九件审计材料存在且哈希匹配（钉来源：HASHES_429A2R.txt）'
 114: A ($AUD9_LIST.Count -eq 9) ("D2.0 审计材料钉表条数 = 9（实际 " + $AUD9_LIST.Count + "；删条目即失败）")
 115: A (Test-Path -LiteralPath $AuditDir) ("D2.0b 审计材料根目录存在（" + $AuditDir + "）")
 116: $audHashSrc = @()
 117: foreach ($srcName in 'HASHES_429A2R.txt', 'SHA256SUMS.txt') {
 118:   $hsPath = Join-Path $AuditDir $srcName
 119:   if (Test-Path -LiteralPath $hsPath) {
 120:     $audHashSrc += @(Get-Content -LiteralPath $hsPath -Encoding utf8 | ForEach-Object { $_.Trim() } |
 121:       ForEach-Object { if ($_ -match '^([0-9A-Fa-f]{64})') { $Matches[1].ToUpper() } })
 122:   }
 123: }
 124: $i = 0
 125: foreach ($e in $AUD9_LIST) {
 126:   $i++
 127:   $n = $e[0]; $h = $e[1]
 128:   $fp = Join-Path $AuditDir $n
 129:   if (-not (Test-Path -LiteralPath $fp)) { A $false ("D2." + $i + " " + $n + " 存在（缺失）"); continue }
 130:   $got = (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash
 131:   A ($got -eq $h) ("D2." + $i + " " + $n + " = " + $h.Substring(0,8) + "…（实际 " + $got.Substring(0,8) + "…）")
 132: }
 133: $srcMiss = @($AUD9_LIST | Where-Object { $audHashSrc -notcontains $_[1] } | ForEach-Object { $_[0] })
 134: A (($audHashSrc.Count -ge 9) -and ($srcMiss.Count -eq 0)) ("D2.10 九件钉值均在 2R 的 HASHES_429A2R.txt / SHA256SUMS.txt 中出现（来源可追溯，缺失 " + $srcMiss.Count + "：" + ($srcMiss -join ',') + "）")
 135: $trustRoot = Join-Path $AuditDir 'SHA256SUMS.txt'
 136: $trustHash = if (Test-Path -LiteralPath $trustRoot) { (Get-FileHash -LiteralPath $trustRoot -Algorithm SHA256).Hash } else { '' }
 137: A ($trustHash -eq '2CF4EE57AC168264A5362FC7B5FBE281C7ADB041332ED2DB10A0826690E0086C') 'D2.12 2R SUMS 本身 = 2CF4EE57…（钉值信任根未被替换）'
 138: $patDots = 'Test' + '-Path[^\r\n]*' + '\.\.'
 139: A (-not ($selfTxt -match $patDots)) 'D2.11 审计材料路径不含上级目录穿越（只按目录内文件名定位）'
```

## 5. 四例反向验证（原始日志在 `EVIDENCE\logs\`）

执行器：`EVIDENCE\scripts\run_p2_negative.ps1`（3,513 B，`C337AE434521D03608D53C0369D0ACE078868324BA677E4F382A03DB11D02CE4`）

| 用例 | 变异动作 | 期望 | 实际 EXIT | 命中断言 |
|---|---|---|---|---|
| P2D1 | 删除九件之一 `DOC_FIX_429A2R.md` | FAIL D2.1 | 1 | D2.1 |
| P2M1 | 在 `REPORT_429A2R.md` 末尾追加 1 个空格字节 | FAIL D2.5 | 1 | D2.5 |
| P2R1 | 用同名但内容不同的文件替换 `NETWORK_INCIDENT_2R.md` | FAIL D2.7 | 1 | D2.7 |
| P2OK | 九件逐字节原样复制（控制组） | PASS EXIT=0 | 0 | 无 |

要点：
- 三个反例分别命中"存在性"、"字节级改动"、"同名替换"三条不同路径，说明不是只靠文件名或大小判断。
- 每例只命中对应那一条，未连带其它业务断言（`EVIDENCE\logs\P2_SUMMARY.csv`）。
- 每例的变异都发生在 2R 目录的**隔离副本**（`_sandbox\<case>`）上，`-AuditDir` 指向该副本；2R 原始目录全程只读。
- 跑完后回读 2R 原始九件，哈希仍为第 1 节原值（`run_p2_negative.ps1` 末尾自带该回读打印）。

## 6. 与 P2 相关的其余断言（保留未放宽）

- `D2.0` 钉表条数必须 = 9（删条目即红，防止"少钉一件"绕过）。
- `D2.0b` 审计材料根目录必须存在。
- `D2.11` 审计材料路径不含 `..` 穿越（只按目录内文件名定位）。
- `D2.12` 2R 清单自身哈希钉。

## 7. 边界

未修改 2R 目录任何文件（九件 + 清单哈希均与 2R 登记值一致），未修改 `check_429A2R.ps1` / `selfcheck_429A2R.ps1`（仍 `1877A032…` / `A204D4B2…`），未修改 L2（允许目录收敛）、未修改 L3（C5.6 时间戳）。
