# -*- coding: utf-8 -*-
p = r"D:\g20s2\docs\G20魔改知识档案.md"
txt = """
### 184. 定规：客户端更新"只走增量"（1.5.48 收尾）

玩家确认：1.5.48 后雪花图标消失，且这次是增量更新。据此把"增量优先"定为硬规则。

**规范文件**：`D:\\g22\\_tools\\发版规范_增量优先.md`（2412 B）

**铁律**：
1. 任何 `package/*.pack` 修改必须等长：文件总长、偏移 524 的数据区总长都不许变。
2. 做法：`newCs ≤ oldCs`，原地覆盖数据 + 只改条目头 `<seed,0,off,newCs,us,isc>`，禁止包尾追加。
3. 发版前必须过闸门。

**闸门脚本**：`D:\\g22\\_tools\\校验增量发布.ps1`
- 参数：`-OldManifest <上一版 files.txt> -NewManifest <本次 files.txt>`
- 对比所有 `package/*.pack` 的大小；有变化 → FAIL 并退出码 1，禁止发布。
- 已用 1.5.47→1.5.48 的历史数据实测：能正确报 `FAIL(大小变化 -4491 B)`；同版对比报 PASS。

**边界**：若 `newCs > oldCs`（内容实在变大），只能先尝试更强的压缩（DDS 换 DXT5/缩小尺寸、xml 去空白），仍不行才允许一次全量且必须提前公告。

**备份**：`files.txt.bak_1205_1548`、`files.txt.sig.bak_1205_1548`、`version.txt.bak_1205_1548`。

"""
with open(p, "a", encoding="utf-8", newline="\n") as f:
    f.write(txt)
import os
print("档案已追加，当前大小", os.path.getsize(p))
