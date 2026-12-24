# G22-357A｜C xinshou.mint 改前改后完整代码

- 目标文件（生产相对路径）：`Zhengzong\xinshou.mint`
- 改前来源（原件备份）：`_backups\20261225_G22-357\ch1__Zhengzong_xinshou.mint`
  - 字节 151298，行数 3555，SHA256 `1827BA03A72252479C1FBE5F054EC833430B6139E9AECBE6B48BBED0711EAF37`
- 改后来源（staged）：`07_Deploy\G22-357\staged\ch1\Zhengzong\xinshou.mint`
  - 字节 151697，行数 3562，SHA256 `99B823BB318DE1AC0B54C25A6B3043D93A1467D517EA482B0B55899DB08DE274`
- 说明：本文件是**只读摘录**，代码逐字取自上述两份文件，未做任何改写；行号为源文件真实行号。完整整文件差异见 `diff\` 目录下对应 unified diff。
- 重点复核：S2 圣杯补发段（改后 L91-107）新增 `IsNull()` 失败分支，失败即 `EndTalk` + `return`，不写 `SCORE`、不同步。

## OnTalk（改前 L25-L178 / 改后 L25-L185）

### 改前（154 行）

```cpp
  25: server void OnTalk(
  26: 	character me,			// in)		
  27: 	character player,		// in)      
  28: 	item giftItem)			// in)		
  29: //////////////////////////////////////////////////////////////////////////////////
  30: {
  31: 	if(player.IsPet()) 
  32: 	{
  33: 		player.EndTalk(me,"".SelectRandom());
  34: 		return;
  35: 	}
  36: 	
  37: 	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
  38: 	string _temp1,_temp2;
  39: 	
  40: 	// ===== G22-305 新手首次接待：一次对话完成接取、发书与训练说明 =====
  41: 	// S3：200804 已完成 → 完成后的对话
  42: 	if (player.IsQuestCompleted(200804))
  43: 	{
  44: 	string _done = "";
  45: 	_done += "<username/>, 训练场那边听说你过关了<br/>";
  46: 	_done += "圣杯收好，往后的路它还用得上<br/>";
  47: 	_done += "要再学点本事，去敦巴伦找卡沃尔，他懂圣杯的门道";
  48: 	if (_iskorea > 0)
  49: 	{
  50: 	_done = "";
  51: 	_done += "<username/>, 훈련장 이야기는 들었네<br/>";
  52: 	_done += "성배는 잘 챙겨두게<br/>";
  53: 	_done += "던바튼의 카울을 찾아가면 성배를 더 다룰 수 있네";
  54: 	}
  55: 	player.EndTalk(me, _done);
  56: 	return;
  57: 	}
  58: 	// S0：首次接待 → 介绍、解释传送石、发书、接任务、训练说明一次说完
  59: 	if (!player.HaveKeyword(`tutorial_knight_1`))
  60: 	{
  61: 	string _desc = "";
  62: 	_desc += "<username/>, 可算把你盼来了<br/>";
  63: 	_desc += "骑士团给新来的旅行者留了一处训练场，规矩是先在那儿把刀握稳，再谈别的<br/>";
  64: 	_desc += "这枚传送石就是进训练场的凭据，收好，别弄丢了<br/>";
  65: 	_desc += "用法不难：翻开物品栏点它，一个人就能进去，里头有教官等着<br/>";
  66: 	_desc += "进去先跟教官说句话，他会教你怎么出手，也会告诉你圣杯是什么<br/>";
  67: 	_desc += "练完出来，圣杯的事我再跟你细说";
  68: 	if (_iskorea > 0)
  69: 	{
  70: 	_desc = "";
  71: 	_desc += "<username/>, 드디어 왔나?<br/>";
  72: 	_desc += "성배와 관련된 중요한 일입니다.<br/>";
  73: 	_desc += "기사단이 이 전송석을 자네에게 전해달라고 부탁했네.<br/>";
  74: 	_desc += "이따가 어디 가서 쓰세요.";
  75: 	}
  76: 	if (!player.HaveQuestTemplate(200804) && !player.IsQuestCompleted(200804)){player.AddGameQuest(200804, 0);}
  77: 	if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
  78: 	player.AddKeyword(`tutorial_knight_1`);
  79: 	player.EndTalk(me, _desc);
  80: 	return;
  81: 	}
  82: 	if (player.GetItemNoWithClassId(30000002) > 1)
  83: 	{
  84: 	player.RemoveItemCls(30000002, 1);
  85: 	}
  86: 	if (player.GetItemNoWithClassId(30000002) > 0)
  87: 	{
  88: 	if (player.GetItemNoWithClassId(30000001) > 0){player.RemoveItemCls(30000001);}
  89: 	}
  90: 	// S2：圣杯丢失补发（原逻辑保留）
  91: 	if (player.GetItemNoWithClassId(30000002) < 1 && player.HaveKeyword(`tutorial_knight_2`))
  92: 	{
  93: 	item _item = player.AddItemEx("id:30000002", true);
  94: 	string _data = "0T0T0T0T0,0T0T0T0T0,0T0T0T0T0,0T0T0T0T0~";
  95: 	_item.SetString("SCORE", _data);
  96: 	player.InventorySynchItem(_item);
  97: 	_temp1 = "你的圣杯怎么不见了, 这是备用的请拿好";if (_iskorea > 0){_temp1 = "성배가 왜 없어졌어? 이건 준비물이니까 잘 챙겨";}
  98: 	player.EndTalk(me, _temp1);
  99: 	return;
 100: 	}
 101: 	// S1：已接待未训练 → 后续引导（书丢了补一本；任务在册不重接）
 102: 	if (!player.HaveKeyword(`tutorial_knight_2`))
 103: 	{
 104: 	if (!player.HaveQuestTemplate(200804) && !player.IsQuestCompleted(200804)){player.AddGameQuest(200804, 0);}
 105: 	if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
 106: 	_temp1 = "训练场在等你呢，翻开物品栏点传送石就能进去，一个人也行<br/>进去先找教官说话，他会带你练";
 107: 	if (_iskorea > 0){_temp1 = "훈련장이 자네를 기다리고 있네. 가방의 전송석을 눌러 들어가게<br/>들어가서 교관에게 먼저 말을 걸게";}
 108: 	player.EndTalk(me, _temp1);
 109: 	return;
 110: 	}
 111: 	// 200805 补发（原逻辑与等级门槛均不动）
 112: 	if (player.HaveKeyword(`tutorial_knight_2`))
 113: 	{
 114: 	int _total = player.GetCumLevel() + player.GetLevel();
 115: 	if (_total > 999){if (!player.HaveQuestTemplate(200805) && !player.IsQuestCompleted(200805)){player.AddGameQuest(200805, 0);}}
 116: 	}
 117: 
 118: 	string _selectbutton;
 119: 	string _msg = "";
 120: 	_msg += "需要什么服务呢?<br/>";
 121: 	_msg += "<button title='萌新装备' keyword='@weapon'/>";
 122: 	_msg += "<button title='减战装备' keyword='@fight'/>";
 123: 	_msg += "<button title='技能激活' keyword='@skills'/>";
 124: 	_msg += "<button title='主线跳过' keyword='@mainskip'/>";
 125: 	_msg += "<button title='主线奖励' keyword='@storyline'/>";
 126: 	_msg += "<button title='한국어 도구' keyword='@addkorea'/>";
 127: 	_msg += "<button title='Close' keyword='@endtalk'/>";
 128: 	if (_iskorea > 0)
 129: 	{
 130: 		_msg = "";
 131: 		_msg += "어떤 서비스가 필요할까요?<br/>";
 132: 		_msg += "<button title='장비대여' keyword='@weapon'/>";
 133: 		_msg += "<button title='약셋대여' keyword='@fight'/>";
 134: 		_msg += "<button title='기능 활성화' keyword='@skills'/>";
 135: 		_msg += "<button title='메인 스킵' keyword='@mainskip'/>";
 136: 		_msg += "<button title='메인 보상' keyword='@storyline'/>";
 137: 		_msg += "<button title='Close' keyword='@endtalk'/>";
 138: 	}
 139: 	
 140: 	int _g22welfare = 0;	// G22-294 福利总开关：0=仅保留新手引导与传送石/圣杯发放；改回 1 即恢复私服福利菜单
 141: 	if (_g22welfare != 1){player.EndTalk(me, "训练场那边还等着你，用完传送石再回来找我。");return;}
 142: 	player.ShowTalkMessage(me, _msg);
 143: 								
 144: 	_selectbutton = player.SelectInTalk();
 145: 	if (_selectbutton == `@weapon`)
 146: 	{
 147: 		OnWeapon(me, player);
 148: 		return;
 149: 	}
 150: 	if (_selectbutton == `@fight`)
 151: 	{
 152: 		OnFight(me, player);
 153: 		return;
 154: 	}
 155: 	if (_selectbutton == `@storyline`)
 156: 	{
 157: 		OnMainTask(me, player);
 158: 		return;
 159: 	}
 160: 	if (_selectbutton == `@skills`)
 161: 	{
 162: 		OnAddSkills(me, player);
 163: 		return;
 164: 	}
 165: 	if (_selectbutton == `@mainskip`)
 166: 	{
 167: 		OnSkipMain(me, player);
 168: 		return;
 169: 	}
 170: 	if (_selectbutton == `@addkorea`)
 171: 	{
 172: 		if (player.GetItemNoWithClassId(40101006) < 1){player.AddItemEx("id:40101006", true);}
 173: 		player.EndTalk(me, "");
 174: 		return;
 175: 	}
 176: 	
 177: 	player.EndTalk(me, "");
 178: }
