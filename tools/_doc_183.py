# -*- coding: utf-8 -*-
import io, time
p = r"D:\g20s2\docs\G20魔改知识档案.md"
txt = """
### 183. 1.5.48：更新走整包下载的根因与"等长补丁"规范

**现象**：1.5.47 发布后，启动器显示 `更新 1618/1638 gfx1_SQ.pack (重试2) 1616.76 MB / 3506.63 MB`，在下 3.5GB 整包。

**根因**：1.5.47 改 `gui_shiningcoin_popup.dds` 用的是"包尾追加新数据块 + 改索引"，导致 `gfx1_SQ.pack` 从 3,676,964,215 B 涨到 3,676,968,706 B（+4491 B）。启动器 `PackUpdateCore` 里：
```
bool flag6 = item2.Length > 3 && item2[3] == "C" && File.Exists(text4) && !flag2;
num5 = flag6 ? DownloadToChunked(...) : DownloadTo(...)
```
`flag6` 为真才走块增量；`DownloadToChunked` 拉 `.chunks` 后调 `ApplyChunks`，其前置条件是**本地文件大小等于清单大小**。1.5.47 清单大小是 3,676,968,706，用户本地仍是 3,676,964,215，大小不符 → `ApplyChunks` 失败 → `DownloadToChunked` 返回 -1 → 回退 `DownloadTo` 整包下载。

**修复（1.5.48）**：改"等长原地补丁"——新数据 cs=4491 ≤ 旧 cs=5004，直接 `seek(dataStart+off)` 原地覆盖、只改条目头 `<seed,0,off,4491,16512,1>`，**不动 524 数据区总长、不动文件长度**。文件大小保持 3,676,964,215，内容与 sha 变化，客户端与清单大小一致 → 走块增量，只下 1~2 个 1MB 块。

**发布数据**：
- `gfx1_SQ.pack` 3,676,964,215 B / sha256 `eb58f83d5acc2959ceb407a91135a5ed068eec0e31aa379cb511b43f0d448d6a`
- `gfx1_SQ.pack.chunks` 3507 块 / 181,297 B（重算）
- `files.txt` 179,302 B，gfx1 行 = `package/gfx1_SQ.pack|3676964215|eb58f83d…8d6a|C`
- `files.txt.sig` 344 B（自验 True / 启动器公钥 True）
- `version.txt` = 1.5.48，`D:\\MabinogiPotato\\version.dat` = 1.5.48
- `site_selfcheck.ps1` 13 项全 PASS

**硬规范**：以后所有 pack 包补丁**必须等长**（新条目 cs ≤ 旧 cs，原地覆盖 + 只改条目头），否则每次改动都触发全量下载。禁止再"包尾追加"。

**工具**：`_patch_shining1548_eqsize.py`（等长补丁）、`_mkchunks1548.py`（chunks 重算）、`_sha_gfx1548.py`（sha）。
**备份**：`gfx1_SQ.pack.bak_shining_20261205_203931`、`files.txt.bak_1205_1548`、`files.txt.sig.bak_1205_1548`、`version.txt.bak_1205_1548`。

"""
with open(p, "a", encoding="utf-8", newline="\n") as f:
    f.write(txt)
import os
print("档案已追加，当前大小", os.path.getsize(p))
