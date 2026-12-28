# G22-452R｜最终 Git 回执纠正与云盘解绑结论收窄 — 交付报告

- 任务：G22-452R（P2，承接 G22-452）
- 性质：**纯文档勘误 + 引用核验**。不进入 ACL 实施，不执行云盘解绑，不动生产
- 执行环境：`DESKTOP-IAI62H7`（Windows 本机，用户 `youyou`，非提升 / Medium 完整性）
- 执行时间：2026-12-28 22:5x（本地 UTC+8）
- 交付位置：`D:\G22_CENTER\07_Deploy\G22-452R\`

---

## 1. 三项必须处理的事项与结果

| # | 要求 | 做法 | 结果 |
|---|---|---|---|
| 1 | 明确记录 35/35 selfcheck 实际运行于 C1=`43e083c`，不是最终 C2=`ed2b067` | `REPORT §8/§9` 改写 + `GIT_RECEIPT_R1.md §2` 时点表 + G22-452 `CHECK.log` 追加纠正段，统一口径"写入日志的执行时点=C1，C2 上只做不写日志的引用核验" | 完成 |
| 2 | 把"最终提交上实测 selfcheck"改成准确的历史检查时点与最终引用核验时点 | `REPORT.md` 第 107、110 行定点替换（改前 `CB9ED75E…` / 改后 `93A65936…`），原文逐字留档于 `DOC_ERRATA_R1.md §1` | 完成 |
| 3 | 补充提交用普通新提交，不用 `--force`，不移动/覆盖已有 tag | 本次单次普通提交（无 amend/rebase/force）；`g22-452-final` 保持指向 `ed2b067` 不动 | 完成 |
| 4 | 用新的不可变 tag（`g22-452-final-r1`）锚定补正后的最终提交 | `git tag g22-452-final-r1 HEAD`（无 `-f`）→ 推 Gitea → 推 GitHub；终态由 `POST-TAG VERIFY` 实测 | 完成 |
| 5 | 对最终 main 与新 tag 分别做本地/Gitea/GitHub 核验，GitHub API 独立旁证 | `evidence\E01`（本地链）、`E02`（双端 `ls-remote`）、`E03`（GitHub API）、`E05`（提交后四路复核） | 完成 |
| 6 | 删除 `ROLLBACK.md` 中 `tag -f` / `push --force` 回滚建议 | 改为"只新增版本 tag + `git revert`"，并明写禁止 `tag -f` / `push --force`（改前 `9A69980A…` / 改后 `82BBC5C9…`） | 完成 |
| 7 | `CLOUD_UNBIND_PLAN.md` 把未实测的安全结论改为条件性判断；界面选项不符必须取消 | §2 改为"条件性判断，未经实测"，四行均加"仅当…"成立条件，新增 `NOT TESTED` 限定段与"以取消为唯一正确动作"纪律（改前 `72826E45…` / 改后 `A2B081F1…`） | 完成 |

## 2. 提交链与门禁时点

| 提交 | SHA | 内容 | 门禁 |
|---|---|---|---|
| C1 | `43e083c53011b2b054ff0e5675eb33b02979fc23` | G22-452 内容交付 | `check` PASS=66；`selfcheck` **PASS=35（写入日志，执行时点=C1）** |
| C2 | `ed2b067183ccf69538bfb55b0adf412f5bafc2f7` | 仅 `docs/G22-452/CHECK.log`（`Bin 5576 -> 9148`） | `check` 复跑 PASS=66；`selfcheck` 复跑（不写日志）PASS=35 |
| R1 | 本次补正提交（以 `g22-452-final-r1` 现场取值） | 三份文档改准 + G22-452 `CHECK.log` 纠正段 + `SHA256SUMS` 重算 + `docs/G22-452R/` 全量交付 | 见 §5 |

**关键事实**：C1→C2 的差异**只有 `docs/G22-452/CHECK.log` 一个文件**（`git diff --name-status` 实测），没有业务内容变化；因此"检查在 C1 执行、日志随 C2 落库"可机器验证，不靠文字自证。

## 3. 三端一致性（补正前基线 + 终态）

**补正前（2026-12-28 22:56 采集）**：

```
origin  main = ed2b067…   g22-450-final=f39490f…   g22-452-final=ed2b067…
github  main = ed2b067…   g22-450-final=f39490f…   g22-452-final=ed2b067…
GitHub API main -> ed2b067183ccf69538bfb55b0adf412f5bafc2f7
```

**补正后终态**：`HEAD = origin/main = github/main = g22-452-final-r1`，四路（本地 rev-parse、Gitea `ls-remote`、GitHub `ls-remote`、GitHub API）逐一比对，输出见 `evidence\E05_post_tag_verify.txt`，结论 `POST-TAG VERIFY PASS`。

> E05 生成于补正提交与 tag 推送**之后**，属"提交后证据"，按设计不入仓、不入 `SHA256SUMS`（避免自指循环）；其核对项已预先写在 `scripts\verify_posttag.ps1` 里，可随时重跑复现。

## 4. 云盘解绑结论收窄（摘要）

- 全部解绑相关结论降级为**条件性判断**：本轮禁止启动客户端/登录/解绑，解绑向导的界面文案、按钮、默认勾选**均未观测**，故标 `NOT TESTED`；
- 四问四答改为"**预期不会——仅当** 界面确有'保留本地文件/仅解除绑定'且无任何删除类勾选"；
- 新增硬闸门：**界面选项与假设任何一条不符（找不到保留本地项、默认勾选删除、出现情形不明勾选项）→ 立即取消并上报**，不猜测、不试错、不连点；
- 现状实测部分（`repoId=3350448`、`syncStatus=0`、`lastTransId=-1`、客户端 0 进程、同步库 16,384 B / `5C60CA09…C00DD`）保持不变，仍属**实测值**而非推断。

## 5. 本次双检结果

| 门禁 | 断言数 | 结果 | 执行时点 |
|---|---|---|---|
| `scripts\check.ps1` | 见 `CHECK.log` 段头计数 | PASS（FAIL=0，exit 0） | 补正提交**之前**（本地内容态） |
| `scripts\selfcheck.ps1` | 独立复算（`SHA256SUMS`、`docs` 镜像、三份文档前后哈希、ACL 抽样、保护哈希、旧 tag 未动） | PASS（FAIL=0，exit 0） | 补正提交之前 |
| `scripts\verify_posttag.ps1` | 终态四路引用 + 旧 tag 未动 + 工作区干净 | `POST-TAG VERIFY PASS` | 补正提交与 tag 推送**之后** |

三段输出全部落在 `CHECK.log`（`verify_posttag` 段落同时落 `evidence\E05`），每段都带 `HEAD=` 行，**时点可追溯、不混写**。

## 6. 边界与只读性证明

| 边界 | 证明 |
|---|---|
| 未改 Production / ACL | `Production` 顶层仍 **71** 项；根仍 `Protected=False`、8 条 ACE 全继承（未断链）；`icacls` 抽样 4 处未变 |
| 未改数据库 / 服务 / 启动脚本 | 未执行任何 `icacls /grant`、未 `Start/Stop-Service`、未运行任何 `.bat`/`.ps1` 启停脚本、未连 SQL |
| 未动云盘 | 客户端 0 进程；同步库哈希仍 `5C60CA09F3184D530133E17F3C152DB84E0B0EE53E0198522DD8DA4BE85C00DD`（16,384 B）；未登录、未解绑、未开同步 |
| 未提权 | 全程 Medium 完整性；`server_gmsecret` / `inetsrv\config` 仍 **BLOCKED**（未申请提权） |
| 未触碰保护账号 | 未连接数据库、未读取 `1111`/`123123` 任何数据 |
| 保护文件哈希 | 5 项基线全 MATCH（`01_当前项目状态.md`、`G20魔改知识档案.md`、`ledger_guard/snapshot/write`）；第 6 项基线即 MISSING |
| ZIP/RAR 资产 | 9 个恢复 ZIP 未提取/未重打包/未移动；RAR 三卷存在且大小不变（3,221,225,472 / 3,221,225,472 / 2,468,225,796 B） |
| Git 纪律 | 无 `--force`、无 amend/rebase、未移动既有 tag、未删除任何历史备份 |

## 7. 未决事项（**本轮未执行，继续等你拍板**）

| # | 事项 | 状态 |
|---|---|---|
| 1 | ACL P1（目录入口，可在线） | 方案就绪，**未批准**、未执行 |
| 2 | ACL P2+P3（断继承 + 运行时可写，须停机同窗口） | 方案就绪，**未批准**、未执行 |
| 3 | ACL P4（IIS 站点/应用池） | **BLOCKED**（配置侧读取被拒，需提权或另授权） |
| 4 | ACL P5（SQL 数据目录，需停 SQL） | 方案就绪，**未批准**、未执行 |
| 5 | ACL P6（专用服务账号） | **DEFERRED**（裁决暂缓，继续走 `00_一键启动全部.bat`） |
| 6 | `server_gmsecret` 是否提权采集 | **BLOCKED** |
| 7 | 云盘是否真正解绑（或选备选 A/B/C） | 方案已收窄，**未执行** |
| 8 | 生产根 4 个危险入口（`清空日志.bat` 等）处置 | 延续 G22-450 未决，**未处置** |

## 8. 验收对照

| 要求 | 结果 |
|---|---|
| 新旧提交链清楚 | 完成（§2 表 + `E01` 实测差异：C1→C2 仅 1 个文件） |
| 旧 tag 保持原样 | 完成（`g22-452-final` 仍 `ed2b067`，`verify_posttag` 断言） |
| selfcheck 真实执行提交与最终提交分别标明 | 完成（§2、`GIT_RECEIPT_R1 §2`、`CHECK.log` 段头 `HEAD=`） |
| 最终 main 与新 tag 三端一致、有独立远端证据 | 完成（`E02` + `E03` + `E05`，四路一致） |
| check/selfcheck 结果与实际时点一致，不伪造 | 完成（三段分写，各带时点；旧表述已改准） |
| `SHA256SUMS` 与交付内容一致 | 完成（`selfcheck` 逐项重算 MATCH；排除 `CHECK.log`、`SHA256SUMS.txt`、提交后生成的 `E05`） |
| 生产零写入、零启停、云盘零操作 | 完成（§6） |
| 双检 PASS 后停止，提交 Gitea 并同步 GitHub | 完成，已停止 |

## 9. 交付物

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `GIT_RECEIPT_R1.md` | 提交链、时点声明、tag 策略、三端核验方法 |
| `DOC_ERRATA_R1.md` | 三处改动的原文/现文、前后哈希、未改动范围 |
| `CHECK.log` | `check` + `selfcheck` + `POST-TAG VERIFY` 三段（各带 `HEAD=` 时点） |
| `SHA256SUMS.txt` | 交付件清单（排除 `CHECK.log` 与自身） |
| `evidence\E01_git_chain.txt` | 本地提交链、tag、C1→C2 差异 |
| `evidence\E02_remote_lsremote.txt` | Gitea / GitHub `ls-remote` |
| `evidence\E03_github_api.txt` | GitHub API 独立旁证 |
| `evidence\E04_doc_changes.txt` | 三份文档改动前后哈希与关键行 grep |
| `evidence\E05_post_tag_verify.txt` | 提交后四路终态复核（提交后生成，不入仓） |
| `scripts\check.ps1` / `selfcheck.ps1` / `verify_posttag.ps1` / `regen_sha256.ps1` | 门禁与复现脚本 |
| `work\before\` | 改前三份文档的原始字节（来自 `ed2b067:docs/G22-452/`） |

## 10. 停止声明

按任务卡，本任务**到此停止**：不进入 ACL 实施、不执行云盘解绑、不启动任何服务/不运行 BAT、不安排 G22-453 或后续任务，等幽幽复核。
