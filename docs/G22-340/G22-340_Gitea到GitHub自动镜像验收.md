# G22-340 Gitea → GitHub 自动镜像验收报告

- 任务：G22-340，只读验收
- 执行：豆包 · DESKTOP-IAI62H7 · 2026-12-24 23:00–23:05
- 边界遵守：未改 Gitea 仓库内容/权限/账号/服务配置；未获取、未读取、未记录、未索取任何 GitHub PAT；未向 GitHub 推送；未改 DNS/端口/反代/ROOT_URL；未启停任何 G22 服务。

## 0. 结论

**镜像通道已建好、自动同步已开启，但首次同步失败，GitHub 侧仍是空仓库。**

- Gitea Push Mirror 已指向 `https://github.com/weiwei52o/g22-ops.git`（符合要求）。
- 同步间隔 10 分钟 + `sync_on_commit: true`（自动同步已启用）。
- 最近一次同步报错：**GitHub 返回 403，`Permission to weiwei52o/g22-ops.git denied to weiwei52o`** —— Gitea 拿去推 GitHub 的那份凭据没有写权限（或已失效）。
- GitHub `weiwei52o/g22-ops` 存在、public、**size 0 KB、无任何分支与提交**（`git/refs` 返回 409 = 空仓库）。
- 因此验收项 3/4/5 全部 **BLOCKED**（无法对比 HEAD 与历史），不是"不一致"，而是"对面还没有东西"。

按任务的三、异常处理：**已停止后续验证推进，未清理 GitHub、未重建仓库、未强制覆盖**，只记录证据与建议。

## 1. 双方 HEAD / 状态对照

| 项 | Gitea（主） | GitHub（镜像） |
| --- | --- | --- |
| 仓库 | `wenwen/g22-ops`（`http://192.168.1.2:3000`） | `weiwei52o/g22-ops`（github.com） |
| 可见性 | public / `private=false` | public / `visibility=public`，非 fork |
| main HEAD | **`ba44cacf363c8740319f87f17bc2cc61fd7e7165`** | **无**（空仓库，`git/refs` → 409） |
| 提交数 | **107**（最早 `62ffbda` 2026-12-23 01:03，最新 `ba44cac` 2026-12-24 22:42） | **0** |
| 体积 | size 8408 KB | size **0 KB** |
| 创建时间 | 2026-12-23 00:53 | 2026-12-24 22:57:23 |
| 最近活动 | updated 2026-12-24 22:47 | pushed_at 2026-12-24 22:57:25（= 建仓时刻，之后没有任何推送成功） |

预期基线 `ba44cac…` 在 Gitea 侧成立；GitHub 侧无法比对（空）。

## 2. Push Mirror 配置（认证读取，凭据取自本机 Windows 凭据管理器，未打印、未记录）

`GET /api/v1/repos/wenwen/g22-ops/push_mirrors`（HTTP 200）：

```json
[{
  "remote_name": "remote_mirror_lG1BBP0Un3",
  "remote_address": "https://github.com/weiwei52o/g22-ops.git",
  "interval": "10m0s",
  "sync_on_commit": true,
  "created": "2026-12-24T23:03:17+08:00",
  "last_update": "2026-12-24T23:03:24+08:00",
  "last_error": "performPush(code) failed: PushToExternal failed: push failed: remote: Permission to weiwei52o/g22-ops.git denied to weiwei52o. fatal: unable to access 'https://github.com/weiwei52o/g22-ops.git/': The requested URL returned error: 403"
}]
```

观察到的两次快照（说明配置刚被重建过一次，非本人操作）：

| 时间 | remote_name | interval | sync_on_commit | last_error |
| --- | --- | --- | --- | --- |
| 23:02 读取 | `remote_mirror_WhTYDN7wXw` | 10m | true | 403 denied to weiwei52o |
| 23:04 读取 | `remote_mirror_lG1BBP0Un3`（created 23:03:17，last_update 23:03:24） | 10m | true | 同样的 403 |

两次都失败在同一处，说明**不是偶发网络抖动，而是凭据权限问题稳定复现**。

## 3. 验收项目逐条判定