```

### 改后（161 行）

```cpp
  25: server void OnTalk(
  26: 	character me,			// in)		
  27: 	character player,		// in)      
  28: 	item giftItem)			// in)		
  29: //////////////////////////////////////////////////////////////////////////////////
  30: {
  31: 	if(player.IsPet()) 
  32: 	{
  33: 		player.EndTalk(me,"".SelectRandom());
  34: 		return;
  35: 	}
  36: 	
  37: 	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
  38: 	string _temp1,_temp2;
  39: 	
  40: 	// ===== G22-305 新手首次接待：一次对话完成接取、发书与训练说明 =====
  41: 	// S3：200804 已完成 → 完成后的对话
  42: 	if (player.IsQuestCompleted(200804))
  43: 	{
  44: 	string _done = "";
  45: 	_done += "<username/>, 训练场那边听说你过关了<br/>";
  46: 	_done += "圣杯收好，往后的路它还用得上<br/>";
  47: 	_done += "要再学点本事，去敦巴伦找卡沃尔，他懂圣杯的门道";
  48: 	if (_iskorea > 0)
  49: 	{
  50: 	_done = "";
  51: 	_done += "<username/>, 훈련장 이야기는 들었네<br/>";
  52: 	_done += "성배는 잘 챙겨두게<br/>";
  53: 	_done += "던바튼의 카울을 찾아가면 성배를 더 다룰 수 있네";
  54: 	}
  55: 	player.EndTalk(me, _done);
  56: 	return;
  57: 	}
  58: 	// S0：首次接待 → 介绍、解释传送石、发书、接任务、训练说明一次说完
  59: 	if (!player.HaveKeyword(`tutorial_knight_1`))
  60: 	{
  61: 	string _desc = "";
  62: 	_desc += "<username/>, 可算把你盼来了<br/>";
  63: 	_desc += "骑士团给新来的旅行者留了一处训练场，规矩是先在那儿把刀握稳，再谈别的<br/>";
  64: 	_desc += "这枚传送石就是进训练场的凭据，收好，别弄丢了<br/>";
  65: 	_desc += "用法不难：翻开物品栏点它，一个人就能进去，里头有教官等着<br/>";
  66: 	_desc += "进去先跟教官说句话，他会教你怎么出手，也会告诉你圣杯是什么<br/>";
  67: 	_desc += "练完出来，圣杯的事我再跟你细说";
  68: 	if (_iskorea > 0)
  69: 	{
  70: 	_desc = "";
  71: 	_desc += "<username/>, 드디어 왔나?<br/>";
  72: 	_desc += "성배와 관련된 중요한 일입니다.<br/>";
  73: 	_desc += "기사단이 이 전송석을 자네에게 전해달라고 부탁했네.<br/>";
  74: 	_desc += "이따가 어디 가서 쓰세요.";
  75: 	}
  76: 	if (!player.HaveQuestTemplate(200804) && !player.IsQuestCompleted(200804)){player.AddGameQuest(200804, 0);}
  77: 	if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
  78: 	player.AddKeyword(`tutorial_knight_1`);
  79: 	player.EndTalk(me, _desc);
  80: 	return;
  81: 	}
  82: 	if (player.GetItemNoWithClassId(30000002) > 1)
  83: 	{
  84: 	player.RemoveItemCls(30000002, 1);
  85: 	}
  86: 	if (player.GetItemNoWithClassId(30000002) > 0)
  87: 	{
  88: 	if (player.GetItemNoWithClassId(30000001) > 0){player.RemoveItemCls(30000001);}
  89: 	}
  90: 	// S2：圣杯丢失补发（原逻辑保留）
  91: 	if (player.GetItemNoWithClassId(30000002) < 1 && player.HaveKeyword(`tutorial_knight_2`))
  92: 	{
  93: 	// G22-357：先判发放结果，失败不写 SCORE、不同步，避免对空对象写属性
  94: 	item _item = player.AddItemEx("id:30000002", true);
  95: 	if (_item.IsNull())
  96: 	{
  97: 	_temp1 = "背包空间不足，备用圣杯没能给你，腾出空位再来找我";if (_iskorea > 0){_temp1 = "가방 공간이 부족해 예비 성배를 드리지 못했습니다. 자리를 비운 뒤 다시 찾아주세요";}
  98: 	player.EndTalk(me, _temp1);
  99: 	return;
 100: 	}
 101: 	string _data = "0T0T0T0T0,0T0T0T0T0,0T0T0T0T0,0T0T0T0T0~";
 102: 	_item.SetString("SCORE", _data);
 103: 	player.InventorySynchItem(_item);
 104: 	_temp1 = "你的圣杯怎么不见了, 这是备用的请拿好";if (_iskorea > 0){_temp1 = "성배가 왜 없어졌어? 이건 준비물이니까 잘 챙겨";}
 105: 	player.EndTalk(me, _temp1);
 106: 	return;
 107: 	}
 108: 	// S1：已接待未训练 → 后续引导（书丢了补一本；任务在册不重接）
 109: 	if (!player.HaveKeyword(`tutorial_knight_2`))
 110: 	{
 111: 	if (!player.HaveQuestTemplate(200804) && !player.IsQuestCompleted(200804)){player.AddGameQuest(200804, 0);}
 112: 	if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
 113: 	_temp1 = "训练场在等你呢，翻开物品栏点传送石就能进去，一个人也行<br/>进去先找教官说话，他会带你练";
 114: 	if (_iskorea > 0){_temp1 = "훈련장이 자네를 기다리고 있네. 가방의 전송석을 눌러 들어가게<br/>들어가서 교관에게 먼저 말을 걸게";}
 115: 	player.EndTalk(me, _temp1);
 116: 	return;
 117: 	}
 118: 	// 200805 补发（原逻辑与等级门槛均不动）
 119: 	if (player.HaveKeyword(`tutorial_knight_2`))
 120: 	{
 121: 	int _total = player.GetCumLevel() + player.GetLevel();
 122: 	if (_total > 999){if (!player.HaveQuestTemplate(200805) && !player.IsQuestCompleted(200805)){player.AddGameQuest(200805, 0);}}
 123: 	}
 124: 
 125: 	string _selectbutton;
 126: 	string _msg = "";
 127: 	_msg += "需要什么服务呢?<br/>";
 128: 	_msg += "<button title='萌新装备' keyword='@weapon'/>";
 129: 	_msg += "<button title='减战装备' keyword='@fight'/>";
 130: 	_msg += "<button title='技能激活' keyword='@skills'/>";
 131: 	_msg += "<button title='主线跳过' keyword='@mainskip'/>";
 132: 	_msg += "<button title='主线奖励' keyword='@storyline'/>";
 133: 	_msg += "<button title='한국어 도구' keyword='@addkorea'/>";
 134: 	_msg += "<button title='Close' keyword='@endtalk'/>";
 135: 	if (_iskorea > 0)
 136: 	{
 137: 		_msg = "";
 138: 		_msg += "어떤 서비스가 필요할까요?<br/>";
 139: 		_msg += "<button title='장비대여' keyword='@weapon'/>";
 140: 		_msg += "<button title='약셋대여' keyword='@fight'/>";
 141: 		_msg += "<button title='기능 활성화' keyword='@skills'/>";
 142: 		_msg += "<button title='메인 스킵' keyword='@mainskip'/>";
 143: 		_msg += "<button title='메인 보상' keyword='@storyline'/>";
 144: 		_msg += "<button title='Close' keyword='@endtalk'/>";
 145: 	}
 146: 	
 147: 	int _g22welfare = 0;	// G22-294 福利总开关：0=仅保留新手引导与传送石/圣杯发放；改回 1 即恢复私服福利菜单
 148: 	if (_g22welfare != 1){player.EndTalk(me, "训练场那边还等着你，用完传送石再回来找我。");return;}
 149: 	player.ShowTalkMessage(me, _msg);
 150: 								
 151: 	_selectbutton = player.SelectInTalk();
 152: 	if (_selectbutton == `@weapon`)
 153: 	{
 154: 		OnWeapon(me, player);
 155: 		return;
 156: 	}
 157: 	if (_selectbutton == `@fight`)
 158: 	{
 159: 		OnFight(me, player);
 160: 		return;
 161: 	}
 162: 	if (_selectbutton == `@storyline`)
 163: 	{
 164: 		OnMainTask(me, player);
 165: 		return;
 166: 	}
 167: 	if (_selectbutton == `@skills`)
 168: 	{
 169: 		OnAddSkills(me, player);
 170: 		return;
 171: 	}
 172: 	if (_selectbutton == `@mainskip`)
 173: 	{
 174: 		OnSkipMain(me, player);
 175: 		return;
 176: 	}
 177: 	if (_selectbutton == `@addkorea`)
 178: 	{
 179: 		if (player.GetItemNoWithClassId(40101006) < 1){player.AddItemEx("id:40101006", true);}
 180: 		player.EndTalk(me, "");
 181: 		return;
 182: 	}
 183: 	
 184: 	player.EndTalk(me, "");
 185: }
```

