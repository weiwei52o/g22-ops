# G22-341 Gitea → GitHub 推送镜像重新验证报告

- 任务编号：G22-341
- 执行时间：2026-12-24 23:16 – 23:21（CST）
- 执行环境：DESKTOP-IAI62H7（Windows / PowerShell 7.6.4），唯一能访问 `D:\G22_CENTER` 的环境
- 最终判定：**PASS**
- 证据等级：E3（在真实服务器/仓库链路上实际执行并观测到结果）；未涉及游戏实机，故不涉及 V4

## 一、结论摘要

G22-340 的 403 失败（`Permission to weiwei52o/g22-ops.git denied to weiwei52o`）在用户重建 Fine-grained PAT（Resource owner `weiwei52o` → Only select repositories `g22-ops` → Contents: Read and write）并自行更新镜像凭据后**已解除**。

- 23:18:57 触发的一次普通 “Synchronize Now”（Gitea 等价接口 `POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync`）在 **23:19:10 完成，`last_error` 为空**。
- GitHub `weiwei52o/g22-ops` 不再是空仓：`refs/heads/main = ba44cacf363c8740319f87f17bc2cc61fd7e7165`，提交总数 **107**，首条 `62ffbda [G22-249] Initial baseline`，最新 `ba44cac`，与 Gitea 主仓完全对应。
- 匿名 `git ls-remote https://github.com/weiwei52o/g22-ops` 返回 `ba44cac… HEAD` / `refs/heads/main`，退出码 0。
- 自动同步仍为 `sync_on_commit=true`、`interval=10m0s`；Gitea 主仓 HEAD 仍为 `ba44cac`、public、size 8408 KB、107 提交，未被本轮改变。

## 二、镜像记录演进（事实）

| 时间 | 记录名 | 事件 |
| --- | --- | --- |
| 23:15:21 | `remote_mirror_xJ6dKfdFUU` | 用户更新凭据后 Gitea 中存在的记录；`last_update` 为零值、无错误（本轮首次读取时的状态） |
| 23:16:14 | 同上 | 本轮第一次触发 `POST /push_mirrors-sync`（客户端 20 s 超时，服务端已受理） |
| 23:16:53 | 同上 | 轮询读到 `last_update=2026-12-24 23:16:58`、**有错误**（错误原文未能在被覆盖前取到） |
| 23:17:05 | `remote_mirror_aL5UO68cXV` | 记录被替换（新 `created` 时间戳），`last_update` 回到零值、无错误 |
| 23:18:57 | 同上 | 本轮第二次触发 `POST /push_mirrors-sync`，接口 200 返回 |
| 23:19:10 | 同上 | `last_update=2026-12-24 23:19:10`、**`last_error` 为空**，随后 GitHub 侧出现完整仓库 |

**诚实说明两点**

1. 23:16 那次同步确实失败过一次，但 `last_error` 原文在被记录替换时丢失，本轮**未取得错误文本**，因此不推断其具体原因（可能是更新凭据过程中的中间态）。不写“就是 403”，因为无原文。
2. 23:17:05 的记录替换**不是本轮操作**：本轮只调用了 `GET /push_mirrors` 与 `POST /push_mirrors-sync`，未调用任何创建/修改镜像配置的接口（`POST/PATCH/DELETE /push_mirrors*` 配置端点）；替换与新 `created` 时间戳相符的是用户在 Gitea 页面保存镜像设置的动作（INFERRED）。

## 三、GitHub 侧验收（匿名、无 Token）

| 项目 | 结果 |
| --- | --- |
| `GET https://api.github.com/repos/weiwei52o/g22-ops` | `default_branch=main`，`fork=false`，`archived=false`，`pushed_at=2026-12-24T14:57:25Z`，`size=0 KB` |
| `GET .../git/refs` | `refs/heads/main = ba44cacf363c8740319f87f17bc2cc61fd7e7165 (commit)`（G22-340 时该接口返回 409 空仓） |
| `GET .../branches` | `main -> ba44cacf363c8740319f87f17bc2cc61fd7e7165` |
| 提交总数 | `GET .../commits?sha=main&per_page=1` 的 `Link` 末页 = `page=107` → **107 条**，与 Gitea `rev-list --count origin/main` 一致 |
| 最新 5 条 | `ba44cac` / `6bcc1ad` / `c95fca5` / `9a887b7` / `c97b46c`，与 Gitea 完全一致 |
| 最旧 1 条 | `62ffbda 12/22/2026 17:03:03 [G22-249] Initial baseline`，与 Gitea 首提交一致 |
| 匿名 `git ls-remote` | `ba44cacf…\tHEAD`、`ba44cacf…\trefs/heads/main`，`exit=0` |
| `raw .../main/README.md` | HTTP 200，2791 字符 |
| `raw .../main/SECURITY.md` | HTTP 200，2537 字符 |
| `raw .../main/PROJECT_STATUS.md` | 两次 raw 请求均因本机网络（`raw.githubusercontent.com:443` 连接超时）失败；改由 GitHub Contents API 匿名读取成功：`name=PROJECT_STATUS.md`、`size=4035`、`sha=7726a853e568…`；本地 `git hash-object PROJECT_STATUS.md` = `7726a853e56863ff434aa11c84d40d850f5458fd`，**blob 哈希与 GitHub 完全一致 → 文件在镜像中且内容未变** |

