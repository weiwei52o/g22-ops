# g22-ops ｜ G22 私服运维与发布代码仓库

G22（幽幽洛奇 / 新商城端）**运维脚本、发布链路、服务端网页代码与现役配置快照**的统一版本管理仓库。

- 本仓库是 **D:\g22 的受控镜像副本**，不是生产目录。生产目录（`D:\g22`）**永不执行 `git init`**。
- 仓库只收"文本与脚本"，不收二进制资源、数据库、运行数据、备份与大型 pack。
- 首次基线：`[G22-249] Initial baseline`（2026-12-23）。

## 目录结构

| 目录 | 来源 | 内容 |
| --- | --- | --- |
| `root/` | `D:\g22\*` | 顶层启动/停止脚本、说明文档（`启动G22服务端.ps1`、`停止G22服务端.ps1`、`AGENTS.md` 等） |
| `server_root/` | `D:\g22\_newshop\server\*` | 编号启动 bat（`00_一键启动全部.bat` … `10_频道进度监视.bat`）、`_start_all.ps1`、`_bind_affinity.ps1`、SQL 代理脚本、开服说明 |
| `wwwroot/web/` | `...\server\wwwroot\web\**` | IIS 站点源码：`aspx` / `aspx.cs` / `ashx` / `App_Code\*.cs` / 站点 `web.config`（含口令的站点配置见 `docs/EXCLUDED.md`） |
| `launcher/` | `...\server\_master\Launcher\` | 现役更新清单 `files.txt` / `files.txt.sig` / `removed.txt` / `version.txt` / `cleanup.txt` / `server.txt` / `web.config` |
| `tools/` | `D:\g22\_tools\*.ps1|*.py` + `launcher_signing\` | 运维与逆向脚本全集；启动器签名工具链（私钥 `priv.xml` 不在库内） |
| `config/` | `NpcClient_ch1` / `GameServer64_ch1` | 主频道现役配置实况副本：`gameserver_ch1\ServerInfo.ini`、`gameserver_ch1\__ServerInfo.ini`、`npcclient_ch1\oasis_config.ini`。`NPCClient.xml` / `NPCAccount.xml` 因含 `sa` 口令字面量未入库（见 `docs/EXCLUDED.md` 第四节） |
| `templates/` | 脱敏副本 | `dl.ashx`、根 `web.config` 的 `<REDACTED>` 版本，仅供读懂结构与 diff，**不可部署** |
| `docs/` | — | `MANIFEST.csv`（逐文件来源/字节/SHA256）、`EXCLUDED.md`（排除清单与原因） |

## 铁律

1. **生产目录零修改**：本仓库所有内容都是 `Copy-Item` 出来的副本，改动永远先在仓库里做，再按发布流程落地到 `D:\g22`。
2. **编码不转换**：`.gitattributes` 已设 `* -text`，Git 不碰换行与编码。原始文件里存在 CP949/EUC-KR（韩文注释）、UTF-16LE（部分配置）、GBK（中文化文本），**禁止批量转码**。
3. **机密不入库**：数据库连接串（`sa` 口令）、`machineKey`、私钥 `priv.xml`、站点口令一律排除，明细见 `docs/EXCLUDED.md`。
4. **大文件不入库**：单文件 > 5MB 禁止直接提交；> 2MB 需在提交说明里写理由。二进制资源（`*.pack`、`*.dll`、`*.exe`、`*.mdf`）一律排除。
5. **提交信息带任务号**：`[G22-249] Initial baseline`、`[G22-250] …`。任务号对应 `D:\G22_PROJECT_MEMORY` 台账条目（CHG/BUG/TEST）。
6. **发布锚点仍是签名**：`launcher/files.txt.sig` 才是客户端更新的唯一权威锚点，本仓库只保存其历史，不替代签名流程（签名仍用 `tools/launcher_signing/签名更新清单.ps1`，私钥不在库内）。

## 远程

```
http://192.168.1.2:3000/wenwen/g22-ops.git   （飞牛 fnOS 上的 Gitea 28.5.0，内网）
```

认证走 Windows 凭据管理器（GCM generic provider），**Token 与口令不进仓库、不进日志**。

## 与台账的关系

- 台账（`D:\G22_PROJECT_MEMORY`）= 为什么改、改了什么、怎么验证。
- 本仓库 = 改成什么样（可 diff、可回滚的代码版本）。
- 两边的连接点：提交信息里的 `[G22-xxx]`，以及台账条目里的 `Git: <short-hash>`。

## 回滚

删除整个 `D:\G22_REPO` 即完全回退到"无版本管理"状态，**不影响生产环境任何一个字节**——因为生产文件从未被 Git 接管。
