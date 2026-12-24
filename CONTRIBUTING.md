# CONTRIBUTING ｜ 在这个仓库里怎么改东西

> 本文是 `root/AGENTS.md`（项目硬规则）与 `D:\G22_CENTER\03_Project_Memory` 维护 Skill 的**操作版摘要 + 指向**，不替代它们。

## 0. 三条最容易被忽略的

1. **生产目录零写入**：所有改动先在仓库里做，再按发布流程落地；发现需要直接改生产 = 说明还缺一个部署包。
2. **编码不转换**：`.gitattributes` 是 `* -text`。CP949/EUC-KR 注释、UTF-16LE 配置、GBK 中文化文本**一律原字节复制**（`Copy-Item`，不要 `Set-Content`/`Out-File`）。
3. **不 force push、不重写历史、不 `git rm --cached`**（需要瘦身时先写方案等批准）。

## 1. 一次改动的标准流程

```text
① 读：AGENTS.md → 最近 handoff → 相关台账（03/04/09）→ 相关任务报告
② 判：这是"文本/脚本"改动（进仓库）还是"生产部署"（走 07_Deploy 包 + apply/verify/rollback）
③ 备：mem.ps1 backup -Path <目标>；mem.ps1 hash -Path <目标>
④ 改：最小范围；不顺手重构、不批量重排格式
⑤ 验：文件级（SHA256/字节数/编码）→ 功能级（能跑就跑到能证明为止）→ 实机级（只能由用户在客户端侧确认）
⑥ 记：mem.ps1 log -Type change|bug|test …；mem.ps1 handoff -Title '…'
⑦ 检：mem.ps1 check / mem.ps1 selfcheck 双 PASS
⑧ 提：commit（见第 2 节）→ 推送前**展示 diff 等批准** → push main
```

## 2. 提交信息格式

```
[G22-<任务号>] <一句话，动宾结构>（可选：影响范围/关键数字）
```

- 一个任务一个提交是最理想的；同一任务多次提交也允许，但每条都要带任务号。
- **不要**把多个不相关任务塞进一个提交。
- 提交前 `git status --short` 必须与预期一致；出现意外文件先查，不要 `git add -A` 无脑加。

示例（历史真实提交）：

```
[G22-330] server_root 同步 G22-278 路径归一后现状（20 bat + 3 ps1）
[G22-322] 新手接待员 _xinshou 名称/称号/外观三项修复补丁包（未部署，生产零写入）
```

## 3. 大文件与二进制

| 情况 | 处理 |
| --- | --- |
| > 5 MB | **禁止提交**；放 `07_Deploy` 或 `08_Original_Backups`，仓库只留清单/哈希 |
| 2–5 MB | 允许，但提交说明必须写理由（现存 8 个 4 MB 的 `NPC.xml` 就是历史遗留） |
| 二进制（`.exe/.dll/.pack/.mdf/.png`…） | 一律不入库（`.gitignore` 已封） |
| 游戏资源/客户端数据 | 不入库；只入库"清单 + 哈希 + 差异说明" |

## 4. 文档放哪

| 内容 | 位置 |
| --- | --- |
| 任务报告（含证据、表格） | `docs/<任务号>/…md`、`.csv` |
| 跨任务台账（为什么改/改了什么） | `D:\G22_CENTER\03_Project_Memory`（**唯一事实源，不进仓库镜像**） |
| 魔改决策/清单/官方差异 | `docs/G22_MOD_DECISIONS.md` / `G22_MOD_INVENTORY.md` / `G22_OFFICIAL_DIFF.md` |
| 排除说明 | `docs/EXCLUDED.md` |
| 凭据机制 | `docs/CREDENTIALS.md` |
| 项目状态/待办/路线 | `PROJECT_STATUS.md` / `TASKS.md` / `ROADMAP.md`（本仓库根目录） |

**不进仓库**：截图、Dump、日志、备份、数据库文件、`debug\` 目录、玩家数据导出。

## 5. 编码与换行

- 新增 `*.md` / `*.csv`：UTF-8 无 BOM、LF（`.gitattributes` 已指定）。
- 复制既有文件：原样 `Copy-Item`，**不改编码、不加 BOM、不改换行**。
- 变更后核对"字节差 = 预期字符长度差"（如 UTF-16LE 里一个汉字差 2 字节），对不上就停下查。

## 6. PR / 分支

- 单人维护：**直接推 `main`**，不搞强制 PR 流程。
- 多人或多 AI 同时改同一文件：才开分支 + PR，PR 里必须列"改了哪些文件、每个文件为什么、怎么验证"。
- PR 合并前必须有一次 `check`/`selfcheck` PASS 记录。

## 7. 谁可以推（含镜像规则）

- 只有持有 Gitea `wenwen` 账户凭据的操作者可以 push（凭据在 Windows 凭据管理器）。
- **匿名/外部审查方（如 ChatGPT）只读**：不给账号、不给 Token、不给 SSH 私钥，只给仓库 URL 与 API/raw 读法（见 `docs/G22-336_公网匿名只读访问调查.md`）。
- **GitHub 是只读镜像，永不当源**：`https://github.com/weiwei52o/g22-ops` 由 Gitea Push Mirror 单向同步（`sync_on_commit=true`、10 分钟间隔）。因此：
  1. 不用 `git remote add github` 本地直推，不在 GitHub 网页编辑/合并/建分支；
  2. 同步失败时先读 Gitea 镜像记录的 `last_error` 原文（403 多为 PAT 权限/仓库授权问题），**不要**删库重建或强制覆盖；
  3. 镜像 HEAD 与主仓不一致时以**主仓**为准，先查主仓是否领先（未推送提交不会出现在镜像里）。
