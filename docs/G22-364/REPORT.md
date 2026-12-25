# G22-364｜R3 双项分发一致性修复包准备（待复核，未发布）

- 任务性质：**生成待发布包 + 验证**。未部署、未发布、未启停服务器、未连接数据库、未改生产实体。
- 最终状态：**停在待复核**。`apply.ps1` 未对正式路径执行过 `-Commit`（仅 DryRun 预检，零写入）。
- 生成时间：2026-12-25（本地 UTC+8）
- 工作目录：`D:\G22_CENTER\07_Deploy\G22-364\`

---

## 1. 一句话结论

两项不一致（R3-a 清单行字节数/哈希错、R3-b 分发实体旧）已按 G22-363 复核决定做成**三件套待发布包**：`Launcher\files.txt`（只改第 943 行）+ `Launcher\files.txt.sig`（1.5.99 重签）+ `updates\data\local\xml\npcinfo.china.txt`（置为 71,648 B / `c9acbff1…`）。签名可被**启动器公钥**验证、篡改负例按预期失败；1,639 条全清单在「部署后模拟」下 **0 不一致**；apply/rollback 在 17 条沙箱用例（含 3 条故障注入 + 1 条负例自检）下全部符合预期，异常即停、后续项零写入。

---

## 2. 分发面结构（先确认"只有一份物理目录"）

| 路径 | 类型 | 实际位置 |
|---|---|---|
| `D:\g22\_newshop\server` | Junction | `D:\G22_CENTER\01_Server\Production` |
| `Production\wwwroot\web\Launcher` | Junction | `D:\g22\_newshop\server\_master\Launcher` |
| `Production\_master\updates` | 实体目录 | 本任务 R3-b 目标 |
| `Production\_master\updates_dev` | 实体目录 | **空**（0 文件） |
| `wwwroot\web\Launcher_bak_20261204_232022` | 历史备份 | 不参与分发 |

`dl.ashx` 常量 `MASTER=@"D:\g22\_newshop\server\_master"`；未授权客户端只取 `Launcher\files.boot.txt`（295 B，仅 `G22Launcher.exe|4501504|9394…6167` 一行）——**boot 清单不在本次改动范围**。因此 `apply.ps1` 只需单一根 `_master`，无镜像槽位。

---

## 3. R3-a：SkillLevelDescription.china.txt 字节数 3,602,560 vs 3,602,558

- 实体（`_master\updates\data\local\xml\SkillLevelDescription.china.txt`）：**3,602,558 B**，SHA256 `662EB0DBF425A9796A6ABAF2A41830DBAF771990393F767C4FE9478F65FCDB11`，mtime 2026-12-15 11:23:31（12-15 三条技能修炼语法修复后的实体）。
- 清单登记（第 943 行）：`3602560|B26CFEC41200FCA34DB83BDAFE0DE440B54B92447B5B3D5EE8668E8B8372B415` —— 旧实体时代的数值，G22-363 已判定为**清单未随实体更新**。
- 处理：**保留 12-15 三条语法修复的实体不动**，只把清单该行改成实体真实字节数与哈希，然后重签。逐行 diff 证明差异行数 = **1**（见 `MANIFEST-DIFF.txt`）。

## 4. R3-b：npcinfo.china.txt 清单已新、实体仍旧

- 清单第 902 行：`71648|c9acbff1f304dc0bba4e5319f1f0c0b7682e22ce1a20f2d247d2e5ec9d746d59` —— 与 G22-303/304 莱恩改名后的客户端母本一致（**已正确，不回退**）。
- 分发现役实体：`06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0`（mtime 2026-12-02，村民版）。
- 处理：把母本实体（`D:\G22_CENTER\02_Client\Client\data\local\xml\npcinfo.china.txt`，哈希同为 `c9acbff1…`）**纳入待发布包**，部署时覆盖 `updates` 实体；清单该行一字不改。

## 5. version.txt 结论：**不升版本，保持 1.5.99**

- 启动器自身日志（`02_Client\Client\launcher.log`）：`版本不一致：本地 1.5.85 -> 服务器 1.5.97；版本号本身不触发下载，下面只按清单逐条比体积/md5，同步完成后才改写 version.dat`。
- `version.txt` 现役 6 B（`1.5.99`，无行尾换行），只作为签名 canonical 的第二段，不参与签名文件本身。
- 因此本包**不动 `version.txt`**，`files.txt.sig` 按 `1.5.99` 生成；`apply.ps1` 预检里把「version.txt 必须仍等于 1.5.99」作为硬断言（不符即预检失败，零写入）。
- 局限：该结论依据启动器日志 + G22-360 §2.5 静态结论，**未做真机端到端验证**（本轮禁启服）。

## 6. 签名链路（现役私钥 + 启动器公钥双锁）

- 签名脚本：`04_Repository\g22-ops\tools\launcher_signing\签名更新清单.ps1`（注意：其 `-PrivKey` 默认值指向已失效的旧路径，必须显式传新路径）。
- 私钥：`_secrets\launcher_signing_v1\priv.xml`（1,682 B；位于项目记忆区的凭据归档，明文路径与内容均不入库，调用时由执行侧从本机读取）。
- 启动器公钥：`tools\launcher_signing\launcher_pubkey.b64`（556 B）。
- canonical = `G20S2-MANIFEST\n<version>\n<sha256hex(files.txt)>`；RSA PKCS#1 v1.5 / SHA-256；sig = 256 B Base64 单行（344 B 文本）。
- 配对证据：用现役清单按 `1.5.99` 重签得到的 sig，与现役 `files.txt.sig` **逐字节相同**（`3AE03D0C…881B`）；私钥自验 + 启动器公钥验签双通过。
- 新包签名：`files.txt.sig` = 344 B / `4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9`，双锁通过。
- 篡改负例：把新清单第 100 字节翻转 1 位后验签 = **False**（预期失败，见 `SIGNATURE-VERIFY.txt`）。
- 现役自洽性：现役 `files.txt.sig` 对现役 `files.txt` 验签 = **True**（说明现役分发面签名本身没坏，坏的是清单登记值）。

## 7. 待发布包（三件）与回滚件（三件）

`payload\`（AFTER）

| 文件 | 字节 | SHA256 |
|---|---|---|
| `files.txt` | 177,797 | `7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA` |
| `files.txt.sig` | 344 | `4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9` |
| `npcinfo.china.txt` | 71,648 | `C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59` |

`payload_rollback\`（BEFORE）

| 文件 | 字节 | SHA256 |
|---|---|---|
| `files.txt.BEFORE` | 177,797 | `EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885` |
| `files.txt.sig.BEFORE` | 344 | `3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B` |
| `npcinfo.china.txt.BEFORE` | 71,648 | `06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0` |

编码约定：`files.txt` 为 **UTF-8 无 BOM + LF**，1,642 行，以换行结尾，与现役等长（177,797 B）。

## 8. 全清单一致性（1,639 条，size 先比、后比 SHA256）

| 组 | 清单 | 实体 | 不一致 | 证据 |
|---|---|---|---|---|
| BEFORE | 现役清单 | 现役 `updates` | **2**（npcinfo HASH_DIFF、SkillLevelDescription SIZE_DIFF） | `manifest-checks\MANIFEST-CHECK-BEFORE.csv` |
| AFTER（只换清单） | 新清单 | 现役 `updates` | **1**（仅 npcinfo，实体未部署） | `MANIFEST-CHECK-AFTER.csv` |
| POSTDEPLOY 模拟 | 新清单 | 现役 `updates` + npcinfo 覆盖件 | **0**，exit 0 | `MANIFEST-CHECK-POSTDEPLOY.csv` |
| 反向对照 | 旧清单 | 现役 `updates` + npcinfo 覆盖件 | **1**（仅 R3-a） | `MANIFEST-CHECK-R3BONLY.csv` |

四组交叉证明：本包**只引入这两处修复，没有第三处不一致**。POSTDEPLOY 用 `check_manifest.ps1 -OverrideRel/-OverridePath` 做"虚拟覆盖"，不写生产。

## 9. 三通道差异（结论：只动主通道）

| 通道 | files.txt 字节 / 行数 | version.txt | npcinfo 行 | SkillLevelDescription 行 | mtime |
|---|---|---|---|---|---|
| `Launcher`（对外主通道） | 177,797 / 1642 | 1.5.99 | `c9acbff1…`（正确） | `3602560\|B26C…`（**错误**） | 2026-12-25 10:02 |
| `Launcher_dev`（内测/待推） | 177,901 / 1643 | 1.5.97 | `06e8efec…`（旧） | `3602560\|B26C…` | 2026-12-24 00:15 |
| `Launcher_pub`（最后发布快照） | 177,661 / 1641 | 1.5.70 | `06e8efec…`（旧） | `3602560\|B26C…` | 2026-12-07 23:17 |
| **PAYLOAD（本包）** | 177,797 / 1642 | 1.5.99（未改） | `c9acbff1…` | `3602558\|662E…` | 2026-12-25 |

判定：`Launcher_dev` / `Launcher_pub` 是**落后快照**，与主通道差异远不止这两项（行数、版本、其他条目都不同）。把它们直接同步会把 1.5.99 与 1.5.97/1.5.70 的历史差异一并推给 dev 账号与 pub 快照，属独立议题，**本任务不改、需另行授权**。详见 `CHANNEL-DIFF.csv`。

## 10. apply / rollback / verify 设计要点

- **默认 DryRun**，必须显式 `-Commit` 才写；DryRun 也跑完整预检。
- **G8 正式路径守卫**：根落在 `D:\g22\_newshop\server` 或 `D:\G22_CENTER\01_Server\Production` 时打印 `[守卫]`；正式路径**禁止 `-NoAtomic`**（原子替换必须保留），沙箱路径才允许。
- **预检零写入**：目标存在性、字节数、哈希 ∈ {BEFORE, AFTER}（第三种状态直接失败）、暂存件字节数与哈希必须等于 AFTER、`version.txt` 必须仍为 1.5.99。
- **写入顺序**：npcinfo 实体 → `files.txt` → `files.txt.sig`（最后写签名，把"清单与签名不同步"的窗口压到最小）。
- **原子替换**：同目录临时件 `.__g22tmp` → 校验哈希+字节 → `[IO.File]::Replace`（3 次重试）→ 再校验目标哈希；正式路径不允许跳过。
- **异常即停**：任意 Copy/Replace/回读异常，立即 `break`，后续项绝不处理；异常后回读目标判定 `DONE / NOT_WRITTEN / UNKNOWN`，不用"异常但已成"当作成功来继续。
- **退出码**：`0` 全成功｜`1` 预检失败（零写入）｜`2` 存在 UNKNOWN｜`3` 异常后未写入任何项｜`5` 部分已写入后停止｜`4` 保留（异常后全部未变时由 3 覆盖，未使用）。
- **备份**：`<root>\_backups\<时间戳>_G22-364\`，逐项复制后回读哈希必须等于 BEFORE，否则中止。`_master` 下此前无 `_backups`，本次由脚本首次创建（部署时才产生）。
- **rollback**：顺序与 apply 相反（sig → files.txt → npcinfo），同样 DryRun/Commit、同样原子替换与异常即停；已 BEFORE 的项 `ALREADY_BEFORE` 跳过，第三种状态预检直接拒绝。

## 11. 沙箱测试（`run_sandbox_tests.ps1`，自断言）

沙箱根：`%TEMP%\g22-364_sandbox\<用例>\root`（含 `Launcher\`、`updates\data\local\xml\`、`version.txt`），暂存/回滚源为包内副本的独立拷贝。每条用例自动断言：**退出码、三项最终哈希、临时件残留数**。

| 用例 | 场景 | 期望 | 结果 |
|---|---|---|---|
| T01 | apply DryRun | exit 0，三项 BEFORE，零残留 | PASS |
| T02 | apply -Commit | exit 0，三项 AFTER | PASS |
| T03 | 重复 apply -Commit | exit 0，幂等 ALREADY_AFTER | PASS |
| T04 | rollback -Commit | exit 0，三项 BEFORE | PASS |
| T05 | 重复 rollback | exit 0，幂等 ALREADY_BEFORE | PASS |
| T06 | 暂存缺件 | exit 1，零写入 | PASS |
| T07 | 暂存哈希被改坏 | exit 1，零写入 | PASS |
| T08 | 目标第三种哈希 | exit 1，零写入 | PASS |
| T09 | version.txt=1.5.98 | exit 1，零写入 | PASS |
| T10 | **故障注入**：第 2 项（files.txt）被占用（FileShare.Read） | exit 5，第 2 项未写入、**第 3 项绝不写入** | PASS |
| T11 | **故障注入**：第 1 项（npcinfo）被占用 | exit 3，第 2/3 项未写入 | PASS |
| T12 | **故障注入**：回滚时第 2 项被占用 | exit 5，sig 已回滚、npcinfo 保持 AFTER | PASS |
| T13 | 回滚件哈希被改坏 | exit 1，三项保持 AFTER | PASS |
| T14 | 正式前缀路径 + `-NoAtomic` | 抛异常拒绝（exit 1） | PASS |
| T15 | 正式前缀路径 DryRun | 打印 `[守卫]`，预检失败 exit 1（零写入） | PASS |
| T16 | **负例自检**：故意给错期望（exit 期望 9） | 断言必须报 FAIL | PASS（见附注） |

汇总：**16 条正式用例 PASS / 0 FAIL**，脚本退出码 0。完整原始日志：`SANDBOX-TESTS.log`。
附注：日志中 `[FAIL] NEG-01` 是**故意制造**的负例，用于证明断言确实能咬住错误退出码；它不计入正式用例统计（脚本已按 `NEG-*` 排除）。

## 12. 回滚演练

沙箱 T02 → T04 构成**完整回滚演练**：先 `apply -Commit` 把三项推到 AFTER（哈希逐项核对），再 `rollback -Commit` 逐项回到 BEFORE，`files.txt`/`files.txt.sig`/`npcinfo.china.txt` 三个哈希与包内 `.BEFORE` 完全一致，无临时件残留。T13 证明回滚件被改坏时**预检即拒绝**、不会写坏生产。

## 13. 未做 / 未决（不得当作已完成）

- **未部署**：`apply.ps1 -Commit` 从未对正式路径执行；正式 `_master\Launcher\{files.txt,files.txt.sig}` 与 `_master\updates\...\npcinfo.china.txt` 仍是 BEFORE。
- **未发布**：无 `version.txt` 变更、未重签正式目录、未改 `Launcher_dev` / `Launcher_pub`。
- **R3-a 实体未动**：3,602,558 B 实体保持原样（本就正确）。
- **真机未验证**：version 不触发下载的判断仍是静态+日志证据，未做启动器端到端；R1（游戏内效果）继续 **UNTESTED**。
- **未启停服务器、未连接数据库**：全程 0 次。
- **`_backups` 目录**：仅在沙箱产生，正式面尚无。

## 14. 批准后的发布步骤（供用户/幽幽决定，本轮不执行）

1. `pwsh -File apply.ps1` （DryRun，确认三项均为 BEFORE、预检无失败）
2. `pwsh -File apply.ps1 -Commit`（写入；自动建 `_backups\<ts>_G22-364`）
3. `pwsh -File verify.ps1`（现役状态应变 AFTER，清单↔实体 0 不一致）
4. 若异常：`pwsh -File rollback.ps1 -Commit`，再 `verify.ps1` 复核回到 BEFORE。
5. 客户端侧观察：启动器应不再重复下载该两文件、不再 chunked fail。

## 15. 证据文件索引

| 文件 | 内容 |
|---|---|
| `PRE-PUBLISH-MANIFEST.csv` | 待发布 3 件 + 回滚 3 件 + 5 个脚本的字节数与 SHA256 |
| `R3-BEFORE-AFTER.csv` | R3-a / R3-b 逐字段前后对照 |
| `MANIFEST-DIFF.txt` | `files.txt` 逐行差异（1 行） |
| `CHANNEL-DIFF.csv` | Launcher / _dev / _pub / payload 四列对照 |
| `SIGNATURE-VERIFY.txt` | verify.ps1 全量输出（含篡改负例） |
| `manifest-checks\*.csv` | 1,639 条清单四组检查结果 |
| `SANDBOX-TESTS.log` | 17 条用例原始日志与断言明细 |

## 16. 三方 HEAD

- 本包入库提交（`docs/G22-364/` 16 个文件）：`4afa81c3b9a10e22899551bbdffeadb138eb15f8`（`[G22-364] R3 双项分发一致性修复包（待复核、未部署）`，父提交 `3e17389a…`）。
- 推送后三方一致：本地 `HEAD` = Gitea `origin/main` = GitHub 镜像 `refs/heads/main` = `4afa81c3…15f8`；Gitea Push Mirror `last_error` 为空。
- 之后仅追加了一次「回填本段」的文档提交（不改任何包内件与脚本），三方 HEAD 以该回填提交为准，哈希记在台账 `CHG-20261225-028` 的 `Evidence` 与答复中。
