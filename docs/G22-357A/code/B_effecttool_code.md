# G22-357A｜B effecttool.mint 改前改后完整代码（含调用点）

- 目标文件（生产相对路径）：`Zhengzong\itemnpc\effecttool.mint`
- 改前来源（原件备份）：`_backups\20261225_G22-357\ch1__Zhengzong_itemnpc_effecttool.mint`
  - 字节 43816，行数 1009，SHA256 `0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084`
- 改后来源（staged）：`07_Deploy\G22-357\staged\ch1\Zhengzong\itemnpc\effecttool.mint`
  - 字节 44859，行数 1031，SHA256 `64D11E96A99D1D73322F60CF5691FD4DF5800FC8D0E107FA8D89F898022F256F`
- 说明：本文件是**只读摘录**，代码逐字取自上述两份文件，未做任何改写；行号为源文件真实行号。完整整文件差异见 `diff\` 目录下对应 unified diff。
- 重点复核：`OnTalk` 内即 `UpdateTool` 唯一调用点（改前 L34 单行调用；改后 L34-40 多行 + `IsNull()/IsValid()` 早退）；`UpdateTool` 改前首行 `RemoveItemCls(30000011)` 已删除，改为「建新件 → 判空 → 写属性/同步 → `DestroyItem(_olditem)`」。

## OnTalk（改前 L14-L76 / 改后 L14-L82）

### 改前（63 行）

```cpp
  14: server void OnTalk(character me, character player, item giftItem)
  15: {
  16: 	if (player.IsPet())
  17: 	{
  18: 		player.EndTalk(me, "");
  19: 		return;
  20: 	}
  21: 	
  22: 	if (player.GetItemNoWithClassId(30000011) < 1){player.EndTalk(me, "");return;}
  23: 
  24: 	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
  25: 	string _temp1,_temp2;
  26: 	
  27: 	object_list cItemList = player.GetItemList(30000011);
  28: 	int _size = cItemList.GetSize();if (_size < 1){player.EndTalk(me, "Error");return;}
  29: 	item _item = (item)cItemList.GetValue(0);
  30: 	if (!_item.IsValid()){player.EndTalk(me, "Error");return;}
  31: 	
  32: 	string _data = _item.GetString("SCORE") + "";
  33: 	int _find = _data.Find(",");
  34: 	if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}
  35: 	
  36: 	string _desc = "";
  37: 	_desc += "　";
  38: 	_desc += "<button title='特效激活' keyword='@addgo'/>";
  39: 	_desc += "<button title='武器赋予特效' keyword='@weapon'/>";
  40: 	_desc += "<button title='未激活特效' keyword='@need'/>";
  41: 	_desc += "<button title='皮肤激活' keyword='@nums'/>";
  42: 	_desc += "<button title='设置伤害皮肤' keyword='@setword'/>";
  43: 	_desc += "<button title='未激活皮肤' keyword='@needword'/>";
  44: 	_desc += "<button title='特效纹章' keyword='@totem'/>";
  45: 	_desc += "<button title='Close' keyword='@end'/>";
  46: 	if (_iskorea > 0)
  47: 	{
  48: 		_desc = "　";
  49: 		_desc += "<button title='효과 활성화' keyword='@addgo'/>";
  50: 		_desc += "<button title='무기 부여 특효' keyword='@weapon'/>";
  51: 		_desc += "<button title='비활성화 보기' keyword='@need'/>";
  52: 		_desc += "<button title='문자 활성화' keyword='@nums'/>";
  53: 		_desc += "<button title='데미지 문자 설정' keyword='@setword'/>";
  54: 		_desc += "<button title='비활성화 문자' keyword='@needword'/>";
  55: 		_desc += "<button title='특수 효과 문장' keyword='@totem'/>";
  56: 		_desc += "<button title='Close' keyword='@end'/>";
  57: 	}
  58: 	int _open = 1;
  59: 	string _select;
  60: 	while(_open > 0)
  61: 	{
  62: 		player.ShowTalkMessage(me, _desc);
  63: 		_select = player.SelectInTalk();
  64: 		if (_select == `@end`){break;}
  65: 		
  66: 		if (_select == `@addgo`){_open = AddEffect(me, player, _item);}
  67: 		if (_select == `@weapon`){_open = WeaponEffect(me, player, _item);}
  68: 		if (_select == `@need`){_open = NeedEffect(me, player, _item);}
  69: 		if (_select == `@nums`){_open = AddWord(me, player, _item);}
  70: 		if (_select == `@setword`){_open = SetupDamageWord(me, player, _item);}
  71: 		if (_select == `@needword`){_open = ShowDamageWord(me, player, _item);}
  72: 		if (_select == `@totem`){if (AddTotem(me, player, _data) < 1){return;}_open = 0;}
  73: 	}
  74: 
  75: 	player.EndTalk(me, "");
  76: }
