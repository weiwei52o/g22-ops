# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-008 ｜ 关掉游戏内官方签到面板（2017 出勤簿 UI + 30 天签到表）
- 时间：2026-12-06 15:05
- 修改原因 / 背景：玩家截图确认弹出的是游戏内官方签到面板（710x436 金框，左 35 格日历「第1天」已打勾、右「点数商城」自选湮灭武器合金箱 5000P / 传说鉴定工具(活动) 400P / 稀有鉴定工具(活动) 150P / 转生秘药(活动) 50P，底部「奖励目标 10/100、累计时间 00:00:00、获得印章」）。客户端入口按钮早在 CHG-20261205-001 已从 eventpopupbuttonlistview.xml 删除（本轮复核 pack：含 NewAttendance2017=False、含「签到」=False），因此弹窗是服务端事件 CEventNewAttendance2017 主动下发的，必须从服务端配置关闭。
- 数据源判定：面板 5 列 x 7 行 = 35 格、仅前 30 天有效，与 Attendance.xml 的 ColCount=5 / TotalDay=30 对齐；NewAttendance2017Desc.xml 是 29 天版本，只提供点数规则。
- 修改文件及位置：
  1. NewAttendance2017Desc.xml x4 目录（GameServer64_ch1 / GameServer64_house / NpcClient_ch1 / NpcClient_house）：AttendanceInfo 的 MaxDay="29" 改 MaxDay="0"。
  2. Attendance.xml x2 目录（GameServer64_ch1 / GameServer64_house，NpcClient 无此文件）：TotalDay="30" 全部 21 处改 TotalDay="0"。
  3. 备份：各文件旁 .bak_signoff_20261206（Attendance.xml 58,224 B、NewAttendance2017Desc.xml 8,298 B）。
- 修改后状态：
  - NewAttendance2017Desc.xml 8,296 B / 244D9EA427D6CA7E（四份一致）
  - Attendance.xml 58,182 B / 57FF77C32F5C6C32（两份一致）
  - ElementTree.parse 全部通过
- 生效条件：重启 GameServer ch1 / house 四进程，玩家重新登录。
- 回滚：用 .bak_signoff_20261206 覆盖回原名（Attendance.xml 用 58,224 B 版本）。
- 风险提示：Attendance.xml 头部原有 DO NOT EDIT 注释；TotalDay=0 意为无签到日，若服务端启动异常立即回滚。客户端 pack 内 db/attendance.xml、db/newattendance2017desc.xml 未动（本轮只从服务端断供），若重启后仍弹再走 pack 等长补丁发版。
"""

DOC = """
## 214. 关掉游戏内官方签到面板（2017 出勤簿 + 30 天签到表，2026-12-06）

- 现象定位：玩家看到的签到窗是游戏内官方面板 newattendance2017view.xml（710x436 金框）：左侧 5 列 x 7 行 = 35 格日历、右侧点数商城、底部奖励目标/累计时间/获得印章。**不是网页签到页**（网页那个带放大镜和省略号工具条，见 213 节另一条线）。
- 为什么按钮删了还弹：入口按钮确实已在 CHG-20261205-001 删净（pack 内 eventpopupbuttonlistview.xml 含 NewAttendance2017=False、含「签到」=False），所以弹窗不是玩家点的，而是服务端事件 CEventNewAttendance2017 在登录时主动下发。关按钮关不掉它。
- 数据源：面板 35 格但只有前 30 天有效 → 对齐 Attendance.xml 的 ColCount=5 / TotalDay=30（三个 AttendanceSet，共 21 处 TotalDay="30"）；NewAttendance2017Desc.xml（MaxDay=29）只提供每日点数与累计奖励规则。
- 关法（CHG-20261206-008）：
  1. NewAttendance2017Desc.xml 四份目录 MaxDay 29 -> 0。
  2. Attendance.xml 两份目录（ch1 / house，NpcClient 目录本就没有该文件）TotalDay 30 -> 0，共 21 处。
  3. 全部先备份 .bak_signoff_20261206，改后 ElementTree 校验通过。
- 生效条件：重启 GameServer ch1 + house 四进程并重登。若仍弹，说明客户端 pack 内 db/attendance.xml 自带配置也会触发，需要走 470_SQ.pack 等长补丁 + 版本提档（下一版 1.5.54）。
- 与另两套的分界：attendance_event_2014（顶部滚动横幅，见 213 节，NPC.xml use=false 已关）、2017 出勤（本节）、youyou 网页签到（smartgameinfoview.xml 里 URL 指向，未动）。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()))
