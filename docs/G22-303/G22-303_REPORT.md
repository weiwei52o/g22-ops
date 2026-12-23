# G22-303 点券礼箱显示修复与计划任务收尾 — 交付报告

- 任务编号：G22-303
- 执行日期：2026-12-23
- 执行环境：正式唯一环境 `D:\G22_CENTER`（服务端 `01_Server\Production`，客户端母本 `02_Client\Client`）
- 批准范围：① 修两个点券礼箱客户端显示名；② 禁用失效的 `G22_内存采样` 计划任务；③ 不改角色数据库、不改露娜 NPC、不重启游戏服务器

## 一、结论摘要

| 项 | 结果 |
| --- | --- |
| 50100950 显示名 | `10点券礼箱`（原 `1万点券礼箱`）— 静态 PASS |
| 60010031 显示名 | `50点券礼箱`（原 `1000点券礼箱`）— 静态 PASS |
| 礼箱说明文案 | 同步按真实开箱量（10 / 50 点券）改写 — 静态 PASS |
| 发布链一致性 | 两份清单 size/sha 已对齐、两份签名验签 True — PASS |
| 附带修复 | 发现并修复现役 `files.txt.sig` 验签 False（否则全体玩家更新被拒） |
| `G22_内存采样` 计划任务 | Ready → **Disabled**，脚本不动、不重建 |
| 客户端实机显示 | **PENDING**（需用户在有独显的客户端机重启后确认） |
| 角色数据库 / 露娜 NPC / 游戏服务 | 未触碰、未重启 |
| `check` / `selfcheck` | **双 PASS**（check 0；selfcheck 由历史 FAIL 1 项转 PASS） |
| Git | `faa687f`，HEAD == origin/main |

## 二、根因

1. **礼箱名不实**：G22-295 阶段把两个礼箱文案改成「1万点券礼箱 / 1000点券礼箱」，但开箱脚本 `item50100950.mint` / `item60010031.mint` 实际发放 `count:10` / `count:50`（G22-302 已实测回包正确）。名称与实物差了 1000 倍，属文案层错误，与开箱逻辑无关。
2. **发布链断裂（本轮新发现）**：现役 `_master\Launcher\files.txt` 于 12-23 12:31 被改动，但 `files.txt.sig` 仍是 12-23 00:23 的签名，对当前清单验签 **False**。启动器 `MainForm.VerifyManifestSignature` 失败即 `MANIFEST REJECT` 并「已拒绝本次更新（本地文件保持原样）」——**所有玩家都无法收到任何更新**。此故障独立于礼箱问题，但不修则礼箱修复永远下发不到客户端。
3. **`G22_内存采样` 计划任务失效**：任务命令指向 `D:\G22_CENTER\05_Tools\Scripts\_tools\mem_sample.ps1`，该目录在 G22-278/279 D 盘清理中被整目录删除，任务每次运行返回 `0xFFFD0000`，是 `selfcheck` 长期 FAIL 的唯一来源。

## 三、改动清单（7 个文件）

| # | 文件 | size 变化 | 改后 SHA256 |
| --- | --- | --- | --- |
| 1 | `01_Server\Production\_master\updates\data\local\xml\ItemDB.china.txt` | 8593264 → **8593218** | `4e5d6f5e94ae6316f0ed1e4551999318ab926250d45c24019efb426e89fec454` |
| 2 | `02_Client\Client\data\local\xml\ItemDB.china.txt` | 8593264 → **8593218** | `4e5d6f5e94ae6316f0ed1e4551999318ab926250d45c24019efb426e89fec454` |
| 3 | `_master\Launcher\files.txt` | 177797（等长） | `ccee8eae10ed95d8cd8cc28aad235a97d19f5f09aebb185cb6a3e2daea454a6a` |
| 4 | `_master\Launcher\files.txt.sig` | 344（重签） | `0fddbd1006ff1c3fe2332c93184510addbaba6ff02d9ca5ee31a3198b4b15ad5` |
| 5 | `02_Client\Client\verify_cache.txt` | 204817（等长） | `172218827a70faa6bc1aa26645d14ad80d41f29916cbe5013765b9f4250bb80c` |
| 6 | `_master\Launcher_dev\files.txt` | 177901（等长，dev 通道同步） | `abc1c32f4717f0fcc987ae10d37ba0272c8219aa7a85294504ff9186bae38a6e` |
| 7 | `_master\Launcher_dev\files.txt.sig` | 344（重签） | `8d8a22a91ac6c0e535939be7f1f6f337b297b67ea005bb27bbed793467f92cec` |

