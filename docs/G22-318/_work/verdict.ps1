$ErrorActionPreference='Stop'
$work='D:\G22_CENTER\06_Documentation\G22-318\_work'
$rows=Import-Csv (Join-Path $work 'sites.csv') -Encoding UTF8

# site|level|reach|consequence|basis|fix
$table=@'
1|P2|副本入口 RecordTime（玩家进副本即触发）|背包满时先删 40101005/40101003/40101004 后补发失败→委托期限与层数记录丢失|先删同一 ID 再按 count 补，正常同格回收，仅 count 超堆叠上限才溢出|AddItemEx 后判 IsNull，失败回补并提示
2|P2|副本入口 OnCharacterEntered|40100002 超上限被截断重置，补发失败→令牌丢失|上限截断逻辑，同格回收|判空并提示
3|P2|副本入口 OnCharacterEntered|同上|同上|同上
4|P3|副本 NPC 容器（_npc pocket:10）|NPC 换装失败→外观缺失，不涉及玩家资产|宿主为副本 NPC|无需修改
5|P2|副本 NPC 容器（pocket 10/12）且已先写 dungeon data|换装失败→NPC 外观与 dungeon 状态不一致|先 UpdateClonlyData 再换道具，无回写|补判空，失败时回写状态
6|P2|通关结算 OnDungeonCleared（官方原版）|宝藏钥匙 70028 先清后补失败→钥匙丢失，无法开箱|AddItemWithEffect 无返回值，满包行为未定|改 AddItemEx+判空，失败走邮件补发
7|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
8|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
9|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
10|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
11|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
12|P2|通关结算 OnDungeonCleared（官方原版）|同上|同上|同上
13|P3|NPC 换装（pocket 4/5/7/8）|无|NPC 容器|无需修改
14|P3|剧情副本跨场景（RP 武器剥离/归还，scene1 剥、scene10 还）|归还失败→该剧情片段武器缺失|剥与还不成对，中间只换场景|无需修改
15|P3|RP 临时角色装备|无|宿主为 RP 角色（副本临时人物），非玩家资产|无需修改
16|P3|RP 临时角色装备|无|同上|无需修改
17|P1|副本宝箱 NPC 对话（玩家可达）|星辰矿石 40000041 先扣后造钥匙；满包时矿石消失且钥匙不出|L1099 只判数量，L1105 先删矿，L1106 AddItemWithEffect 无判空|改为先 AddItemEx+判空，成功后再扣矿
18|P1|骑士箱开箱（玩家背包物品触发，与礼包同族）|先建图腾不判空、再无条件删箱→满包时箱没了图腾也没有|onCreateTotem L510 AddItemEx 未判空；L469/L498/L504 无条件 RemoveItemCls|先建后判空，失败不删箱并提示
19|P3|NPC（cBoss）乐器切换|无|NPC 容器|无需修改
20|P3|登录容错脚本（官方）|删除任务期印章 75215 属修复数据；补发多为 DoStript|官方容错逻辑，非交易路径|无需修改
21|P1（条件可达：需事件启用）|事件 NPC 许愿树兑换|51070 许愿签 30/15/50 先删，DoStript(additemex) 无任何判空→签没了礼物没有|四个分支同构，全部无判空|DoStript 改 AddItemEx+判空，失败回补
22|P2|事件 NPC 樱花树|73164 先删后 RcvItem(73165)，RcvItem 满包行为未定|RcvItem 可能走邮件兜底，待确认|确认 RcvItem 语义后定级
103|P1|技能使用触发（Skill50063 脚本按 Skill<id>.mint 自动绑定；52162 道具已在 itemdb 与中国券表登记）|52162 先删；双方 AddItemEx 后直接 SetExtraDesc/InventorySynchItem，未判空→任一方满包则链接令牌丢失或空对象异常|L71 删→L74/75 建→L77/78 直接写属性|两次 AddItemEx 均判空，任一失败回补 52162 并结束
104|P3|NPC 武器（pocket:11）|无|NPC 容器|无需修改
105|P3|NPC 头发（pocket:4）|无|NPC 容器|无需修改
106|P3（未挂载：NPCScriptLink_KOR/NPC.xml 均无 blackmarket 引用；若日后挂载立即升 P1）|NPC 交易：黑市封装（金属）|材料先扣后 AddItemEx(40101011)，未判空→材料消失、封装件不出，且空引用继续 SetExtraDesc|L1107 删→L1109 建→L1110/1123 直接用|先建后判空，成功再扣材料
107|P3（未挂载，同 106）|NPC 交易：黑市封装（尔格）|同上，且先改写 _itembase 属性|L1202 删→L1210 建→L1224 SetExtraDesc|同上
108|P3（未挂载，同 106）|NPC 交易：黑市封装（Special）|同上|L1302 删→L1308 建→L1309 SetExtraDesc|同上
109|P3（未挂载，同 106）|NPC 交易：黑市封装（白板）|同上|L1480 删→L1482 建|同上
110|P1|NPC 交易：宝石合成（支持连续多次）|金币与双宝石先扣，循环内 AddItemEx/PlayerAddGem 未判空→素材消失|L219/L225/L227 删→L232 建|先建后扣，或失败时回退
111|P1|NPC 交易：破坏升级|材料先扣，AddItemEx 后立即 SetU32→空对象异常且材料已失|L780 删→L786 建→787 起写属性|判空后再写属性
112|P1|NPC 交易：多材料合成升级|三种材料先扣|L916-918 删→L924 建|同上
113|P1|NPC 交易：骑士装备锻造|四种材料先扣，AddItemEx 不判空|L1229-1232 删→L1234 建|同上
114|P1|NPC 交易：5-1 防具锻造|三种材料先扣，随后 TransferMetalware(_baseitem,_item) 作用于可能为空的 _item|L1440-1442 删→L1455 建→L1471 Transfer|同上
115|P1|NPC 交易：4-1 防具锻造|四种材料先扣，AddItemEx 不判空|L1565-1568 删→L1570 建|同上
116|P1|NPC 交易：武器锻造|材料先扣，AddItemEx 后 SetString/SetU16|L1612 删→L1615 建|同上
117|P1|NPC 交易：雷神武器锻造|三种材料先扣，AddItemEx 后 SetString|L1786-1788 删→L1797 建|同上
118|P1|NPC 交易：硬币换武器|硬币先扣，AddItemEx 不判空（含满级分支）|L540 删→L545/553 建|同上
119|P1|NPC 交易：圣物兑换|硬币先扣，AddItemEx 不判空|L647 删→L648 建|同上
120|已修复（G22-317 已部署）|委托奖励发放|先建后判空，失败反向回补并提示|L269/275/282 三次 IsNull 判空|已闭环，待实机
121|P1|城堡裁缝 NPC 兑换|两种材料按 _kindid 倍数先扣，AddItemEx count:_kindid 不判空→满包时物质消失|L351/352 删→L354 建；另 L349 数量预检误用 _needitemid1（应为 _needitemid2），存在扣不足仍发奖的反向风险|判空并回补，同时修正 L349 判定字段
122|已修复（G22-317 已部署 AddTotem）|图腾置换|先建后判空，失败保留原图腾|L394 建→L395 判空→L404 才销毁旧图腾|已闭环，待实机
123|P1|置换手册 UpdateTool|30000011 先删后建新工具，未判空|L470 删→L471 建|先建后判空
124|P3（未挂载：NPCScriptLink_KOR/NPC.xml 均无 gmpanel 引用；若日后挂载立即升 P1）|GM 面板道具升级|材料列表先扣，AddItemEx 不判空|L578 循环删除→L581 建|判空并回补，同时确认入口权限
125|已修复（G22-317 已部署）|萌新凭证邀请|先建后判空，失败不消耗原凭证|L64 建→L65 判空→L84 删旧|已闭环，待实机
126|P1|Special 剥离 NPC|50002006 先删，AddItemEx(40101007) 后 SetExtraDesc 未判空|L103 删→L105 建→L106 写属性|判空
127|P3（未挂载：NPCScriptLink_KOR/NPC.xml 均无 vippanel 引用；若日后挂载立即升 P1）|VIP 面板票券兑换|DestroyItem 销毁玩家装备 + 材料先删，再 AddItemEx(50100950) 不判空→装备与材料双失|L147 DestroyItem→L148 删材料→L150 建|先建后判空，成功后再销毁原装备
'@ -split "`r?`n" | Where-Object { $_.Trim() -ne '' }