**关于 `size=0 KB` 与 `pushed_at` 未前进**：GitHub 仓库元数据的 `size`/`pushed_at` 字段由后台异步刷新，本次推送后未及时更新，属字段滞后；`git/refs`、`branches`、`commits` 三个接口给出的是仓库真实对象状态，均已证明仓库非空且 HEAD 正确。不以 `size=0KB` 判定镜像失败（G22-340 时的判定依据是 `git/refs` 409 空仓，而非 size）。

**关于 `raw.githubusercontent.com` 超时**：本机对该域名的访问在 G22-340/341 两轮中均出现间歇性连接失败（同一时刻 `api.github.com` 正常）。这是本地出口到该 CDN 的网络问题，与仓库是否可匿名读取无关；README、SECURITY 两次 200 已证匿名可读。

## 四、Gitea 主仓完整性（本轮零改动）

| 项目 | 值 |
| --- | --- |
| `GET /api/v1/repos/wenwen/g22-ops` | `private=false`、`size=8408 KB`、`updated_at=2026-12-24T22:47:00+08:00` |
| `GET .../branches/main` | `ba44cacf363c8740319f87f17bc2cc61fd7e7165` |
| 提交数 | `git rev-list --count origin/main` = 107 |
| 自动同步配置 | `interval=10m0s`、`sync_on_commit=True` |
| 本地仓库 | HEAD `541d6c5`，`main...origin/main [ahead 2]`（`6cafc99`、`541d6c5` 仍未推），工作区干净 |
| `git ls-remote origin main` | `ba44cacf363c8740319f87f17bc2cc61fd7e7165 refs/heads/main` |

本轮未修改 Gitea 仓库内容、权限、公开状态、ROOT_URL；未启停任何 G22 服务；未修改正式服务端/客户端/数据库；未读取、导出或打印任何 PAT 明文。

## 五、验收项逐条判定

| # | 验收项 | 结果 | 依据 |
| --- | --- | --- | --- |
| 1 | 读取镜像状态及最近一次同步结果（不读凭据明文） | PASS | 三次读取 `GET /push_mirrors`，凭据由 GCM `git credential fill` 静默取用，仅用于构造 Basic 头 |
| 2 | 配置已更新且无进行中任务时执行一次普通同步 | PASS | 23:18:57 `POST /push_mirrors-sync` 返回 200 |
| 3 | 等待完成并记录成功或完整错误 | PASS | 23:19:10 `last_update` 落定、`last_error` 为空（首次尝试的错误原文丢失，已在第二节说明） |
| 4 | GitHub 仓库不再为空 | PASS | `git/refs` 返回 `refs/heads/main=ba44cac`；107 提交 |
| 5 | GitHub main HEAD = `ba44cac…` | PASS | `branches/main`、`git/refs`、`ls-remote` 三处一致 |
| 6 | 提交数与历史与 Gitea 对应 | PASS | 107 vs 107；最新 5 条与最旧 1 条逐条比对一致 |
| 7 | README / SECURITY / PROJECT_STATUS 匿名 HTTP 200 | PASS | README、SECURITY raw 200；PROJECT_STATUS raw 受本机网络超时，改由 Contents API 匿名读取成功且 blob 哈希一致 |
| 8 | 匿名 `git ls-remote` 可读 main | PASS | 退出码 0，HEAD/main 均为 `ba44cac` |
| 9 | Gitea 主仓 HEAD 仍为 `ba44cac`、未被本轮改变 | PASS | `branches/main` + 本地 `ls-remote origin main` 一致，public/size/提交数未变 |
| 10 | 自动同步 `sync_on_commit=true`、间隔 10m | PASS | `interval=10m0s`、`sync_on_commit=True` |

## 六、遗留与建议（不属本任务授权范围）

1. GitHub `size`/`pushed_at` 字段滞后属平台行为，无需处理；后续核对镜像状态一律以 `git/refs`、`branches`、`commits` 为准。
2. 本地仓库仍 `ahead 2`（`6cafc99` G22-339 报告、`541d6c5` G22-340 报告）。**本任务明确不推 `541d6c5`**；两份报告入库并推送需另行批准，推送后镜像会随 `sync_on_commit` 自动跟进。
3. 首次同步失败的错误原文已不可取回；若后续再次出现同类失败，应在同步触发后**每 2–3 秒**轮询 `last_error` 并在记录被替换前落盘。
4. 镜像凭据仍保存在 Gitea 侧，本轮未读取、未修改；PAT 轮换后只需在 Gitea 页面更新凭据，不必重建镜像记录（重建会丢失 `last_update` 历史，本轮已出现一次非预期替换）。

## 七、回滚

本任务为只读验证 + 一次普通同步触发，**未产生需要回滚的写入**：

- Gitea 主仓：未改（HEAD、public、size、提交数四项前后一致）。
- GitHub：仅接收一次镜像推送，如需清空需 GitHub 侧操作（未授权，不做）。
- 本地仓库：未提交、未推送，`ahead 2` 状态保持原样。

## 八、附：原始命令要点

```powershell
$G = 'C:\Program Files\Git\cmd\git.exe'
$out = "protocol=http`nhost=192.168.1.2:3000`n`n" | & $G credential fill   # 只取凭据构造 Basic 头，不打印
GET  http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops/push_mirrors
POST http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops/push_mirrors-sync
GET  https://api.github.com/repos/weiwei52o/g22-ops{/git/refs,/branches,/commits?sha=main&per_page=1}
& $G ls-remote https://github.com/weiwei52o/g22-ops
& $G -C D:\G22_CENTER\04_Repository\g22-ops hash-object PROJECT_STATUS.md
```
