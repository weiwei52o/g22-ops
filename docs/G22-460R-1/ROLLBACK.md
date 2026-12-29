# G22-460R-1 ROLLBACK — 只读补正，无生产回滚

## 1 生产侧回滚需求：无

本任务为**只读补正**，未对 `Production` 做任何写入。以下动作全部**未执行**：

| 动作 | 状态 |
|---|---|
| 修改 `youyou.mint` / `shangdian.mint` | 未执行 |
| 修改 `itemdb.xml` / `NPC.xml` / `NPCScriptLink_KOR.xml` | 未执行 |
| 修改客户端 `ItemDB.china.txt` / pack | 未执行 |
| 启动 / 停止 / 重启任何服务器 | 未执行 |
| 执行 BAT / CMD / 服务脚本 | 未执行 |
| 登录游戏、购买、发放、使用道具 | 未执行 |
| 写数据库、改 ACL、改计划任务 | 未执行 |
| 触碰账号 1111 / 123123 | 未执行 |
| 给商品添加 expire | 未执行 |

因此**不需要生产回滚**。生产零变更由门禁 **P-11..P-19** 共 9 项逐项比对关键件 SHA256 与采集基线来证明（基线值同时记录在 `evidence/E02R_xml_stats_corrected.txt` 与 460 `E01`）：

| 编号 | 对象 |
|---|---|
| P-11 | `GameServer64_ch1\data\db\itemdb.xml` |
| P-12 | `GameServer64_ch1\data\db\NPC.xml` |
| P-13 | `GameServer64_ch1\data\db\NPCScriptLink_KOR.xml` |
| P-14 | `GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint` |
| P-15 | `GameServer64_ch1\data\script\Zhengzong\shangdian.mint` |
| P-16 | 客户端 `data\local\xml\ItemDB.china.txt` |
| P-17 | `LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint` |
| P-18 | `GameServer64_ch1\StandardD64.dll` |
| P-19 | 客户端 `Client.exe` |

编号说明：460 的 `ROLLBACK.md` 曾把本组编号写作 P-0 段（01 到 08，共 8 项），与本轮及 460 `check.ps1` 实际的 P-11..P-19（9 项）不符，已在 460R-1 统一为 P-11..P-19，并由门禁 C-24 反向校验。

## 2 若发现误写入（本轮未发生，预案）

1. 立即停止一切操作，不自行恢复生产环境。
2. 保留现场：记录被改文件路径、当前 SHA256、修改时间。
3. 只从 `LoginServer64\data_2025原版\` 或项目备份区取**哈希可核对**的同名原件回填（禁用来源不明副本）。
4. 回填后重跑 `scripts\run_check.ps1`，确认 P 组 9 项全部 PASS，再报幽幽批准下一步。

## 3 交付产物清理方式（只影响 460R-1 目录）

产物全部位于 `D:\G22_CENTER\07_Deploy\G22-460R-1\`：3 份文档 + 5 件证据 + 6 个脚本 + `CHECK.log` + `SHA256SUMS.txt` + `EVIDENCE_MANIFEST.csv`。

| 场景 | 操作 | 影响 |
|---|---|---|
| 复核不通过、整套作废 | 删除整个 `G22-460R-1\`，在仓库新增 `docs/G22-460R-1-REVOKED.md` 说明 | 只删补正产物；生产零影响；不 force、不回滚既有提交 |
| 只作废某件证据 | 删该文件 + 从 `SHA256SUMS.txt` 与 manifest 移除对应行 + 重跑 `scripts\run_check.ps1` | 其余证据与脚本保留 |
| 需要重做 | 新建 `G22-460R-2`，保留本目录作为历史证据 | 满足「不覆盖既有提交/历史证据」 |
| 镜像仓清理 | 对 `04_Repository\g22-ops\docs\G22-460R-1\` 用 `git rm -r` 提交新 commit | 禁 reset --hard / 禁 force push |

**G22-460 的交付目录、提交 `325efdd`、tag `g22-460-final` 一律不清理、不移动**：460R-1 是叠加的补正层，不是替换。

## 4 若复核批准后续变更（不属于本任务）

本轮所有建议只写在文档里，未生成任何候选补丁包。若批准实施，应另开任务：
- 先备份 `youyou.mint` / `shangdian.mint` 并登记 SHA256；
- 改动仅限两处脚本，逐行 diff；
- 回滚方式 = 用备份文件哈希一致回填（不做"反向编辑"）。