$map=@{}
foreach($line in $table){
  $p=$line -split '\|'
  $map[[int]$p[0]]=@($p[1],$p[2],$p[3],$p[4],$p[5])
}

$out=@()
foreach($r in $rows){
  $i=[int]$r.'序号'
  if($map.ContainsKey($i)){
    $v=$map[$i]
  } elseif($i -ge 23 -and $i -le 102){
    $v=@('P3','玩家背包物品使用（礼包模板 UseKeepBundleItem）','先删 1 个礼包正好腾 1 格再发 1 件，正常不丢；仅当一次发多件或 count 超堆叠上限才溢出','模板结构：IsUsableScriptItem 前置 + 数量校验 + RemoveItemCls(1) + AddItemEx(1)','如需彻底消除，可改先 AddItemEx 判空再删礼包')
  } else {
    $v=@('待确认','-','-','未判读','-')
  }
  $lvl=$v[0]; $note=''
  if($lvl -match '^(P\d|待确认|已修复)（(.+)）$'){ $lvl=$matches[1]; $note='['+$matches[2]+'] ' }
  $reach=$v[1]; if($note -ne ''){ $reach=$note+$reach }
  $out += [pscustomobject]@{
    '序号'=$i
    '文件'=$r.'文件'
    '函数'=$r.'函数'
    '扣减行'=$r.'扣减行'
    '发奖行'=$r.'发奖行'
    '扣减宿主'=$r.'扣减宿主'
    '原有判空'=$r.'判空或预检'
    '涉及ID'=$r.'涉及ID'
    '定级'=$lvl
    '可达性'=$reach
    '失败后果'=$v[2]
    '依据'=$v[3]
    '修复建议'=$v[4]
  }
}
$dst='D:\G22_CENTER\06_Documentation\G22-318\G22-318_审计清单.csv'
$out | Sort-Object '序号' | Export-Csv -LiteralPath $dst -NoTypeInformation -Encoding UTF8
"rows=" + $out.Count
$out | Group-Object '定级' | Sort-Object Name | ForEach-Object { $_.Name + " = " + $_.Count }
