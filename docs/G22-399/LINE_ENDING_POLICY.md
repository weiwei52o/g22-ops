# 换行与哈希清单规范（CRLF / LF）

- 文件：`docs/G22-399/LINE_ENDING_POLICY.md`
- 生效日期：2026-12-26（G22-399）
- 适用范围：G22 仓库 `D:\G22_CENTER\04_Repository\g22-ops` 内一切带哈希清单（`SHA256SUMS.txt`）的归档目录，以及对应的本地交付区
- 性质：**新增规范，不改历史归档文件、不改 `.gitattributes`**

---

## 1. 八条硬规则

1. **本地原始交付区保留原始格式。** `D:\G22_CENTER\07_Deploy\<任务号>\` 下的文件按产出时的真实字节保存，**不做行尾转换**（CRLF 就是 CRLF，LF 就是 LF）。
2. **Git 仓库遵循 `.gitattributes` 的规范化规则。** 入库与检出的字节由 `.gitattributes` 决定。当前实际规则（逐条核对原文）：

   | 规则 | 覆盖对象 | 效果 |
   |---|---|---|
   | `* -text -diff` | 其余全部文件（含 `*.ps1`、`*.txt`、`.json`、脚本与配置） | **不做任何行尾/编码转换，入库字节 = 工作副本字节** |
   | `*.md  text eol=lf diff` | Markdown | 入库与检出统一 LF |
   | `*.csv text eol=lf diff` | CSV | **入库与检出统一 LF**（`LOCALE_557.csv` 的由来） |
   | `.gitignore`、`.gitattributes` `text eol=lf` | 两个点文件 | 统一 LF |

   即：**只有 `.md` / `.csv` / 两个点文件会被归一为 LF；`.ps1` 和 `.txt` 清单不归一。** 这一点很容易记反，判断前先 `git check-attr text eol -- <path>` 实测。
3. **仓库内 `SHA256SUMS.txt` 必须记录"Git 检出后实际字节"的哈希。** 判断依据是检出版字节，不是编辑时的磁盘字节，也不是原始产出文件。
4. **本地交付区清单必须记录"本地实际字节"的哈希。** 即 CRLF 版本就是 CRLF 版本的哈希。
5. **两份清单不得混用。** 本地清单不用于校验仓库/克隆，仓库清单不用于校验本地交付区。
6. **不得为了"让哈希对得上"去修改原始交付文件。** 行尾不同的责任在"清单口径写错"，不在"原始文件不对"；改原始文件会破坏历史证据。
7. **Git Clone 验收必须在实际检出文件上执行。** 不允许用"我本地这份的哈希"替代克隆件哈希，也不允许用 `git cat-file` 的结果冒充"克隆后校验"（两者可并用，但要分别标注证据等级）。
8. **公开仓库归档与本地完整交付区必须分别定义校验范围。** 归档目录要有自己的固定哈希表或独立 check 脚本，不得直接拿"覆盖范围更大的本地清单"去对公开目录逐行校验。

---

## 2. 判定流程（遇到"哈希对不上"时按此顺序走）

```
哈希不一致
  ├─ 1. 这个文件在 .gitattributes 白名单里吗（text eol=lf）？
  │     ├─ 是 → 检出版一定是 LF。若清单记的是本地 CRLF 值，就是"清单口径错"，改清单那一行。
  │     └─ 否 → 字节应完全相同，继续下一步。
  ├─ 2. 比字节数：差 1 字节/行 且差值 = 行数 → 是行尾差异。
  ├─ 3. 比编码：差 3 字节且开头 EF BB BF → 是 BOM 差异（`.ps1`/`.md` 常见）。
  ├─ 4. 都不是 → 内容真的变了，按"改前备份→最小改→复算→check"流程处理，禁止直接覆盖。
  └─ 5. 结论落台账：改的是"清单"还是"文件"，为什么，改前/改后哈希。
