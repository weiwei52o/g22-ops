# G22-359 客户端 Pack 退役与全面瘦身（含 G22-358 正式发布）

- 任务编号：G22-359（含 G22-358 发布段）
- 执行时间：2026-12-25（UTC+8）
- 执行环境：DESKTOP-IAI62H7 / Windows / PowerShell 7.6.4 / Git 2.56.1
- 观测对象：客户端资源母本 `D:\G22_CENTER\02_Client\Client`、发布面 `D:\G22_CENTER\01_Server\Production\_master`
- 结论一句话：**2K 包已在分发层退役（G22-248 已执行，本轮只做核验）+ 母本目录内 2K 实体移入隔离；剩余 5 个 pack 逐包审计后全部有独立且唯一的资源贡献，无一个可删；客户端目录与分发目录的历史备份/日志全部移入隔离（物理删除仅 2 个已证同哈希的重复件）。**
- **未做**：未执行任何部署/回滚脚本、未启动或停止任何服务、未改数据库、未改任何 pack 内容、未重建 staged 包、未删除 4,351.3MB 的 `g247_pack_bak_20261222` 隔离备份。

---

## 一、阶段一：G22-358 正式发布（文件层 PASS，实机未验）

| 项 | 发布前 | 发布后 |
| --- | --- | --- |
| `_master\updates\data\local\xml\ItemDB.china.txt` | 8,593,205 B / `5F398A57…EF591F` | **8,593,169 B / `E2302BF5…E9D625`** |
| `02_Client\Client\data\local\xml\ItemDB.china.txt` | 同上 | **同上（两侧同哈希）** |
| `_master\Launcher\files.txt` | 177,797 B / `437A7C7F…6854`（旧行命中 1） | **同尺寸 / `EB1B95FD…2885`（旧行 0、新行 1）** |
| `_master\Launcher\files.txt.sig` | 344 B（旧签名） | **344 B / `3AE03D0C…881B`，公钥独立验签 True** |
| `_master\Launcher\version.txt` | `1.5.98` | **`1.5.99`** |

