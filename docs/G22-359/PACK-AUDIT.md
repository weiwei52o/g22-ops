# G22-359 附：五包逐包审计明细

> 数据来源：`pack_index.py` 只读解析各 pack 目录区（布局：`flag + name + ITEM_INFO(24B) + 3×FILETIME + unknown(16B)`，下一条起点 = info 起点 + 64）。原始导出 CSV 在 `D:\G22_CENTER\07_Deploy\G22-359\_index\`，汇总见同目录 `pack-audit.csv`。

## 1. 逐包统计

| pack | 条目 | .us 合计 | .cs 合计 | 包大小 | 重同步次数（解析噪音） |
| --- | --- | --- | --- | --- | --- |
| `470_SQ.pack` | 8,346 | 2,567.9 MB | 400.2 MB | 433,536,262 B | 5,877 |
| `gfx1_SQ.pack` | 64,808 | 8,060.7 MB | 3,492.6 MB | 3,676,964,215 B | 503 |
| `gfx2_SQ.pack` | 43,728 | 4,098.4 MB | 1,327.6 MB | 1,397,780,876 B | 1,195 |
| `material1_SQ.pack` | 18,658 | 1,688.0 MB | 735.7 MB | 773,728,445 B | 32 |
| `pack20250523.pack1` | 25 | 16.9 MB | 3.9 MB | 18,633,219 B | 461 |

> "重同步次数"是扫描器在目录区遇到无法识别字节时的回退计数，`material1` 为 32（最干净）、`470` 最高（8 千余，官方包目录区本身存在可读性噪音）。条目数仍与 G22-247 的 8,398 / 64,812 / 43,739 / 18,658 / 28 同量级（差异来自扫描器版本与收尾条带，不影响"五个包各自必要"的判定）。

## 2. 更详细的类型分布

- **470_SQ.pack**：xml 3,530（`db\npc` 593 / `db\layout*` / `db\ai`）、`.area` 2,777、`.wav` 1,212、`.rgn` 504、`.txt` 162（其中 132 张 `*.china.txt` 汉化表）、`.raw` 101。功能等于"世界布局 + 区域 + 脚本 db + 音效 + 本地化表"。
- **gfx1_SQ.pack**：`.pmg` 32,176、`.ani` 21,649、`.dds` 4,111、`.xml` 2,902、`.mov` 2,323、`.frm` 1,095。模型/动画/过场。
- **gfx2_SQ.pack**：`.dds` 20,123、`.pmg` 11,064、`.set` 9,748（`gfx\scene` 9,697）、`.xml` 2,609、`.jpg` 91、`.raw` 39。贴图/场景 set/UI 图。
- **material1_SQ.pack**：`.dds` 17,670（`material\` 材质贴图）、`.xml` 982（`material\_define\` 材质定义）、`.psd` 2、`.png` 2、`.cur` 1、`.db` 1。
- **pack20250523.pack1**：`.xml` 17（`db\Race.xml` 25.4 MB、`db\NPC.xml` 4.3 MB、`db\urls.xml`、`db\layout2\smartcontent\*`、`features.xml.compiled`）、`.txt` 6（含 `local\ItemDB.china.txt`）、`.jpg` 1（`gfx\image\etc\china\202401_smart.jpg`）。

## 3. 跨包同路径（21 条，全部为官方补丁覆盖设计）

见 `cross-pack-collisions.csv`。分组：

| 持有者 | 条数 | 说明 |
| --- | --- | --- |
| `470_SQ.pack` + `pack20250523.pack1` | 20 | smartcontent 家族、`db\fieldquestclient.xml`、`db\newattendance2017desc.xml`、`local\code\client.china.txt`、`local\code\interface.china.txt`、`local\xml\faction.china.txt`、`local\xml\fieldquestclient.china.txt`、`local\xml\itemdb.china.txt` 等 |
| `gfx2_SQ.pack` + `pack20250523.pack1` | 1 | `gfx\image\etc\china\202401_smart.jpg` |

加载序（G22-247 实测反证）：`470 → gfx1 → gfx2 → material1 → pack20250523`，后加载者胜出。因此这 21 条**必须**由 `pack20250523.pack1` 提供，删它会静默回退到 470/gfx2 的旧版本。

## 4. "可删性"判定矩阵

| 判据 | 470 | gfx1 | gfx2 | material1 | pack20250523 |
| --- | --- | --- | --- | --- | --- |
| 在 `files.txt` 受管集合内 | 是 | 是 | 是 | 是 | 是 |
| 被其他包 100% 覆盖 | 否（覆盖 20 条 / 8,346） | 否 | 否（1/43,728） | 否 | 否 |
| 含唯一资源 | 是（area/rgn/wav/汉化表） | 是（pmg/ani/mov） | 是（set/UI 图） | 是（材质定义+贴图） | 是（21 条官方补丁 + features） |
| 存在同名隔离备份可回滚 | 有（g247：12-15、skill025 两版） | 有（g247：shining 实验版） | 无 | 无 | 有（本轮 + g247） |
| 删后客户端能否启动 | 不能 | 不能 | 不能 | 缺材质 | 能启动但汉化/补丁层回退 |
| **结论** | 保留 | 保留 | 保留 | 保留 | 保留 |
