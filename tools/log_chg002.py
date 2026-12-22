import io, os
md = r'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
entry = '''
### CHG-20261129-002 ｜ 隐藏卖家 6 个道具触发型商业面板

- 时间：2026-11-29 03:18
- 任务编号：T-20261129
- 修改原因：玩家用道具即可召唤 VIP 面板 / GM 调试面板 / 无限银行 / 扫荡 / 黑市 / 新手礼包，破坏"慢慢玩"节奏
- 修改文件及位置：
  - D:\\g22\\_newshop\\server\\GameServer64_ch1\\data\\db\\NPCScriptLink_KOR.xml
  - D:\\g22\\_newshop\\server\\GameServer64_house\\data\\db\\NPCScriptLink_KOR.xml
  - 新增 D:\\g22\\_newshop\\server\\GameServer64_{ch1,house}\\data\\script\\Zhengzong\\disabled_panel.mint（740 B，UTF-16LE 空实现 OnLogin/OnTalk/OnPulse）
- 修改前状态（SHA256）：15ac03b4d4b1e0d18eb7eb016911d29aa6401b4162997a32b88fd6577a624a5e
- 修改后状态（SHA256）：CC8DFB2CA787C3B3…（ch1 与 house 完全一致）
- 修改方法：把 6 条 <npc> 的 script 全部指向 disabled_panel.mint（原路径保留在备份中）
  - item5000001 → gmpanel.mint
  - item5001001 → vippanel.mint
  - item5002001 → moneypanel.mint
  - xinshou → xinshou.mint
  - black_market → blackmarket.mint
  - saodang → itemnpc/saodang.mint
- 备份位置：D:\\G22_PROJECT_MEMORY\\_backups\\20261129_031739
- 回滚方法：从 _backups\\20261129_031739 取同名 NPCScriptLink_KOR.xml 覆盖 ch1/house 两份
- 测试方法与结果：XML 解析通过（各 3806 个 npc 节点）；disabled_panel 引用各 6 处；旧脚本引用 0 残留
- 状态：成功（静态通过，待重启验证）
- 证据：替换 6/6 条，两份 SHA 一致
- 备注：面板是"道具触发型"，不在 NPC.xml 里；改的是 NPCScriptLink，用道具后只会召唤出无功能的空 NPC
'''
with open(md, 'a', encoding='utf-8') as f:
    f.write(entry)
print('台账已追加，当前行数', sum(1 for _ in open(md, encoding='utf-8')))

todo = r'D:\G22_PROJECT_MEMORY\09_待办与后续计划.md'
txt = open(todo, encoding='utf-8').read()
old = '- 状态：待授权'
if old in txt:
    txt = txt.replace(old, '- 状态：已完成（CHG-20261129-002，已指向 disabled_panel.mint）', 1)
    open(todo, 'w', encoding='utf-8').write(txt)
    print('09 待办状态已更新')
