# -*- coding: utf-8 -*-
import hashlib

p = r'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'

entry = '''
### CHG-20261129-003 ｜ 王城宴会（Banquet）回归周末制 + 三条活动公告文本同步

- 时间：2026-11-29 04:25
- 起因：定位到「在线挂机参与经验值 +5000 exp」来自 `data\\db\\Banquet.xml` 第23行（regionid=14 敦巴伦，exp_value=5000，exp_interval=60，全周 00:00 起 23 小时）。用户要求改为「官方那种、慢慢玩」，并强调活动通知/滚动通知必须一起变，不能对不上。
- 改动（ch1 + house 各一份，改后两服 SHA 一致）：

| 文件 | 改动 | 改前 SHA | 改后 SHA |
|---|---|---|---|
| `GameServer64_ch1\\data\\db\\Banquet.xml` | 第22行 `running_time` 3600→7200、`day_of_week` 6→`6\\|0`；第23、24行整行注释 | f02d96d2bdb08969 | 340a2d02976fcca1 |
| `GameServer64_house\\data\\db\\Banquet.xml` | 同上（直接同步 ch1） | f02d96d2bdb08969 | 340a2d02976fcca1 |
| `GameServer64_ch1\\data\\local\\xml\\BasicEventList.china.txt` | 485/487/489 三条「爱琳一周王城宴会」文案改为中性表述 | 1391194739ebcf4d | 8948cc56893149ba |
| `GameServer64_house\\data\\local\\xml\\BasicEventList.china.txt` | 同上（同步 ch1） | 1391194739ebcf4d | 8948cc56893149ba |

- 新数值：周六、周日 19:00 起各 7200 秒（2 小时），每分钟 1500 exp，每晚 18 万，每周 36 万。生效 Info 数解析为 1（原来 3 条，已注释 2 条）。
- 文本改动：485「王城宴会今夜开启，诚邀各位前往敦巴伦赴宴。」；487「王城宴会正在敦巴伦举行。」；489「王城宴会落幕，感谢各位光临。」
- 校验：`InfoList/Info` 解析 ch1=1、house=1，regionid=14，属性正确；文本表 3/3 命中，编码保持 UTF-16 带 BOM。
- 备份：`D:\\G22_PROJECT_MEMORY\\_backups\\20261129_banquet\\`（Banquet.xml / Banquet_house.xml / BasicEventList.china.txt / BasicEventList_house.china.txt）
- 状态：文件已写入。**改动需重启服务端才生效**（改动时 4 个服务进程仍在运行，内存里仍是旧配置）。未自动停止、未自动启动服务端。
'''

with open(p, 'a', encoding='utf-8') as f:
    f.write(entry)

print('03 追加完成，行数', sum(1 for _ in open(p, encoding='utf-8')))

# 09 更新待办状态
p9 = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
e9 = '''
- 【已执行 2026-11-29 04:25】在线挂机 +5000 exp → 已按「周末两晚」方案改：Banquet.xml 第22行改 周六+周日 19:00 起 2 小时 1500/分钟，第23/24行注释；BasicEventList.china.txt 485/487/489 文案同步中性化。见 CHG-20261129-003。**待用户重启验证**。
'''
with open(p9, 'a', encoding='utf-8') as f:
    f.write(e9)
print('09 追加完成，行数', sum(1 for _ in open(p9, encoding='utf-8')))
