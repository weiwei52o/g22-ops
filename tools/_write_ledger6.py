# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-011 ｜ 用"未引用空档"安置剩余 2 张表，发版 1.5.56（包大小不变）
- 时间：2026-12-06 15:20
- 背景：1.5.55 只补进 4 张，petskilltable（差 3,017）、collectingform（差 320）放弃。用户要求不留瑕疵，即便重下 400MB 也接受。实测不必重下。
- 关键发现：pack 的"槽位"只是打包器的概念，客户端只读 (off, csize)。所以可以把新数据放进**任何未被任何条目引用的字节区间**，不要求紧邻原槽位。
- 空档扫描（新脚本 _tools/_find_free.py）：全包 8411 个有效条目，最大空档 3,866,944 B，位于 db\\pet\\petracedesc.xml 结束处（off 426,071,374 ~ 429,938,318，后面是 local\\xml\\itemdb.china.txt）。该区间零字节占比仅 0.4%，确认是垃圾数据不是有效内容。
- 执行（新脚本 _tools/place_pack_free.py，带重叠冲突校验）：
  | 表 | 新 off | 新 csize | 新 usize | 原 csize | 复核 |
  |---|---|---|---|---|---|
  | db\\pet\\petskilltable.xml | 426,071,374 | 66,884 | 3,970,328 | 62,710 | 解出一致 |
  | db\\collectingform.xml | 426,138,258 | 12,780 | 282,234 | 12,389 | 解出一致 |
  两条都用服务端原始文件（不瘦身），内容最完整。
- **pack 大小恒定 433,534,938 B**，新 SHA256 1961D77C8C31466EBF0BC7C6DB3E222EDA196A6664677D6D6D74E23A2535560B
- **增量代价实测**：chunks 414 行重新生成，逐块比对只有 2 块变化（块 0 = 索引区，块 426,770,432 = 407MB 处的数据块），客户端实际只需拉约 2MB，不是 400MB。
- 发版：两处 updates 同步新 SHA；三通道 files.txt 470 行等长换 sha（179,302 B 不变，size 字段本来就相同）；version.txt 1.5.56；三通道签名 self-verify True。
- 线上：version.txt 返回 1.5.56；本地 470 行 sha 已是 1961d77c…；chunks SHA AC1C14CA80E9C078。
- 空档剩余：3,800,060 B 仍可用（下次改表还能用这块）。**约束：petracedesc 以后若需原地扩写，会覆盖这两个表的数据，必须重新安置。**
- 备份：470_SQ.pack.bak_freepack_20261206（433,534,938 B）；三通道 files.txt/.sig/version.txt 各有 .bak_freepack_20261206；chunks 有 .bak_freepack_20261206。
- 至此 6 张差异表全部补齐，pack 内 db 口径与服务端一致。
"""

DOC = """
## 218. 用"未引用空档"给 pack 加内容（1.5.56，2026-12-06）

- 承接 217 节：当时判断 petskilltable 和 collectingform 塞不进就放弃了，理由是"槽位后面紧贴"。**这个判断有个思维盲区**——pack 的槽位只是打包工具的概念，客户端读条目只看索引里的 `(off, csize, usize)`，从不检查"这块区域属于谁"。所以只要找到一段没有被任何条目覆盖的字节，就能把新数据写进去。
- **空档从哪来**：打包器删改条目时会留残渣，形成大片未引用区。本次实测最大一块 **3.87MB**，就在 `db/pet/petracedesc.xml` 结束处（off 426,071,374 ~ 429,938,318）。判断是否真是空档：看零字节占比（0.4%，说明是垃圾而非结构化数据），以及确认没有条目的 [off, off+csize) 落进去。
- **脚本**：`_tools/_find_free.py` 扫描全部空档按大小排序；`_tools/place_pack_free.py <pack> <内部路径> <新文件> <目标off>` 写入，内置重叠校验（任一有效条目与之相交就拒绝）+ 写后解出复核。
- **收益**：pack 大小一个字节都没变（433,534,938 B），所以 files.txt 的 size 字段不用改，只换 sha；chunks 逐块比对只变 2 块（索引块 + 407MB 数据块），客户端实际下载约 2MB。比"重排 + 全量下 400MB"好一个量级。
- **风险**：那块区域和 `petracedesc` 的槽位物理相邻。以后若要把 petracedesc 原地扩写，会踩掉塞进去的表，届时必须重新安置。已写进台账。
- **版本链**：DD011650 → 0ABCFB58（1.5.54 签到清零）→ EFD6271C（1.5.55 补 4 表）→ 1961D77C（1.5.56 补剩余 2 表，包大小不变）。
- **通用结论**：以后遇到"塞不进"，先跑 _find_free.py 找空档，别急着判定要重排。只有空档用完才轮到重排。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()))
