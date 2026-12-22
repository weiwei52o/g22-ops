# -*- coding: utf-8 -*-
import io, os
p = r'D:\g20s2\docs\G20魔改知识档案.md'
txt = """

---

## TOOL-20261215-039 itemdb 修复后首次开服验证 + NPC 表重复条目排查

**开服验证（00:10 左右 `00_一键启动全部.bat`）**
- 两个 GameServer 初期都是 44MB 停留（正常，冷启动慢），约 6 分钟后 CH1 冲到 3.68GB、house 3.64GB，端口 21020/11022、11031/11033 全部监听，3 个 ClientD 起（1.37/1.35/1.51GB），前置 8002/8379/13001/15001/21000 全在。
- `Log\\Error\\20261215.txt` **空**；`Log20261215.cri` 只有两条历史无害的 `File load failed: puzzle_20190901_Anniversary.mint / comDamage.mint`。
- 结论：**改过 itemdb 后能正常加载**，8 件物品的新定义没有引起解析问题。
- 现在 `GameServer64_ch1` 与 `GameServer64_house` 的 itemdb 完全一致：44,076,995 B，sha256 前 16 位 `94B0E7FCA750C887`。

**NPC 表重复条目排查（结论：都不是 bug，不动）**
- `NpcInfo.xml`（UTF-16，3,957 个 NpcInfo）：ID 1145 出现 2 次，是 `__locale="!usa"` / `__locale="usa"` 的官方本地化双份写法；ID 7224 出现 5 次，是 G22 把"米莉"灵魂图腾按年份复用同一 ID（GeneralName=soultotem2024…2028，Town=Variable），脚本按 GeneralName 取，不冲突。
- `NPC.xml` / `NPCScriptLink_KOR.xml` 用 `ID=` 抓不到条目（格式不同），未发现重复。
"""
with io.open(p, 'a', encoding='utf-8', newline='') as f:
    f.write(txt)
print('ok', os.path.getsize(p))