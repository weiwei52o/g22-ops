# SECURITY ｜ G22 仓库与生产环境安全规则

> 本文是**规则与索引**：讲清"什么能公开、什么不能、出事怎么办"，细节指向已有台账，不重复抄。
> 相关文件：`docs/CREDENTIALS.md`（凭据机制与键位）、`docs/EXCLUDED.md`（排除清单与原因）、`root/AGENTS.md`（项目硬规则）。

## 1. 三类信息，三种待遇

| 类别 | 例子 | 处理 |
| --- | --- | --- |
| **可公开** | 运维脚本、启动 bat、站点源码结构、任务报告、台账摘要、提交历史 | 可入库；仓库当前为 public |
| **仅机制可公开** | 凭据键名（`SqlSaPassword`/`DlToken`…）、凭据存放路径、加密方式 | 只写"名字与位置"，**永不写值**（见 `docs/CREDENTIALS.md`） |
| **绝不公开** | 口令、Token、`machineKey`、私钥 `priv.xml`、DPAPI 密文、玩家/角色/账号数据、数据库连接串、崩溃转储、生产二进制与 pack | 不入库、不进日志、不进聊天与工单 |

## 2. 凭据的唯一存放处

```
D:\g22\_secrets\g22.secrets.json      # Windows DPAPI（CurrentUser）密文，仅本机本账户可解
```

- 解密：`. 'D:\g22\_tools\g22_secrets.ps1'; Get-G22Secret -Name <键名>`
- 换机/换账户：`g22_secrets_admin.ps1 -Reencrypt`（否则抛明确异常，不静默返回空口令）
- ACL：已 `icacls /inheritance:r`，仅 Administrators / SYSTEM / 本机用户
- `.gitignore` 已封：`_secrets/`、`**/_secrets/`、`**/secrets/`、`*.secrets.json`、`priv.xml`、`*.pfx/*.pem/*.key`、`_netrc`、`.git-credentials`

## 3. 仓库可见性为何是 public（自 2026-12-24）

G22-335 曾建议把仓库改为 Private；**G22-336（用户决定）改为保持 Public**，目的是让外部审查方（ChatGPT 等）能匿名**只读**仓库协助审查。

对应的安全前提（缺一不可）：

1. 仓库内**无任何真实凭据、无玩家数据**（2026-12-24 全量 `git grep` 复核，结论见 G22-338 报告）；
2. 匿名权限只到 **pull**：`/api/v1/.../collaborators` 匿名返回 **401**，push 需认证；
3. **禁止匿名注册**：账号只由管理员创建（不开放自助注册）；
4. 管理入口（`/admin`、Docker API、fnOS 管理界面）**不对公网暴露**；
5. 一旦发现任何凭据误入库：**先轮换该凭据**，再清理（清理不等于撤销泄露）。

> 若将来要在公网暴露 3000 端口，必须先读 `docs/G22-336_公网匿名只读访问调查.md` 的风险段，且由用户批准。

## 4. 提交前必查（人工 + 命令）

```powershell
# 1) 待提交清单里有没有不该进的东西
git status --short
# 2) 关键词扫描（只看已暂存）
git grep -I -i -E "password|passwd|secret|token|apikey|sa;" --cached
# 3) 二进制/大文件
git diff --cached --stat | Sort-Object
```

红线：发现明文口令 → **不提交**，先改成 `Get-G22Secret` 取值的写法，或整份排除并记入 `docs/EXCLUDED.md`。

## 5. 事件响应（凭据疑似泄露）

| 步骤 | 动作 |
| --- | --- |
| 1 | 立即轮换：`g22_secrets_admin.ps1 -Rotate -Name <键名>` → `-SyncWebSecrets` → 用户手动重启依赖进程 |
| 2 | 判定范围：`git log -S'<可疑串>' --oneline`（历史里出现过即视为已泄露，光删文件不够） |
| 3 | 记录：台账 `log -Type bug`，写清"泄露了什么、影响面、何时轮换" |
| 4 | 通知：玩家数据相关必须告知用户；站点令牌相关必须检查访问日志 |
| 5 | 复盘：把该文件加入 `.gitignore` 和 `docs/EXCLUDED.md`，避免二次 |

## 6. 生产环境边界（与仓库无关但同属安全）

- 生产目录 `D:\G22_CENTER\01_Server\Production` **永不 `git init`**、不接受批量脚本改动；
- 正式服务启停**一律由用户手动**（`00_一键启动全部.bat` 或编号 bat），AI 不擅自启停；
- 数据库（SQL Server）数据文件不移动、不导出到仓库；
- 保护账号（编号不公开）永不用于实验、改名、复制或绕库直改。

## 7. 已知的"弱暴露"（记录在案，未处理）

- 历史与现有文档中多次出现"保护账号 `1111` / `123123`"字样（作为"禁止使用"的说明）。它**不是凭据对**，但字面上形似账号口令；如需彻底消除，需批量改写历史文档（**会破坏文本保真**，待批准）。
- `deploy/G22-289/apply.log`、`deploy/G22-289/verify.log` 是已入库的日志文件，与 `*.log` 规则冲突（历史遗留，未做 `git rm --cached`）。
