# -*- coding: utf-8 -*-
import io, datetime

now = datetime.datetime.now().strftime('%Y-%m-%d %H:%M')

chg = """
---

## CHG-20261206-013 第三轮深度排查：客户端读取优先级定案 + pack 内 urls.xml 修正（1.5.57）

### 背景
用户要求"深度对比，还有啥问题没"。本轮聚焦"客户端 pack 与 data 目录谁生效"这一长期未验证的核心问题。

### 决定性证据：客户端 pack 优先、data 兜底（不是"data 完全无效"）
- `D:\\MabinogiPotato\\ijlxx.ini`（Mabinogi Lazy Patch 配置）里有 `UseDataFolder=0`，
  中文注释写的是"優先讀取Data資料夾"。**0 = 不优先，不是不读**。
- `ijlxx_patchlog.txt` 显示 `Patch initialization successful: UseDataFolder.`（补丁已应用）。
- 交叉验证：
  1. pack 内 `local\\xml\\` 只有 149 个语言表，data 里有 179 个，**差 30 个**；
     其中 `basiceventlist.china.txt` 被 `db\\BasicEventList.xml` 引用 **1,306 次**、
     `compensationtable.china.txt` 被引用 **222 次**。若 data 完全不生效，活动列表/补偿奖励
     会显示 `_LT[xml.basiceventlist.N]` 原始代码；实际游戏内显示正常 → 说明 **pack 找不到时回落到 data**。
  2. 反过来，`db\\ServerList.xml` 两边都有：pack 是"幽幽洛奇"（964 B），data 是"洛奇"（940 B）；
     登录界面一直显示"幽幽洛奇" → **两边都有时 pack 赢**。
- 结论：读取顺序 = **pack 优先 → data 兜底**。

### 由此确认的真 BUG：12/5 的 urls.xml 修正落到了无效位置
- `D:\\MabinogiPotato\\data\\db\\urls.xml`（116,220 B，12-05 20:08 手工改）修正了两处地址：
  - `BookContentsAddress`：`/china/` → `/book/china/`
  - `LogoutCommercialPage`：`/` → `/dungeonboard/dungeonboard.aspx`
- 但 pack 里 `db\\urls.xml`（99,346 B）仍是旧值。因为 pack 优先，**玩家实际用的是旧地址**。
- IIS 目录已核实：`wwwroot\\web\\book\\`（含 img\\0-9.jpg）、`wwwroot\\web\\dungeonboard\\` 都真实存在，
  data 版的两处地址是正确的。

### 修复
- 用 `place_pack_free.py` 把 data 版 urls.xml 整体写进 pack 空档：
  - 目标 off=`426,151,038`（3,787,280 B 空档，紧跟 `db\\collectingform.xml` 末尾）
  - 压缩加密后 csize=`2,685`、usize=`116,220`
  - **pack 大小恒定 433,534,938 B**
- 解出复核：`BookContentsAddress=http://rd.343499.xyz:18085/book/china/`、
  `LogoutCommercialPage=http://rd.343499.xyz:18085/dungeonboard/dungeonboard.aspx` 均正确。
- 新 SHA：`DF3864DCD4089E6635001742EEFF0152D60731307654B83951CD8C673AEBDF2F`

### 发版 1.5.57
- 三通道 `files.txt` 470 行 sha 改为 `df3864dc…`，文件仍 179,302 B
- 三通道 `version.txt` = 1.5.57
- 三通道 `.sig` 各 344 B，self-verify True / launcher-pubkey True
- `.chunks` 414 行 / 21,001 B，**仅 4 行变化**（索引块 + 426MB 处），客户端实际只需下约 2 MB
- 更新清单复核：**1638 / 1638 全部通过**（存在性 + 大小 + sha）

### 排除掉的疑点
- `gfx\\gui\\GUI_shiningCoin_popup.dds`：data 里 16,512 B，gfx1_SQ.pack 里 csize=4,491 / usize=16,512，
  而该 dds 用 zlib(9) 压缩后正好 4,491 B → **同源，12/5 那次改动已正确进 gfx1，没白改**。
- pack 里 pet 三表（petracedesc 1,057,206 / petskilltable 3,970,328 / petgenerationtable 423,290）
  与服务端新版一致，data 里是旧版但被 pack 覆盖 → **上一轮的补表有效**。
- `local\\xml\\skillleveldescription.china.txt` pack/data/服务端三方一致 3,602,560 → 0.25 倍率无偏差。

### 遗留隐患（未改，仅记录）
1. pack 与 data 有 6 处内容不一致（pet 三表、itemdb.china.txt、serverlist.xml、urls.xml）。
   目前 pack 优先所以无影响，但**若有人把 `UseDataFolder` 改成 1，data 里的旧数据会立刻接管**。
2. `package` 目录堆积 20+ 个 433 MB 的 `.bak`（约 9 GB）与 `470_SQ.pack.bad_1534`（433,580,115 B 坏包）。
3. pack 缺 30 个语言表，依赖 data 兜底 + 启动器下发（清单有 156 条 `data/local/*`）；
   若哪天 data 被清空且未重新同步，活动列表/补偿奖励会显示 `_LT[...]` 代码。

### 备份
- `470_SQ.pack.bak_urlsbook_20261206`（1.5.57 前，433,534,938 B，`1961D77C…`）
- 三通道 `files.txt.bak_urlsbook_20261206` / `version.txt.bak_urlsbook_20261206` / `files.txt.sig.bak.20261206_154740`
- `.chunks` 旧版：`470_SQ.pack.chunks.bak_freepack_20261206`

### 新增工具
- `_tools/_tri5.py`：正确解 pack 条目（mt_crypt + zlib）并做 pack/data/服务端三方对比
- `_tools/_langdiff.py`：语言表差集 + `_LT` 引用计数
- `_tools/_ltcheck.py`、`_tools/_urlsfull.py`、`_tools/_urlskey.py`、`_tools/_mf.py`（清单校验）
- `_tools/_bump_manifest.py`：三通道 files.txt sha + version 批量更新
"""

