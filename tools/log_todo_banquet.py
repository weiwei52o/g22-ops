p = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
entry = '''
### 【已定位·待拍板】在线挂机 +5000 exp 的真凶 = Banquet.xml 第23行（2026-11-29 04:05）

- 位置：`GameServer64_ch1\\data\\db\\Banquet.xml` 第 23 行（house 同文件 SHA 完全一致 f02d96d2bdb08969…，改需两份）
- 内容：`<Info feature="gfG16BanquetRenewal" begin_time="000000" running_time="82800" day_of_week="0|1|2|3|4|5|6" exp_value="5000" exp_interval="60" />`
- 机制：`<Banquet regionid="14">`（region 14 = 敦巴伦，代码硬编码，不可改地点）；每 60 秒给 5000 exp；全周 00:00 起 82800 秒（23 小时）
- 性质：Nexon 官方 G16 宴会翻新（Banquet Renewal，2018/04 polokkk@nexon.co.kr），非卖家魔改
- 开关：经验只受 feature `gfG16BanquetRenewal` 控制（IsFeatureEnable）；`gfG16BanquetRenewal_korea` 事件只控制任务 207224 与服装奖池
- 三方案：A 注释 23/24 行 → 只剩周六 19:00-20:00 1500/分钟（最官方，推荐）；B exp_value 5000→500/100；C exp_interval 60→600
- 状态：**已定位，未改动任何文件，等用户拍板 A/B/C**
- 报告：`C:\\Users\\youyou\\Doubao\\chats\\2026-11-29\\new-chat-12\\G22_在线挂机5000真凶_Banquet宴会.md`
'''
with open(p,'a',encoding='utf-8') as f:
    f.write(entry)
print('09 追加完成，行数', sum(1 for _ in open(p, encoding='utf-8')))
