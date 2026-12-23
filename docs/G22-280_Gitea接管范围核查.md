# G22-280 Gitea 接管范围核查

> 核查时间：2026-12-23
> 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（远程 `http://192.168.1.2:3000/wenwen/g22-ops.git`，私有 Gitea）
> HEAD = `a76ad34`，origin/main = `a76ad34`，工作区干净，分支 `main`

## 1. 仓库基本盘

| 项目 | 数值 |
|---|---|
| 跟踪文件数 | 1,368 |
| 仓库总占用（含 .git） | 7.9 MB |
| 工作区未跟踪文件 | 0 |
| 提交历史 | 3 个 G22-277 / 278 / 279 里程碑提交 + 早期基线 |
| Git LFS | 未启用（`.gitattributes` 明确 `* -text -diff`，不改写任何换行与编码） |

顶层分布：`tools` 1,076（逆向/运维 .py 826、.ps1 250）、`wwwroot` 142（站点 .aspx 63 / .cs 50 / .css / .config）、`launcher` 9、`server_root` 32、`config` 3、`docs` 43、`templates` 2，其余为中文路径被 quotepath 转义显示的条目（约 118）。

## 2. 明确被 Git 接管、可用于替代的内容

| 内容 | 位置 | 结论 |
|---|---|---|
| 站点代码 wwwroot（排行榜/商城 ASPX+C#） | 仓库 `wwwroot/` | 已接管。但运行副本在 `01_Server\Production\wwwroot`，是 IIS 物理根，**不删** |
| 运维与逆向脚本 | 仓库 `tools/` | 已接管**受控子集**（1,123 文件 / 1.80 MB） |
| 配置模板 | 仓库 `server_root/`、`config/` | 已接管，模板性质，非运行配置 |
| 文档 | 仓库 `docs/` 43 文件 / 0.7 MB | 已接管，但**不含项目记忆原件**（`19_交接摘要.md` 在 `03_Project_Memory`，仓库内无同名文件） |

## 3. 核查中发现的关键事实：Git 不能替代工作副本

`05_Tools\Scripts\_tools`（工作副本 14,501 文件 / 3,205 MB）与仓库 `tools/`（1,123 文件 / 1.80 MB）**同名文件 1,118 个**，抽样 400 个比对：**同哈希仅 58，不同 342**。

结论：仓库里的 `tools/` 是历史快照，工作副本持续在被修改且改动未全部提交。因此 **不存在"已由 Gitea 完整接管、可以撤掉"的工作副本**，本轮不删除任何 `_tools` 内容。这一点也解释了为什么不能把"代码有 Git 就够了"当成删文件依据。

## 4. 永不入 Git 的部分（.gitignore 强制）

`data/`、`**/data/`（客户端/服务端业务数据）、`*bak*/`、`**/_backups/`、`**/_quarantine/`、`**/logs/`、`**/ErrorLogs/`、`*.exe`、`*.dll`、`*.pdb`、`*.pack`、`*.pack1`、`*.chunks`、`*.zip`、`*.rar`、`*.7z`、`*.gz`、`*.mdf`、`*.ldf`、`*.dat`、`*.bin`、图片音频全类、`*.bak*`、`*.orig`、`*.tmp`、`priv.xml`、`**/secrets/`、`*.secrets.json`。

对应实物：`02_Client`（9.89 GB）、`01_Server\Production` 的 data 与 exe/dll、`07_Archives` 全部整包（24.90 GB）、`08_Original_Backups`（5.15 GB）、SQL mdf/ldf（1.15 GB）——这些**只能靠文件系统与离线备份保护**，Git 无法代偿。

## 5. 本轮结论

1. 大型二进制、游戏资源、数据库、整包归档：**不在 Git 范围**，无"重复代码备份可撤"空间。
2. 文档类：Git 只接管线上的报告副本，`03_Project_Memory` 的原件是唯一事实来源，**不因"已提交"而删除**。
3. 脚本类：工作副本比仓库新，**不得删除**；反过来提醒后续任务应定期把工作副本同步提交，避免只靠本地磁盘。
4. 仓库自身 7.9 MB 占用可忽略，不纳入瘦身对象；`.git` 未做任何清理、压缩或历史改写。
