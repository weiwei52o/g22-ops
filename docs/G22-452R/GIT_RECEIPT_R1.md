# G22-452R｜Git 回执纠正与三端引用核验

本文只回答一件事：**哪些提交做了什么、哪次检查跑在哪个提交上、tag 指向哪里、三端如何证明一致**。
所有 SHA 均现场取值，不写死"自己所在提交"的 SHA（自指永远追不上），最终提交一律由 tag 现场解析。

---

## 1. 既有提交链（G22-452，不改写）

| 提交 | SHA（全 40 位） | 内容 | 门禁（实际执行时点） |
|---|---|---|---|
| C1 | `43e083c53011b2b054ff0e5675eb33b02979fc23` | `docs/G22-452/` 27 文件 + `docs/G22-451/` 3 文件（勘误后版本） | `check.ps1` PASS=66 / exit 0（C1 上）；`selfcheck.ps1` **PASS=35 / exit 0 并写入 `CHECK.log`** |
| C2 | `ed2b067183ccf69538bfb55b0adf412f5bafc2f7` | **仅** `docs/G22-452/CHECK.log`（selfcheck 段 + `[INFO]` 时点说明） | `check.ps1` 复跑 PASS=66 / exit 0；`selfcheck.ps1` 复跑（不写日志）PASS=35 / exit 0 |

**C1→C2 的差异只有一行文件**（`git diff --name-status 43e083c ed2b067` 实测）：

```
M	docs/G22-452/CHECK.log
 docs/G22-452/CHECK.log | Bin 5576 -> 9148 bytes
```

即：C2 **不含任何业务内容变化**，只承接 C1 的门禁日志；因此"检查在 C1 跑、日志在 C2 落"是**可机器验证**的事实，而不是文字解释。

## 2. 时点声明（本次补正的核心）

| 项目 | 真实执行提交 | 说明 |
|---|---|---|
| `selfcheck.ps1`（35/35，写入 `CHECK.log`） | **C1 = `43e083c`** | 这是**历史检查结果**，日志随后由 C2 带入仓库 |
| `selfcheck.ps1` 复跑（35/35，不写日志） | C2 = `ed2b067` | 属**最终提交上的引用核验**，不产生新证据、不改任何断言 |
| `check.ps1` PASS=66 | C1，且在 C2 复跑 | 两次均 exit 0 |
| G22-452R 的 `check.ps1` / `selfcheck.ps1` | 见 `CHECK.log` 中 `G22-452R` 段头的 `HEAD=` 行 | 本次同样分别标注 |

**不伪造声明**：G22-452 的 `REPORT.md` 原文"在最终提交上实测"已按上述事实改写（见 `DOC_ERRATA_R1.md §1`）；本次不重写历史、不回填旧日志，只在末尾追加 `G22-452R` 纠正段。

## 3. tag 现状（旧 tag 保持原样）

| tag | 指向 | 状态 |
|---|---|---|
| `g22-449-final` / `g22-450-final` | 各自历史提交 | 未触碰 |
| `g22-452-final` | `ed2b067`（C2） | **保持原样，不再移动**。据实登记：该 tag 曾在 C1→C2 之间用 `tag -f` + `push --force` 前移过一次，属方法瑕疵；历史提交未被改写，C1 仍可追溯 |
| `g22-452-final-r1` | **本次补正提交**（现场取值） | **新建、不可变**；创建与推送全程**不使用 `--force`**；若后续再需修正，只新增 `-r2`，绝不覆盖 `-r1` |

现场取值命令（复核者可直接重跑）：

```
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops rev-parse "g22-452-final^{commit}"
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops rev-parse "g22-452-final-r1^{commit}"
```

期望：前者恒为 `ed2b067...`；后者恒为本次补正提交，且 `HEAD == origin/main == github/main == g22-452-final-r1`。

## 4. 三端引用核验（本地 / Gitea / GitHub）

| 端 | 方法 | 证据文件 |
|---|---|---|
| 本地 | `git rev-parse HEAD`、`rev-parse <tag>^{commit}`、`git diff --name-status C1 C2` | `evidence\E01_git_chain.txt` |
| Gitea Private（权威） | `git ls-remote origin refs/heads/main 'refs/tags/g22-45*'` | `evidence\E02_remote_lsremote.txt` |
| GitHub Public（只读镜像） | `git ls-remote github …`，需 `-c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3` | `evidence\E02_remote_lsremote.txt` |
| GitHub 独立旁证 | `GET https://api.github.com/repos/weiwei52o/g22-ops/git/ref/heads/main`（含 tag ref） | `evidence\E03_github_api.txt` |
| 提交后终态 | 上面四路的**提交后**复核，输出 `POST-TAG VERIFY` 全部 PASS | `evidence\E05_post_tag_verify.txt` |

**采集基线（补正提交之前，2026-12-28 22:56）**：

```
origin  main = ed2b067…   tags: g22-450-final=f39490f…  g22-452-final=ed2b067…
github  main = ed2b067…   tags: g22-450-final=f39490f…  g22-452-final=ed2b067…
GitHub API main -> ed2b067183ccf69538bfb55b0adf412f5bafc2f7
```

**纪律**：

- 不以 `Everything up-to-date` 作为同步证据（G22-452 曾出现该输出而远端已由镜像先行写入）；一律以 `ls-remote` + API 的**实际 SHA** 为准；
- GitHub 若连接超时，逐 IP 试（`140.82.114.3` / `140.82.116.4` 可用，`140.82.112.3` 不通），失败尝试要留在证据里；
- `push` 报 `cannot lock ref … is at <新sha> but expected <旧sha>` 说明镜像已先行写入，**属已同步**，不得用 `--force` 掩盖。

## 5. 本次提交方式

- 只提交 `docs/G22-452/`（三份文档改准 + `CHECK.log` 追加纠正段 + `SHA256SUMS.txt` 重算）与 `docs/G22-452R/`（本任务交付）；
- **普通新提交**（单次，无 amend、无 rebase、无 force）；`.log` 需 `git add -f`；
- 既存未跟踪冲突文件（`tools/watch_ch01 … 冲突文件 2026-12-27 …ps1`）保持原样，不删不提交。

## 6. 残留说明（不掩盖）

- `g22-452-final` 曾 force 前移这一事实**无法撤销**，只能登记；本次通过"新 tag 不可变"约束住后续行为。
- G22-452 的 `CHECK.log` 中 `[INFO]` 段与本次 `G22-452R` 段都写明了"某次 selfcheck 跑在 C1"，两者口径一致，无二次矛盾。
- `CHECK.log` 不入 `SHA256SUMS`、不入入仓逐文件比对（避免自指循环），因此 C1→C2、以及本次追加纠正段，均不改变任何清单哈希断言。