```

### 改后（69 行）

```cpp
  14: server void OnTalk(character me, character player, item giftItem)
  15: {
  16: 	if (player.IsPet())
  17: 	{
  18: 		player.EndTalk(me, "");
  19: 		return;
  20: 	}
  21: 	
  22: 	if (player.GetItemNoWithClassId(30000011) < 1){player.EndTalk(me, "");return;}
  23: 
  24: 	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
  25: 	string _temp1,_temp2;
  26: 	
  27: 	object_list cItemList = player.GetItemList(30000011);
  28: 	int _size = cItemList.GetSize();if (_size < 1){player.EndTalk(me, "Error");return;}
  29: 	item _item = (item)cItemList.GetValue(0);
  30: 	if (!_item.IsValid()){player.EndTalk(me, "Error");return;}
  31: 	
  32: 	string _data = _item.GetString("SCORE") + "";
  33: 	int _find = _data.Find(",");
  34: 	if (_find < 0)
  35: 	{
  36: 	// G22-357：置换失败（背包满/旧手册异常）时立即结束，不再用空对象走后续菜单
  37: 	_item = UpdateTool(me, player, _data, _iskorea, _item);
  38: 	if (_item.IsNull()){return;}
  39: 	if (!_item.IsValid()){return;}
  40: 	}
  41: 	
  42: 	string _desc = "";
  43: 	_desc += "　";
  44: 	_desc += "<button title='特效激活' keyword='@addgo'/>";
  45: 	_desc += "<button title='武器赋予特效' keyword='@weapon'/>";
  46: 	_desc += "<button title='未激活特效' keyword='@need'/>";
  47: 	_desc += "<button title='皮肤激活' keyword='@nums'/>";
  48: 	_desc += "<button title='设置伤害皮肤' keyword='@setword'/>";
  49: 	_desc += "<button title='未激活皮肤' keyword='@needword'/>";
  50: 	_desc += "<button title='特效纹章' keyword='@totem'/>";
  51: 	_desc += "<button title='Close' keyword='@end'/>";
  52: 	if (_iskorea > 0)
  53: 	{
  54: 		_desc = "　";
  55: 		_desc += "<button title='효과 활성화' keyword='@addgo'/>";
  56: 		_desc += "<button title='무기 부여 특효' keyword='@weapon'/>";
  57: 		_desc += "<button title='비활성화 보기' keyword='@need'/>";
  58: 		_desc += "<button title='문자 활성화' keyword='@nums'/>";
  59: 		_desc += "<button title='데미지 문자 설정' keyword='@setword'/>";
  60: 		_desc += "<button title='비활성화 문자' keyword='@needword'/>";
  61: 		_desc += "<button title='특수 효과 문장' keyword='@totem'/>";
  62: 		_desc += "<button title='Close' keyword='@end'/>";
  63: 	}
  64: 	int _open = 1;
  65: 	string _select;
  66: 	while(_open > 0)
  67: 	{
  68: 		player.ShowTalkMessage(me, _desc);
  69: 		_select = player.SelectInTalk();
  70: 		if (_select == `@end`){break;}
  71: 		
  72: 		if (_select == `@addgo`){_open = AddEffect(me, player, _item);}
  73: 		if (_select == `@weapon`){_open = WeaponEffect(me, player, _item);}
  74: 		if (_select == `@need`){_open = NeedEffect(me, player, _item);}
  75: 		if (_select == `@nums`){_open = AddWord(me, player, _item);}
  76: 		if (_select == `@setword`){_open = SetupDamageWord(me, player, _item);}
  77: 		if (_select == `@needword`){_open = ShowDamageWord(me, player, _item);}
  78: 		if (_select == `@totem`){if (AddTotem(me, player, _data) < 1){return;}_open = 0;}
  79: 	}
  80: 
  81: 	player.EndTalk(me, "");
  82: }