| # | 验收项 | 判定 | 证据 |
| --- | --- | --- | --- |
| 1 | Push Mirror 指向 `https://github.com/weiwei52o/g22-ops.git` | **PASS** | `remote_address` 精确匹配 |
| 2 | 首次同步成功 | **FAIL** | `last_error` = 403 `Permission to weiwei52o/g22-ops.git denied to weiwei52o`；GitHub `size=0`、`pushed_at` 停在建仓时刻 |
| 3 | 双方 main HEAD 同为 `ba44cac…` | **BLOCKED** | GitHub 无 ref（`git/refs` → HTTP 409 空仓库），无从比对 |
| 4 | 提交历史无缺失/分叉/额外提交 | **BLOCKED** | GitHub 提交数 0，Gitea 107；不是"分叉"，是"未同步" |
| 5 | GitHub 匿名可读首页 / README / SECURITY / PROJECT_STATUS | **FAIL（当前不可读）** | `raw.githubusercontent.com/.../main/README.md` → **404**；`.../PROJECT_STATUS.md` → **404**；`api.github.com/repos/.../git/refs/heads/main` → **409**（空仓库文件必然 404） |
| 6 | GitHub 匿名 clone / `git ls-remote` | **NOT TESTED（环境受限）** | 本机对 `github.com` 的 git-over-https 连续两次 `Recv failure: Connection was reset`（网络侧被重置）；且仓库为空，即使连上也拿不到内容。`api.github.com` 的 HTTPS 正常，说明是 `github.com` 这一路的问题，与仓库权限无关 |
| 7 | 自动同步已启用 | **PASS** | `interval=10m0s`、`sync_on_commit=true` |
| 8 | Gitea 主仓库内容/权限/HEAD 未被改变 | **PASS** | HEAD 仍 `ba44cac…`；`visibility=public`、`private=false`、`default_branch=main`、size 8408、107 提交；本次未做任何写操作 |

## 4. 失败原因判断（含证据等级）

| 判断 | 等级 | 依据 |
| --- | --- | --- |
| 失败发生在 **GitHub 鉴权**，不是网络、不是仓库地址、不是 Gitea 推送实现 | **E1** | 错误报文是 GitHub 侧回的 `remote: Permission to weiwei52o/g22-ops.git denied to weiwei52o` + `The requested URL returned error: 403`；若是网络问题会是 `Could not resolve host` / timeout；若是地址错会是 404 |
| 用于推送的凭据属于 `weiwei52o` 这个账号，但**没有该仓库的写权限** | **E1（报文事实）/ E2（成因归类）** | 报文点名"denied to weiwei52o"说明身份已识别，只是权限不足。常见三种成因：① token 缺 `repo`（经典）或 fine-grained token 缺 `Contents: Read and write`；② token 过期/被撤销；③ 该 token 属于另一账号或对 `weiwei52o/g22-ops` 未授权 |
| GitHub 仓库本身没被写坏、没被覆盖 | **E1** | `size=0`、`pushed_at` 仍是建仓时间、`fork=false`、`archived=false`、refs 409 |
| 是否存在"目标仓已有额外提交导致覆盖警告" | **E1 排除** | 目标仓完全空，没有额外提交，也不存在覆盖风险 |
| 本机不能匿名 clone GitHub | **E1（现象）/ UNKNOWN（长期）** | 本机 git 访问 `github.com` 被 reset；同一时刻 `api.github.com`、`raw.githubusercontent.com` 部分请求可用（有的也超时），属本机到 GitHub 的链路不稳，不等于仓库不可用 |

## 5. 建议（全部需你操作或批准，本轮未执行）

按修复成本排序：

1. **换/补 GitHub 凭据（唯一必需动作，必须你本人做）**：在 GitHub 生成一个对 `weiwei52o/g22-ops` 有 `Contents: Read and write` 的 PAT（经典 token 勾 `repo`；fine-grained 选该仓库 + Contents 读写），然后在 Gitea 仓库 **设置 → 镜像设置 → Push Mirror** 里把该 remote 的认证信息更新为这个新凭据。**本轮不索取、不读取、不记录该 PAT**，你直接在 Gitea 界面填。
2. 凭据更新后，等一次 `10m` 周期或点"立即同步"，再复核：GitHub `size > 0`、`git/refs/heads/main == ba44cac…`、`raw .../README.md` 200。
3. **同步成功之前不要做任何"手动 git push 到 GitHub"的补救**——一旦 GitHub 侧被写入与 Gitea 不同的历史，push mirror 会变成非快进，那时才真的需要人工干预。
4. 若将来要"随提交立即同步"，`sync_on_commit` 已开，无需再动；定期同步 10 分钟一次对个人仓库足够。
5. 本机到 `github.com` 的 git 链路不稳（reset），验证 GitHub 侧建议优先用 `api.github.com` 与 `raw.githubusercontent.com`，或换网络再试 `git ls-remote`。

## 6. 交付清单

- 双方 HEAD：Gitea `ba44cac…`（107 提交） / GitHub 无（空仓，size 0）
- 历史对比：无法对比（BLOCKED），非分叉
- 匿名访问：GitHub raw/refs 侧为 404/409（空仓所致），本机 git-over-https 被 reset（UNKNOWN）
- Push Mirror 配置：`https://github.com/weiwei52o/g22-ops.git`、10 分钟、`sync_on_commit=true`、最近一次 403
- 失败项：验收项 2（FAIL）、5（FAIL）、3/4（BLOCKED）、6（NOT TESTED）
- 风险：① 凭据问题不解决会每 10 分钟失败一次（仅写 Gitea 侧 mirror 状态，不产生提交、不影响主仓库）；② 若有人抢先去 GitHub 手推不同历史，会破坏快进同步前提；③ 本机 GitHub 链路不稳，别把"本机 clone 失败"误判成仓库故障
