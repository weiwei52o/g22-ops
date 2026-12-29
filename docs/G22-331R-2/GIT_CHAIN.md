# G22-331R-2 Git 链说明：提交 A / 提交 B / 提交 C / tag `g22-331r1-final`

- 核查性质：只读（未移动/未重建 tag，未改写任何提交）
- 原始输出：`evidence\E03_GIT_CHAIN.txt`（git log / show / cat-file / tag -l / status 全部原样落盘）
- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`；git = `C:\Program Files\Git\cmd\git.exe`

---

## 1. 线性链（单亲，无分叉、无 merge）

```
eb6edc65444fce92c285ce25464d37af15765701   (G22-460R-2 收口提交，父)
        │
2c945b6b1b556666feb78e6992633778c9a57d4d   【提交 A】2026-12-29 13:37:30 +08
        │
f68325d2329e6eeb42683fa555c20992c0a64a61   【提交 B】2026-12-29 13:43:59 +08  ← tag g22-331r1-final 指向这里
        │
f0934c47df17ac8fbc0bbcf64c4b1f82441df24c   【提交 C】2026-12-29 13:45:06 +08  ← R-1 结束时的 HEAD / main
        │
（G22-331R-2 本轮提交，见 REPORT §6 与 E05）
```

| 提交 | 全哈希 | 父 | 时间 (+08) | 信息 | 文件数 | 性质 |
| --- | --- | --- | --- | --- | --- | --- |
| A | `2c945b6b1b556666feb78e6992633778c9a57d4d` | `eb6edc65…` | 13:37:30 | G22-331R-1 频道进度监视三件套修复 | 28 | 修复主体（含脚本、三处文档改动、docs/G22-331R-1 首版） |
| B | `f68325d2329e6eeb42683fa555c20992c0a64a61` | `2c945b6b…` | 13:43:59 | G22-331R-1 证据与双检回执（日志/清单/C-24 加固） | 17 | 证据/日志/C-24 加固；`scripts/check.ps1` 14061→14483；新增 `scripts/repro_c24_fail.ps1`；REPORT +31 行 |
| C | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `f68325d2…` | 13:45:06 | G22-331R-1 收口证据：三端核验回执 E08 + 报告 §8 | 5 | **纯文档收口**：新增 `evidence/E08_THREE_END_VERIFY.txt`（1336 B），REPORT 追加 §8（+14 行），刷新清单/SUM |

- 提交 B 的 17 个文件（E03 §[3] `name-status` 原样）：M×6（CHANGELOG、EVIDENCE_MANIFEST、FILE_INVENTORY、REPORT、SHA256SUMS、scripts/check.ps1）、A×11（CHECK.log、9 个 logs、scripts/repro_c24_fail.ps1 等）。
- 提交 C 的 5 个文件：M EVIDENCE_MANIFEST.csv / FILE_INVENTORY.csv / REPORT.md / SHA256SUMS.txt；A `evidence/E08_THREE_END_VERIFY.txt`。**没有改动任何 `.ps1` 或生产文件**。

---

## 2. tag `g22-331r1-final` 是什么、指向 B 意味着什么

| 项 | 值 | 来源 |
| --- | --- | --- |
| 类型 | **annotated tag**（对象类型 `tag`，不是轻量 tag） | E03 §[4] `cat-file -t` = `tag` |
| tag 对象 SHA | `60d897b6af15c3127c7b00a39b1993edda015c33` | E03 §[4] |
| 指向（peeled commit） | `f68325d2329e6eeb42683fa555c20992c0a64a61` = **提交 B** | E03 §[4] |
| tagger | `wenwen <wenwen@local> 1798523064 +0800`（= 2026-12-29 13:44:24 +08:00） | E03 §[4] |
| tag message | `G22-331R-1 频道进度监视三件套修复：脚本落位+日志路径+HOUSE排除；双检 26/0/0 与 11/0/0` | E03 §[4] |
| 三端同对象 | 本地 / Gitea origin / GitHub API 均返回 `60d897b6…` | E05（本轮 14:03 实测） |

### 「tag 指向 B」的准确含义

1. **时间顺序是 B → tag → E08 → C**：B 提交 13:43:59 → tag 13:44:24 → E08 回执 13:44:54 → C 提交 13:45:06。所以打 tag 时，`main` 就是 B。
2. **B 是“代码+证据完整态”**：A 的修复在 B 里补上全部双检日志、清单、C-24 加固；331R-1 的 `check` 26/0/0、`selfcheck` 11/0/0 对应的是这版脚本与日志。
3. **C 是 tag 之后的纯文档收口**：C 只新增 E08 回执与 REPORT §8、刷三张清单，**零脚本改动、零生产改动**。因此「tag 指向 B」= “锚定经双检确认的代码状态”；C 不改变这个状态的代码内容（可用 `git diff --stat f68325d f0934c4` 验证只涉及 5 个文档/清单文件）。
4. **不需要移动 tag**：
   - 移动 tag 属于改写既有历史（违任务卡「不移动或重建 Git tag」「不使用 force/amend/rebase/reset」）；
   - 且 C 与 B 的区别只在文档/清单，不影响 tag 所要锚定的“可发布代码状态”。
   - 如果将来需要“把 tag 对齐到最新收口提交”，正确做法是**新增**一个 tag（如 `g22-331r1-final-docs`），不是移旧的。本轮不做这种新增——330R-2 任务卡未要求，且本轮范围限定“不扩大”。
5. **旧 tag 全量未动**：tag 列表本地 29 个（含 `g22-331r1-final`），对象逐一与 E08 时点一致；本轮 `check.ps1` 的 C-04 用 `evidence\E08_TAGS_BEFORE.txt` 逐个比对（28 个既有 tag + 331r1-final 均未变）。

---

## 3. 核对后的状态（R-1 末尾 = 本轮开工时的 main）

| 端 | main | 核验方式 | 时点 |
| --- | --- | --- | --- |
| 本地 HEAD | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git rev-parse HEAD` | 2026-12-29 14:03 |
| Gitea origin | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git ls-remote origin refs/heads/main` | 2026-12-29 14:03 |
| GitHub | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | REST API `GET https://api.github.com/repos/weiwei52o/g22-ops/commits/main` | 2026-12-29 14:03 |

详见 `evidence\E05_THREE_END_VERIFY.txt`（含原始返回、GitHub API 字段、tag 对象核验）。

---

## 4. 本轮涉及的方法学备注（供复跑）

- GitHub 的 `git ls-remote` 直连在本轮多次 21 s 超时（`Failed to connect to github.com:443 after 21044 ms`），改用 GitHub REST API 只读端点成功：
  - `https://api.github.com/repos/weiwei52o/g22-ops/commits/main` → `sha`
  - `https://api.github.com/repos/weiwei52o/g22-ops/git/ref/tags/g22-331r1-final` → `object.type=tag`、`object.sha=60d897b6…`
  - `https://api.github.com/repos/weiwei52o/g22-ops/git/tags/60d897b6…` → `object.sha=f68325d2…`
- 该 API 依赖在线的 GitHub 公共读取（公开镜像仓），不写任何东西；本轮交付的 `check.ps1` 里 `C-19` 用同一路径做三端一致判定。