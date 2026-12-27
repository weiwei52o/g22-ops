# G22-429A-4R / 第一部分：Git 提交身份核对（只读）

核对时间：2026-12-27 11:0x（+08）
仓库：`D:\G22_CENTER\04_Repository\g22-ops`（分支 main）
git：`C:\Program Files\Git\cmd\git.exe`（2.56.1）
原始命令输出：`EVIDENCE\GIT_IDENTITY_RAW_429A4R.txt`

## 1. 三个提交的完整 40 位 SHA、父链、时间、主题

| 角色 | 完整 SHA | 父提交 | 提交时间（+0800） | 主题 |
|---|---|---|---|---|
| P2 提交 = 当前 HEAD | `89eeb26bf23dd47e53bf8a0eb8f602550e22074c` | `19b5ac91ce0b665264da8d72d8fa9e2cf1c4d08f` | 2026-12-27 10:25:40 | `docs(G22-429A-4): P2 恢复 2R 九件审计材料哈希钉` |
| P1 提交 | `19b5ac91ce0b665264da8d72d8fa9e2cf1c4d08f` | `d9003349adab472dc4bf073514017a229bac7064` | 2026-12-27 10:25:26 | `docs(G22-429A-4): P1 固定 T1 原始提交身份（提交身份钉，非文件名/相似）` |
| T1（429A-3 的合规追加提交，P1 钉的对象） | `d9003349adab472dc4bf073514017a229bac7064` | `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc` | 2026-12-27 09:14:21 | `docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）` |

提交数：`229`（`git rev-list --count HEAD`）。
工作区：`git status --porcelain` 输出为空 → 干净。

## 2. 变更文件清单（逐提交）

- P1 `19b5ac9`（A=新增，1 个文件）：
  - `docs/G22-429A-4/P1_固定T1提交身份.md`
- P2 `89eeb26`（A=新增，1 个文件）：
  - `docs/G22-429A-4/P2_2R审计材料哈希钉.md`
- T1 `d900334`（A=新增，1 个文件）：
  - `docs/G22-429A-3/T1_锚点复用证明.md`

两个 4 轮提交都只新增文档，没有修改任何业务脚本、门禁脚本或既有文档。

## 3. T1 提交对象各字段（供 P1 核对）

```
T1          = d9003349adab472dc4bf073514017a229bac7064
T1^         = 541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc   （= ANCHOR3）
T1^{tree}   = 93902d4514907a6c00e0810896ea906d8fd10459
T1 主题      = docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）
T1 提交时间  = 2026-12-27 09:14:21 +0800
```

## 4. 祖先判定（`merge-base --is-ancestor`，exit 0 = 是祖先）

| 判定 | exit |
|---|---|
| `02cc48eb8bc383220195dd1e5260abbfdb3d1d3d` 是否 HEAD 祖先 | 0（是） |
| `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc`（ANCHOR3）是否 HEAD 祖先 | 0（是） |
| `d9003349adab472dc4bf073514017a229bac7064`（T1）是否 HEAD 祖先 | 0（是） |

## 5. 本地 / Gitea / GitHub 一致性

| 端点 | refs/heads/main |
|---|---|
| 本地 HEAD | `89eeb26bf23dd47e53bf8a0eb8f602550e22074c` |
| Gitea `origin/main`（`http://192.168.1.2:3000/wenwen/g22-ops.git`） | `89eeb26bf23dd47e53bf8a0eb8f602550e22074c` |
| GitHub `https://github.com/weiwei52o/g22-ops` | `89eeb26bf23dd47e53bf8a0eb8f602550e22074c` |

**三联一致，且本地与 Gitea 在核对时完全一致（不存在「本地与 Gitea 不一致」的停止条件）。**

GitHub API 复核（11:10:00 读取）：`repos/weiwei52o/g22-ops` → `pushed_at = 2026-12-27T03:00:58Z`（= 11:00:58 +08），与 Gitea Push Mirror 的 `last_update = 11:00:59` 对齐；`commits/main` = `89eeb26…`；`commits/19b5ac9…`、`commits/89eeb26…` 两个提交页均可在 GitHub 侧访问。

## 6. 边界

本部分只用 `rev-parse` / `log` / `show` / `status` / `ls-remote` / `merge-base --is-ancestor` / GitHub 只读 API。未推送、未拉取分支、未改动任何 ref。
