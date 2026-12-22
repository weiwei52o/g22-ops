# -*- coding: utf-8 -*-
import io

CHG = """
### CHG-20261206-007 ｜ 关掉顶部滚动「签到活动正在进行中」横幅
- 时间：2026-12-06 14:47
- 修改原因 / 背景：玩家实机截图显示敦巴伦顶部仍滚动「签到活动正在进行中。」，为爱琳签到事件 attendance_event_2014 的 progress_msg(_LT[xml.basiceventlist.814]) 广播，与已删除的客户端签到按钮（CHG-20261205-001）是两套系统。
- 修改文件及位置：
  1. NPC.xml ×4 频道目录（GameServer64_ch1 / GameServer64_house / NpcClient_ch1 / NpcClient_house）：npcgroup name="caravanjoe_DailyLoginEvent2014" 的 use="true" 改 use="false"，仅此一处，assert count==1。
  2. BasicEventList.xml ×2（ch1 / house）：Event name="attendance_event_2014" 原 start_msg=_LT[xml.basiceventlist.807] / progress_msg=_LT[xml.basiceventlist.814] / end_msg=_LT[xml.basiceventlist.821]，三条全部置空。
- 修改方法：Python 按 UTF-16LE 读、字符串精确替换、写回；每份均先 copy2 备份为 .bak_signoff_20261206；改后 ElementTree.parse 全部通过。
- 修改后状态：
  - ch1 NPC.xml 4,189,544 B / 92FDF13E5D0F76AF；house NPC.xml 4,193,468 B / 917AD20A7EB6481A
  - NpcClient_ch1、NpcClient_house NPC.xml 均 4,193,472 B / 8AFFBF703FD9FFA7
  - ch1+house BasicEventList.xml 均 201,234 B / 5512AF81FE63BCB9（原 201,396 B）
- 生效条件：重启 GameServer ch1 / house 四进程，玩家重新登录。
- 回滚：用各目录 .bak_signoff_20261206 覆盖回原名。
- 待观察：「偶尔弹出签到窗口」未动。候选两源：(a) 游戏内 2017 出勤簿 newattendance2017view.xml（710x436 金框，服务端 CEventNewAttendance2017 由 data/db/NewAttendance2017Desc.xml MaxDay=29 驱动）；(b) 网页签到页，pack 内 db/layout2/smartcontent/smartgameinfoview.xml 存有 URL http://rd.343499.xyz:18085/youyou/（CHG-20261205-020 做的签到页入口）。需玩家确认弹的是哪一种。
"""

DOC = """
## 213. 顶部滚动「签到活动正在进行中」横幅怎么掐（2026-12-06，CONFIRMED 文件层 / 待重启实机）

- 现象：客户端签到按钮早在 CHG-20261205-001 就从 eventpopupbuttonlistview.xml 删干净了（本轮复核 pack 内该文件：含 NewAttendance2017 = False、含「签到」= False），但游戏顶部仍滚动「签到活动正在进行中。」，说明这是另一套系统——爱琳签到事件 attendance_event_2014。
- 链路：data/db/BasicEventList.xml 的 Event name="attendance_event_2014" progress_msg=_LT[xml.basiceventlist.814]（814 = 爱琳签到活动正在进行中）→ 由 data/db/NPC.xml 的 npcgroup name="caravanjoe_DailyLoginEvent2014" use="true" event="attendance_event_2014" 激活 → 服务端按事件态广播进度文案，客户端顶部滚动。
- 关法（本轮已执行 CHG-20261206-007）：
  1. 四个频道目录的 NPC.xml 把该组 use="true" 改 use="false"（ch1 / house / NpcClient_ch1 / NpcClient_house，各目录文件大小本就不同，不可互相覆盖）。
  2. ch1 与 house 的 BasicEventList.xml 把该 Event 三条 msg 全置空（双保险，防事件仍被脚本激活时弹空文案）。
- 注意：attendance_event_2014 与 2017 出勤（NewAttendance2017Desc.xml MaxDay=29）、自研网页签到（youyou/sign.ashx）是三套互不相干的东西；关一个不影响另两个。
- 「偶尔弹签到窗口」另查：客户端 pack 里 db/layout2/smartcontent/smartgameinfoview.xml 仍存 URL = http://rd.343499.xyz:18085/youyou/（就是自研签到页），点智能资讯广告位会打开；游戏内 2017 出勤簿面板 db/layout2/newattendance2017/newattendance2017view.xml（710x436、金框、isSingleton）也仍在。要区分玩家看到的是哪一个，再决定改配置表还是重打 pack。
- 备份：各文件旁的 .bak_signoff_20261206；生效需重启 GameServer ch1+house 四进程并重登。
"""

for path, text in ((r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", CHG),
                   (r"D:\g20s2\docs\G20魔改知识档案.md", DOC)):
    with io.open(path, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)
    with io.open(path, "r", encoding="utf-8") as f:
        print(path, "->", len(f.read()), "chars")
