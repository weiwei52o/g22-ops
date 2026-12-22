# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-010 ｜ 补齐 4 张"服务端新、客户端旧"的表并发版 1.5.55
- 时间：2026-12-06 15:06
- 修改原因 / 背景：CHG 之前审计出 131 个同名但大小不同的 db 文件，其中 6 张属"服务端数据比客户端 pack 新"，玩家遇到多出来的宠物/采集物/道具会显示名字空白、图标缺失。决定把能塞进既有槽位的补齐。
- 容量评估（_tools/_fit_check.py + _fit_slim.py + _fit_slim2.py）：
  | 表 | pack 槽位容量 | 原压缩 | 新内容压缩 | 结果 |
  |---|---|---|---|---|
  | db\\pet\\petracedesc.xml | 3,904,705 | 34,227 | 37,761 | 补 |
  | db\\pet\\petgenerationtable.xml | 47,971 | 12,734 | 12,950 | 补 |
  | db\\CompensationTable.xml | 2,490 | 2,490 | 2,333 | 补 |
  | db\\ItemMetalAblilitytable.xml | 6,786 | 6,786 | 5,393（瘦身版） | 补 |
  | db\\pet\\petskilltable.xml | 62,710 | 62,710 | 65,727（瘦身到底） | 放弃，差 3,017 B |
  | db\\collectingform.xml | 12,389 | 12,389 | 12,709（瘦身到底） | 放弃，差 320 B |
  瘦身手法：删 XML 注释、标签间空白换成无、多空格折叠、去换行；都不改变语义。
- 执行：4 次 patch_pack_slot2 原地补丁，全部"解出一致=True"，pack 大小恒定 433,534,938 B。
- pack 新 SHA256 EFD6271C557636D4EF1655966634563C2F94D089BF9201338FB553EC86364E8B（上一版 0ABCFB58…）
- 下发：wwwroot\\web\\updates\\package 与 _master\\updates\\package 均为新 SHA（两处实为同一份，复制时报 "cannot overwrite with itself" 属正常）；chunks 414 行 / 21,001 B，SHA 8F1600ED7835770ABB96…
- 三通道 files.txt 470 行等长换 sha，179,302 B 不变；version.txt 1.5.55；签名 sha Launcher 8a34a066…、dev/pub 6fe66335…，sig 344 B，self-verify True。
- 线上：version.txt 回 1.5.55；本地 files.txt 470 行已是 efd6271c…；chunks 用裸 code 测 403 属 token 过期（g22_dl 最后成功记账 14:57:18），玩家走启动器授权不受影响。
- 仍未解决：db\\pet\\petskilltable.xml（差 1,036 条宠物技能）与 db\\collectingform.xml（差 20 种采集物）因槽位无余量放不进；要补必须重排 pack（会导致启动器全量重下 413MB），暂不做。
- 备份：470_SQ.pack.bak_filltables_20261206（433,534,938 B）；三通道 files.txt/.sig/version.txt 各有 .bak_filltables_20261206。
"""

DOC = """
## 217. 补齐客户端 pack 里"服务端新、客户端旧"的表（1.5.55，2026-12-06）

- 承接 216 节的审计结论。能补的先补，补不进的记录在案，别反复试。
- **pack 槽位的硬约束**：patch_pack_slot2 的容量 = 「本条 off 到下一条 off」，不是整个 pack。`petskilltable.xml`（62,710）和 `collectingform.xml`（12,389）的容量恰好等于当前 csize，说明它们后面紧贴着下一个条目，一字节余量都没有 —— 想放大只能重排整个 pack，那会让启动器全量重下 413MB，违反"等长原地补丁"的规矩，所以不做。
- **本轮补进 4 张**（全部解出一致）：
  | 表 | 新 usize | 新 csize | 槽位 |
  |---|---|---|---|
  | db/pet/petracedesc.xml | 1,057,206 | 37,761 | 3,904,705 |
  | db/pet/petgenerationtable.xml | 423,290 | 12,950 | 47,971 |
  | db/CompensationTable.xml | 71,044 | 2,333 | 2,490 |
  | db/ItemMetalAblilitytable.xml | 107,402 | 5,393 | 6,786 |
- **瘦身三招**（只在塞不进时用，不改变 XML 语义）：删 `<!-- -->`、`>\\s+<` 折成 `><`、多空格折叠 + 去换行。petskilltable 靠这个只从 66,884 降到 65,727，说明瓶颈不是空白而是真实数据量。
- **pack 版本链**：DD011650（0.25 技能表）→ 0ABCFB58（签到清零，1.5.54）→ EFD6271C（补 4 表，1.5.55）。每次改完都要：同步两处 updates → gen_chunks（414 行）→ 三通道 files.txt 等长换 sha → version.txt 提一档 → 签名 → 用 version.txt 和 files.txt 470 行做线上核对。
- **别拿裸授权码测 chunks 当成功率**：dl.ashx 的 code 带时效，过了窗口一律 403（日志能看到请求但 g22_dl 不记账）。判断是否成功要看 `dbo.g22_dl` 的 last_time 有没有往前走，或者看 dm 日志里紧随其后的玩家请求。
- **待办**：petskilltable（+1,036 条技能）、collectingform（+20 种采集物）仍缺；玩家遇到时会看到技能说明空、采集物无名。属可容忍瑕疵。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()))
