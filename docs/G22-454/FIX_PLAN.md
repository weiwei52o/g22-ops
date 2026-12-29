# G22-454｜最小修复方案、操作步骤与逐项回滚

前提：**本轮不执行任何修复**。下列方案全部处于"待授权"状态（`NOT IMPLEMENTED`）。执行前须幽幽逐项批准；未批准项一律保持现状。

## 1. 修复清单（按必要性排序）

| 编号 | 项 | 类型 | 优先级 | 必要性 | 是否需授权 |
|---|---|---|---|---|---|
| **FIX-1** | `05b_商城_Redis_CashShop.bat:25` 提示 `09_StopAll.bat`（实际 `09_停止全部服务端.bat`） | 文案 | P3 | 运维照提示执行会失败，属"可误导但无数据风险" | **是**（写 Production） |
| **FIX-2** | 桌面快捷方式 `启动充值推送.lnk` → 不存在的 `D:\G22_PROJECT_MEMORY\tools\push_loop.ps1` | 快捷方式 | P3 | 双击无反应；与开服无关 | **是**（改/删用户桌面文件） |
| FIX-3（建议不修） | `10_频道进度监视.bat` 恢复 | 恢复 | P9 | 已退役、无引用、原件字节不可得 | 建议**不做** |
| FIX-4（建议不做） | 8 处 Junction 改实体拷贝 | 结构 | — | 当前全部可达；改拷贝涉及数十 GB 与一致性风险 | 建议**不做** |
| FIX-5（建议不做） | 删 `清空日志.bat` / `Mabinogi_Server_Port_Rules.bat` / `工具\删除服务.bat` / `网关\moint.bat` | 清理 | — | 属历史工具，删即改生产；风险高于收益 | 建议**不做** |

> 结论：**BAT 层面恢复工作量 = 0**；只有两条"文案/快捷方式"级别的整备项，且均非开服必需。

## 2. FIX-1 操作步骤（待授权后执行）

**现状证据**：`evidence\E13_stop_refs.txt` 唯一命中行 —— `05b_商城_Redis_CashShop.bat:25: echo Window can be closed. To stop, run 09_StopAll.bat`；全库检索 `09_StopAll.bat` 命中 **0 个文件**。

| 步 | 动作 | 命令要点 | 通过判据 |
|---|---|---|---|
| 1 | 建独立备份点 | `New-Item -ItemType Directory D:\G22_CENTER\08_Original_Backups\G22-454_before` → `Copy-Item -LiteralPath <05b> -Destination <备份目录>` | 备份件存在且哈希 = 原哈希 |
| 2 | 记录改前哈希 | `Get-FileHash -Algorithm SHA256` | `3821271A2A0CB317A9AA61D5E24DA3545EC55914399C8311A5BF018107963554` |
| 3 | 定点改文案 | 仅把 `09_StopAll.bat` → `09_停止全部服务端.bat`；**不改任何逻辑行、不改编码/换行**（保持原文件编码与 CRLF） | 改后 `Select-String` 无 `09_StopAll`；其余行 diff 为 0 |
| 4 | 复算哈希并登记 | `Get-FileHash` 新值写入 `CHECK.log` | 字节数仅变化字面长度差（959 → 959 + Δ） |
| 5 | 仓库同步 | `04_Repository\g22-ops\server_root\05b…bat` 同步为同内容 → 普通 `git commit` → **新 tag**（不移动旧 tag） | 生产与仓库同哈希；三端 main 一致 |
| 6 | 不动服务 | 不启停、不执行 BAT | 进程数保持 0 |

**风险**：仅在"echo 一行英文提示"上；不在启动链判定路径上（`05b` 的启动逻辑不读这一行）。

## 3. FIX-2 操作步骤（待授权后执行）

| 步 | 动作 | 通过判据 |
|---|---|---|
| 1 | 全盘按文件名搜 `push_loop.ps1`（本轮只验证了目标路径不存在，未全盘搜） | 明确"存在 / 不存在"结论 |
| 2a | 若存在：把 `.lnk` 的 Target 改到实际路径（`WScript.Shell` 创建）。改前先 `Copy-Item` 备份 `.lnk` | 双击行为可用；`.lnk` 属性与原参数一致（`E08` 已记录 Arguments） |
| 2b | 若不存在：**先请示**再删除；删除前记录 `.lnk` 的 SHA256 | 桌面无失效图标；记录留档 |
| 3 | 不改生产目录 | Production 内 `.lnk` 仍为 0 |

## 4. 逐项回滚

| 动作 | 回滚步骤 | 回滚后校验 |
|---|---|---|
| FIX-1 | `Copy-Item -LiteralPath <备份件> -Destination <生产 05b> -Force` | `Get-FileHash` == `3821271A…`；`Select-String 09_StopAll` 重新命中（证明回到原状） |
| FIX-1（仓库侧） | 普通 `git revert <commit>`（**不用** `reset --hard` / `push --force` / `tag -f`） | 三端 main 同 SHA；旧 tag 指向不变 |
| FIX-2a | 用备份 `.lnk` 覆盖回原文件 | `.lnk` 哈希回到备份值 |
| FIX-2b | 按 `E08` 记录的 `TargetPath / Arguments / WorkingDirectory / IconLocation` 重建 `.lnk` | 属性逐项一致 |
| 任何误建文件 | `Remove-Item -LiteralPath <该文件>`（仅限本轮经授权新增） | 生产根回到 **71 项**、根 BAT 回到 **20 支** |

## 5. 执行门禁（每次修复必跑）

1. `Production` 根对象数 == 71；根 BAT == 20（`BAT_INVENTORY.csv` 行数 49 不变）。
2. 根 20 支哈希与 `RECOVERY_SOURCES.md` §3 表逐项比对（除被修的那一支外必须全等）。
3. 8 个 Junction 仍 `exists=True`。
4. 进程数 0、端口 0（未启服务）。
5. `SHA256SUMS.txt` 重算并全 `MATCH`。

## 6. 明确不在本方案内

不启停服务、不执行任何 BAT、不改 ACL/数据库/计划任务、不动 Junction 与外部树 `D:\g22\_newshop\server`、不碰天翼云盘、不触碰 `1111` / `123123`、不建测试服或隔离实例。
