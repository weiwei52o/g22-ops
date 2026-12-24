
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
	
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	party _party = player.GetParty();
	object_list _partyList = _party.GetMemberList();
	int _count = _party.GetMemberNo();
	if (_count != 2){player.EndTalk(me, "");return;}
	
	int _level = player.GetCumLevel() + player.GetLevel();
	if (_level >= 10000){player.EndTalk(me, "");return;}
	
	if (player.GetItemNoWithClassId(50002014) < 1){player.EndTalk(me, "");return;}
	if (player.GetItemNoWithClassId(50002015) > 0){player.EndTalk(me, "");return;}
	
	character _role;
	_role = (character)_partyList.GetValue(0);
	if (!_role.IsValid()){player.EndTalk(me, _temp1);return;}
	string _nick = _role.GetGeneralName();
	string _base = player.GetGeneralName();
	if (_nick == _base){_role = (character)_partyList.GetValue(1);}
	if (!_role.IsValid()){player.EndTalk(me, _temp1);return;}
	_nick = _role.GetGeneralName();
	
	string _desc = "";
	_desc += "收到 "+_nick+" 的活动邀请, 希望你作为参与者参加活动<br/>";
	_desc += "达成累积等级10000, 和邀请者一起与黑市商人对话领取活动奖励<br/>";
	_desc += "确定参加后萌新凭证将被移除";
	_desc += "<button title='同意参加' keyword='@go' />";
	_desc += "<button title='Close' keyword='@byebye' />";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += _nick+"의 이벤트 초대를 받았습니다. 이벤트에 참여자로 참가하시기 바랍니다<br/>";
		_desc += "누적 레벨 10000 달성, 초청자와 함께 암시장 상인과 대화하여 이벤트 보상 수령<br/>";
		_desc += "참여가 결정되면 새 자격 증명이 제거됩니다";
		_desc += "<button title='참가에 동의하다' keyword='@go' />";
		_desc += "<button title='Close' keyword='@byebye' />";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@byebye`){player.EndTalk(me, "");return;}
	
	item _item = player.AddItemEx("id:50002015", true);
	if (_item.IsNull())
	{
		_temp2 = "背包空间不足, 请整理背包后再参加（萌新凭证未消耗）";if (_iskorea > 0){_temp2 = "인벤토리 공간이 부족합니다. 정리 후 다시 참가해주세요. (새 자격 증명 미소모)";}
		player.EndTalk(me, _temp2);
		return;
	}

	int _update = UpdateData(_role, _base);
	if (_update < 1)
	{
		player.RemoveItemCls(50002015);
		player.EndTalk(me, "Error");
		return;
	}

	string _data = "";
	_data = "<color=5>活动邀请人:"+_nick;
	if (_iskorea > 0){_data = "<color=5>행사 초청인:"+_nick;}

	player.RemoveItemCls(50002014);
	_item.SetExtraDesc(_data);
	player.InventorySynchItem(_item);
	
	_desc = "<color=2>成功邀请 "+_base+" 参加活动";if (_iskorea > 0){_desc = "<color=2>"+_base+" 를 이벤트에 초대했습니다.";}
	_role.ShowMessageView(_desc);
	
	_temp1 = "成功与"+_nick+"参加活动";if (_iskorea > 0){_temp1 = "성공적으로 "+_nick+"와 이벤트 참여";}
	player.EndTalk(me, _temp1);
}
server int UpdateData(character _role, string _nick)
{
	object_list cItemList = _role.GetItemList(50002012);
	int _size = cItemList.GetSize();if (_size < 1){return 0;}
	item _item = (item)cItemList.GetValue(0);
	if (!_item.IsValid()){return 0;}
	
	string _data = _item.GetString("MIED")+"";
	int _find = _data.Find(_nick);
	if (_find > -1){return 0;}
	
	_data = _data + _nick + ",";
	_item.SetExtraDesc(_data);
	_role.InventorySynchItem(_item);
	
	return 1;
}
////////////////////////////////////////////////////////////////////////////////////
server meta_array SplitString(string orgStr, string spltStr)
{
	return SplitStringEx(orgStr, spltStr);
}