with io.open(r'D:\G22_PROJECT_MEMORY\03_修改变更记录.md', 'a', encoding='utf-8') as f:
    f.write(chg)
print('CHG 已追加')

arch = """
---

## 220 · 客户端 pack 与 data 目录的真实读取顺序（2026-12-06 定案）

### 定案结论
**pack 优先 → data 兜底**。不是"data 完全无效"，也不是"data 优先"。

### 判定依据
`D:\\MabinogiPotato\\ijlxx.ini`（Lazy Patch 配置）：
```
# 優先讀取Data資料夾
UseDataFolder=0
```
`UseDataFolder=0` = 不优先，即 pack 赢；但 pack 里没有的条目仍会回落 data。

两条交叉证据：
1. pack 的 `local\\xml\\` 只有 149 个语言表，data 有 179 个，差 30 个；
   `basiceventlist.china.txt` 被 `db\\BasicEventList.xml` 引用 1306 次、
   `compensationtable.china.txt` 被引用 222 次。游戏内活动列表显示正常 → 说明回落 data 生效。
2. `db\\ServerList.xml` 两边都有，pack 是"幽幽洛奇"、data 是"洛奇"，登录界面显示"幽幽洛奇"
   → 两边都有时 pack 赢。

### 实操教训（重要）
- 改 `data\\` 目录里的文件，**只有 pack 里没有同名条目时才会生效**。
- 12/05 修 `data\\db\\urls.xml`（BookContentsAddress → `/book/china/`、LogoutCommercialPage →
  `/dungeonboard/dungeonboard.aspx`）没生效，因为 pack 里有 `db\\urls.xml`。
- 12/05 改 `data\\gfx\\gui\\gui_shiningCoin_popup.dds` 生效，因为同时打进了 gfx1（csize 4,491 = zlib9(16,512)）。
- **以后改什么东西，先确认 pack 里有没有同名条目**：有 → 必须改 pack；没有 → 改 data 有效但仍建议进 pack。

### pack 条目内容的正确读法（自研）
```python
# 索引条目结构：name 变长编码 + 64 字节 <IIIIII> = (seed, zero, off, csize, usize, flag)
blob = raw[data_start+off : data_start+off+csize]
plain = zlib.decompress(pp.mt_crypt(blob, seed))   # mt_crypt 是流加密，对称
```
`pp` = `D:\\g22\\_tools\\pack_tools\\patch_pack.py`。
现成脚本：`D:\\g22\\_tools\\_tri5.py`（三方对比）、`_langdiff.py`（语言表差集 + _LT 引用统计）。

### 三方口径现状（2026-12-06）
| 条目 | pack | data | 服务端 | 说明 |
|---|---|---|---|---|
| petracedesc / petskilltable / petgenerationtable | 新（服务端版） | 旧 | 新 | pack 赢，OK |
| itemdb.china.txt | 8,593,625（去空格美化版） | 8,318,512 | 8,318,167 | pack 赢，OK |
| serverlist.xml（幽幽洛奇品牌） | 964 | 940（洛奇） | 940 | pack 赢，OK |
| urls.xml | **已修为 116,220（1.5.57）** | 116,220 | 6,018（精简版） | 一致 |
| skillleveldescription.china.txt | 3,602,560 | 3,602,560 | 3,602,560 | 全一致 |

### 遗留
- pack 缺 30 个语言表，靠 data 兜底 + 启动器下发（清单 156 条 `data/local/*`）。
  若 data 被清空会显示 `_LT[...]` 原始代码。
- `package` 目录 20+ 个 433 MB `.bak`（约 9 GB）+ `470_SQ.pack.bad_1534` 坏包，可择机清理。
"""

with io.open(r'D:\g20s2\docs\G20魔改知识档案.md', 'a', encoding='utf-8') as f:
    f.write(arch)
print('档案 ## 220 已追加')