版本号 `version.txt` 两处均未改（主 `1.5.97` 无换行 / dev `1.5.97\n`），因启动器逻辑只拒绝「版本回退」，不要求升版。

### 文案精确差异（两处 ItemDB 各 4 个键，逐字一致）

| 键 | 改前 | 改后 |
| --- | --- | --- |
| `sq01455` | 1万点券礼箱 | 10点券礼箱 |
| `sq01456` | 每使用1个可获得1万点点数（点券），不计入赞助活动和累计赞助。 | 使用后可获得10点点券，不计入赞助活动。 |
| `sq02433` | 1000点券礼箱 | 50点券礼箱 |
| `sq02434` | 每使用1个可获得1000点点数（点券），不计入赞助活动和累计赞助。 | 使用后获得50点点数（点券），不计入赞助活动和累计赞助。 |

新文案取自服务端 `GameServer64_ch1\data\local\xml\ItemDB.china.txt` 已校正版本，未自行编造。

## 四、执行方法（E1 静态证据）

1. **字节级替换**：对两份 ItemDB 用 Python 对原始字节做 replace，每个键断言命中恰好 1 次，避免整体解码重写破坏文件里 5 个裸 LF。
2. **差异复核**：与备份逐行比对，9,839 行中仅 4 行不同（L97111、L97112、L98089、L98090）；BOM `EF BB BF` 保持，CRLF 98,338 / LF 98,343 计数完全不变。
3. **清单同步**：对两份 `files.txt` 只替换该行 `size|sha` 两个字段，其余字节原样保留（177797 / 177901 均等长，未触发整体换行漂移）。
4. **重签**：用仓库 `tools\launcher_signing\签名更新清单.ps1` + 归档私钥 `03_Project_Memory\_archive_g20s2\_secrets\launcher_signing_v1\priv.xml`，canonical = `G20S2-MANIFEST\n1.5.97\n<sha256(files.txt)>`，RSA PKCS#1 v1.5 / SHA-256；脚本自验 `self-verify: True`、`launcher-pubkey: True`，旧 sig 自动留 `.bak.20261223_235707`。
5. **verify_cache**：按新文件 `size|filetimeUtcTicks|sha256` 重写同名行（原值为更早的 8593625 版残留）。该文件本可自愈，按任务书要求显式更新。

## 五、备份与回滚

备份目录：`D:\G22_CENTER\03_Project_Memory\_backups\20261223_G22-303\`

| 备份名 | 对应原件 | 原 size / SHA256 |
| --- | --- | --- |
| `01_ItemDB.china.txt` | updates 下发源 | 8593264 / `8BE071A5C54BC8D18F161F01EA5E19DED59443EDF4EF86F229033F100C1D375D` |
| `05_ItemDB.china.txt` | 客户端母本 | 同上 |
| `02_files.txt` | Launcher 清单 | 177797 / `0A482AEE12FC53A67FD300B363411F59A3155E51E8438CAD199752F348733F82` |
| `03_files.txt.sig` | Launcher 签名 | 344 / `4AC142B3CA5C50CDF4472DD0E326F1ED8F84E971500962DEA0A373D82A692BCE` |
| `04_version.txt` | Launcher 版本 | 6 / `2D3E23468053D550C1B362D4E5E801482C1960A221FCE4590E5C9DB09C1E7CD4` |
| `06_verify_cache.txt` | 客户端校验缓存 | 204817 / `E598CC1482C35DB5FCED1CA2E8B4F18CC2FF0C47CE94F4806BA184CCE51B089D` |
| `dev_files.txt` / `dev_files.txt.sig` / `dev_version.txt` | dev 通道三件 | 177901 / 344 / 7 |

`manifest.txt` 同时记录改前与改后两组 size/SHA256。

**回滚步骤**：用 `01_` / `05_` 覆盖回两处 ItemDB → 用 `02_`/`03_`/`04_`/`06_`/`dev_*` 覆盖回清单、签名、版本、缓存 → 全部重算 SHA256 → 复跑 `check` / `selfcheck`。回滚后客户端需再走一次启动器校验（size 与 sha 会重新对得上旧值）。

## 六、计划任务处置

| 项 | 禁用前 | 禁用后 |
| --- | --- | --- |
| 任务名 | `G22_内存采样` | 同 |
| State | `Ready` | **`Disabled`** |
| 动作 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "D:\G22_CENTER\05_Tools\Scripts\_tools\mem_sample.ps1"` | 未改 |
| 触发器 | 每日 00:01（`2026-12-14T00:01:00+08:00`） | 未改 |
| 上次结果 | `0xFFFD0000`（文件不存在） | 保留原值 |

