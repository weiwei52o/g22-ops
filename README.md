# g22-ops ｜ G22 私服运维与发布代码仓库

G22（幽幽洛奇 / 新商城端）**运维脚本、发布链路、服务端网页代码与现役配置快照**的统一版本管理仓库。

- 本仓库是**受控副本**，不是生产目录；生产目录（`D:\G22_CENTER\01_Server\Production`）**永不执行 `git init`**。
- 只收"文本与脚本"：不收二进制资源、数据库、运行数据、备份与大型 pack。
- 首次基线：`[G22-249] Initial baseline`（2026-12-23）。当前基线：见 `git log -1`。

## 目录结构

| 目录 | 生产来源 | 内容 |
| --- | --- | --- |
| `root/` | `D:\G22_CENTER\`* | 顶层启停脚本、`AGENTS.md`（项目级硬规则，权威） |
| `server_root/` | `Production\`* | 20 个编号启动 bat、`_start_all.ps1`、`_bind_affinity.ps1`、`说明_手动开服顺序.txt`；已退役脚本在 `_deprecated/` |
| `wwwroot/web/` | `Production\wwwroot\web\**` | IIS 站点源码（`aspx` / `aspx.cs` / `ashx` / `App_Code\*.cs` / 站点 `web.config`；含口令的配置见 `docs/EXCLUDED.md`） |
| `launcher/` | `Production\_master\Launcher\` | 现役更新清单 `files.txt` / `files.txt.sig` / `removed.txt` / `version.txt` / `cleanup.txt` / `server.txt` |
| `tools/` | `D:\G22_CENTER\05_Tools\` | 运维与逆向脚本全集（`Scripts\_tools`、`Utilities\RE_Tools`）+ 启动器签名工具链（私钥 `priv.xml` 不入库） |
| `config/` | `GameServer64_ch1` / `NpcClient_ch1` | 现役配置实况副本：`ServerInfo.ini`、`__ServerInfo.ini`、`oasis_config.ini`（`NPCClient.xml` / `NPCAccount.xml` 含 `sa` 字面量，未入库） |
| `deploy/` | `D:\G22_CENTER\07_Deploy\` | 各任务补丁包与 `apply/verify/rollback` 脚本 |
| `docs/` | `D:\G22_CENTER\06_Documentation\` | 任务报告（`docs/<任务号>/`）+ `MANIFEST.csv`、`EXCLUDED.md`、`CREDENTIALS.md`、魔改台账 |
| `templates/` | 脱敏副本 | `dl.ashx`、根 `web.config` 的 `<REDACTED>` 版本，仅供读懂结构，**不可部署** |

## 铁律

1. **生产目录零修改**：仓库内容都是 `Copy-Item` 出来的副本；改动先在仓库做，再按发布流程落地到生产。
2. **编码不转换**：`.gitattributes` 已设 `* -text`。原始文件存在 CP949/EUC-KR（韩文注释）、UTF-16LE（部分配置）、GBK（中文化文本），**禁止批量转码**。
3. **机密不入库**：数据库连接串、`machineKey`、私钥 `priv.xml`、站点口令、DPAPI 密文一律排除，机制见 `docs/CREDENTIALS.md`，明细见 `docs/EXCLUDED.md`、`SECURITY.md`。
4. **大文件不入库**：单文件 > 5 MB 禁止提交，> 2 MB 需在提交说明写理由。
5. **提交信息带任务号**：`[G22-xxx]`，对应 `D:\G22_CENTER\03_Project_Memory` 台账条目（CHG/BUG/TEST/REV）。
6. **发布锚点仍是签名**：`launcher/files.txt.sig` 是客户端更新的唯一权威锚点；本仓库只保存历史，不替代签名流程。
7. **不 force push、不重写历史、不擅自 `git rm --cached`**。

## 远程与认证

```
http://192.168.1.2:3000/wenwen/g22-ops.git   （飞牛 fnOS 上的 Gitea，内网）
```

- 认证走 Windows 凭据管理器（GCM），**Token 与口令不进仓库、不进日志**。
- 仓库当前为 **public**（见 `SECURITY.md` 第 3 节：这是刻意的，用于匿名只读协作），push 仍需认证。

## 与台账的关系

- 台账（`D:\G22_CENTER\03_Project_Memory`）= 为什么改、改了什么、怎么验证（唯一事实源）。
- 本仓库 = 改成什么样（可 diff、可回滚的代码版本）。
- 连接点：提交信息里的 `[G22-xxx]`，以及台账条目里的 `Git: <short-hash>`。

## 怎么用这个仓库

| 我想知道 | 看哪里 |
| --- | --- |
| 现在是什么状态 | `PROJECT_STATUS.md` |
| 还有什么没做 | `TASKS.md` |
| 以前都干了什么 | `CHANGELOG.md` + `git log` |
| 要往哪走 | `ROADMAP.md` |
| 能公开什么、不能公开什么 | `SECURITY.md` |
| 改代码的规矩 | `CONTRIBUTING.md`、`root/AGENTS.md` |

## 回滚

删除整个 `D:\G22_CENTER\04_Repository\g22-ops` 即回到"无版本管理"状态，**不影响生产环境任何一个字节**——生产文件从未被 Git 接管。恢复来源：`D:\G22_CENTER\08_Original_Backups\G22-330_repo_server_root_before\g22-ops_all_20261224.bundle`（改前整仓 bundle）。
