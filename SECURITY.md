# SECURITY ｜ G22 仓库与生产环境安全规则

> 本文是**规则与索引**：讲清"什么能公开、什么不能、出事怎么办"，细节指向已有台账，不重复抄。
> 相关文件：`docs/CREDENTIALS.md`（凭据机制与键位）、`docs/EXCLUDED.md`（排除清单与原因）、`root/AGENTS.md`（项目硬规则）。

## 1. 三类信息，三种待遇

| 类别 | 例子 | 处理 |
| --- | --- | --- |
| **可公开** | 运维脚本、启动 bat、站点源码结构、**本仓库内**的任务报告（`docs/<任务号>/`）与公开台账/治理文件（`docs/MANIFEST.csv`、`CHANGELOG.md`、`TASKS.md`、`PROJECT_INDEX.md`、`PROJECT_STATUS.md`）、提交历史、**G22 执行 Skill 规范（`skills/`，含其中的保护账号编号——见 §6 与 §7）** | 可入库；Gitea 主仓为 private，GitHub 为公开只读镜像 |
| **仅机制可公开** | 凭据键名（`SqlSaPassword`/`DlToken`…）、凭据存放路径、加密方式 | 只写"名字与位置"，**永不写值**（见 `docs/CREDENTIALS.md`） |
| **绝不公开** | 口令、Token、`machineKey`、私钥 `priv.xml`、DPAPI 密文、玩家/角色/账号数据、数据库连接串、崩溃转储、生产二进制与 pack | 不入库、不进日志、不进聊天与工单 |

> **"台账"分两份，别混用**：上表"可公开"里的只有**本仓库内**的任务报告、清单与治理文件；`D:\G22_CENTER\03_Project_Memory` 的台账（`03_修改变更记录`/`06_技术决策记录`/`08_测试验收记录`/`09_待办与后续计划` 等）及其摘要、私有仓 `g22-memory` 里的任何索引、版本登记、记忆资料，一律属**不公开**，不入库、不进 GitHub 镜像（与 `PROJECT_STATUS.md` §1"公开镜像内容范围"一致）。

## 2. 凭据的唯一存放处

```
D:\g22\_secrets\g22.secrets.json      # Windows DPAPI（CurrentUser）密文，仅本机本账户可解
```

- 解密：`. 'D:\g22\_tools\g22_secrets.ps1'; Get-G22Secret -Name <键名>`
- 换机/换账户：`g22_secrets_admin.ps1 -Reencrypt`（否则抛明确异常，不静默返回空口令）
- ACL：已 `icacls /inheritance:r`，仅 Administrators / SYSTEM / 本机用户
- `.gitignore` 已封：`_secrets/`、`**/_secrets/`、`**/secrets/`、`*.secrets.json`、`priv.xml`、`*.pfx/*.pem/*.key`、`_netrc`、`.git-credentials`

## 3. 仓库可见性与对外只读路径

**实况（2026-12-24 23:40 实测）**：Gitea `wenwen/g22-ops` 当前 `private=true`，匿名访问仓库页与 `/api/v1/repos/...` 均 **404**；GitHub `weiwei52o/g22-ops` 为 `private=false`，匿名可读。因此现在"外部只读审查"的入口是 **GitHub 镜像**，不是 Gitea。

G22-335 曾建议把仓库改为 Private，**G22-336（用户决定）当时保持 Public** 以便外部审查；之后 Gitea 侧被置为 Private（G22-342 发现，非本轮操作、未改动）。是否改回 public 属用户的可见性决策，本轮只记录不改。

无论 public 还是 private，以下安全前提都成立（缺一不可）：

1. 仓库内**无任何真实凭据、无玩家数据**（G22-342 复核：1,801 个文本文件、1,989 个受控文件全量 SHA256 清单；关键词命中 55 个文件，逐条确认为 `Get-G22Secret -Name <键名>` 取值写法或占位符，**无一条明文口令/Token**；Git 历史中无 `priv.xml`/`*.pfx`/`*.pem`/`.env` 等凭据文件被提交过）；
2. 匿名权限最多只到 **pull**：`/api/v1/.../collaborators` 匿名返回 **401**，push 需认证；GitHub 侧为只读镜像（Push Mirror 单向同步，GitHub 本身不接受本地上推）；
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
- 保护账号（编号见 G22 Skill 保护规则）：**永不用于实验、改名、复制或绕库直改**。该编号是**操作保护标识**（让人看懂"这串数字代表受保护的那两个账号，别拿它们做实验"），**不是登录口令、Token 或任何认证凭据**——它本身不含密码，也不能用于登录任何服务。公开它**不放宽**本节任何一条边界：真正的口令仍只存 `D:\g22\_secrets\g22.secrets.json`（DPAPI），一律不写入仓库、日志、聊天与工单。

## 7. 已知的"弱暴露"（记录在案，未处理）

- **保护账号编号的公开口径（G22-425 校准，替代原"编号不公开"表述）**：原文写"保护账号（编号不公开）"，与 G22-424 之后的事实冲突——完整 Skill v2.3.8 已进公开镜像，其正文里有这两个编号（`SKILL.md` 5+5 处、`mem.ps1` 1 处），全部用于"**永不用于实验、改名、复制或绕库直改**"的规则表述。定性：**操作保护标识，不是凭据对**，不含口令、不可登录。因此本条改为"编号以 Skill 保护规则为准"，治理类文件（本文件、`TASKS.md`、`README.md`、`PROJECT_STATUS.md`）仍**不再重复书写具体数字**（写"编号见 Skill 保护规则"即可，避免同一组数字在仓库里散落多处）。历史报告按纪律保留原貌；Git 历史中的旧内容不变，脱敏只对当前版本生效（详见 `docs/G22-345/`）。
- **这条改动不放宽安全边界**：可公开的只是"哪两个账号受保护"这一事实性标识；口令、Token、`machineKey`、私钥、DPAPI 密文、玩家数据、连接串仍属"绝不公开"，标准与 §1/§2 完全一致，未做任何松绑。
- `deploy/G22-289/apply.log`、`deploy/G22-289/verify.log` 是已入库的日志文件，与 `*.log` 规则冲突（历史遗留，未做 `git rm --cached`）。
- `tools/_dec_ini.py`、`_dec_ini2.py` 内有 `b"Your32ByteFixedKeyHere123456"`：这是**占位密钥示例**（原名写死的示例串，非生产密钥），已记录在案；如判定为误导风险，可改为从 `Get-G22Secret` 取值（需单独立项）。
- G22-342 另复核：`.gitignore` 已覆盖 `*.log`、`debug/`、`*.dmp`、`secrets`、`priv.xml`、凭据缓存等类别；工作区中仅 `deploy/G22-315`、`G22-317`、`G22-322` 的 `apply/precheck` 日志与 `build/*.bin` 被规则挡住（未入库，符合预期）。
