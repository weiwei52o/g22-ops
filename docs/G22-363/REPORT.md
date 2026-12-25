# REPORT｜G22-363 R3 分发实体溯源与自动验收补强

- 任务性质：**只读调查 + 沙箱测试脚本改进**；不部署、不发布、不启停服务器、不碰数据库、不改生产分发面
- 执行环境：Windows 本机 DESKTOP-IAI62H7（PowerShell 7.6.4）
- 工作目录：`D:\G22_CENTER\07_Deploy\G22-363`
- 结论一句话：**R3-a 根因已闭合＝「实体已改、清单未重算」；另发现同源第二条 R3-b（npcinfo 方向相反、尺寸相同故尺寸检查抓不到）；两处均"具备修复条件"但本任务零写入，只出方案；测试台已改为 28 条自动断言 + 负例自检，连跑两轮 28/28 PASS，生产分发面零变化。**

---

## 1. R3-a：`SkillLevelDescription.china.txt` 尺寸差 2 字节的根因

### 1.1 事实（全部只读实测）

| 项 | 值 |
|---|---|
| 分发实体 `D:\g22\_newshop\server\_master\updates\data\local\xml\SkillLevelDescription.china.txt` | **3,602,558 B** / `662EB0DBF425A9796A6ABAF2A41830DBAF771990393F767C4FE9478F65FCDB11` / mtime 2026-12-15 11:23:31 |
| 清单登记 `Launcher\files.txt` 第 943 行 | **3,602,560 B** / `B26CFEC41200FCA34DB83BDAFE0DE440B54B92447B5B3D5EE8668E8B8372B415` |
| 客户端母本 `02_Client\Client\data\local\xml\SkillLevelDescription.china.txt` | 3,602,558 B / `662EB0DB…`（与分发实体逐字节相同） |
| `Launcher_dev\files.txt` / `Launcher_pub\files.txt` 同行 | 同样登记 3,602,560 / `B26CFEC4…`（三通道一致，无分叉） |

### 1.2 根因证据链

1. **不是截断**：实体 UTF-16LE + BOM（头 `FF FE 30 00 09 00 44 00…`），尾 `…31 00 2E 00 35 00 D2 79`（"1.5秒"），32,947 行，末字节与对照件一致。
2. **不是历史版本混用**：同尺寸 3,602,560 的候选有 `B26CFEC4…`（两个）与 `F35920D2…`（一个），清单登记的是 `B26CFEC4…`，指向同一版本族，不含"混用"。
3. **逐行 diff（UTF-16LE 解码、按 CRLF 切分）只有 3 行不同**，行号 16848 / 16852 / 26300：

   | 行 | 旧（3,602,560） | 新（3,602,558） | 语义 |
   |---|---|---|---|
   | 16848 | `add(0.9., …)` | `add(0.9, …)` | 飞身踢 5 级：去掉小数点后多余点号 |
   | 16852 | `add(0.5, 140), "技能使用成功")` | `add(0.5, 140, "技能使用成功")` | 飞身踢 9 级：补逗号、删多余右括号 |
   | 26300 | `add(3., 40, "使用技能")` | `add(3.0, 40, "使用技能")` | 魔力恢复 5 级：`3.` 归一为 `3.0` |

   净变化 **−2 字节**（3 行文本长度差合计），**数值、次数、文案零改动**，总行数不变。
