# G22-359 附：清理执行记录

隔离根目录：`D:\G22_CENTER\08_Original_Backups\_quarantine\g22-359_client_cleanup_20261225\`

```
g22-359_client_cleanup_20261225\
├─ CLEANUP-MANIFEST.20261225.csv      # 客户端 53 行（2 DELETE + 51 MOVE）
├─ package\zz2k_texture.pack          # 1,201,639,561 B，全机唯一副本
├─ client_bak\                        # 按相对路径还原：data\local\xml\*.bak*、G22Launcher.exe.bak_*、launcher.log.* 等
├─ patches_bak\                       # 02_Client\Patches 下旧签名/旧启动器备份
└─ server_updates_bak\                # 分发目录 37 件（含 MANIFEST.server_updates_bak.csv）
```

## 一、删除（仅 2 项，均已证"与现役件同哈希"）

| 文件 | 字节 | SHA256 | 判据 |
| --- | --- | --- | --- |
| `02_Client\Client\package\pack20250523.pack1.bak` | 18,633,219 | `f8e2e4b8…0be37f` | 与现役 `pack20250523.pack1` 同哈希同尺寸 |
| `02_Client\Client\G22Launcher.exe.bak` | 4,493,312 | `8e65b8b5…8e24a` | 与现役 `G22Launcher.exe` 同哈希同尺寸 |

合计 **22.06 MB**，是本次唯一的物理回收。二者都不是"唯一可恢复版本"：现役同名文件仍在，官方 `pack20250523.pack1`（18,633,016 B）另存于 `updates\package` 与 g247 隔离区。

## 二、移动（51 + 37 项，全部可原样移回）

### 2.1 客户端（51 项 / 1,248.76 MB）

| 类别 | 数量 | 体积 | 移出理由 |
| --- | --- | --- | --- |
| `package\zz2k_texture.pack` | 1 | 1,201.6 MB | 分发层已退役（G22-248），目录内不应再有；保留为 2K 回滚件 |
| `G22Launcher.exe.pending` + `G22Launcher.exe.bak_*`（143_old / icon_20261205 / icon_20261206_1850） | 4 | 17.8 MB | 未应用的 pending 更新与旧版启动器二进制 |
| `data\local\xml\ItemDB.china.txt.bak*` | 6 | 51.3 MB | 2026-12-14 期间的历史文本版本（现役版已在 358 发布，改动史在台账） |
| `data\local\xml\SkillLevelDescription.china.txt.bak*` | 9 | 32.1 MB | 2026-12-06~07 技能说明调参历史版本 |
| `data\local\xml\npcinfo.china.txt.bak*` | 2 | 0.14 MB | 同上（NPC 名称调参历史） |
| `data\db\pet\PetRaceDesc.xml.bak_1204_cardtex` / `data\db\urls.xml.bak_1205_minipop` | 2 | 1.0 MB | 12 月初单点改动备份 |
| `launcher.log.*`（t2–t9、pre_*、prev_*、bak_1200、before_mirror、tmptest、prev_empty） | 26 | 1.86 MB | 启动器测试期日志，仅排障用；现役 `launcher.log` 保留 |
| `server.txt.bak_20261204_1915` | 1 | 0.3 KB | 旧服务器地址备份 |
| `02_Client\Patches\*.bak*`（旧 sig、旧启动器） | 若干 | 少量 | 旧签名/旧构建备份 |

### 2.2 分发目录（37 项 / 433.27 MB）

`_master\updates\package` 里混放的 `*.chunks.bak_*`（30 个）、`470_SQ.pack.bak_skill025_20261207_2345`（433,533,707 B / `060c76a8…`）、`pack20250523.pack1.bak_20261214_205124`（18,633,016 B）、`gfx1_SQ.pack.patchbak.json` 等。全部**不在 `files.txt`**，客户不下载；迁移后该目录只剩 5 包 + 5 chunks。

## 三、回滚步骤

```powershell
# 1) 客户端：按清单 To → From 反向移动
Import-Csv 'D:\G22_CENTER\08_Original_Backups\_quarantine\g22-359_client_cleanup_20261225\CLEANUP-MANIFEST.20261225.csv' |
  Where-Object { $_.Action -like 'MOVE*' } |
  ForEach-Object { Move-Item -LiteralPath $_.To -Destination $_.From }

# 2) 分发目录
Import-Csv '...\server_updates_bak\MANIFEST.server_updates_bak.csv' |
  ForEach-Object { Move-Item -LiteralPath $_.To -Destination $_.From }
```

删除的 2 个重复件无需回滚（现役同名文件仍在、哈希相同）。

## 四、未做（明确边界）

- 未删除 `_quarantine\g247_pack_bak_20261222`（4,351.3 MB，用户明令保留）。
- 未删除本轮隔离区 1,682.06 MB：其中 2K 包与两版 470 属"回滚件"，是否需要物理回收等用户批准。
- 未改任何 pack 内容、未重打包、未改 `files.txt` / `files.txt.sig` / `version.txt`。
- 未启停任何服务、未动数据库、未跑客户端。
