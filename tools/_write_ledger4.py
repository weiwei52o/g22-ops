# -*- coding: utf-8 -*-
import io

DOC = """
## 216. 客户端 pack 与服务端 data/db 的口径差异审计（2026-12-06，CONFIRMED 静态）

- 起因：签到那次发现 `newattendance2017desc.xml` 服务端 MaxDay=29、客户端 35，两边不是一回事。顺手做全量比对。
- 方法与工具：`D:\\g22\\_tools\\_audit_db_diff.py` —— 走 470_SQ.pack 索引取 `db/*` 全部条目的 usize，再递归 `GameServer64_ch1\\data\\db` 取文件长度，按小写相对路径配对比较。完整报告落在 `D:\\g22\\_tools\\_audit_db_diff.txt`。抽验条目数用 `_audit_tags.py`。
- 总量：客户端 pack 内 db 条目 3029 个，服务端 data/db 文件 12126 个；同名 2030 个 —— 其中 1899 个**大小完全一致**，131 个大小不同；仅客户端有 999 个，仅服务端有 10096 个（大量 quest/script 客户端本就不需要）。
- 三类差异，只有第三类是真隐患：
  1. **客户端全量 vs 服务端精简（正常）**：itemdb.xml（客户端 91.8MB / 服务端 44.1MB）、race.xml、optionset.xml、cutscene、EquipmentCollecting、smartcontents_china.xml、urls.xml。官方客户端带完整表，服务端只加载运行时需要的，不影响玩家。
  2. **已确认无问题的（别再重复查）**：
     - urls.xml：客户端 548 条 URL 里只有 28 条非 rd 域名（官方 CDN/广告），HomePage / ShopMainPage / ShopCashShopPage / CreateAccountPage / GuildListPage / ErinnOnQueryPage 全部指向 rd.343499.xyz。
     - banquet.xml：客户端那份整段是注释模板，实际宴会配置为空；服务端 5,758 B 也是关的，两边一致。
     - layout2/event/eventpopupbuttonlistview.xml：服务端 14,330 B 用 `<!-- [G22 2026-12-04 关闭签到活动入口]` 注释法留着原文，客户端 11,574 B 是直接删；XML 解析均合法，效果一致（都关了）。客户端 pack 的 layout 才是生效源，服务端这份不下发覆盖。
     - smartcontenttodaycontents_china.xml：服务端 11 条全部 active="false"，与客户端一致。
  3. **服务端比客户端"新" —— 真隐患**：G22 服务端数据版本高于客户端 pack 底子，同名表服务端多出 10~20% 条目，客户端不认识：
     | 表 | 客户端 | 服务端 | 差 |
     |---|---|---|---|
     | pet/petracedesc.xml（宠物种族） | 561 | 656 | +95 只 |
     | pet/petskilltable.xml（宠物技能） | 6580 Skill / 561 Pet | 7616 / 656 | +1036 技能 |
     | pet/petgenerationtable.xml | 3081 | 3141 | +60 |
     | collectingform.xml（采集物） | 185 | 205 | +20 |
     | ItemMetalAblilitytable.xml（金属属性） | 648 | 732 | +84 |
     | CompensationTable.xml（补偿表） | 87 | 89 | +2 |
     表现：玩家碰到这些"多出来"的宠物/采集物/道具时，客户端没有对应描述，会显示名字空白、图标缺失、技能说明为空或数值面板不全。属可容忍的美术/描述瑕疵，不影响服务端逻辑。
- 要补的做法：把服务端这几张表压进客户端 470_SQ.pack（体积会涨，宠物表 1.9MB、种族 528KB 等），走等长补丁 + 版本提档；不补就接受描述缺失。
"""

with io.open(r"D:\g20s2\docs\G20魔改知识档案.md", "a", encoding="utf-8", newline="\n") as f:
    f.write(DOC)
with io.open(r"D:\g20s2\docs\G20魔改知识档案.md", "r", encoding="utf-8") as f:
    print("档案长度:", len(f.read()))
