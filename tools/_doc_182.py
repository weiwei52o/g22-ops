# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"
entry = """

---

## 182. 1.5.47 把"雪花图标"直接置透明（不依赖来源定位的兜底手段）+ gfx1 大包流式补丁（2026-12-05）

**背景**：181 条判断"雪花 = 限量版活动按钮（GUI_shiningCoin_popup）"，据此注释了 `eventpopupbuttonlistview.xml` 三个 `<if>` 块并发 1.5.46，玩家实测**雪花仍在** —— 说明该按钮不是用这套布局画出来的（或客户端另有绘制路径）。

**换策略**：不再追"谁画的"，直接让这张图**画不出来**。把 `gfx\gui\gui_shiningcoin_popup.dds`（64×64，A8R8G8B8，无 mipmap，16,512 B）像素区 alpha 全置 0，格式与头字段一字不改。

- 生成：遍历 offset 128 起每 4 字节的 A 通道写 0（BGRA 排列，A 在 +3），输出仍是 16,512 B。
- 若雪花消失 → 确认是这张图，问题解决。
- 若仍显示 → 证明是另一张资源或引擎内置图集，届时改方向；本改动对该图唯一的另一处用途（已被 1.5.46 注释的限量版按钮）无副作用。

**gfx1 大包补丁（3.6 GB，不能整包读入内存）**：
- 新写流式脚本 `D:\\g22\\_tools\\_patch_shining1547.py`：只读头部 544 + idxSize 字节建索引 → 以 `r+b` 追加加密块到文件尾 → seek 回 `e["hp"]` 写 24 字节条目头 → seek 524 写新的数据区总长 → 再回读该条目解压比对 sha。
- 结果：条目 `off=2427370095 cs=5004 us=16512 seed=240822` → 新 `cs=4491 newOff=3667737143`，verify match；包 3,676,964,215 → 3,676,968,706 B。备份 `gfx1_SQ.pack.bak_shining_20261205_203931`。
- 注意：`_patch_smart1534v2.load()` 是整包 `f.read()`，对 GB 级包会吃满内存；大包必须用上面的流式写法。

**本机快速验证通道（重要经验）**：客户端 `data\\` 目录优先于 pack。把同名文件放到 `D:\\MabinogiPotato\\data\\gfx\\gui\\gui_shiningCoin_popup.dds`，**不更新启动器、不打包**，重开客户端即可看到效果。已放置该透明副本，用于本轮即时验证。以后调 UI 贴图/布局可先用这条通道试，确认后再打包。

**发布一致性（1.5.47）**：
- `gfx1_SQ.pack` = 3,676,968,706 B，sha256 `1d9760019d5aa06d7c5c4e47477fed2fd7ad1fe0c7fb447b67e37936cfcb86b2`（本地与 `_master\\updates\\package` 一致）。
- `gfx1_SQ.pack.chunks` 重算 3507 块 / 177 KB（未加 -Force，其余 67 个大文件按时间戳跳过）；客户端只需下包尾 + 索引区所在的两三个块，约 2 MB。
- `Launcher\\files.txt` gfx1 行改为新大小与新 sha（保留 `C`），备份 `files.txt.bak_1205_1547`；`files.txt.sig` 344 B，自验 + 启动器公钥双验 True，旧 sig 备份 `files.txt.sig.bak_1205_1547` 与 `.bak.20261205_204016`。
- `version.txt` 与 `D:\\MabinogiPotato\\version.dat` 均 1.5.47；site_selfcheck 13 项全 PASS。
- 470 包维持 1.5.46（含 181 条的 xml 注释），未再变动。

**回滚**：`gfx1_SQ.pack.bak_shining_20261205_203931` 覆盖回去 → 重算 chunks → files.txt 换回 `.bak_1205_1547` 里的 gfx1 行 → 重签名 → version 回 1.5.46；并删除 `D:\\MabinogiPotato\\data\\gfx\\gui\\gui_shiningCoin_popup.dds` 这个本机覆盖。
"""

with open(p, "r", encoding="utf-8") as f:
    old = f.read()
with open(p, "a", encoding="utf-8") as f:
    f.write(entry)
import os
print("before", len(old), "after", len(old) + len(entry), "bytes", os.path.getsize(p))
