# g22-ops ｜ G22 私服运维与发布代码仓库

G22（幽幽洛奇 / 新商城端）**运维脚本、发布链路、服务端网页代码、现役配置快照与 G22 执行 Skill**的统一版本管理仓库。

- 本仓库是**受控副本**，不是生产目录；生产目录（`D:\G22_CENTER\01_Server\Production`）**永不执行 `git init`**。
- 只收"文本与脚本"：不收二进制资源、数据库、运行数据、备份与大型 pack。
- 首次基线：`[G22-249] Initial baseline`（2026-12-23）。当前基线：见 `git log -1`。

## 目录结构

| 目录 | 现役生产对应（2026-12-24 核对） | 内容 |
| --- | --- | --- |
| `root/` | `06_Documentation\AGENTS.md`（仅此一件现役） | `AGENTS.md`（项目级硬规则，权威）+ 2026-12-23 归集前的旧根启动脚本历史副本（生产根已无同名文件，启动改走 `server_root\`） |
| `server_root/` | `Production\`* | 20 个编号启动 bat、`_start_all.ps1`、`_start_login.ps1`、`_bind_affinity.ps1`、`说明_手动开服顺序.txt`（31 件逐字节一致）；已退役脚本在 `_deprecated/`（生产无对应） |
| `wwwroot/web/` | `Production\wwwroot\web\**` | IIS 站点源码（142 件逐字节一致；`aspx` / `aspx.cs` / `ashx` / `App_Code\*.cs` / 站点 `web.config`；含口令的配置见 `docs/EXCLUDED.md`） |
| `launcher/` | `Production\_master\Launcher\` | 现役更新清单 `files.txt` / `files.txt.sig` / `removed.txt` / `version.txt` / `cleanup.txt` / `server.txt`（9 件一致，随发布变更需回灌） |
| `tools/` | `05_Tools\Scripts\_tools\`（现役仅 13 项） | 运维与逆向脚本全集归档（1,125 件）。生产侧按 G22-303 决定只保留 12 项核心运维脚本 + `health\`，**其余约 1,100 个历史诊断/构建脚本以本仓库为唯一归档**；启动器签名工具链在此（私钥 `priv.xml` 不入库） |
| `config/` | `GameServer64_ch1` / `NpcClient_ch1` | 现役配置实况副本：`ServerInfo.ini`、`__ServerInfo.ini`、`oasis_config.ini`（3 件一致；`NPCClient.xml` / `NPCAccount.xml` 含 `sa` 字面量，未入库） |
| `deploy/` | `07_Deploy\`（现役仅 G22-310/315/317/322/322B） | 各任务补丁包与 `apply/verify/rollback` 脚本（历史包已从生产清理，仓库保留发布史） |
| `docs/` | `06_Documentation\`（部分目录仅仓库留存） | 任务报告（`docs/<任务号>/`）+ `MANIFEST.csv`（及其口径说明 `MANIFEST-NOTES.md`）、`EXCLUDED.md`、`CREDENTIALS.md`、魔改台账 |
| `templates/` | 无（脱敏副本） | `dl.ashx`、根 `web.config` 的 `<REDACTED>` 版本，仅供读懂结构，**不可部署** |
| `skills/` | 无（Skill 权威副本在私有仓 `g22-memory`） | **G22 执行 Skill v2.3.8 完整副本**：`skills/g22-permanent-memory/`（`SKILL.md`、`config.json`、`scripts/mem.ps1`、`scripts/Restore-G22FullPack.ps1`，4 件，逐字节等于 Gitea 侧权威副本）。由 Gitea 纳管后随本仓库同步至 GitHub 公开镜像 |

### 仓库 vs 生产：一致性与"缺失"的正确读法

G22-342 全量核对（1,989 个受控文件，逐文件 SHA256）：

| 结论 | 件数 | 含义 |
| --- | --- | --- |
| `SAME` | 474 | 与现役生产/文档逐字节一致（`server_root` 31、`wwwroot` 142、`launcher` 9、`config` 3、`docs` 223、`deploy` 53、`tools` 12、`root` 1） |
| `DIFF` | 0 | 核对前有 5 处过期快照（`config\gameserver_ch1\ServerInfo.ini` 的 `ASSET=` 路径、`launcher\files.txt`/`.sig`/`version.txt`（1.5.97→1.5.98）、`docs\G22-305\G22-305_REPORT.md` 旧版），本轮已从现役回灌 |
| `PROD-MISSING` | 1,504 | **仓库有、生产当前无对应**，即"仓库是历史归档"：`tools` 1,113（历史诊断脚本，生产有意只留 13 项）、`deploy` 247（旧发布包）、`docs` 132（仅仓库留存的报告/中间件）、`root` 10（旧根脚本，已被 `server_root\` 取代）、`server_root` 2（`_deprecated`） |
| `NO-COUNTERPART` | 11 | 台账/治理文件本身（6 份根文档、`README`/`ROADMAP`、`.gitattributes`/`.gitignore`）与 2 份脱敏模板 |

> 判据：**`PROD-MISSING` 不是"生产丢了文件"**。凡属生产侧主动不保留的（`_tools` 历史脚本、旧 deploy 包、旧根启动脚本、`_deprecated`），均已在台账有据（如 `CHG-20261224-004`）。真出现"现役件有、仓库无"时，才在本节新增 `REPO-MISSING` 条目。

## 铁律

1. **生产目录零修改**：仓库内容都是 `Copy-Item` 出来的副本；改动先在仓库做，再按发布流程落地到生产。
2. **编码不转换**：`.gitattributes` 已设 `* -text`。原始文件存在 CP949/EUC-KR（韩文注释）、UTF-16LE（部分配置）、GBK（中文化文本），**禁止批量转码**。
3. **机密不入库**：数据库连接串、`machineKey`、私钥 `priv.xml`、站点口令、DPAPI 密文一律排除，机制见 `docs/CREDENTIALS.md`，明细见 `docs/EXCLUDED.md`、`SECURITY.md`。
4. **大文件不入库**：单文件 > 5 MB 禁止提交，> 2 MB 需在提交说明写理由。
5. **提交信息带任务号**：`[G22-xxx]`，对应 `D:\G22_CENTER\03_Project_Memory` 台账条目（CHG/BUG/TEST/REV）。
6. **发布锚点仍是签名**：`launcher/files.txt.sig` 是客户端更新的唯一权威锚点；本仓库只保存历史，不替代签名流程。
7. **不 force push、不重写历史、不擅自 `git rm --cached`**。

## 远程、镜像与认证

```
主仓（唯一可写）  http://<内网地址>:3000/wenwen/g22-ops.git   飞牛 fnOS 上的 Gitea，内网，private
公开镜像（只读）  https://github.com/weiwei52o/g22-ops         由 Gitea Push Mirror 单向同步，public
```

- 认证走 Windows 凭据管理器（GCM），**Token 与口令不进仓库、不进日志**。
- **可见性实况（2026-12-24 23:40 实测）**：Gitea 仓库当前 `private=true`，匿名访问仓库页与 API 均返回 **404**；对外只读入口实际是 **GitHub 镜像**（`private=false`、匿名可读）。Gitea 是否改回 public 由用户决定，仓库文档不代为设定，详见 `SECURITY.md` 第 3 节。
- 镜像关系：**Gitea 是唯一主仓**，GitHub 是只读落点。同步方式为 Gitea 侧 Push Mirror（`sync_on_commit=true`，间隔 10 分钟），**禁止**在本地向 GitHub 直接 push，**禁止**对镜像 `--force`。镜像基线：`5b61310`（213 提交，G22-424 于 2026-12-26 19:2x 实测 Gitea / GitHub `main` 同一提交、4 个 Skill 文件逐字节一致，见 `D:\G22_CENTER\07_Deploy\G22-424\`）；此前 2026-12-24 23:32 一次自动同步曾因 TLS 中断失败（`GnuTLS recv error (-110)`，网络层，非权限），当时两端 HEAD 一致故无内容缺失，后续同步已恢复正常（`last_error` 为空）。
- **公开面包含什么（2026-12-26 起）**：GitHub 镜像含完整 G22 Skill v2.3.8（`skills/`）；Skill 里出现的**保护账号编号是"永不用于实验/改名/复制/绕库直改"的操作保护标识，不是登录口令、Token 或任何认证凭据**（口径见 `SECURITY.md` §1/§6/§7）。
- **公开面不包含什么**：项目记忆库 `g22-memory`（私有仓，内含内部知识档案、台账摘要、版本登记等）**永不进入 GitHub 镜像**；凭据与玩家数据照旧一律不入库（`SECURITY.md` §1）。

## 与台账的关系

- 台账（`D:\G22_CENTER\03_Project_Memory`）= 为什么改、改了什么、怎么验证（唯一事实源）。
- 本仓库 = 改成什么样（可 diff、可回滚的代码版本）。
- 连接点：提交信息里的 `[G22-xxx]`，以及台账条目里的 `Git: <short-hash>`。

## 怎么用这个仓库

| 我想知道 | 看哪里 |
| --- | --- |
| 这个项目整体是什么、东西在哪 | `PROJECT_INDEX.md`（总索引：结构/版本/完成度/已知 Bug/文件路径） |
| 现在是什么状态 | `PROJECT_STATUS.md` |
| 还有什么没做 | `TASKS.md` |
| 以前都干了什么 | `CHANGELOG.md` + `git log` |
| 要往哪走 | `ROADMAP.md` |
| 能公开什么、不能公开什么 | `SECURITY.md` |
| 改代码的规矩 | `CONTRIBUTING.md`、`root/AGENTS.md` |

## 回滚

删除整个 `D:\G22_CENTER\04_Repository\g22-ops` 即回到"无版本管理"状态，**不影响生产环境任何一个字节**——生产文件从未被 Git 接管。恢复来源：`D:\G22_CENTER\08_Original_Backups\G22-330_repo_server_root_before\g22-ops_all_20261224.bundle`（改前整仓 bundle）。
