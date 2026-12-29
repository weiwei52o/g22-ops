# G22-331R-2 回滚说明（本轮只读调查，无生产回滚操作）

- 本轮**没有**对生产做任何写操作：未改 `youyou.mint` / `shangdian.mint` / ItemDB / 数据库，未部署，未启停服务器，未跑 BAT/CMD，未进游戏。
- 本轮**没有**改 331R-1 任何文件、没有移动/重建 tag、没有改写历史提交。
- 唯一新增物 = `D:\G22_CENTER\07_Deploy\G22-331R-2\`（本目录）、仓库镜像 `docs/G22-331R-2/`、Git 新提交与（可选）新 tag、以及台账追加行。

---

## 1. 逐文件回滚方案（只针对本轮新增物）

| 新增物 | 回滚动作 | 影响范围 | 是否触碰既有文件 |
| --- | --- | --- | --- |
| `D:\G22_CENTER\07_Deploy\G22-331R-2\` 整个目录 | 直接删除本目录（`Remove-Item -Recurse -Force -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-331R-2'`） | 仅本地交付归档 | 否（同目录树下的 331R-1 不动） |
| 仓库 `docs/G22-331R-2/` 全部镜像文件 | 用**新增**回滚提交：`git revert <R-2 提交序号>`（普通 revert，不用 reset/force/amend）；或让幽幽自行处理 | 仓库 main 多一条回滚提交 | 否（不重写历史） |
| 本轮新增 tag（若打，如 `g22-331r2-final`） | **不删除、不移动**（遵循「不动历史 tag」）；如需作废，仅在 REPORT/台账写状态，**不动 tag 对象** | — | 否 |
| 台账 `events.jsonl` 追加的 R-2 记录行 | 不删旧行；按台账规则追加一行说明作废/更正（若需） | 台账只增不删 | 否 |
| `19_交接摘要.md` 顶部追加段 | 不删；追加更正说明 | — | 否 |

## 2. 明确不在回滚范围（禁止回滚/删除）

1. `D:\G22_CENTER\05_Tools\Scripts\_tools\watch_ch01.ps1`（R-1 落位件，18,783 B，`91c9e111…00af05`）——本轮不删、不回滚；它的去留是幽幽对 AUTH_CHECK 的裁定事项，执行侧不得擅自动。
2. `07_Deploy\G22-331R-1\` 全部文件（35 文件；SHA256SUMS 23 项本轮复核 23/23 一致，见 E06）。
3. `docs/G22-331R-1/`、`tools/watch_ch01.ps1`、`TASKS.md`、`docs/known-issues/`、`server_root/_deprecated/README.md`（R-1 的提交 A/B/C）。
4. tag `g22-331r1-final`（对象 `60d897b…` → B `f68325d…`）——**不移动、不重建**。
5. 仓库里未追踪的同步冲突副本 `tools/watch_ch01的冲突文件 2026-12-27 19：37：14.557948.ps1`——不删不提交。

## 3. 回滚后的核验

- 执行删除/回滚后：`git status --porcelain` 只应剩冲突副本这一行 `??`；`git rev-parse HEAD` 回到回滚提交；本地/`ls-remote origin`/GitHub API 三方应为同一个新 HEAD。
- 本目录删除后，`05_Tools\Scripts\_tools\watch_ch01.ps1` 哈希必须仍是 `91c9e111af9d260c3e1e171aef82694e49d9907f63bc17e995b06d967672af05`。