```

## UpdateTool（改前 L468-L495 / 改后 L474-L517）

### 改前（28 行）

```cpp
 468: server item UpdateTool(character me, character player, string _data, int _iskorea)
 469: {
 470: 	player.RemoveItemCls(30000011);
 471: 
 472: 	string _damagedata = "0=:0:";
 473: 	string _leftdata,_rigtdata;
 474: 	int _find = _data.Find("|117|");
 475: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 476: 	_find = _data.Find("|123|");
 477: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 478: 	_find = _data.Find("|124|");
 479: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 480: 	_find = _data.Find("|125|");
 481: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 482: 	_find = _data.Find("|137|");
 483: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 484: 	_find = _data.Find("|153|");
 485: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 486: 	
 487: 	string _usedata = _damagedata + "," + _data;
 488: 	
 489: 	item _item = player.AddItemEx("id:30000011", false);
 490: 	string _mied = GetToolMied(_damagedata, _data, _iskorea);
 491: 	_item.SetExtraDesc(_mied);
 492: 	_item.SetString("SCORE", _usedata);
 493: 	player.InventorySynchItem(_item);
 494: 	return _item;
 495: }
```

### 改后（44 行）

```cpp
 474: server item UpdateTool(character me, character player, string _data, int _iskorea, item _olditem)
 475: {
 476: 	// G22-357：安全置换——先证旧手册有效，再建新手册；新手册建成后才按实例销毁旧手册
 477: 	// 原码：RemoveItemCls(30000011) 单参＝清空该类全部实例（317 已证），多本手册会被一并删光
 478: 	if (!_olditem.IsValid())
 479: 	{
 480: 	string _temperr = "旧手册状态异常，请重新打开物品栏后再试。";
 481: 	if (_iskorea > 0){_temperr = "기존 수첩 상태가 비정상입니다. 가방을 다시 열고 시도해 주세요.";}
 482: 	player.EndTalk(me, _temperr);
 483: 	return _olditem;
 484: 	}
 485: 
 486: 	string _damagedata = "0=:0:";
 487: 	string _leftdata,_rigtdata;
 488: 	int _find = _data.Find("|117|");
 489: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 490: 	_find = _data.Find("|123|");
 491: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 492: 	_find = _data.Find("|124|");
 493: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 494: 	_find = _data.Find("|125|");
 495: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 496: 	_find = _data.Find("|137|");
 497: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 498: 	_find = _data.Find("|153|");
 499: 	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
 500: 	
 501: 	string _usedata = _damagedata + "," + _data;
 502: 	
 503: 	item _item = player.AddItemEx("id:30000011", false);
 504: 	if (_item.IsNull())
 505: 	{
 506: 	string _tempfail = "背包空间不足，置换未完成，旧手册已保留。";
 507: 	if (_iskorea > 0){_tempfail = "가방 공간이 부족하여 교체하지 못했습니다. 기존 수첩은 그대로 보관됩니다.";}
 508: 	player.EndTalk(me, _tempfail);
 509: 	return _item;
 510: 	}
 511: 	string _mied = GetToolMied(_damagedata, _data, _iskorea);
 512: 	_item.SetExtraDesc(_mied);
 513: 	_item.SetString("SCORE", _usedata);
 514: 	player.InventorySynchItem(_item);
 515: 	player.DestroyItem(_olditem);
 516: 	return _item;
 517: }
```

