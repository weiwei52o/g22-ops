
//////////////////////////////////////////////////////////////////////////////////
server void OnLogin(character me)
{
	me.Echo("");
	me.SetPulseInterval(30, 40);
}
//////////////////////////////////////////////////////////////////////////////////
server void OnPulse(character me)
{
    
}
//////////////////////////////////////////////////////////////////////////////////
server void OnTalk(character me, character player, item giftItem)
{
	if (player.IsPet())
	{
		player.EndTalk(me, "");
		return;
	}
	
	if (player.GetItemNoWithClassId(30000011) < 1){player.EndTalk(me, "");return;}

	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	object_list cItemList = player.GetItemList(30000011);
	int _size = cItemList.GetSize();if (_size < 1){player.EndTalk(me, "Error");return;}
	item _item = (item)cItemList.GetValue(0);
	if (!_item.IsValid()){player.EndTalk(me, "Error");return;}
	
	string _data = _item.GetString("SCORE") + "";
	int _find = _data.Find(",");
	if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}
	
	string _desc = "";
	_desc += "　";
	_desc += "<button title='特效激活' keyword='@addgo'/>";
	_desc += "<button title='武器赋予特效' keyword='@weapon'/>";
	_desc += "<button title='未激活特效' keyword='@need'/>";
	_desc += "<button title='皮肤激活' keyword='@nums'/>";
	_desc += "<button title='设置伤害皮肤' keyword='@setword'/>";
	_desc += "<button title='未激活皮肤' keyword='@needword'/>";
	_desc += "<button title='特效纹章' keyword='@totem'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "　";
		_desc += "<button title='효과 활성화' keyword='@addgo'/>";
		_desc += "<button title='무기 부여 특효' keyword='@weapon'/>";
		_desc += "<button title='비활성화 보기' keyword='@need'/>";
		_desc += "<button title='문자 활성화' keyword='@nums'/>";
		_desc += "<button title='데미지 문자 설정' keyword='@setword'/>";
		_desc += "<button title='비활성화 문자' keyword='@needword'/>";
		_desc += "<button title='특수 효과 문장' keyword='@totem'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	int _open = 1;
	string _select;
	while(_open > 0)
	{
		player.ShowTalkMessage(me, _desc);
		_select = player.SelectInTalk();
		if (_select == `@end`){break;}
		
		if (_select == `@addgo`){_open = AddEffect(me, player, _item);}
		if (_select == `@weapon`){_open = WeaponEffect(me, player, _item);}
		if (_select == `@need`){_open = NeedEffect(me, player, _item);}
		if (_select == `@nums`){_open = AddWord(me, player, _item);}
		if (_select == `@setword`){_open = SetupDamageWord(me, player, _item);}
		if (_select == `@needword`){_open = ShowDamageWord(me, player, _item);}
		if (_select == `@totem`){if (AddTotem(me, player, _data) < 1){return;}_open = 0;}
	}

	player.EndTalk(me, "");
}
////////////////////////////////////////////////////////////////////////////////////////
server int AddWord(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;

	string _desc = "请选择激活方式";
	_desc += "<button title='激活单个' keyword='@one'/>";
	_desc += "<button title='全部激活' keyword='@all'/>";
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "활성화 방법을 선택하십시오.";
		_desc += "<button title='개별 활성화' keyword='@one'/>";
		_desc += "<button title='모두 활성화' keyword='@all'/>";
		_desc += "<button title='Back' keyword='@back'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	int _open = 0;
	if (_select == `@all`){_open = AddAllWord(me, player, _item);return _open;}

	_temp1 = "请选择皮肤";if (_iskorea > 0){_temp1 = "텍스트를 선택하십시오.";}
	player.ShowTalkMessage(me, _temp1+"<selectitem title='Select' stringid='*/wordwater/*' />");
	string _makekey = player.SelectInTalk();
	if (_makekey == `@cancel`){return 0;}
	int _findidx = _makekey.Find(`:`);
	if (_findidx < 0){player.EndTalk(me, "Error");return 0;}
	string _itemdata = _makekey.Mid(_findidx + 1);
	item cItem = player.FindItem(_itemdata.GetQuadWord());
	if (cItem.IsNull()){player.EndTalk(me, "Error");return 0;}
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _damagedata = "";if (_size > 0){_damagedata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	
	int _itemid = cItem.GetClassId();
	int _useindex = (_itemid % 1000);
	string _check = ":"+ToString(_useindex) + ":";
	int _find = _damagedata.Find(_check);
	_temp1 = "无法重复激活";if (_iskorea > 0){_temp1 = "다시 활성화할 수 없음";}
	if (_find > -1){player.ShowTalkMessage(me, _temp1);return 1;}
	
	item _itemcheck = player.FindItem(_itemdata.GetQuadWord());
	if (_itemcheck.IsNull()){player.EndTalk(me, "Error");return 0;}
	
	player.DestroyItem(_itemcheck);
	
	string _usedata = _damagedata + ToString(_useindex) + ":," + _effectdata;
	_item.SetString("SCORE", _usedata);
	string _mied = GetToolMied(_damagedata + ToString(_useindex) + ":", _effectdata, _iskorea);
	_item.SetExtraDesc(_mied);
	player.InventorySynchItem(_item);
	
	if (AddTotem(me, player, _usedata) < 1){return 0;}
	
	player.ShowTalkMessage(me, "Finish");
	return 1;
}
server int AddAllWord(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _damagedata = "";if (_size > 0){_damagedata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	
	int _idx,_itemid,_find;
	string _check;
	int _count = 0;
	for (_idx=1; _idx<21; _idx++)
	{
		_itemid = 30005000 + _idx;
		if (player.GetItemNoWithClassId(_itemid) < 1){continue;}
		_check = ":"+ToString(_idx) + ":";
		_find = _damagedata.Find(_check);
		if (_find > -1){continue;}
		_count++;
	}

	string _desc = "";
	_desc += "可激活数量: "+ToString(_count);
	if (_count > 0){_desc += "<br/>是否全部激活?";_desc += "<button title='全部激活' keyword='@go'/>";}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += "활성화 가능 수량: "+ToString(_count);
		if (_count > 0){_desc += "<br/>모두 활성화 여부?";_desc += "<button title='모두 활성화' keyword='@go'/>";}
		_desc += "<button title='Back' keyword='@back'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	
	string _enddata = "";
	_count = 0;
	for (_idx=1; _idx<21; _idx++)
	{
		_itemid = 30005000 + _idx;
		if (player.GetItemNoWithClassId(_itemid) < 1){continue;}
		_check = ":"+ToString(_idx) + ":";
		_find = _damagedata.Find(_check);
		if (_find > -1){continue;}
		player.RemoveItemCls(_itemid, 1);
		_count++;
		_enddata += ToString(_idx) + ":";
	}
	
	string _usedata = _damagedata + _enddata + "," + _effectdata;
	_item.SetString("SCORE", _usedata);
	string _mied = GetToolMied(_damagedata + _enddata, _effectdata, _iskorea);
	_item.SetExtraDesc(_mied);
	player.InventorySynchItem(_item);
	
	if (AddTotem(me, player, _usedata) < 1){return 0;}
	
	player.ShowTalkMessage(me, "Finish");
	return 0;
}
server int SetupDamageWord(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	_tempdata = "";if (_size > 0){_tempdata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	_templist = SplitString(_tempdata, "=");
	_size = _templist.GetSize();if (_size < 2){player.EndTalk(me, "Error");return 0;}
	string _data = (string)_templist.Get(1);
	meta_array _list = SplitString(_data, ":");
	_size = _list.GetSize();
	
	string _desc = "";
	_temp1 = "请选择需要使用的伤害皮肤";if (_iskorea > 0){_temp1 = "사용할 데미지 문자를 선택하세요";}
	_desc += _temp1;
	
	int _needpage = (_size - 1) / 10 + 1;
	int _idx,_value1;
	for (_idx=1; _idx<_needpage+1; _idx++)
	{
		_value1 = 100 + _idx - 1;
		_desc += "<button title='Page "+ToString(_idx)+"' keyword='@page"+ToString(_value1)+"'/>";
	}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	
	string _kindstr = _select.Right(2);
	int _kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 1){player.EndTalk(me, "Error");return 0;}
	int _start = _kindid * 10;int _end = _start + 9;
	
	_desc = "";
	_desc += _temp1;
	_desc += "<listbox page_size = '12' title = '' cancel = '@end'>";
	
	int _count = 0;
	int _index,_find;
	string _check,_nick;
	for (_idx=0; _idx<21; _idx++)
	{
		_check = ":"+ToString(_idx)+":";
		_find = _data.Find(_check);
		if (_find < 0){continue;}
		if (_count < _start){_count++;continue;}
		if (_count > _end){break;}
		_nick = GetWordNick(_idx);_index = 1000 + _idx;
		_desc += "<button title='"+_nick+"' keyword='@use"+ToString(_index)+"' />";
		_count++;
	}
	_desc += "</listbox>";
	player.ShowTalkMessage(me, _desc);
	_select = player.SelectInTalk();
	if (_select == `@end`){return 1;}
	if (_select == `@close`){return 1;}
	
	_kindstr = _select.Right(3);
	_kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 20){player.EndTalk(me, "Error");return 0;}

	string _usedata = ToString(_kindid) + "=" + _data + "," + _effectdata;
	_item.SetString("SCORE", _usedata);
	player.InventorySynchItem(_item);
	
	dungeon2 _dungeon = player.FindDungeon2();
	int _missionID = _dungeon.GetLinkedQuest();
	if (_missionID > 0)
	{
		party _party = player.GetParty();
		if (!_party.IsValid() || player.IsPartyLeader()){_dungeon.SetData("DamageType", _kindid);}
	}

	player.EndTalk(me, "Finish");
	return 0;
}
server int ShowDamageWord(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	_tempdata = "";if (_size > 0){_tempdata = (string)_templist.Get(0);}
	_templist = SplitString(_tempdata, "=");
	_size = _templist.GetSize();if (_size < 2){player.EndTalk(me, "Error");return 0;}
	string _data = (string)_templist.Get(1);
	meta_array _list = SplitString(_data, ":");
	_size = _list.GetSize();
	
	string _desc = "";
	_temp1 = "请点击伤害皮肤样式";if (_iskorea > 0){_temp1 = "문자 스타일을 클릭하십시오.";}
	_desc += _temp1;
	
	int _needcount = 21 - _size;
	int _needpage = (_needcount - 1) / 10 + 1;
	int _idx,_value1;
	for (_idx=1; _idx<_needpage+1; _idx++)
	{
		_value1 = 100 + _idx - 1;
		_desc += "<button title='Page "+ToString(_idx)+"' keyword='@page"+ToString(_value1)+"'/>";
	}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	
	string _kindstr = _select.Right(2);
	int _kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 1){player.EndTalk(me, "Error");return 0;}
	int _start = _kindid * 10;int _end = _start + 9;
	
	_desc = "";
	_desc += _temp1;
	_desc += "<listbox page_size = '12' title = '' cancel = '@end'>";
	
	int _count = 0;
	int _index,_find;
	string _check,_nick;
	for (_idx=1; _idx<21; _idx++)
	{
		_check = ":"+ToString(_idx)+":";
		_find = _data.Find(_check);
		if (_find > -1){continue;}
		if (_count < _start){_count++;continue;}
		if (_count > _end){break;}
		_nick = GetWordNick(_idx);_index = 1000 + _idx;
		_desc += "<button title='"+_nick+"' keyword='@use"+ToString(_index)+"' />";
		_count++;
	}
	_desc += "</listbox>";
	player.ShowTalkMessage(me, _desc);
	_select = player.SelectInTalk();
	if (_select == `@end`){return 1;}
	if (_select == `@close`){return 1;}
	
	_kindstr = _select.Right(3);
	_kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 20){player.EndTalk(me, "Error");return 0;}

	ShowWordImage(player, _kindid);
	return 1;
}
server string GetWordNick(int _index)
{
	string _desc = "";
	switch(_index)
	{
		case(0){_desc = "不显示";}case(1){_desc = "骑士伤害皮肤(赛博-小)";}case(2){_desc = "骑士伤害皮肤(赛博-大)";}case(3){_desc = "骑士伤害皮肤(绿光-小)";}case(4){_desc = "骑士伤害皮肤(绿光-大)";}
		case(5){_desc = "骑士伤害皮肤(蓝光-小)";}case(6){_desc = "骑士伤害皮肤(蓝光-大)";}case(7){_desc = "骑士伤害皮肤(暗夜-小)";}case(8){_desc = "骑士伤害皮肤(暗夜-大)";}case(9){_desc = "骑士伤害皮肤(果绿-小)";}
		case(10){_desc = "骑士伤害皮肤(果绿-大)";}case(11){_desc = "骑士伤害皮肤(水世界-小)";}case(12){_desc = "骑士伤害皮肤(水世界-大)";}case(13){_desc = "骑士伤害皮肤(生机-小)";}case(14){_desc = "骑士伤害皮肤(生机-大)";}
		case(15){_desc = "骑士伤害皮肤(柠檬-小)";}case(16){_desc = "骑士伤害皮肤(柠檬-大)";}case(17){_desc = "骑士伤害皮肤(朋克-小)";}case(18){_desc = "骑士伤害皮肤(朋克-大)";}case(19){_desc = "骑士伤害皮肤(红白-小)";}
		case(20){_desc = "骑士伤害皮肤(红白-大)";}
	}
	return _desc;
}
////////////////////////////////////////////////////////////////////////////////////////
	server int AddTotem(character me, character player, string _data)
{
	meta_array _templist = SplitString(_data, ",");
	int _size = _templist.GetSize();
	string _damagedata = "";if (_size > 0){_damagedata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	
	meta_array _dmglist = SplitString(_damagedata, ":");
	int _count1 = _dmglist.GetSize() - 2;
	meta_array _efflist = SplitString(_effectdata, "|");
	int _count2 = _efflist.GetSize();
	int _level = _count1 + _count2;if (_level < 5){_level = 5;}
	
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1;
	object_list _oldtotemlist = player.GetItemList(30000012);
	int _oldtotemsize = _oldtotemlist.GetSize();
	int _oldidx;
	item _oldtotem;
	item _item = player.AddItemEx("id:30000012", true);
	if (_item.IsNull())
	{
		_temp1 = "背包空间不足, 图腾未变更, 原图腾与属性完整保留";if (_iskorea > 0){_temp1 = "인벤토리 공간이 부족합니다. 토템은 변경되지 않았습니다.";}
		player.EndTalk(me, _temp1);
		return 0;
	}
	for (_oldidx=0; _oldidx<_oldtotemsize; _oldidx++)
	{
		_oldtotem = (item)_oldtotemlist.GetValue(_oldidx);
		if (!_oldtotem.IsValid()){continue;}
		player.DestroyItem(_oldtotem);
	}
	
	int _base1 = 18 * _level;if (_base1 < 1){_base1 = 1;}//4维
	int _base2 = 30 * _level;if (_base2 < 1){_base2 = 1;}//3色
	int _base3 = 8 * _level;if (_base3 < 1){_base3 = 1;}//魔攻
	int _base4 = _level + 0;if (_base4 < 1){_base4 = 1;}//防
	float _fbase1 = 0.003 * _level;int _base5 = _fbase1 * 100;
	_item.SetU16(`ISBSTR`, _base1);
	_item.SetU16(`ISBDEX`, _base1);
	_item.SetU16(`ISBINT`, _base1);
	_item.SetU16(`ISBWILL`, _base1);
	_item.SetU16("ISBDEFENSE", _base4);//防御
	_item.SetU16("ISBMAGICDMG", _base3);//魔法攻击
	//_item.SetU16("IMTSU", 5);//移动速度 10=10%
	//_item.SetU16("ISBBALANCE", 11);//平衡
	
	_item.SetFloat("MDEF", _base4);//魔防
	_item.SetFloat("ISBCRIDMG", _fbase1);//爆伤1=100%爆伤
	_item.SetFloat("ISBLIFE", _base2);
	_item.SetFloat("ISBMANA", _base2);
	_item.SetFloat("ISBSTAM", _base2);
	
	//等级
	_item.SetU32("UCTCI1", _level);
	_item.SetU32("UCTCI2", _level);
	_item.SetU32("UCTCI3", _level);
	_item.SetU32("UCTCI4", _level);
	_item.SetU32("UCTCI5", _level);
	_item.SetU32("UCTCI6", _level);
	_item.SetU32("UCTCI7", _level);
	_item.SetU32("UCTCI8", _level);
	_item.SetU32("UCTCI9", _level);
	_item.SetU32("UCTCI10", _level);
	_item.SetU32("UCTCI11", _level);
	//种类索引 //UCTCV 0=力量 1=防御 2=HP 3=意志 4=SP 5=幸运 6=大伤 7=爆伤 8=平衡 9=智力 10=敏捷 11=暴击 12=MP 13=魔防 14=魔法攻击
	_item.SetU32("UCTCV1", 7);//爆伤
	_item.SetU32("UCTCV2", 2);//HP
	_item.SetU32("UCTCV3", 12);//MP
	_item.SetU32("UCTCV4", 4);//SP
	_item.SetU32("UCTCV5", 14);//魔法攻击
	_item.SetU32("UCTCV6", 0);//力
	_item.SetU32("UCTCV7", 9);//智
	_item.SetU32("UCTCV8", 10);//敏
	_item.SetU32("UCTCV9", 3);//意
	_item.SetU32("UCTCV10", 1);//防
	_item.SetU32("UCTCV11", 13);//魔防
	//总值
	_item.SetU16("UCTVI1", _base5);
	_item.SetU16("UCTVI2", _base2);
	_item.SetU16("UCTVI3", _base2);
	_item.SetU16("UCTVI4", _base2);
	_item.SetU16("UCTVI5", _base3);
	_item.SetU16("UCTVI6", _base1);
	_item.SetU16("UCTVI7", _base1);
	_item.SetU16("UCTVI8", _base1);
	_item.SetU16("UCTVI9", _base1);
	_item.SetU16("UCTVI10", _base4);
	_item.SetU16("UCTVI11", _base4);
	player.InventorySynchItem(_item);
	return 1;
}
//置换手册
server item UpdateTool(character me, character player, string _data, int _iskorea)
{
	player.RemoveItemCls(30000011);

	string _damagedata = "0=:0:";
	string _leftdata,_rigtdata;
	int _find = _data.Find("|117|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	_find = _data.Find("|123|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	_find = _data.Find("|124|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	_find = _data.Find("|125|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	_find = _data.Find("|137|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	_find = _data.Find("|153|");
	if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
	
	string _usedata = _damagedata + "," + _data;
	
	item _item = player.AddItemEx("id:30000011", false);
	string _mied = GetToolMied(_damagedata, _data, _iskorea);
	_item.SetExtraDesc(_mied);
	_item.SetString("SCORE", _usedata);
	player.InventorySynchItem(_item);
	return _item;
}
server string GetToolMied(string _damagedata, string _effectdata, int _iskorea)
{
	string _desc = "";
	
	meta_array _dmglist = SplitString(_damagedata, ":");
	int _count1 = _dmglist.GetSize() - 2;
	meta_array _efflist = SplitString(_effectdata, "|");
	int _count2 = _efflist.GetSize();
	int _total = _count1 + _count2;
	
	_desc = "<color=5>";
	if (_total > 200){_desc += "对深渊族追加伤害增加40%\n";if (_iskorea > 0){_desc += "심연족에게 추가 피해 증가 40%\n";}}
	else if (_total > 140){_desc += "对深渊族追加伤害增加30%\n";if (_iskorea > 0){_desc += "심연족에게 추가 피해 증가 30%\n";}}
	else if (_total > 100){_desc += "对深渊族追加伤害增加20%\n";if (_iskorea > 0){_desc += "심연족에게 추가 피해 증가 20%\n";}}
	else if (_total > 50){_desc += "对深渊族追加伤害增加10%\n";if (_iskorea > 0){_desc += "심연족에게 추가 피해 증가 10%\n";}}
	_desc += "\n";
	_desc += "已激活皮肤:"+ToString(_count1)+".\n";if (_iskorea > 0){_desc = "활성화된 문자 :"+ToString(_count1)+".\n";}
	_desc += "已激活特效:"+ToString(_count2)+".";if (_iskorea > 0){_desc = "활성화된 레시피:"+ToString(_count2)+".";}
	
	return _desc;
}
/////////////////////////////////////////////////////////////////////////////////////////////
server int NeedEffect(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _data = "";if (_size > 1){_data = (string)_templist.Get(1);}
	meta_array _list = SplitString(_data, "|");
	_size = _list.GetSize();
	int _maxcount = 149;//最大数量
	int _maxindex = 155;//最大索引
	int _needcount = _maxcount - _size;
	
	_temp1 = "配方已全部激活";if (_iskorea > 0){_temp1 = "레시피가 모두 활성화되었습니다.";}
	if (_needcount < 1){player.ShowTalkMessage(me, _temp1);return 1;}
	
	string _desc = "　";
	int _idx,_value1;
	int _needpage = (_needcount - 1) / 15 + 1;
	for (_idx=1; _idx<_needpage+1; _idx++)
	{
		_value1 = 100 + _idx;
		_desc += "<button title='Page "+ToString(_idx)+"' keyword='@page"+ToString(_value1)+"'/>";
	}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@back`){return 1;}
	if (_select == `@end`){return 0;}
	string _kindstr = _select.Right(2);
	int _kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 10){return 0;}
	
	int _start = (_kindid - 1) * 15;
	int _end = _kindid * 15 - 1;
	int _count = 0;
	int _find;
	string _check,_nick;
	_desc = "";
	_desc += "　<listbox page_size = '15' title = 'Select Effect' cancel = '@end'>";
	for (_idx=0; _idx<_maxindex; _idx++)
	{
		_check = "|" + ToString(_idx) + "|";
		_find = _data.Find(_check);
		if (_find > -1){continue;}
		_nick = GetEffectNick(_idx);
		if (_nick == ""){continue;}
		if (_count > _end){break;}
		if (_count < _start){_count++;continue;}
		_desc += "<button title='"+_nick+"' keyword='@use0' />";
		_count++;
	}
	_desc += "</listbox>";
	player.ShowTalkMessage(me, _desc);
	_select = player.SelectInTalk();

	return 1;
}
server int WeaponEffect(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;

	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _data = "";if (_size > 1){_data = (string)_templist.Get(1);}
	meta_array _list = SplitString(_data, "|");
	_size = _list.GetSize();
	
	_temp1 = "未激活特效配方";if (_iskorea > 0){_temp1 = "비활성화 효과 레시피";}
	if (_size < 1){player.EndTalk(me, _temp1);return 1;}
	
	_temp1 = "请选择武器";if (_iskorea > 0){_temp1 = "무기를 선택하세요";}
	player.ShowTalkMessage(me, _temp1+"<selectitem title='Select' stringid='*/weapon/*' />");
	string _makekey = player.SelectInTalk();
	if (_makekey == `@cancel`){return 0;}
	int _findidx = _makekey.Find(`:`);
	if (_findidx < 0){player.EndTalk(me, "Error");return 0;}
	string _itemdata = _makekey.Mid(_findidx + 1);
	item cItem = player.FindItem(_itemdata.GetQuadWord());
	if (cItem.IsNull()){player.EndTalk(me, "Error");return 0;}
	
	string _desc = "";
	_temp1 = "请选择攻击特效";if (_iskorea > 0){_temp1 = "공격 효과 선택하세요";}
	_desc = _temp1;
	if (_size < 17){_desc += GetEffectUseable(me, player, _list, 0, 16);}
	if (_size > 16){_desc += "<button title='Page 1' keyword='@page00'/>";_desc += "<button title='Page 2' keyword='@page01'/>";}
	if (_size > 32){_desc += "<button title='Page 3' keyword='@page02'/>";}
	if (_size > 48){_desc += "<button title='Page 4' keyword='@page03'/>";}
	if (_size > 64){_desc += "<button title='Page 5' keyword='@page04'/>";}
	if (_size > 80){_desc += "<button title='Page 6' keyword='@page05'/>";}
	if (_size > 96){_desc += "<button title='Page 7' keyword='@page06'/>";}
	if (_size > 112){_desc += "<button title='Page 8' keyword='@page07'/>";}
	if (_size > 128){_desc += "<button title='Page 9' keyword='@page08'/>";}
	if (_size > 144){_desc += "<button title='Page 10' keyword='@page09'/>";}
	if (_size > 160){_desc += "<button title='Page 11' keyword='@page10'/>";}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@back`){return 1;}
	if (_select == `@end`){return 0;}
	string _page = _select.Left(5);
	string _kindstr;
	int _kindid,_value1,_value2;
	if (_page == "@page")
	{
		_kindstr = _select.Right(2);
		_kindid = _kindstr.GetInteger();
		_value1 = _kindid * 16;
		_value2 = (_kindid + 1) * 16;
		_desc = _temp1;
		_desc += GetEffectUseable(me, player, _list, _value1, _value2);
		player.ShowTalkMessage(me, _desc);
		_select = player.SelectInTalk();
		if (_select == `@end`){return 1;}
	}
	_kindstr = _select.Right(3);
	_kindid = _kindstr.GetInteger();
	if (_kindid < 0 || _kindid > 160){return 0;}
	
	string _effnick = GetEffectNick(_kindid);
	_desc = "<color=1>攻击特效变更: "+_effnick;if (_iskorea > 0){_desc = "<color=1>공격 효과 변경: "+_effnick;}
	cItem.SetExtraDesc(_desc);
	cItem.SetU32("EFF_T", _kindid);
	player.InventorySynchItem(cItem);
	player.ShowTalkMessage(me, "Finish");
	
	return 0;
}
server string GetEffectUseable(character me, character player, meta_array _list, int _start, int _end)
{
	int _size = _list.GetSize();
	string _desc = "";
	string _nick;
	int _idx,_value1,_value2;
	_desc += "　<listbox page_size = '16' title = 'Select Effect' cancel = '@end'>";
	for (_idx=_start; _idx<_end; _idx++)
	{
		if (_idx >= _size){break;}
		_value1 = ((string)_list.Get(_idx)).GetInteger();
		_value2 = 1000 + _value1;
		_nick = GetEffectNick(_value1);
		_desc += "<button title='"+_nick+"' ";
		_desc += "keyword='@use"+ToString(_value2)+"' />";
	}
	_desc += "</listbox>";
	return _desc;
}
server string GetEffectNick(int _index)
{
	string _desc = "";
	switch(_index)
	{
		case(0){_desc = "火花A";}case(1){_desc = "火花B";}case(2){_desc = "火花C";}case(3){_desc = "火花D";}case(4){_desc = "火花E";}
		case(5){_desc = "火花F";}case(6){_desc = "火花G";}case(7){_desc = "爆发A";}case(8){_desc = "爆发B";}case(9){_desc = "爆发C";}
		case(10){_desc = "爆发D";}case(11){_desc = "爆发E";}case(12){_desc = "爆发F";}case(13){_desc = "羽毛A";}case(14){_desc = "羽毛B";}
		case(15){_desc = "羽毛C";}case(16){_desc = "羽毛D";}case(17){_desc = "羽毛E";}case(18){_desc = "羽毛F";}case(19){_desc = "金光A";}
		case(20){_desc = "金光B";}case(21){_desc = "光之粉";}case(22){_desc = "花瓣";}case(23){_desc = "黑雾";}case(24){_desc = "红骷髅";}
		case(25){_desc = "优雅的蝴蝶";}case(26){_desc = "七彩之星";}case(27){_desc = "雷火";}case(28){_desc = "渡鸦";}case(29){_desc = "黑鸦";}
		case(30){_desc = "白鸦";}case(31){_desc = "可爱之星";}case(32){_desc = "水泡";}case(33){_desc = "水滴";}case(34){_desc = "深渊之力";}
		case(35){_desc = "花之风暴";}case(36){_desc = "烈火";}case(37){_desc = "幽魂";}case(38){_desc = "万圣节幽灵";}case(39){_desc = "万圣节糖果";}
		case(40){_desc = "碎片";}case(41){_desc = "寒冬之泪";}case(42){_desc = "心型";}case(43){_desc = "冰锥";}case(44){_desc = "音乐光华";}
		case(45){_desc = "黑洞";}case(46){_desc = "珠宝";}case(47){_desc = "幻想迷雾";}case(48){_desc = "闪烁的泉水";}case(49){_desc = "热气腾腾";}
		case(50){_desc = "死亡气息";}case(51){_desc = "染料";}case(52){_desc = "色彩";}case(53){_desc = "余音绕梁";}case(54){_desc = "刀刃";}
		case(55){_desc = "金光一击";}case(56){_desc = "疾风";}case(57){_desc = "爆竹";}case(58){_desc = "魅惑之香";}case(59){_desc = "银河";}
		case(60){_desc = "叶之旅";}case(61){_desc = "浪涛";}case(62){_desc = "海边散步";}case(63){_desc = "梦魔";}case(64){_desc = "星之碎片";}
		case(65){_desc = "蓝炎爆发";}case(66){_desc = "粉星";}case(67){_desc = "火焰喷射";}case(68){_desc = "雷击";}case(69){_desc = "毒雾";}
		case(70){_desc = "黑雾";}case(71){_desc = "元素之火";}case(72){_desc = "元素之雷";}case(73){_desc = "元素之冰";}case(74){_desc = "棉花糖云";}
		case(75){_desc = "甜蜜步伐";}case(76){_desc = "圣诞";}case(77){_desc = "雪花";}case(78){_desc = "风之壁障";}case(79){_desc = "蓝色旋涡";}
		case(80){_desc = "吹雪";}case(81){_desc = "红色雷团";}case(82){_desc = "次元光波";}case(83){_desc = "扑通扑通";}case(84){_desc = "醇香咖啡豆";}
		case(85){_desc = "黑炎爆发";}case(86){_desc = "红炎爆发";}case(87){_desc = "青炎爆发";}case(88){_desc = "红色闪电";}case(89){_desc = "黄色闪电";}
		case(90){_desc = "黑暗闪电";}case(91){_desc = "大灾变地狱火";}case(92){_desc = "永恒之地狱火";}case(93){_desc = "恶魔地狱火";}case(94){_desc = "梦幻泡泡";}
		case(95){_desc = "手里剑乱射";}case(96){_desc = "玻璃蝴蝶";}case(97){_desc = "玻璃水晶";}case(98){_desc = "血雾";}case(99){_desc = "青雾";}
		case(100){_desc = "猩红之爪";}case(101){_desc = "圣光普照";}case(102){_desc = "五雷轰顶";}case(103){_desc = "火墙";}case(104){_desc = "海蝴蝶";}
		case(105){_desc = "海蓝闪电";}case(106){_desc = "黑暗物质";}case(107){_desc = "黑色漩涡";}case(108){_desc = "白色暴击";}case(109){_desc = "月光之尘";}
		case(110){_desc = "时间之轮";}case(111){_desc = "守护月球";}case(112){_desc = "亚凡光波";}case(113){_desc = "血夜";}case(114){_desc = "鲜血爆发";}
		case(115){_desc = "冰晶";}case(116){_desc = "红色五雷轰顶";}case(117){_desc = "";}case(118){_desc = "蓝色爱心爆发";}case(119){_desc = "紫色爱心爆发";}
		case(120){_desc = "黑暗普照";}case(121){_desc = "虚无普照";}case(122){_desc = "次元方块";}case(123){_desc = "";}case(124){_desc = "";}
		case(125){_desc = "";}case(126){_desc = "一闪";}case(127){_desc = "月下一闪";}case(128){_desc = "灵魂粉碎";}case(129){_desc = "残酷的灵魂粉碎";}
		case(130){_desc = "影龙";}case(131){_desc = "火龙";}case(132){_desc = "大黑雾";}case(133){_desc = "花艺师A";}case(134){_desc = "绝对窒息";}
		case(135){_desc = "花艺师B";}case(136){_desc = "粉色风刃";}case(137){_desc = "";}case(138){_desc = "爱怜悯";}case(139){_desc = "心电图";}
		case(140){_desc = "水之波动";}case(141){_desc = "水雾";}case(142){_desc = "红色暴击";}case(143){_desc = "电流冲击";}case(144){_desc = "青焰";}
		case(145){_desc = "死亡之眼";}case(146){_desc = "沙尘暴";}case(147){_desc = "绝对致命";}case(148){_desc = "沙暴";}case(149){_desc = "黑刺";}
		case(150){_desc = "火焰喷发";}case(151){_desc = "雷奈落";}case(152){_desc = "寒气";}case(153){_desc = "";}case(154){_desc = "光彩";}
	}
	return _desc;
}
server int AddEffect(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;

	string _desc = "请选择激活方式";
	_desc += "<button title='激活单个' keyword='@one'/>";
	_desc += "<button title='全部激活' keyword='@all'/>";
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "활성화 방법을 선택하십시오.";
		_desc += "<button title='개별 활성화' keyword='@one'/>";
		_desc += "<button title='모두 활성화' keyword='@all'/>";
		_desc += "<button title='Back' keyword='@back'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	int _open = 0;
	if (_select == `@all`){_open = AddAllEffect(me, player, _item);return _open;}

	_temp1 = "请选择特效药水";if (_iskorea > 0){_temp1 = "특효약을 선택하세요";}
	player.ShowTalkMessage(me, _temp1+"<selectitem title='Select' stringid='*/effectwater/*' />");
	string _makekey = player.SelectInTalk();
	if (_makekey == `@cancel`){return 0;}
	int _findidx = _makekey.Find(`:`);
	if (_findidx < 0){player.EndTalk(me, "Error");return 0;}
	string _itemdata = _makekey.Mid(_findidx + 1);
	item cItem = player.FindItem(_itemdata.GetQuadWord());
	if (cItem.IsNull()){player.EndTalk(me, "Error");return 0;}
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _damagedata = "";if (_size > 0){_damagedata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	
	int _itemid = cItem.GetClassId();
	int _useindex = (_itemid % 1000) - 100;
	string _check = "|"+ToString(_useindex) + "|";
	int _find = _effectdata.Find(_check);
	_temp1 = "无法重复激活";if (_iskorea > 0){_temp1 = "다시 활성화할 수 없음";}
	if (_find > -1){player.ShowTalkMessage(me, _temp1);return 1;}
	
	item _itemcheck = player.FindItem(_itemdata.GetQuadWord());
	if (_itemcheck.IsNull()){player.EndTalk(me, "Error");return 0;}
	
	player.DestroyItem(_itemcheck);
	
	meta_array _list = SplitString(_effectdata, "|");
	_size = _list.GetSize() + 1;
	
	string _frt = "";if (_size < 2){_frt = "|";}
	string _usedata = _damagedata + "," + _frt + _effectdata + ToString(_useindex) + "|";
	_item.SetString("SCORE", _usedata);
	string _mied = GetToolMied(_damagedata, _effectdata + ToString(_useindex) + "|", _iskorea);
	_item.SetExtraDesc(_mied);
	player.InventorySynchItem(_item);
	
	if (AddTotem(me, player, _usedata) < 1){return 0;}
	
	player.ShowTalkMessage(me, "Finish");
	return 1;
}
server int AddAllEffect(character me, character player, item _item)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _tempdata = _item.GetString("SCORE") + "";
	meta_array _templist = SplitString(_tempdata, ",");
	int _size = _templist.GetSize();
	string _damagedata = "";if (_size > 0){_damagedata = (string)_templist.Get(0);}
	string _effectdata = "";if (_size > 1){_effectdata = (string)_templist.Get(1);}
	
	int _idx,_itemid,_find;
	string _check;
	int _count = 0;
	for (_idx=0; _idx<160; _idx++)
	{
		_itemid = 30000100 + _idx;
		if (player.GetItemNoWithClassId(_itemid) < 1){continue;}
		_check = "|"+ToString(_idx) + "|";
		_find = _effectdata.Find(_check);
		if (_find > -1){continue;}
		_count++;
	}

	string _desc = "";
	_desc += "可激活数量: "+ToString(_count);
	if (_count > 0){_desc += "<br/>是否全部激活?";_desc += "<button title='全部激活' keyword='@go'/>";}
	_desc += "<button title='Back' keyword='@back'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += "활성화 가능 수량: "+ToString(_count);
		if (_count > 0){_desc += "<br/>모두 활성화 여부?";_desc += "<button title='모두 활성화' keyword='@go'/>";}
		_desc += "<button title='Back' keyword='@back'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@end`){return 0;}
	if (_select == `@back`){return 1;}
	
	string _enddata = "";
	_count = 0;
	for (_idx=0; _idx<160; _idx++)
	{
		_itemid = 30000100 + _idx;
		if (player.GetItemNoWithClassId(_itemid) < 1){continue;}
		_check = "|"+ToString(_idx) + "|";
		_find = _effectdata.Find(_check);
		if (_find > -1){continue;}
		player.RemoveItemCls(_itemid, 1);
		_count++;
		_enddata += ToString(_idx) + "|";
	}
	
	meta_array _list = SplitString(_effectdata, "|");
	_size = _list.GetSize();
	int _total = _size + _count;
	
	string _frt = "";if (_size < 1){_frt = "|";}
	string _usedata = _damagedata + "," + _frt + _effectdata + _enddata;
	_item.SetString("SCORE", _usedata);
	string _mied = GetToolMied(_damagedata, _effectdata + _enddata, _iskorea);
	_item.SetExtraDesc(_mied);
	player.InventorySynchItem(_item);
	
	if (AddTotem(me, player, _usedata) < 1){return 0;}
	
	player.ShowTalkMessage(me, "Finish");
	return 0;
}
////////////////////////////////////////////////////////////////////////////////
server void ShowWordImage(character player, int _dmgtype)
{
	string _desc = "";
	_desc += "<option imagepath='data\\gfx\\gui\\damage\\crit1001.dds' imageX1='0' imageY1='0' imageX2='0' imageY2='0' offsetHeight='280' screenWidth='1920' screenHeight='1080' >";
	_desc += "<OptionData time='5000' startAlpha='1.0' endAlpha='1.0' />";
	_desc += GetDamageLineString(_dmgtype, 0);
	_desc += GetDamageLineString(_dmgtype, 1);
	_desc += GetDamageLineString(_dmgtype, 2);
	_desc += GetDamageLineString(_dmgtype, 3);
	_desc += GetDamageLineString(_dmgtype, 4);
	_desc += GetDamageLineString(_dmgtype, 5);
	_desc += GetDamageLineString(_dmgtype, 6);
	_desc += GetDamageLineString(_dmgtype, 7);
	_desc += GetDamageLineString(_dmgtype, 8);
	_desc += GetDamageLineString(_dmgtype, 9);
	_desc += "</option>";
	player.ShowImage(_desc);
}
server string GetDamageLineString(int _dmgtype, int _line)
{
	string _desc = "";
	int _damage = 123456789;
	int _crit = 1;
	int _count = 0;
	if (_damage > 999999999){_count = 10;}
	else if (_damage > 99999999){_count = 9;}
	else if (_damage > 9999999){_count = 8;}
	else if (_damage > 999999){_count = 7;}
	else if (_damage > 99999){_count = 6;}
	else if (_damage > 9999){_count = 5;}
	else if (_damage > 999){_count = 4;}
	else if (_damage > 99){_count = 3;}
	else if (_damage > 9){_count = 2;}
	else if (_damage > -1){_count = 1;}
	
	int _typeindex = 1000 + _dmgtype;if (_line < 1){_typeindex = 2000 + _dmgtype;}
	string _data = GetWordValue(_typeindex);
	meta_array _list = SplitString(_data, ",");
	int _wid = ((string)_list.Get(0)).GetInteger();
	int _hei = ((string)_list.Get(1)).GetInteger();
	int _off = ((string)_list.Get(2)).GetInteger();
	int _critwid = ((string)_list.Get(3)).GetInteger();
	int _crithei = ((string)_list.Get(4)).GetInteger();
	int _lineoffy = _line * _off * -1;
	
	int _value = 0;
	if (_damage > 999999999)
	{
		_value = (_damage / 1000000000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 10, _wid, _hei, _lineoffy);
	}
	if (_damage > 99999999)
	{
		_value = (_damage / 100000000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 9, _wid, _hei, _lineoffy);
	}
	if (_damage > 9999999)
	{
		_value = (_damage / 10000000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 8, _wid, _hei, _lineoffy);
	}
	if (_damage > 999999)
	{
		_value = (_damage / 1000000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 7, _wid, _hei, _lineoffy);
	}
	if (_damage > 99999)
	{
		_value = (_damage / 100000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 6, _wid, _hei, _lineoffy);
	}
	if (_damage > 9999)
	{
		_value = (_damage / 10000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 5, _wid, _hei, _lineoffy);
	}
	if (_damage > 999)
	{
		_value = (_damage / 1000) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 4, _wid, _hei, _lineoffy);
	}
	if (_damage > 99)
	{
		_value = (_damage / 100) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 3, _wid, _hei, _lineoffy);
	}
	if (_damage > 9)
	{
		_value = (_damage / 10) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 2, _wid, _hei, _lineoffy);
	}
	if (_damage > -1)
	{
		_value = (_damage / 1) % 10;
		_desc += GetDamageNumberString(_typeindex, _value, _line, _count, 1, _wid, _hei, _lineoffy);
	}
	if (_crit > 0){_desc += GetDamageCritString(_typeindex, _count, _crithei, _crithei, _lineoffy);}
	
	return _desc;
}
server string GetDamageNumberString(int _type, int _value, int _line, int _count, int _pos, int _wid, int _hei, int _offy)
{
	int _tx1 = _value * _wid;
	int _tx2 = _tx1 + _wid;
	int _offx = _count * _wid / -2 + (_count - _pos) * _wid;
	
	string _desc = "";
	_desc += "<subImage imagepath='data\\gfx\\gui\\damage\\damage"+ToString(_type)+".dds'";
	_desc += " imageX1='"+ToString(_tx1)+"' imageY1='0' imageX2='"+ToString(_tx2)+"' imageY2='"+ToString(_hei)+"'";
	_desc += " offsetX='"+ToString(_offx)+"' offsetY='"+ToString(_offy)+"' />";
	return _desc;
}
server string GetDamageCritString(int _type, int _count, int _wid, int _hei, int _offy)
{
	string _desc = "";
	int _offx = _count * _wid / 2 + 2;
	int _off = _offy + 2;
	
	_desc += "<subImage imagepath='data\\gfx\\gui\\damage\\crit"+ToString(_type)+".dds'";
	_desc += " imageX1='0' imageY1='0' imageX2='"+ToString(_wid)+"' imageY2='"+ToString(_hei)+"'";
	_desc += " offsetX='"+ToString(_offx)+"' offsetY='"+ToString(_off)+"' />";
	return _desc;
}
server string GetWordValue(int _index)
{
	string _desc = "";
	switch(_index)
	{
		case(1001){_desc = "24,28,28,24,24";}case(2001){_desc = "36,42,28,36,36";}
		case(1002){_desc = "36,48,42,36,36";}case(2002){_desc = "48,56,42,48,48";}
		case(1003){_desc = "24,28,28,24,24";}case(2003){_desc = "36,42,28,36,36";}
		case(1004){_desc = "36,48,40,36,36";}case(2004){_desc = "48,56,40,48,48";}
		case(1005){_desc = "24,28,28,24,24";}case(2005){_desc = "36,42,28,36,36";}
		case(1006){_desc = "36,48,42,36,36";}case(2006){_desc = "48,56,42,48,48";}
		case(1007){_desc = "24,28,28,24,24";}case(2007){_desc = "36,42,28,36,36";}
		case(1008){_desc = "36,48,42,36,36";}case(2008){_desc = "48,56,42,48,48";}
		case(1009){_desc = "24,28,28,24,24";}case(2009){_desc = "36,42,28,36,36";}
		case(1010){_desc = "36,42,42,36,36";}case(2010){_desc = "48,56,42,48,48";}
		
		case(1011){_desc = "24,28,28,24,24";}case(2011){_desc = "36,42,28,36,36";}
		case(1012){_desc = "36,48,42,36,36";}case(2012){_desc = "48,56,42,48,48";}
		case(1013){_desc = "24,28,28,24,24";}case(2013){_desc = "36,42,28,36,36";}
		case(1014){_desc = "36,48,42,36,36";}case(2014){_desc = "48,56,42,48,48";}
		case(1015){_desc = "24,28,28,24,24";}case(2015){_desc = "36,42,28,36,36";}
		case(1016){_desc = "36,48,42,36,36";}case(2016){_desc = "48,56,42,48,48";}
		
		case(1017){_desc = "24,28,28,24,24";}case(2017){_desc = "36,42,28,36,36";}
		case(1018){_desc = "36,48,42,36,36";}case(2018){_desc = "48,56,42,48,48";}
		case(1019){_desc = "24,28,28,24,24";}case(2019){_desc = "36,42,28,36,36";}
		case(1020){_desc = "36,48,42,36,36";}case(2020){_desc = "48,56,42,48,48";}
	}
	return _desc;
}
////////////////////////////////////////////////////////////////////////////////
server meta_array SplitString(string orgStr, string spltStr)
{
	return SplitStringEx(orgStr, spltStr);
}

