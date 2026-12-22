# -*- coding: utf-8 -*-
import io

p = r"D:\g20s2\docs\G20魔改知识档案.md"
entry = """

---

## 180. 1.5.45 移除客户端"活动小弹窗（Event Mini Popup）"—— 画面左侧雪花图标与空白窗口的真因（2026-12-05）

**现象**：玩家报告"签到活动都关了，为什么雪花那个按钮没关"。画面左侧有一个蓝色气泡按钮，图标是雪花；点开后弹出一个空白大窗，左上角有放大镜与"…"（内嵌浏览器工具条）。窗口关不掉、每次进游戏都在。

**诊断链（全部为实测，非推测）**：
1. 放大截图 4 倍确认：上方蓝色长条是带"−"最小化按钮的窄窗，下方是圆角+小尾巴的图标气泡 —— 即"窗口最小化后的图标气泡"，字符串表对应控件 `pli_windowballoon`（"{0}的\\n"）。
2. 扫 `470_SQ.pack` 全部 xml：`EventMiniPopUp` 只出现在 `db\\urls.xml` 一处，**没有任何布局文件**，说明该窗口是引擎内置的内嵌浏览器窗口，只由 URL 驱动。
3. 客户端 `data\\db\\urls.xml` 第 6 行（单行 Url 节点）：`EventMiniPopUpPage="http://rd.343499.xyz:18085/c3/common/GameBannerImage.asp"`；包内版本同一属性值为无端口写法 `http://rd.343499.xyz/c3/common/GameBannerImage.asp`。
4. 站点核对：`_newshop\\server\\wwwroot\\web` 下**没有 c3 目录、没有 GameBannerImage.asp**，所以窗口打开是空白；气泡图标就是它最小化后的残留。
5. 与签到无关：签到入口是 `db\\Layout2\\event\\eventpopupbuttonlistview.xml` 里的 `new_attendance_2017_event` 按钮（12-04 已注释关闭），属游戏内 UI；本项是网页弹窗，两套系统互不影响 —— 这就是"签关卡了它照样弹"的原因。

**处置**：删除 `EventMiniPopUpPage` 属性（不是改指向空页，删属性客户端才不建窗）。
- 本地覆盖文件：`D:\\MabinogiPotato\\data\\db\\urls.xml`（UTF-16LE，116376 → 116220 B），备份 `urls.xml.bak_1205_minipop`。
- 包内条目：补丁脚本 `D:\\g22\\_tools\\_patch_urls1545.py`（复用 `_patch_smart1534v2.py` 的 zlib + MT19937 XOR 算法），源文件 `D:\\g22\\_tools\\_smartcontent\\_cur4\\new_urls_1545.xml`（99346 B）。做法是在包尾追加新数据块并改索引头，旧块保留 —— 包体因此增大 2393 B。

**发布一致性（1.5.45）**：
- `D:\\MabinogiPotato\\package\\470_SQ.pack` = 433,533,707 B，sha256 `e3de2dc46d3ac7517317d435cd2b1f6db2250f120a885ba26058ef3e74a6766d`（与 `_master\\updates\\package` 副本一致）。
- `470_SQ.pack.chunks` 重算 414 块 / 20.5KB（未加 -Force，其余 67 个大文件自动跳过）。
- `Launcher\\files.txt`（179,302 B）470 行已更新，备份 `files.txt.bak_1205_1545`；`files.txt.sig` 344 B（自验 + 启动器公钥双验通过）。
- `version.txt` 与本地 `version.dat` 均 1.5.45；site_selfcheck 13 项全 PASS。
- 保留校验：1.5.44 的三项 smartcontent 条目哈希逐一比对一致，未被本次改动破坏。

**结论/禁止事项**：
- 画面左侧"气泡图标"= 窗口最小化残留，不等于活动开关；排查时先看 urls.xml 的外链项，而不是活动按钮列表。
- 凡是 urls.xml 里指向 rd.343499.xyz 但我们站点没有的页面，都会表现成"空白窗口 + 关不掉的图标"，要按缺失页面处理。
- 删 `EventMiniPopUpPage` 后不需要重启服务器；客户端下次启动读取 urls.xml 即生效。
"""

with io.open(p, "a", encoding="utf-8", newline="") as f:
    f.write(entry)
print("appended, size=", len(open(p, "rb").read()))