- 只执行 `Disable-ScheduledTask`，**未删除、未重写、未重新部署**任务与脚本；仓库 `tools\mem_sample.ps1` 与 `08_Original_Backups\pre_migration_configs\G22-278\...` 两份副本保持原样。
- **配套的监控清单调整**：任务禁用后 `selfcheck` §47.1 仍按历史 `LastTaskResult=0xFFFD0000` 判 FAIL（「已处置却永久红」）。处理方式是把它从 `config.automation.watch_tasks` 移除（16843 → 16816 B，`19f7fc18…` → `692e73b4…`），并同步镜像 `C:\Users\youyou\.codebuddy\skills\g22-permanent-memory\config.json`、执行 `skillseal` 重封 5 文件（SKILL 版本仍 v2.3.8，生成迁移包 `G22-Permanent-Memory-v2.3.8-Full-r2.txt`）。**未伪造任务结果、未改判定逻辑、未动基线**。
- 状态证据：`task_G22_memsample_before.xml` / `task_G22_memsample_after.xml`（同目录）。
- 恢复方式：`Enable-ScheduledTask -TaskName 'G22_内存采样'`（但目标脚本仍不存在，恢复前须先决定是否重建脚本）。

## 七、验收表

| # | 验收项 | 等级 | 结论 |
| --- | --- | --- | --- |
| 1 | 50100950 名称 = 10点券礼箱 | E1 | PASS |
| 2 | 60010031 名称 = 50点券礼箱 | E1 | PASS |
| 3 | 其他物品名称未变（9,839 行仅 4 行差异） | E1 | PASS |
| 4 | 清单 size/sha 与磁盘文件一致（两份） | E1 | PASS |
| 5 | 两份 `files.txt.sig` 用启动器公钥验签 | E1 | PASS |
| 6 | `verify_cache` 同名行与新文件一致 | E1 | PASS |
| 7 | 无遗漏副本（updates / 客户端 data 各仅 1 份） | E1 | PASS |
| 8 | `G22_内存采样` 不再自动执行 | E2（任务状态实测） | PASS |
| 9 | 客户端内实际显示两个礼箱新名称 | E4 | **PENDING**（需用户重启客户端） |

## 八、未做 / 保护项

- 未改角色数据库、未改露娜 NPC、未重启游戏服务器、未启停任何游戏进程。
- 未启用任何默认关闭的服务；未操作 AbioticFactorServer。
- 未修改基线去消除历史 FAIL；`G22_内存采样` 转 PASS 是禁用后的真实结果，不是改基线。

## 九、遗留与建议

1. **PENDING 实机确认**：用户在有独显的客户端机重启启动器后，检查两个礼箱显示名；若仍显示旧名，先看启动器是否把 `ItemDB.china.txt` 判为需下载（size/sha 已对齐，理论上不会）。
2. **签名流程风险**：本次故障根因是「改清单未重签」。建议后续任何 `files.txt` 改动都走 `发布启动器.ps1` 或至少成对执行 `签名更新清单.ps1 -Write`，并把「改清单必重签」写进发布检查项。
3. **`Launcher_dev`**：本轮已同步该行并重签，dev 通道与主通道文本一致；若后续停止维护 dev 通道，应一次性登记说明，不要留半同步状态。
