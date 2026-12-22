# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-009 ｜ 客户端 470_SQ.pack 签到配置清零并发版 1.5.54
- 时间：2026-12-06 14:57
- 修改原因 / 背景：玩家截图确认弹出的是游戏内 2017 出勤簿面板（左侧 35 格日历第1天已打勾、右侧点数商城 5000P/400P/150P/50P、底部奖励目标 10/100）。服务端已按 CHG-20261206-008 断开（MaxDay=0 / TotalDay=0），本轮把客户端 pack 内同源数据一并清零，避免服务端万一仍下发时面板仍有内容。
- 客户端勘察结论（pack 内 db 目录）：签到相关共 4 处 ——
  1. db\\attendance.xml（usize 58,224，70 个 AttendanceSet，TotalDay 有 20/25/27/28/30 多档）
  2. db\\newattendance2017desc.xml（usize 10,882，MaxDay=35，即截图 35 格的真正数据源；服务端那份是 MaxDay=29 的旧版）
  3. db\\layout2\\event\\attendanceview.xml（440x500，宾果签到视图，引用 GUI_bingo_num_event01.dds / gui_bingojp_atten.dds，与本问题无关，未动）
  4. db\\layout2\\newattendance2017\\{view,dayframe,itemframe}.xml（面板 UI，未动）
  入口按钮 db\\layout2\\event\\eventpopupbuttonlistview.xml 已在 CHG-20261205-001 删净（本轮复核：含 NewAttendance2017=False、含「签到」=False）。
- 修改方法（等长原地补丁，patch_pack_slot2.py）：
  1. db\\attendance.xml：36 个 TotalDay="数字" 全部改 0，58,224 -> 58,152 B，压缩 3,143 -> 2,809 B（槽位容量 3,143）
  2. db\\newattendance2017desc.xml：MaxDay="35" -> MaxDay="0"，10,882 -> 10,880 B，压缩 1,389 -> 1,371 B（槽位容量 1,389）
  3. pack 文件大小恒定 433,534,938 B；新 SHA256 0ABCFB58AF16AE21921B55B639DDDCB49027AAF2B1A81FD6741C17F166F0796A（旧 DD011650…）
  4. 备份 D:\\MabinogiPotato\\package\\470_SQ.pack.bak_signoff_20261206
- 下发链路：
  - wwwroot\\web\\updates\\package\\470_SQ.pack 与 _master\\updates\\package\\470_SQ.pack 均同步为新 SHA
  - .chunks 重新生成 414 行 / 21,001 B，首块 md5 0 1048576 87a51d0d8b7ccc0319ca9a6918997c7f；两处 SHA 均为 60FFB2A6CDB472E2…
  - 三通道 files.txt 470 行 sha 等长替换为 0abcfb58…，文件仍 179,302 B
  - version.txt 1.5.53 -> 1.5.54（三通道）
  - 签名：Launcher sha 8d1b2def… / dev+pub sha 10f0bd71…，sig 344 B，self-verify True、launcher-pubkey True
- 线上验证：dl.ashx 返回 version.txt = 1.5.54；updates/package/470_SQ.pack.chunks 200 且 414 行；三处 pack SHA 一致。整包 URL 403 属正常（网关只放行 chunks，客户端日志确认只拉 chunks）。
- 注意：改包时客户端 ClientD（PID 14100，13:47 启动）仍在运行，pack 索引已被改写，本次会话可能读到不一致的分块，需重开客户端。
"""

DOC = """
## 215. 客户端 pack 里的签到数据也清掉（1.5.54，2026-12-06）

- 客户端 db 目录签到相关一共 4 处，别再重复找：
  1. db/attendance.xml —— 70 个 AttendanceSet，TotalDay 20/25/27/28/30 多档（老签到表）
  2. db/newattendance2017desc.xml —— **MaxDay=35**，这才是玩家截图那个 35 格面板的真数据源（服务端同名文件是 MaxDay=29 的旧版，两边不一致）
  3. db/layout2/event/attendanceview.xml —— 440x500 宾果签到视图（GUI_bingo_num_event01.dds），与 2017 出勤无关
  4. db/layout2/newattendance2017/{view,dayframe,itemframe}.xml —— 面板 UI 本体
- 入口按钮 db/layout2/event/eventpopupbuttonlistview.xml 在 CHG-20261205-001 已删净（复核查过：含 NewAttendance2017=False、含「签到」=False），所以"按钮关了还弹"的答案就是：弹窗由服务端下发，与客户端按钮无关。
- 本轮清零（CHG-20261206-009）：attendance.xml 36 处 TotalDay -> 0；newattendance2017desc.xml MaxDay 35 -> 0。都用 patch_pack_slot2.py 原地补丁，pack 大小恒定 433,534,938 B。
- pack 新 SHA256 0ABCFB58AF16AE21921B55B639DDDCB49027AAF2B1A81FD6741C17F166F0796A；chunks 414 行、SHA 60FFB2A6…；三通道 version.txt 1.5.54，签名自验通过。
- 两个坑：① db/newattendance2017desc.xml 服务端与客户端 MaxDay 不一致（29 vs 35），改一处不算改完；② 客户端 ClientD 运行中改 pack 会让当前会话读到新旧混合的索引，必须重开客户端，别把异常当成改动没生效。
- 网关行为备忘：dl.ashx 对整包 URL 一律 403，只放行 `updates/package/*.pack.chunks` 与 `Launcher/*`；客户端日志里从来只请求 chunks，所以整包 403 不是故障。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()))