4. **台账命中**：`03_Project_Memory\03_修改变更记录.md` → **CHG-20261215-013｜技能修炼表 3 条语法残缺失效条目修复（飞身踢5/9级、魔力恢复5级）**，任务号 G22-016，时间 2026-12-15 11:25:57，改前 `B26CFEC4…` → 改后 `662EB0DB…`。该条 `-修改文件及位置` 只列了 3 份服务端 data 与 `470_SQ.pack`，**没有 files.txt / .sig / version.txt**。
5. **备份可双向还原**：`03_Project_Memory\_backups\20261215_112258\` 同时存在 `SkillLevelDescription.china.txt`（3,602,560 / `B26CFEC4…`，修复前）与 `SkillLevelDescription.china.fixed.txt`（3,602,558 / `662EB0DB…`，修复后）。
6. **运行时表现与之一致**：`02_Client\Client\launcher.log`（2026-12-23 21:26）四条连续行——
   `resume from 3602558 for SkillLevelDescription.china.txt` → `resume fail (… at 3602558): 远程服务器返回错误: (416) Requested Range Not Satisfiable` → `download incomplete … got=3602558 want=3602560`（retry 1/2/3）→ `GET … -> -1 bytes (attempts=3)`。
   即启动器按清单只肯要 3,602,560，服务器只有 3,602,558，续传越界 416。

### 1.3 结论

- **根因＝方向 A：实体新、清单旧**。12-15 那次内容修复改了实体（−2 字节），但 `files.txt` / `.sig` / `version.txt` 没有随实体重算，清单仍登记修复前版本。
- `3,602,560 / B26CFEC4` **不是"正确实体"**，它是 12-15 修复前的回滚件。
- **正确实体＝现役 3,602,558 / `662EB0DB…`**（与客户端母本逐字节互证）。
- 该路径**没有 `.chunks` 文件**（清单 1,639 条里 67 条带 `|C`，都是 pack/exe/movie 等大件；生成器仅在 ≥8 MB 且已存在 `.chunks` 时打 `|C`）→ 修复不需要重建 chunks。

### 1.4 是否具备修复条件：**具备**（本任务未执行）

| 选项 | 动作 | 代价 / 风险 |
|---|---|---|
| **① 推荐：按实体改清单** | `files.txt` 该行 `3602560|B26CFEC4…` → `3602558|662EB0DB…`；重签生成 `files.txt.sig`；更新 `version.txt`。三通道（`Launcher` / `Launcher_dev` / `Launcher_pub`）同改或明确只改现役 `Launcher` | 保留 12-15 三条语法修复；清单与实体自洽；不需动 chunks；仅 1 行 + 签名 |
| ② 回填旧实体 | 把 3,602,560 / `B26CFEC4…` 覆盖回 `updates` | 与现清单自洽，但**回退**三条语法修复（飞身踢 5/9 级、魔力恢复 5 级重新失效）；且与客户端母本不一致 |

---

## 2. R3-b：新增发现——`npcinfo.china.txt` 哈希不符（方向相反）

全清单一致性体检（1,639 条：先比字节数，≤5 MB 再比 SHA256，>5 MB 的 93 件合计 8.07 GB 也补比 SHA256，实测 11.3 s）结果 **只有 2 条不一致**，第二条是：

| 项 | 值 |
|---|---|
| 清单登记（第 902 行） | 71,648 B / `C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59` |
| `updates` 实体 | 71,648 B / `06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0` / mtime 2026-12-02 12:32:08 |
| 客户端母本 | 71,648 B / `C9ACBFF1…` / mtime 2026-12-24 16:22:22 |

- 唯一差异在偏移 8928 附近：实体是 `469\t村民`，客户端母本/清单侧是 `469\t莱恩`。
- 与 **G22-303/304「新手接待员改名为莱恩」** 对得上：改名只落到了清单与客户端母本，**服务器 `updates` 实体从未更新**（方向 B：清单新、实体旧）。
- 因为**同尺寸**，只看字节数的检查抓不到；本次靠 SHA256 比对才暴露。
- 影响判定：**INFERRED（未实机复现）**——已有客户端本地哈希与清单一致，启动器会 skip，不会现网触发；但**新装 / 缺件客户端**会下载 71,648 B 后校验失败（同 R3-a 的失败形态）。
- `launcher.log` 中 `npcinfo` 无任何下载记录，与"被 skip"一致，佐证其为**潜伏问题**。
- 修复条件：**具备**——把 `莱恩` 版（71,648 B）覆盖进 `updates\data\local\xml\npcinfo.china.txt`，清单不动；或反向把清单退回 `村民` 版。属服务器分发面改动，本任务未执行。

---

## 3. 自动验收补强（本任务实际交付物）

### 3.1 新测试台 `run_sandbox_tests.ps1`（29,778 B / `BBF08315…52FB9D`）

相对 G22-362（18,921 B，只打印日志、全靠人工判断）的补强：

1. **每条用例自带预期**：`ExpExit`（每个动作的预期退出码）+ `Exp`（8 个槽位 `main/mirror × files.txt/sig/pack1/chunks` 的预期终态）+ `ExpTemps`（临时件 `*.__g22tmp` 残留数，默认 0）+ 可选自定义断言。
2. **断言自动比对**：退出码、8 槽终态（默认 BEFORE，未列即 BEFORE）、临时件残留、`ExpMid`（中间态，用于"DryRun 后仍是 MISSING"这类）、`Check` 脚本块。
3. **失败即非零**：输出 PASS/FAIL 明细 + 失败总数；失败用例 >0 或生产哈希有变化 → 进程 `exit 1`。
4. **停止行为可断言**：故障注入失败后，第 N+1 项必须仍是 BEFORE（T16/T17/T21/T22 各自锁定该不变式）。
5. **生产零写入证据**：测试前后对生产 6 件（`files.txt`/`.sig`/`version.txt`/`pack1`/`pack1.chunks`/`SkillLevelDescription.china.txt`）算 SHA256+字节数+mtime，落 `PROD-HASH.csv`。
6. **负例自检 `-NegativeSelfTest`**：4 条故意写错的用例（错退出码 / 错终态 / 错残留数 / 错"停止后不应被写"），只有 4 条都被判 FAIL 才 `NEGATIVE-PASS`。

### 3.2 用例清单（28 条，全部自动判定）

| 组 | 用例 | 断言要点 |
|---|---|---|
| 前置阻断 | T01 staged 缺失 / T02 staged 哈希不符 / T12 清单截成 3 条 / T18 备份阶段异常 | exit 1，8 槽全 BEFORE（零写入） |
| 现役四态 | T03 THIRD_STATE / T11 目标被独占（UNREADABLE）/ T23 before_bytes 不符 / T23b after_bytes 不符 | exit 1，除被篡改槽为 THIRD 外全 BEFORE |
| 正常路径 | T04 DryRun / T05 Commit 双根 8 件 / T06 重复 Commit 幂等 / T07 回滚 / T08 单侧部署后只回滚 main / T24 现役缺失→新建 / T25 沙箱 -NoAtomic 直写后回滚 | 退出码 0，终态精确匹配（T05/T06 全 AFTER；T07/T08/T25 全 BEFORE；T24 中途 MISSING 也被断言） |
| 停止不变式 | T13 复制后哈希不符 exit 2 / T14 staged 被改 exit 3 / T16 第2次复制抛异常 exit 3 / T17 第5次抛异常 exit 3 / T21 异常但已成 exit 5 / T19 回滚后状态不明 exit 2 / T22 回滚异常但已成 exit 5 / T09 回滚遇第三态 exit 1 / T10 备份被篡改 exit 1 / T20 回滚遇占用 exit 1 | 第 N+1 项起保持原状（关键不变式） |
| 正式路径保护 | T26 非沙箱根 + `-NoAtomic` + Commit（apply）/ T27 同（rollback）/ T15 非沙箱根 + 故障注入 | exit 1 且守卫根 4 件哈希不变（T15 为注入参数被强制归零、DryRun exit 0） |

### 3.3 结果（原始日志见 `test-evidence/`）

- `SANDBOX-TESTS.log`：**用例总数 28 / 通过 28 / 失败 0 / 总判定 PASS**，生产变化条目 **0**
- `SANDBOX-TESTS-run1.log`：独立第二轮复跑，同样 **28/28 PASS，生产变化 0**（稳定性证据）
- `NEGATIVE-SELFTEST.log`：N1 命中 9 条断言、N2 命中 8 条、N3 命中 1 条、N4 命中 1 条 → **NEGATIVE-PASS（测试台确实能抓错）**

---

## 4. 脚本改动（只改 G22-363 自有副本，362 原样保留）

### 4.1 G8 正式路径保护（apply.ps1 + rollback.ps1 同款）

```
$sandboxMode = ($Root -like '*_sandbox*')
if ($NoAtomic -and -not $sandboxMode) { throw "正式路径保护：-NoAtomic 只允许在沙箱根使用…" }
foreach ($pl in @('D:\g22\_newshop\server','D:\G22_CENTER\01_Server\Production')) {
    if ($Root.StartsWith($pl, OrdinalIgnoreCase)) { if ($NoAtomic) { throw … } "[守卫] 检测到生产根…" }
}
```

- 效果：**正式/生产路径不可能用 `-NoAtomic` 绕过原子替换**；命中生产根时打印 `[守卫]` 行告知走原子路径。
- 沙箱能力保留：`_sandbox` 下 `-NoAtomic` 照常可用（T25 验证语义一致）。
- 证据：T26（apply）/ T27（rollback）真实抛出、exit 1、守卫根 4 件哈希不变。

### 4.2 G9 替换动作加固（本任务实测发现的真实风险）

跑测试台时抓到 **`Move-Item -Force` 覆盖替换偶发失败**：`当文件已存在时，无法创建该文件。`（ERROR_ALREADY_EXISTS），发生在 18,633,016 B 的 `pack1` 上，一旦发生即 `[未写入]` + 停止后续（改造前的两轮里，T05 与 T24 各命中一次；命中时该轮判定 FAIL）。

- 处置：新增 `Replace-Atomic`——目标存在时优先 `[IO.File]::Replace(tmp,target,$null)`，否则 `[IO.File]::Move(tmp,target,$true)`；外层保留 **3 次重试 / 200 ms 间隔**，只重试"同目录 rename"这一原子动作，**不重做复制、不放宽任何校验**；3 次仍失败 → 按原异常路径 throw + 停止后续。
- 修正后：**连续两轮 28/28 PASS**，同样的 18 MB 用例不再出现该失败。
- **诚实标注**：该 `ERROR_ALREADY_EXISTS` 的**根因未能确定**（孤立复现 20/20 通过，无法稳定复现；怀疑与外部扫描/短时句柄有关，但**无证据**）→ 记为 **UNKNOWN（根因） / MITIGATED（症状）**。加固本身不放宽校验，最坏情况仍按原逻辑报错停止。

### 4.3 DIFF 与哈希

- `DIFF-apply.txt`（109 行）、`DIFF-rollback.txt`（66 行）
- 哈希对照见 `SCRIPT-SHA256.csv`：apply 15,796→18,165 B、rollback 10,540→12,116 B、`verify.ps1` 与 `PRE-PUBLISH-MANIFEST.csv` **逐字节未改**、`payload` 四件与 362 **逐字节相同**（未重签、未改）。

---

## 5. 安全边界执行情况

| 约束 | 结果 |
|---|---|
| 只读现役分发面，禁止改实体/清单/chunks/签名 | 遵守：生产 6 件 SHA256+字节数+mtime 前后一致，`PROD-HASH.csv` 全 `same=True` |
| 不执行生产 apply、不生成生产发布包 | 遵守：所有 apply/rollback 只在 `_sandbox` / `_guard_probe` 下跑 |
| 不启停服务器、不连数据库 | 遵守：零启停、零连接 |
| 不删原件/备份/隔离件 | 遵守：只新增 `_sandbox`、`_guard_probe` 等测试产物 |
| 不碰 `1111`/`123123` | 遵守：未接触任何账号 |
| 只改 G22-363 自己的沙箱测试脚本和文档 | 遵守：362 目录零改动 |
| 不对正式路径用 `-NoAtomic` | 遵守，并已在脚本层强制拦截 |
| 不 force push、不改写历史 | 遵守 |

---

## 6. 未完成 / UNKNOWN（如实列出）

1. **R3-a 与 R3-b 的实际修复均未执行**（属生产分发面，任务禁止）——只给方案与证据。
2. **R3-b 的影响判定为 INFERRED**，未在实机用全新客户端复现"下载后校验失败"。
3. **G9 的 `ERROR_ALREADY_EXISTS` 根因 UNKNOWN**，仅做了症状加固；孤立复现 20/20 不重现。
4. R1（pack 层 itemdb 48639/48640 仍韩文）**继续 UNTESTED**（沿用 362 结论，需实机起服）。
5. `Launcher_dev\files.txt` / `Launcher_pub\files.txt` 与现役 `Launcher\files.txt` 的差异未做逐条收敛（本任务只需证明三通道在 R3-a 这一行相同）。
6. `Mabinogi.dll` 的运行时必要性仍为静态结论（362 遗留），本任务未涉及。

---

## 7. 复现步骤

```powershell
cd D:\G22_CENTER\07_Deploy\G22-363
pwsh -NoProfile -File .\run_sandbox_tests.ps1                  # 28 条自动断言，期望 exit 0
pwsh -NoProfile -File .\run_sandbox_tests.ps1 -NegativeSelfTest # 负例自检，期望 exit 0 且 NEGATIVE-PASS
type .\_sandbox_tests_full.log | Select-String "总判定|生产变化条目"
```

只读复核 R3 数值：

```powershell
Get-FileHash 'D:\g22\_newshop\server\_master\updates\data\local\xml\SkillLevelDescription.china.txt' -Algorithm SHA256
Select-String -Path 'D:\g22\_newshop\server\_master\Launcher\files.txt' -Pattern 'SkillLevelDescription'
Select-String -Path 'D:\G22_CENTER\02_Client\Client\launcher.log' -Pattern 'SkillLevelDescription|resume fail'
```

---

## 8. 待批事项（需用户 / 幽幽拍板）

1. R3-a 修法：**① 按实体改清单（推荐）** vs ② 回填旧实体。
2. R3-b 修法：把 `莱恩` 版实体覆盖进 `updates`（清单不动）vs 回退清单到 `村民` 版。
3. 两项都属服务器分发面改动，需单独授权后另行执行（含备份、SHA256、重签、version.txt 更新与回滚脚本）。

**本任务停在待复核状态：未重签、未发布、未部署、未启服。**