```

---

## 3. 常用校验命令（PowerShell）

**本地交付区（按本地清单）**

```powershell
$D = 'D:\G22_CENTER\07_Deploy\G22-393'
foreach ($line in Get-Content -LiteralPath (Join-Path $D 'SHA256SUMS.txt') -Encoding UTF8) {
  if ($line -notmatch '^([0-9A-Fa-f]{64}) \*(.+)$') { continue }
  $exp = $Matches[1].ToUpper(); $rel = $Matches[2]
  $fp = Join-Path $D $rel
  if (-not (Test-Path -LiteralPath $fp)) { "MISSING  $rel"; continue }
  $act = (Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash
  if ($act -eq $exp) { "PASS     $rel" } else { "FAIL     $rel  $act" }
}
```

**仓库归档目录（按归档目录自己的固定哈希表，不是按本地清单）**

```powershell
# 用归档目录内的 check 脚本，或按下表固定值逐件比对
& pwsh -NoProfile -File 'D:\G22_CENTER\04_Repository\g22-ops\docs\G22-393\check_393.ps1'
# 期望：PASS=69 FAIL=0
```

**克隆后验收（必须在克隆工作副本上执行）**

```powershell
$C = 'D:\G22_CENTER\07_Deploy\G22-398\_verify\g22-ops-github'   # 克隆目录
& 'C:\Program Files\Git\cmd\git.exe' -C $C rev-parse HEAD        # 先确认真的是目标提交
Get-FileHash -LiteralPath (Join-Path $C 'docs\G22-393\LOCALE_557.csv') -Algorithm SHA256
# 期望：2F7CAE9FC139A23A809B04B1C803E9C94BBD739D4D6BB259F68D44F5AB594152（98,955 B）
```

> 注意：仓库工作副本的磁盘字节不一定可信。若怀疑工作副本是旧行尾，用
> `git cat-file -s :docs/G22-393/LOCALE_557.csv` 读检出版长度、
> `git ls-files -s -- <path>` 读 index blob，blob SHA-1 唯一确定内容，再用 `git cat-file blob` 落盘算 SHA-256。

---

## 4. 案例复盘：G22-393 的 `LOCALE_557.csv`（本次规范的由来）

| 阶段 | 现象 | 根因 | 处置 |
|---|---|---|---|
| G22-393 | 仓库清单 L5 记 `B1161554…`（本地 CRLF 99,513 B） | 清单按本地文件算哈希，未考虑 `*.csv text eol=lf` 会让检出版变 LF | — |
| G22-396 | 任何人克隆后按清单校验，该行必 FAIL | 同上 | 登记为缺陷 F-396-01 |
| G22-397 | 只改这一行 → `2F7CAE9F…`（LF 98,955 B），文件仍 4,000 B、45 行不变 | 最小改动方案：不动 `.gitattributes`、不动 CSV 内容 | 提交 `c8483ae`，克隆校验 5/5 PASS |
| G22-398 | 发现仓库工作副本磁盘上仍是 CRLF（99,513 B），但 `git status` 干净 | clean 过滤后 blob 是 LF，git 认为无改动 | 记录为 L-398-01 |
| G22-399 | 固化为本规范 | 两份清单口径长期并存，必须书面定义 | 本文档 + `SCOPE_393_SHA256SUMS.md` |

**教训一句话：哈希清单记录的不是"文件"，是"某个口径下的字节"。口径必须写在清单旁边。**

---

## 5. 新增归档任务时的检查清单

- [ ] 目标目录是新目录，未覆盖既有文件
- [ ] 复制后源/目标逐件哈希相同（本地口径）
- [ ] `git add` 后 `status --porcelain` 只出现预期的 `A`
- [ ] 用 `git cat-file blob :<path>` 落盘复算，确认 index 字节与预期口径一致
- [ ] 归档目录内的 `SHA256SUMS.txt` 与检出版字节一致（不是与本地原件一致）
- [ ] 归档目录有独立 check 脚本或固定哈希表，能脱离本地交付区自证
- [ ] 报告里显式写清：哪份清单服务哪个口径
- [ ] `check` / `selfcheck` 双 PASS 后再宣称完成

---

## 6. 相关文件

| 文件 | 关系 |
|---|---|
| `.gitattributes` | 行尾规则的唯一来源，**本规范不改它** |
| `docs/G22-393/SHA256SUMS.txt` | 本地口径清单（45 行，冻结在 `9A132544…`） |
| `docs/G22-399/SCOPE_393_SHA256SUMS.md` | 45 行清单的作用域说明 |
| `docs/G22-397/REPORT_397.md` | F-396-01 的最小修复记录 |
| `docs/G22-398/EVIDENCE.md` | 本规范落地时的取证（E2-07、E6-03、E7-03） |