- 执行方式：`D:\G22_CENTER\07_Deploy\G22-358\apply.ps1 -Commit -PrivKey <运行期传参>`，`RESULT PASS`，stamp `20261225_100204`。
- 备份：`D:\G22_CENTER\03_Project_Memory\_backups\20261225_G22-358\`（5 文件 + `BACKUP-MANIFEST.20261225_100204.csv`，约 17.2 MB）。
- 发布后复核脚本 `verify358.ps1` 输出 `STATE POST-358`；`wwwroot\web\Launcher\files.txt` 与 `_master\Launcher\files.txt` 是同一物理文件（硬链接 `la\|--`），IIS 出站面同刻生效。
- 回滚：`rollback.ps1 -BackupStamp 20261225_100204 -Commit`。
- 台账：`CHG-20261225-021`。

---

## 二、阶段二-1：2K 包（`zz2k_texture.pack`）退役核验

| 检查 | 结果 |
| --- | --- |
| `files.txt` 内 zz2k 行 | **0 命中**（1642 行、5 条 pack 行：470/gfx1/gfx2/material1/pack20250523） |
| `updates\package` 内 zz2k 包与 chunks | **均不存在** |
| `removed.txt` | 尾部有 `# 2026-12-23 G22-248 授权删除 G20 遗留 2K 贴图包` + `package/zz2k_texture.pack` |
| 隔离回滚件 | `08_Original_Backups\_quarantine\g248_zz2k_retire_20261223_002259\`（清单/签名/回滚脚本，**不含 pack 本体**） |
| 母本实体 | `02_Client\Client\package\zz2k_texture.pack` 1,201,639,561 B / `1DBFD230…17D0D` —— **全机唯一副本** |

判定：**分发层退役已于 2026-12-23（`CHG-20261223-002` / `TEST-20261223-002`，含回滚演练）完成，本轮不重做**。本轮只处理目录残留：把母本这份唯一副本**移入本轮隔离目录**（不是删除），使 `package` 目录回到"只有分发受管包"的状态，同时保住 2K 的回滚能力。

> 取舍说明：`D:\MabinogiPotato` 已于 G22-278 junction 退役中消失，真实玩家客户端在用户另一台机器，本机这份 2K 包是最后一份。删除可回收 1.2GB，但会失去 2K 回退件，因此本轮按"移入隔离"处理，是否物理回收留待用户批准。

---

## 三、阶段二-2：剩余五包逐包审计（结论：五包全保留）

索引方式：`05_Tools\Utilities\RE_Tools\_scripts\pack_index.py` 只读解析目录区（不修改任何 pack），输出 5 份 CSV 后统计。

| pack | 条目 | 解压后合计 | 压缩后合计 | 主要类型（前 6） | 包内重复路径 |
| --- | --- | --- | --- | --- | --- |
| `470_SQ.pack` | 8,346 | 2,567.9 MB | 400.2 MB | .xml 3,530 / .area 2,777 / .wav 1,212 / .rgn 504 / .txt 162 / .raw 101 | 0 |
| `gfx1_SQ.pack` | 64,808 | 8,060.7 MB | 3,492.6 MB | .pmg 32,176 / .ani 21,649 / .dds 4,111 / .xml 2,902 / .mov 2,323 / .frm 1,095 | 0 |
| `gfx2_SQ.pack` | 43,728 | 4,098.4 MB | 1,327.6 MB | .dds 20,123 / .pmg 11,064 / .set 9,748 / .xml 2,609 / .jpg 91 / .raw 39 | 0 |
| `material1_SQ.pack` | 18,658 | 1,688.0 MB | 735.7 MB | .dds 17,670 / .xml 982 / .psd 2 / .png 2 / .cur 1 / .db 1 | 0 |
| `pack20250523.pack1` | 25 | 16.9 MB | 3.9 MB | .xml 17 / .txt 6 / .compiled 1 / .jpg 1 | 0 |

**跨包重复（决定"能不能靠删包瘦身"的关键）**：五包合计 135,544 个唯一路径，被两个包同时包含的只有 **21 个**，全部是 `pack20250523.pack1` 按设计覆盖 `470_SQ.pack`（20 个）与 `gfx2_SQ.pack`（1 个）的官方补丁条目（明细见 `cross-pack-collisions.csv`）。

判定依据（不是"名字陌生/体积小/日期旧"）：
1. 五包在 `files.txt` 里各有一行（size + sha256 + 标记 `C`），是启动器的受管集合；缺任一包会在下次启动被整体重下。
2. 五包之间**几乎不重复**（21/135,544 = 0.016%），没有"功能已被别包覆盖"的冗余包 —— 与 2K 包（6,241 条 100% 命中 material1 同名条目）形成鲜明对比。
3. 包内**没有私服自制残留**：对 `test|temp|debug|youyou|_old|copy|bak|tmp` 关键字命中 128/752/772/222/0 条，逐条看全部是官方资源命名（如 `db\ai\local\aidescdata_*.xml.bak`、`gfx\fx\effect\test.xml`、`material\char\custom\test_covercoat.dds`），属于官方发行包自带内容。
4. `pack20250523.pack1` 虽只有 25 条，但它是**后加载的官方补丁层**（db 与汉化表覆盖），删掉会让 smartcontent/汉化表回退到 470 内旧版。

**结论：五个 pack 全部保留，本任务不存在"可删的独立冗余包"** —— 这是审计结论，不是"没做"。

---

## 四、阶段二-3：客户端目录与分发目录瘦身（已实际执行）

### 4.1 客户端母本 `02_Client\Client`

| 项 | 清理前 | 清理后 | 变化 |
| --- | --- | --- | --- |
| 文件数 | 1,700 | **1,647** | −53 |
| 合计 | 10,528.7 MB | **9,257.9 MB** | **−1,270.8 MB** |
| `package` 目录 | 7 文件 / 7,172.5 MB | **5 文件 / 6,008.6 MB** | −2 文件（2K + 重复 bak） |
| `data\local\xml` 内 `*.bak*` | 17 个 | **0** | 全清 |

执行明细（`CLEANUP-MANIFEST.client.csv`，共 53 行）：

- **DELETE 2 个 / 22.06 MB**（哈希与现役件完全相同，属纯重复）：
  - `package\pack20250523.pack1.bak` = `f8e2e4b8…` 与 `pack20250523.pack1` 同哈希同尺寸（18,633,219 B）
  - `G22Launcher.exe.bak` = `8e65b8b5…` 与 `G22Launcher.exe` 同哈希同尺寸（4,493,312 B）
- **MOVE 51 个 / 1,248.76 MB**（保持相对路径移入 `08_Original_Backups\_quarantine\g22-359_client_cleanup_20261225\`）：
  - `package\zz2k_texture.pack` 1,201.6 MB（全机唯一，保留回滚能力）
  - `G22Launcher.exe.bak_143_old` / `.bak_icon_20261205` / `.bak_icon_20261206_1850` / `G22Launcher.exe.pending`（旧版启动器与未应用的 pending 更新，约 17.8 MB）
  - `data\local\xml\ItemDB.china.txt.bak*` 6 个（约 51.3 MB，2026-12-14 期间的历史文本版本）、`SkillLevelDescription.china.txt.bak*` 9 个（约 32.1 MB）、`npcinfo.china.txt.bak*` 2 个、`data\db\pet\PetRaceDesc.xml.bak_1204_cardtex`、`data\db\urls.xml.bak_1205_minipop`
  - `launcher.log.*` 历史日志 26 个（约 1.86 MB，t2–t9/pre_*/prev_*/bak_1200/before_mirror/tmptest/prev_empty）、`server.txt.bak_20261204_1915`
  - `02_Client\Patches` 内 `*.bak*`（旧签名/旧启动器）

### 4.2 分发目录 `_master\updates\package`

清理前该目录混放着 37 个历史备份（`*.chunks.bak_*` 30 个、`470_SQ.pack.bak_skill025_20261207_2345` 433,533,707 B、`pack20250523.pack1.bak_20261214_205124` 18,633,016 B、`gfx1_SQ.pack.patchbak.json` 等），合计 **433.27 MB**。

已全部移入隔离（`...\g22-359_client_cleanup_20261225\server_updates_bak\`，清单 `MANIFEST.server_updates_bak.csv`）。迁移后该目录**只剩 5 个 pack + 5 个 chunks**，与 `files.txt` 逐行对应。

> 说明：这些 `.bak_*` 从未出现在 `files.txt` 里，客户端不会下载；它们的危害是"分发目录与清单不再一一对应"，排障时极易误判。

### 4.3 空间记账（§53 五分类）

| 分类 | 数值 |
| --- | --- |
| 实际回收（物理删除） | **22.06 MB**（2 个已证同哈希的重复件） |
| 移入隔离（未释放，可回滚） | **1,682.06 MB**（客户端 1,248.76 + 分发 433.27） |
| 现役客户端目录减重 | **−1,270.8 MB**（含 2K 移出 1,201.6 MB） |
| 禁删保留 | `_quarantine\g247_pack_bak_20261222` 4,351.3 MB（35 文件）未动 |
| D 盘可用 | 104.69 → **104.68 GB**（删除量小，被 2.5MB 级日志与系统波动掩盖） |

---

## 五、阶段二-4：更新清单 / 启动器机制核验

| 项 | 结果 |
| --- | --- |
| `files.txt` ↔ 现役包一致性 | 470 `3737e6b7…`、gfx1 `eb58f83d…`、gfx2 `a82f5101…`、material1 `f0d94688…` **四包 size+sha 全一致** |
| `pack20250523.pack1` | **不一致（已知遗留）**：本地 18,633,219 B / `f8e2e4b8…`，清单期望 18,633,016 B / `e404ac13…`（差 203 B 的本地原地补丁） |
| chunk 分块自洽 | 470：414 块 = ⌈433,536,262/1MB⌉；pack1：18 块，末块声明 807,224 B = 官方包长度（本地为 807,427 B） |
| `files.txt.sig` | 344 B，验签 True；`version.txt` = `1.5.99` |
| 2K 残留引用（非服务面） | `_master\Launcher_dev\files.txt`、`Launcher_pub\files.txt`、`files_corrupt_final.txt`、`om_1016.txt`、`removed.txt`（授权行）、`wwwroot\web\Launcher_bak_20261204_232022\files.txt` —— 均为历史/备份/授权记录，不影响出站面，本轮未动 |

**遗留 R2（未修，需授权）**：`pack20250523.pack1` 的 203 B 本地补丁使该包永远同步失败（末块哈希与 chunks 不符 → 每次启动重试下载、`version.dat` 不写入）。两个可选修法：①本地回退为官方 18,633,016 B（丢 203 B 补丁）；②把补丁版发布为新的分发版并重生成 chunks + 更新 `files.txt` 该行 + 重签。**两条都涉及分发面或补丁内容，本轮不做，等用户定。**

**遗留 R1（重要，需实机一条证据）**：`local\xml\itemdb.china.txt` 同时存在于 470（8,593,625 B，98,344 行）与 pack20250523（8,318,876 B，95,506 行）两个包内，二者的键 `48640` 仍都是**韩文原文**；G22-358 改的是 `data\` 层同名文件。若客户端"pack 优先、data 兜底"成立，则 358 的汉化修复会被 pack 层覆盖而**不生效**；若"data 覆盖 pack"，则生效。当前只有文件层证据，**没有实机证据**，故 358 的结论只能写到"文件层 PASS / 实机 UNTESTED"，建议下次上线时看一眼该道具说明文字即定论。

---

## 六、验收与回滚

- 五包哈希与分发清单：4/5 完全一致，1 项差异即已知 R2；包内容零改动（只读索引，未写 pack）。
- 清理全部为"移动 + 清单"，逐项带 `SHA256`、原路径、目标路径：`CLEANUP-MANIFEST.client.csv`、`MANIFEST.server_updates_bak.csv`。
- 回滚方式：按清单 `To → From` 反向 `Move-Item`；删除的 2 个重复件无需回滚（现役同名文件仍在且哈希相同）。
- 服务端：**0 逻辑改动**（未动站点代码、未动数据库、未启停服务）；只动了 `updates\package` 内的非清单文件位置。
- 部署/回滚脚本：**未执行** `apply.ps1` / `rollback.ps1`（本轮跑的是 358 的发布，已在上文记录；357 系列脚本仅静态存在）。

---

## 七、提交记录

| 端 | main |
| --- | --- |
| 本地 D:\G22_CENTER\04_Repository\g22-ops | 9ab15b721cdbc246fee4de45cae3964ce85f69f4 |
| Gitea wenwen/g22-ops | 9ab15b721cdbc246fee4de45cae3964ce85f69f4 |
| GitHub 镜像 weiwei52o/g22-ops | 9ab15b721cdbc246fee4de45cae3964ce85f69f4 |

上一提交：97082b9（G22-358 staged）。本次提交 13 文件、+492/−2 行，只新增文档与 PROJECT_STATUS.md 两处事实更新，**未改任何脚本、pack、配置、生产文件**。

