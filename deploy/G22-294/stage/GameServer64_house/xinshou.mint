
////////////////////////////////////////////////////////////////////////////////////////////
server void OnLogin(
	character me)
//////////////////////////////////////////////////////////////////////////////////
{
	if (GetLocale().LowerCase() != `china`)
	{
		me.Echo(`新手接待登陆.`);
		me.SetPulseInterval(30, 40);
	}
}

//////////////////////////////////////////////////////////////////////////////////
server void OnPulse(
        character me)
//////////////////////////////////////////////////////////////////////////////////
{
	string _str = "洛奇欢迎你|"+
				  "萌新请来我这里领取见习装备|"+
				  "主线额外奖励请找我获取";
	me.SayToAll(_str.SelectRandom());
}
//////////////////////////////////////////////////////////////////////////////////
server void OnTalk(
	character me,			// in)		
	character player,		// in)      
	item giftItem)			// in)		
//////////////////////////////////////////////////////////////////////////////////
{
	if(player.IsPet()) 
	{
		player.EndTalk(me,"".SelectRandom());
		return;
	}
	
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	if (player.HaveQuestTemplate(200804) && player.GetCompletedQuestObjectiveCount(200804) == 0)
	{
		string _desc = "";
		_desc += "<username/>, 总算来了吗<br/>";
		_desc += "是跟圣杯相关的重要事情<br/>";
		_desc += "骑士团委托我把这个传送石交给你<br/>";
		_desc += "等会你找个地方使用吧";
		if (_iskorea > 0)
		{
			_desc = "";
			_desc += "<username/>, 드디어 왔나?<br/>";
			_desc += "성배와 관련된 중요한 일입니다.<br/>";
			_desc += "기사단이 이 전송석을 자네에게 전해달라고 부탁했네.<br/>";
			_desc += "이따가 어디 가서 쓰세요.";
		}
		if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
		player.AddKeyword(`tutorial_knight_1`);
		player.EndTalk(me, _desc);
		return;
	}
	if (player.GetItemNoWithClassId(30000002) > 1)
	{
		player.RemoveItemCls(30000002, 1);
	}
	if (player.GetItemNoWithClassId(30000002) > 0)
	{
		if (player.GetItemNoWithClassId(30000001) > 0){player.RemoveItemCls(30000001);}
	}
	if (player.GetItemNoWithClassId(30000002) < 1)
	{
		if (player.HaveKeyword(`tutorial_knight_2`))
		{
			item _item = player.AddItemEx("id:30000002", true);
			string _data = "0T0T0T0T0,0T0T0T0T0,0T0T0T0T0,0T0T0T0T0~";
			_item.SetString("SCORE", _data);
			player.InventorySynchItem(_item);
			_temp1 = "你的圣杯怎么不见了, 这是备用的请拿好";if (_iskorea > 0){_temp1 = "성배가 왜 없어졌어? 이건 준비물이니까 잘 챙겨";}
			player.EndTalk(me, _temp1);
			return;
		}
		if (player.HaveKeyword(`tutorial_knight_1`))
		{
			if (player.GetItemNoWithClassId(50000002) < 1){player.AddItemEx("id:50000002", true);}
		}
		player.AddGameQuest(200804, 0);
	}
	if (player.HaveKeyword(`tutorial_knight_2`))
	{
		int _total = player.GetCumLevel() + player.GetLevel();
		if (_total > 999){if (!player.HaveQuestTemplate(200805) && !player.IsQuestCompleted(200805)){player.AddGameQuest(200805, 0);}}
	}

	string _selectbutton;
	string _msg = "";
	_msg += "需要什么服务呢?<br/>";
	_msg += "<button title='萌新装备' keyword='@weapon'/>";
	_msg += "<button title='减战装备' keyword='@fight'/>";
	_msg += "<button title='技能激活' keyword='@skills'/>";
	_msg += "<button title='主线跳过' keyword='@mainskip'/>";
	_msg += "<button title='主线奖励' keyword='@storyline'/>";
	_msg += "<button title='한국어 도구' keyword='@addkorea'/>";
	_msg += "<button title='Close' keyword='@endtalk'/>";
	if (_iskorea > 0)
	{
		_msg = "";
		_msg += "어떤 서비스가 필요할까요?<br/>";
		_msg += "<button title='장비대여' keyword='@weapon'/>";
		_msg += "<button title='약셋대여' keyword='@fight'/>";
		_msg += "<button title='기능 활성화' keyword='@skills'/>";
		_msg += "<button title='메인 스킵' keyword='@mainskip'/>";
		_msg += "<button title='메인 보상' keyword='@storyline'/>";
		_msg += "<button title='Close' keyword='@endtalk'/>";
	}
	
	int _g22welfare = 0;	// G22-294 福利总开关：0=仅保留新手引导与传送石/圣杯发放；改回 1 即恢复私服福利菜单
	if (_g22welfare != 1){player.EndTalk(me, "骑士团委托的事我已经交代完了，去使用传送石吧。");return;}
	player.ShowTalkMessage(me, _msg);
								
	_selectbutton = player.SelectInTalk();
	if (_selectbutton == `@weapon`)
	{
		OnWeapon(me, player);
		return;
	}
	if (_selectbutton == `@fight`)
	{
		OnFight(me, player);
		return;
	}
	if (_selectbutton == `@storyline`)
	{
		OnMainTask(me, player);
		return;
	}
	if (_selectbutton == `@skills`)
	{
		OnAddSkills(me, player);
		return;
	}
	if (_selectbutton == `@mainskip`)
	{
		OnSkipMain(me, player);
		return;
	}
	if (_selectbutton == `@addkorea`)
	{
		if (player.GetItemNoWithClassId(40101006) < 1){player.AddItemEx("id:40101006", true);}
		player.EndTalk(me, "");
		return;
	}
	
	player.EndTalk(me, "");
}
///////////////////////////////////////////////////////////////////////
//跳主线时对话
server void OnSkipMain(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	_temp1 = "选择需要跳过的主线";if (_iskorea > 0){_temp1 = "생략할 주 선 선택";}
	player.ShowTalkMessage(me, _temp1+
		"<button title='G1' keyword='@G1'/>" +
		"<button title='G2' keyword='@G2'/>" +
		"<button title='G3' keyword='@G3'/>" +
		"<button title='G9' keyword='@G9'/>" +
		"<button title='G10' keyword='@G10'/>" +
		"<button title='G11' keyword='@G11'/>" +
		"<button title='G12' keyword='@G12'/>" +
		"<button title='G13' keyword='@G13'/>" +
		"<button title='G14' keyword='@G14'/>" +
		"<button title='G15' keyword='@G15'/>" +
		"<button title='G16' keyword='@G16'/>" +
		"<button title='G19' keyword='@G19'/>" +
		"<button title='G20' keyword='@G20'/>" +
		"<button title='G21' keyword='@G21'/>" +
		"<button title='G22' keyword='@G22'/>" +
		"<button title='Close' keyword='@end'/>");
		
	string _select = player.SelectInTalk();
	if (_select == `@G1`){OnSkipG1(me, player);}
	else if (_select == `@G2`){OnSkipG2(me, player);}
	else if (_select == `@G3`){OnSkipG3(me, player);}
	else if (_select == `@G9`){OnSkipG9(me, player);}
	else if (_select == `@G10`){OnSkipG10(me, player);}
	else if (_select == `@G11`){OnSkipG11(me, player);}
	else if (_select == `@G12`){OnSkipG12(me, player);}
	else if (_select == `@G13`){OnSkipG13(me, player);}
	else if (_select == `@G14`){OnSkipG14(me, player);}
	else if (_select == `@G15`){OnSkipG15(me, player);}
	else if (_select == `@G16`){OnSkipG16(me, player);}
	else if (_select == `@G19`){OnSkipG19(me, player);}
	else if (_select == `@G20`){OnSkipG20(me, player);}
	else if (_select == `@G21`){OnSkipG21(me, player);}
	else if (_select == `@G22`){OnSkipG22(me, player);}
	
	player.EndTalk(me, ``);
	return;
}
///////////////////////////////////////////////////////////////////////
//变身技能转换
server void OnPldSkills(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	_temp1 = "请先完成G3主线";if (_iskorea > 0){_temp1 = "G3 메인스트림을 먼저 완료하세요.";}
	if (!player.HaveKeyword(`g3_complete`))
	{
		player.EndTalk(me, _temp1);
		return;
	}
	
	string _desc = "";
	_desc += "已完成G3, 是否在暗黑骑士与神圣骑士之间进行转职?<br/>";
	_desc += "<button title='转职为暗黑骑士' keyword='@dk'/>";
	_desc += "<button title='转职为神圣骑士' keyword='@pld'/>";
	_desc += "<button title='Close' keyword='@end'/>";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += "G3 완료, 다크나이트와 팔라딘 사이에서 전직 하시겠습니까?<br/>";
		_desc += "<button title='다크나이트로 전직하다' keyword='@dk'/>";
		_desc += "<button title='팔라딘으로 전직하다' keyword='@pld'/>";
		_desc += "<button title='Close' keyword='@end'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _selectbutton = player.SelectInTalk();
	if (_selectbutton == `@end`)
	{
		player.EndTalk(me, "");
		return;
	}
	
	int _curlevel;
	if (_selectbutton == `@dk`)
	{
		if (player.GetSkillLevel(41001) > 0)
		{
			_temp1 = "已经是暗黑骑士";if (_iskorea > 0){_temp1 = "이미 다크나이트 입니다.";}
			player.EndTalk(me, _temp1);
			return;
		}
		
		_curlevel = player.GetSkillLevel(40001);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41001, _curlevel);
		player.AddSkill(41002, _curlevel);
		_curlevel = player.GetSkillLevel(40002);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41011, _curlevel);
		_curlevel = player.GetSkillLevel(40003);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41012, _curlevel);
		_curlevel = player.GetSkillLevel(40004);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41013, _curlevel);
		_curlevel = player.GetSkillLevel(40011);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41021, _curlevel);
		_curlevel = player.GetSkillLevel(40012);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41022, _curlevel);
		_curlevel = player.GetSkillLevel(40013);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41023, _curlevel);
		player.ForgetSkill(40001);player.ForgetSkill(40002);player.ForgetSkill(40003);player.ForgetSkill(40004);
		player.ForgetSkill(40011);player.ForgetSkill(40012);player.ForgetSkill(40013);
		
		player.EndTalk(me, "Finish");
		return;
	}
	if (_selectbutton == `@pld`)
	{
		if (player.GetSkillLevel(40001) > 0)
		{
			_temp1 = "已经是神圣骑士";if (_iskorea > 0){_temp1 = "이미 팔라딘 입니다";}
			player.EndTalk(me, _temp1);
			return;
		}
		
		_curlevel = player.GetSkillLevel(41001);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40001, _curlevel);
		_curlevel = player.GetSkillLevel(41011);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40002, _curlevel);
		_curlevel = player.GetSkillLevel(41012);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40003, _curlevel);
		_curlevel = player.GetSkillLevel(41013);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40004, _curlevel);
		_curlevel = player.GetSkillLevel(41021);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40011, _curlevel);
		_curlevel = player.GetSkillLevel(41022);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40012, _curlevel);
		_curlevel = player.GetSkillLevel(41023);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40013, _curlevel);
		player.ForgetSkill(41001);player.ForgetSkill(41002);player.ForgetSkill(41011);player.ForgetSkill(41012);
		player.ForgetSkill(41013);player.ForgetSkill(41021);player.ForgetSkill(41022);player.ForgetSkill(41023);
		
		player.EndTalk(me, "Finish");
		return;
	}
}
//激活技能对话
server void OnAddSkills(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;

	string _desc = "";
	_desc += "快速激活技能，获得除主线以外的技能，需要交付道具。<br/>";
	_desc += "激活时可能会造成卡顿，请做好准备。<br/>";
	_desc += "<button title='全技能等级F' keyword='@allf'/>";
	_desc += "<button title='全技能等级1' keyword='@all1'/>";
	_desc += "<button title='生活等级1' keyword='@life'/>";
	_desc += "<button title='战斗等级1' keyword='@combat'/>";
	_desc += "<button title='魔法等级1' keyword='@magic'/>";
	_desc += "<button title='炼金等级1' keyword='@alchemy'/>";
	_desc += "<button title='格斗等级1' keyword='@fight'/>";
	_desc += "<button title='音乐等级1' keyword='@music'/>";
	_desc += "<button title='人偶等级1' keyword='@marionette'/>";
	_desc += "<button title='双枪等级1' keyword='@gun'/>";
	_desc += "<button title='忍者等级1' keyword='@ninja'/>";
	_desc += "<button title='链刃等级1' keyword='@blade'/>";
	_desc += "<button title='隐藏才能等级1' keyword='@hide'/>";
	_desc += "<button title='无限斩激活' keyword='@sword'/>";
	if(player.IsHuman()){_desc += "<button title='变身转换' keyword='@pld'/>";}
	_desc += "<button title='Close' keyword='@endtalk'/>";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += "스킬을 빠르게 활성화, 메인스트림 이외에 스킬 획득, 해당 선택 아이템이 필요합니다.<br/>";
		_desc += "활성화 시 끊길 수 있으니 준비하세요<br/>";
		_desc += "<button title='전 스킬 레벨 F' keyword='@allf'/>";
		_desc += "<button title='전 스킬 레벨 1' keyword='@all1'/>";
		_desc += "<button title='생활 계열 1' keyword='@life'/>";
		_desc += "<button title='전투 계열 1' keyword='@combat'/>";
		_desc += "<button title='마법 계열 1' keyword='@magic'/>";
		_desc += "<button title='연금 계열 1' keyword='@alchemy'/>";
		_desc += "<button title='격투 계열 1' keyword='@fight'/>";
		_desc += "<button title='음악 계열 1' keyword='@music'/>";
		_desc += "<button title='인형 계열 1' keyword='@marionette'/>";
		_desc += "<button title='듀얼건 계열 1' keyword='@gun'/>";
		_desc += "<button title='인술 계열 1' keyword='@ninja'/>";
		_desc += "<button title='체인 계열 1' keyword='@blade'/>";
		_desc += "<button title='히든 재능 계열 1' keyword='@hide'/>";
		_desc += "<button title='파이널히트 활성화' keyword='@sword'/>";
		if(player.IsHuman()){_desc += "<button title='변신 변환' keyword='@pld'/>";}
		_desc += "<button title='Close' keyword='@endtalk'/>";
	}

	player.ShowTalkMessage(me, _desc);
	string _selectbutton = player.SelectInTalk();
	if (_selectbutton == `@endtalk`)
	{
		player.EndTalk(me, "");
		return;
	}
	if (_selectbutton == `@pld`)
	{
		OnPldSkills(me, player);
		player.EndTalk(me, "");
		return;
	}
	if (_selectbutton == `@sword`)
	{
		if (player.GetSkillLevel(22004) < 1)
		{
			_temp1 = "激活成功";if (_iskorea > 0){_temp1 = "활성화 성공";}
			player.AddSkill(22004, 1);
			player.EndTalk(me, "激活成功");
			return;
		}
		_temp1 = "已习得,无需激活";if (_iskorea > 0){_temp1 = "이미 습득, 활성화 필요 없음";}
		player.EndTalk(me, "已习得,无需激活");
		return;
	}
	
	int _rank = 1;
	string _rankstr = "";
	string _kind = "";
	int _needitem = 0;
	if (_selectbutton == `@allf`)//全F
	{
		_rank = 1;
		_rankstr = "全技能等级F";
		_kind = "all";
		_needitem = 40000019;
	}
	else if (_selectbutton == `@all1`)//全1
	{
		_rank = 15;
		_rankstr = "全技能等级1";
		_kind = "all";
		_needitem = 40000020;
	}
	else if (_selectbutton == `@life`)//生活
	{
		_rank = 15;
		_rankstr = "生活技能等级1";
		_kind = "life";
		_needitem = 40000021;
	}
	else if (_selectbutton == `@combat`)//战斗
	{
		_rank = 15;
		_rankstr = "战斗技能等级1";
		_kind = "combat";
		_needitem = 40000022;
	}
	else if (_selectbutton == `@magic`)//魔法
	{
		_rank = 15;
		_rankstr = "魔法技能等级1";
		_kind = "magic";
		_needitem = 40000023;
	}
	else if (_selectbutton == `@alchemy`)//炼金
	{
		_rank = 15;
		_rankstr = "炼金技能等级1";
		_kind = "alchemy";
		_needitem = 40000024;
	}
	else if (_selectbutton == `@fight`)//格斗
	{
		_rank = 15;
		_rankstr = "格斗技能等级1";
		_kind = "fight";
		_needitem = 40000025;
	}
	else if (_selectbutton == `@music`)//音乐
	{
		_rank = 15;
		_rankstr = "音乐技能等级1";
		_kind = "music";
		_needitem = 40000026;
	}
	else if (_selectbutton == `@marionette`)//人偶
	{
		_rank = 15;
		_rankstr = "人偶技能等级1";
		_kind = "marionette";
		_needitem = 40000027;
	}
	else if (_selectbutton == `@gun`)//双枪
	{
		_rank = 15;
		_rankstr = "双枪技能等级1";
		_kind = "gun";
		_needitem = 40000028;
	}
	else if (_selectbutton == `@ninja`)//忍者
	{
		_rank = 15;
		_rankstr = "忍者技能等级1";
		_kind = "ninja";
		_needitem = 40000029;
	}
	else if (_selectbutton == `@blade`)//链刃
	{
		_rank = 15;
		_rankstr = "链刃技能等级1";
		_kind = "blade";
		_needitem = 40000030;
	}
	else if (_selectbutton == `@hide`)//隐藏
	{
		_rank = 15;
		_rankstr = "隐藏才能等级1";
		_kind = "hide";
		_needitem = 40000031;
	}
	
	string _nickstr = GetItemClass(_needitem).GetLocalName();
	_desc = "";
	_desc += "选择激活 " + _rankstr +"<br/>";
	_desc += "需要: " + _nickstr +"<br/>";
	_desc += "<button title='激活' keyword='@go'/>";
	_desc += "<button title='Close' keyword='@close'/>";
	if (_iskorea > 0)
	{
		_desc = "";
		_desc += "활성화 선택 " + _rankstr +"<br/>";
		_desc += "필요: " + _nickstr +"<br/>";
		_desc += "<button title='활성화' keyword='@go'/>";
		_desc += "<button title='Close' keyword='@close'/>";
	}
	player.ShowTalkMessage(me, _desc);
	string _select = player.SelectInTalk();
	if (_select == `@close`)
	{
		player.EndTalk(me, "");
		return;
	}
	if (player.GetItemNoWithClassId(_needitem) < 1)
	{
		_temp1 = "需要";if (_iskorea > 0){_temp1 = "필요";}
		player.EndTalk(me, _temp1+" "+_nickstr);
		return;
	}
	OnActivationSkill(me, player, _rank, _kind);
	player.RemoveItemCls(_needitem, 1);
	player.EndTalk(me, "Finish");
}
///////////////////////////////////////////////////////////////////////
//获取减战装备
server void OnFight(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _desc = "为萌新精心准备的减战防具";
	_desc += "<button title='获取' keyword='@combat'/>";
	_desc += "<button title='Close' keyword='@endtalk'/>";
	if (_iskorea > 0)
	{
		_desc = "뉴비를 위한 맹신(약셋) 방어구";
		_desc += "<button title='받기' keyword='@combat'/>";
		_desc += "<button title='Close' keyword='@endtalk'/>";
	}
	player.ShowTalkMessage(me, _desc);			
	string _selectbutton = player.SelectInTalk();
	if (_selectbutton == `@endtalk`)
	{
		player.EndTalkWithoutMessage(me);
		return;
	}
	
	player.RemoveItemCls(20001101);
	player.RemoveItemCls(20001201);
	player.RemoveItemCls(20001301);
	player.RemoveItemCls(20001401);
	player.DoStript(`additemex(id:20001101 prefix:31202 suffix:31301 expire:10000 rewardview:true)`);//头
	player.DoStript(`additemex(id:20001201 prefix:31301 suffix:31301 expire:10000 rewardview:true)`);//甲
	player.DoStript(`additemex(id:20001401 prefix:20832 suffix:30814 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
	player.DoStript(`additemex(id:20001301 prefix:20831 suffix:30717 expire:10000 rewardview:true)`);//手
	player.EndTalk(me, "byebye");
}
///////////////////////////////////////////////////////////////////////
//获取新人武器
server void OnWeapon(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string _desc = "为萌新精心准备的武器及防具";
	_desc += "<button title='近战' keyword='@combat'/>";
	if (!player.IsElf()){_desc += "<button title='骑枪' keyword='@spear'/>";}
	if (!player.IsGiant()){_desc += "<button title='远程' keyword='@bow'/>";}
	_desc += "<button title='魔法' keyword='@magic'/>";
	_desc += "<button title='炼金' keyword='@alchemy'/>";
	_desc += "<button title='格斗' keyword='@fight'/>";
	_desc += "<button title='人偶' keyword='@marionette'/>";
	_desc += "<button title='双枪' keyword='@gun'/>";
	_desc += "<button title='忍者' keyword='@ninja'/>";
	_desc += "<button title='链刃' keyword='@blade'/>";
	_desc += "<button title='演奏' keyword='@music'/>";
	_desc += "<button title='Close' keyword='@endtalk'/>";
	if (_iskorea > 0)
	{
		_desc = "뉴비을 위한 무기 및 방어구 대여";
		_desc += "<button title='근접' keyword='@combat'/>";
		if (!player.IsElf()){_desc += "<button title='랜스' keyword='@spear'/>";}
		if (!player.IsGiant()){_desc += "<button title='궁술' keyword='@bow'/>";}
		_desc += "<button title='마법' keyword='@magic'/>";
		_desc += "<button title='연금' keyword='@alchemy'/>";
		_desc += "<button title='격투' keyword='@fight'/>";
		_desc += "<button title='인형' keyword='@marionette'/>";
		_desc += "<button title='듀얼건' keyword='@gun'/>";
		_desc += "<button title='인술' keyword='@ninja'/>";
		_desc += "<button title='체인' keyword='@blade'/>";
		_desc += "<button title='음악' keyword='@music'/>";
		_desc += "<button title='Close' keyword='@endtalk'/>";
	}
	
	player.ShowTalkMessage(me, _desc);			
	string _selectbutton = player.SelectInTalk();
	if (_selectbutton == `@endtalk`)
	{
		player.EndTalkWithoutMessage(me);
		return;
	}
	
	player.RemoveItemCls(10000001);
	player.RemoveItemCls(10000002);
	player.RemoveItemCls(10000003);
	player.RemoveItemCls(10000004);
	player.RemoveItemCls(10000005);
	player.RemoveItemCls(10000006);
	player.RemoveItemCls(10000007);
	player.RemoveItemCls(10000008);
	player.RemoveItemCls(10000009);
	player.RemoveItemCls(10000010);
	player.RemoveItemCls(10000011);
	player.RemoveItemCls(10000012);
	player.RemoveItemCls(20001101);
	player.RemoveItemCls(20001201);
	player.RemoveItemCls(20001301);
	player.RemoveItemCls(20001401);
	
	if (_selectbutton == `@combat`)//近战
	{
		player.DoStript(`additemex(id:10000001 metalware:3|lightning|8 expire:10000 rewardview:true)`);//双手
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar2(22004)|20 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar1(22004)|20 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|SkillVar3(22001)|10|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MWAttackMax|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@spear`)//骑士枪
	{
		player.DoStript(`additemex(id:10000011 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar8(20017)|5 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar4(20017)|20|SkillVar5(20017)|20|SkillVar9(20017)|20 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|SkillVar2(20017)|20|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MWAttackMax|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@bow`)//远程
	{
		player.DoStript(`additemex(id:10000002 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		if (player.GetItemNoWithClassId(45001) < 100)
		{
			player.DoStript(`additemex(id:45001 count:100 rewardview:true)`);
			player.DoStript(`additemex(id:45001 count:100 rewardview:true)`);
			player.DoStript(`additemex(id:45001 count:100 rewardview:true)`);
		}
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar4(22011)|20 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar5(22011)|5 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|SkillVar2(22011)|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@magic`)//魔法
	{
		player.DoStript(`additemex(id:10000003 upgrade:51790|51787|51788|51785 metalware:3|MagicAttack|50 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:10000004 metalware:3|MagicAttack|50 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar1(30016)|10|SkillVar1(30017)|10|SkillVar1(30018)|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar5(30106)|10 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MagicAttack|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@alchemy`)//炼金
	{
		player.DoStript(`additemex(id:10000005 metalware:3|alchemy_fire|50 expire:10000 rewardview:true)`);
		if (player.GetItemNoWithClassId(65002) < 100 || player.GetItemNoWithClassId(65004) < 100)
		{
			player.DoStript(`additemex(id:65002 count:500 rewardview:true)`);
			player.DoStript(`additemex(id:65003 count:500 rewardview:true)`);
			player.DoStript(`additemex(id:65004 count:500 rewardview:true)`);
			player.DoStript(`additemex(id:65005 count:500 rewardview:true)`);
		}
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar5(35008)|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|Def|10 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10|SkillVar6(35010)|20|SkillVar1(35017)|30 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|SkillVar3(35008)|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@fight`)//格斗
	{
		player.DoStript(`additemex(id:10000006 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar2(24101)|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|Def|10 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|SkillVar1(24001)|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@marionette`)//人偶
	{
		player.DoStript(`additemex(id:10000012 metalware:3|SkillVar1(54103)|20 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar2(54103)|20|SkillVar2(54104)|20|SkillVar2(54105)|20 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|marionette_protect|20 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10|SkillVar3(54104)|20 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|marionette_protect|20 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@gun`)//双枪
	{
		player.DoStript(`additemex(id:10000008 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		if (player.GetItemNoWithClassId(45036) < 100)
		{
			player.DoStript(`additemex(id:45036 count:500 rewardview:true)`);
		}
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar1(54402)|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar2(54303)|10 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MWAttackMax|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@ninja`)//忍者
	{
		player.DoStript(`additemex(id:10000009 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|Str|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar2(26002)|20 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MWAttackMax|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@blade`)//链刃
	{
		player.DoStript(`additemex(id:10000010 metalware:3|lightning|8 expire:10000 rewardview:true)`);
		player.DoStript(`additemex(id:20001101 metalware:3|SkillVar2(27000)|10 expire:10000 rewardview:true)`);//头
		player.DoStript(`additemex(id:20001201 metalware:3|SkillVar4(27007)|20 expire:10000 rewardview:true)`);//甲
		player.DoStript(`additemex(id:20001401 metalware:3|MWmovespeed|10 expire:10000 rewardview:true)`);//脚
		player.DoStript(`additemex(id:20001301 metalware:3|MWAttackMax|10 expire:10000 rewardview:true)`);//手
		player.EndTalk(me, "byebye");
		return;
	}
	if (_selectbutton == `@music`)//乐器
	{
		player.DoStript(`additemex(id:10000007 metalware:3|SkillVar4(10006)|20|SkillVar7(10003)|20 expire:10000 rewardview:true)`);
		player.EndTalk(me, "byebye");
		return;
	}
	player.EndTalk(me, "");
}
///////////////////////////////////////////////////////////////////////
//获取主线奖励
server void OnMainTask(character me, character player)
{
	int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
	string _temp1,_temp2;
	
	string charName = player.GetDisplayName();
	string _desc = "<主线完成奖励>\n"+
						   "G1  「1000万支票」「彩蛋11个」「爱蕾雯的背包」 \n"+
						   "G2  「1000万支票」「银河天马口哨」 \n"+
						   "G3  「1000万支票」「彩蛋11个」「爱蕾雯的背包」 \n"+
						   "G9  「1000万支票」「银河冰龙口哨」  \n"+
						   "G10 「1000万支票」「彩蛋11个」「托尔维斯&&艾薇琳&&亚特优质组合机械背包」 \n"+
						   "G11 「1000万支票」「银河筋斗云口哨」\n"+
						   "G12 「1000万支票」「彩蛋11个」      \n"+
						   "G16 「1000万支票」「银河摩托车口哨」\n"+
						   "G20 「1000万支票」「彩蛋11个」      \n"+
						   "G21 「1000万支票」「银河哈迪斯口哨」\n"+
						   "G22 「1000万支票」「彩蛋11个」      \n";
	if (_iskorea > 0)
	{
		_desc = "<메인스트림 완료 보상>\n"+
						   "G1  「1000만수표」「키트11개」「에레원가방」\n"+
						   "G2  「1000만수표」「은하수 페가수스 호루라기」  \n"+
						   "G3  「1000만수표」「키트11개」「에레원가방」\n"+
						   "G9  「1000만수표」「은하수 아이스드래곤 호루라기」  \n"+
						   "G10 「1000만수표」「키트11개」「톨비쉬&&아벨린&&알터 프리미엄 세트 인형 가방」 \n"+
						   "G11 「1000만수표」「은하수 근두운 호루라기」\n"+
						   "G12 「1000만수표」「키트11개」      \n"+
						   "G16 「1000만수표」「은하수 스쿠터 호루라기」\n"+
						   "G20 「1000만수표」「키트11개」      \n"+
						   "G21 「1000만수표」「은하 하데스 호루라기」\n"+
						   "G22 「1000만수표」「키트11개」      \n";
	}
	player.ShowMessageView(_desc);
	
	_temp1 = "主线奖励";if (_iskorea > 0){_temp1 = "메인 보상";}
	string _rewardlist = "<listbox page_size = '12' title = '' cancel = '@end'>"+
						 "<button title='洛奇G1"+_temp1+"' keyword='@reward1' />"+
						 "<button title='洛奇G2"+_temp1+"' keyword='@reward2' />"+
						 "<button title='洛奇G3"+_temp1+"' keyword='@reward3' />"+
						 "<button title='洛奇G9"+_temp1+"' keyword='@reward9' />"+
						 "<button title='洛奇G10"+_temp1+"' keyword='@reward10' />"+
						 "<button title='洛奇G11"+_temp1+"' keyword='@reward11' />"+
						 "<button title='洛奇G12"+_temp1+"' keyword='@reward12' />"+
						 "<button title='洛奇G16"+_temp1+"' keyword='@reward16' />"+
						 "<button title='洛奇G20"+_temp1+"' keyword='@reward20' />"+
						 "<button title='洛奇G21"+_temp1+"' keyword='@reward21' />"+
						 "<button title='洛奇G22"+_temp1+"' keyword='@reward22' />"+
						 "</listbox>";
	_temp1 = "每个奖励只能领取1次";if (_iskorea > 0){_temp1 = "각 보상은 1 회만 수령 가능";}
	player.ShowTalkMessage(me, _temp1+"<br/>" + _rewardlist);
	string _select = player.SelectInTalk();
	
	item _rewarditem;
	string _itemname;
	string _channelstr;
	int _iserror1 = 0;
	int _iserror2 = 0;
	int _iserror3 = 0;
	if (_select == `@reward1`)//主线G1
	{
		if (player.HaveKeyword(`g1_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g1_complete`))
		{
			player.AddKeyword(`g1_Final_Reward`);
			player.AddItemEx("id:2069", true);
			_rewarditem = player.AddItemEx("id:96858 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G1主线奖励获得了 "+ _itemname +" 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward2`)//主线G2
	{
		if (player.HaveKeyword(`g2_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g2_complete`))
		{
			player.AddKeyword(`g2_Final_Reward`);
			_rewarditem = player.AddItemEx("id:94129", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G2主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward3`)//主线G3
	{
		if (player.HaveKeyword(`g3_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g3_complete`))
		{
			player.AddKeyword(`g3_Final_Reward`);
			player.AddItemEx("id:2069", true);
			_rewarditem = player.AddItemEx("id:96858 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G3主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward9`)//主线G9
	{
		if (player.HaveKeyword(`g9_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g9_complete`))
		{
			player.AddKeyword(`g9_Final_Reward`);
			_rewarditem = player.AddItemEx("id:94128", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G9主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward10`)//主线G10
	{
		if (player.HaveKeyword(`g10_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g10_complete`))
		{
			player.AddKeyword(`g10_Final_Reward`);
			player.AddItemEx("id:2236", true);
			_rewarditem = player.AddItemEx("id:96106 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G10主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward11`)//主线G11
	{
		if (player.HaveKeyword(`g11_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g11_complete`))
		{
			player.AddKeyword(`g11_Final_Reward`);
			_rewarditem = player.AddItemEx("id:94126", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G11主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward12`)//主线G12
	{
		if (player.HaveKeyword(`g12_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g12_complete`))
		{
			player.AddKeyword(`g12_Final_Reward`);
			_rewarditem = player.AddItemEx("id:96110 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G12主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward16`)//主线G16
	{
		if (player.HaveKeyword(`g16_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g16_complete`))
		{
			player.AddKeyword(`g16_Final_Reward`);
			_rewarditem = player.AddItemEx("id:94125", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G16主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward20`)//主线G20
	{
		if (player.HaveKeyword(`g20_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g20_complete`))
		{
			player.AddKeyword(`g20_Final_Reward`);
			_rewarditem = player.AddItemEx("id:96149 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G20主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward21`)//主线G21
	{
		if (player.HaveKeyword(`g21_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g21_complete`))
		{
			player.AddKeyword(`g21_Final_Reward`);
			_rewarditem = player.AddItemEx("id:94127", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G21主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else if (_select == `@reward22`)//主线G22
	{
		if (player.HaveKeyword(`g22_Final_Reward`)){_iserror1 = 1;}
		else if (player.HaveKeyword(`g22_complete`))
		{
			player.AddKeyword(`g22_Final_Reward`);
			_rewarditem = player.AddItemEx("id:96167 count:1", true);
			_itemname = _rewarditem.GetFullLocalName();
			player.AddItemEx("id:2004 count:10000000", true);
			_channelstr = charName + "在萌新接待员领取G22主线奖励获得了 "+ _itemname + " 、 1000万支票，恭喜";
			AnnounceAllChannel(2, _channelstr);
			_iserror2 = 1;
		}
		else
		{
			_iserror3 = 1;
		}
	}
	else
	{
		
	}
	_temp1 = "无法重复领取";if (_iskorea > 0){_temp1 = "중복 수령불가";}
	if (_iserror1 > 0){player.ShowMessageView(_temp1);}
	_temp1 = "这是主线完成奖励,　请拿好";if (_iskorea > 0){_temp1 = "메인스트림 완료 보상입니다, 받으세요";}
	if (_iserror2 > 0){player.ShowMessageView(_temp1);}
	_temp1 = "未达成领取条件";if (_iskorea > 0){_temp1 = "수령조건 미달성";}
	if (_iserror3 > 0){player.ShowMessageView(_temp1);}
	
	player.EndTalk(me, "");
	return;
}
///////////////////////////////////////////////////////////////////////
//激活技能
server void OnActivationSkill(character me, character targetchar, int _level, string _kind)
{
	if(!targetchar.IsValid()) return;

	if (_kind == "life" || _kind == "all")//生活
	{
		targetchar.AddSkill(10001,_level); //	衣物制作	
		targetchar.AddSkill(10004,_level); //	休息	
		targetchar.AddSkill(10008,_level); //	篝火	
		targetchar.AddSkill(10009,_level); //	治愈	
		targetchar.AddSkill(10011,_level); //	纺织	
		targetchar.AddSkill(10013,_level); //	手艺	
		targetchar.AddSkill(10015,_level); //	冶炼	
		targetchar.AddSkill(10016,_level); //	打铁	
		targetchar.AddSkill(10020,_level); //	料理	
		targetchar.AddSkill(10021,_level); //	药草知识	
		targetchar.AddSkill(10022,_level); //	药剂制造	
		targetchar.AddSkill(10023,_level); //	钓鱼	
		targetchar.AddSkill(10024,_level); //	制作精通	
		targetchar.AddSkill(10026,_level); //	驯兽	
		targetchar.AddSkill(10028,_level); //	淘金术	
		targetchar.AddSkill(10033,_level); //	木工	
		targetchar.AddSkill(10037,_level); //	制造红酒
		targetchar.AddSkill(55001,_level); //	剃剪羊毛	
		targetchar.AddSkill(55002,_level); //	采矿	
		targetchar.AddSkill(55003,_level); //	鸡蛋采集	
		targetchar.AddSkill(55004,_level); //	蘑菇采集	
		targetchar.AddSkill(55005,_level); //	挤牛奶	
		targetchar.AddSkill(55006,_level); //	秋收	
		targetchar.AddSkill(55007,_level); //	除草	
		targetchar.AddSkill(55100,_level); //	贸易精通	
		targetchar.AddSkill(56001,_level); //	变身精通	
		targetchar.AddSkill(57001,_level); //	探险精通	
		targetchar.AddSkill(57002,_level); //	考古	
		targetchar.AddSkill(10040,_level); //	希尔文工学	
		targetchar.AddSkill(10041,_level); //	魔法工艺	
		targetchar.AddSkill(10042,_level); //	希贵矿物学	
		targetchar.AddSkill(10043,_level); //	希里安生态学	
		targetchar.AddSkill(10044,_level); //	料理精通	
		targetchar.AddSkill(10045,_level); //	寻找材料	
		targetchar.AddSkill(10046,_level); //	庆典料理	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活生活技能");
	}
	if (_kind == "combat" || _kind == "all")//战斗
	{
		targetchar.AddSkill(20001,_level); //	防御	
		targetchar.AddSkill(20002,_level); //	重击	
		targetchar.AddSkill(20003,_level); //	反击	
		targetchar.AddSkill(20011,_level); //	冲撞	
		targetchar.AddSkill(20012,_level); //	跳斩	
		targetchar.AddSkill(22001,_level); //	风车	
		targetchar.AddSkill(23002,_level); //	格斗精通	
		targetchar.AddSkill(23003,_level); //	暴击	
		targetchar.AddSkill(23012,_level); //	剑 精通	
		targetchar.AddSkill(23013,_level); //	斧头 精通	
		targetchar.AddSkill(23014,_level); //	钝器 精通
		if (_level > 1)
			targetchar.AddSkill(23043, 10); //	躲避	
		else
			targetchar.AddSkill(23043, 1); //	躲避	
		targetchar.AddSkill(23106,_level); //	千金一掷	
		targetchar.AddSkill(57003,_level); //	脱离险境
		targetchar.AddSkill(20018,_level); //	愤怒狂暴	
		targetchar.AddSkill(20019,_level); //	无限连击	
		targetchar.AddSkill(23016,_level); //	盾牌精通	
		targetchar.AddSkill(23018,_level); //	重甲精通	
		targetchar.AddSkill(23019,_level); //	轻甲精通
		targetchar.AddSkill(22004,_level); //	无限斩	
		
		if(targetchar.IsHuman())//人类
		{
			targetchar.AddSkill(20016,_level); //	骑士枪反击	
			targetchar.AddSkill(20017,_level); //	骑士枪冲刺	
			targetchar.AddSkill(23062,_level); //	骑士枪精通
			targetchar.AddSkill(21004,_level); //	旋转箭		
			targetchar.AddSkill(23064,_level); //	双武器精通	
			targetchar.AddSkill(21012,_level); //	蛛网箭	
			targetchar.AddSkill(21014,_level); //	幸运箭	
			targetchar.AddSkill(23060,_level); //	弓精通	
			targetchar.AddSkill(23061,_level); //	弩精通	
			targetchar.AddSkill(21001,_level); //	远距离战术精通	
			targetchar.AddSkill(21002,_level); //	穿心箭	
			targetchar.AddSkill(22011,_level); //	爆破箭	
			targetchar.AddSkill(21006,_level); //	助攻箭	
		}
		if(targetchar.IsElf())//精灵
		{
			targetchar.AddSkill(23030,_level); //	无影箭	
			targetchar.AddSkill(21007,_level); //	毒云箭
			targetchar.AddSkill(21012,_level); //	蛛网箭	
			targetchar.AddSkill(21014,_level); //	幸运箭	
			targetchar.AddSkill(23060,_level); //	弓精通	
			targetchar.AddSkill(23061,_level); //	弩精通	
			targetchar.AddSkill(21001,_level); //	远距离战术精通	
			targetchar.AddSkill(21002,_level); //	穿心箭	
			targetchar.AddSkill(22011,_level); //	爆破箭	
			targetchar.AddSkill(21006,_level); //	助攻箭	
		}
		if(targetchar.IsGiant())//巨人
		{
			targetchar.AddSkill(23028,_level); //	风之壁障
			targetchar.AddSkill(23029,_level); //	挑衅	
			targetchar.AddSkill(22007,_level); //	践踏	
			targetchar.AddSkill(21010,_level); //	投掷攻击	
			targetchar.AddSkill(20016,_level); //	骑士枪反击	
			targetchar.AddSkill(20017,_level); //	骑士枪冲刺	
			targetchar.AddSkill(23062,_level); //	骑士枪精通	
		}
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活战斗技能");
	}
	if (_kind == "magic" || _kind == "all")//魔法
	{
		targetchar.AddSkill(30003,_level); //	冥思	
		targetchar.AddSkill(30005,_level); //	魔法释放	
		targetchar.AddSkill(30006,_level); //	治疗	
		targetchar.AddSkill(30007,_level); //	魔法精通	
		targetchar.AddSkill(30008,_level); //	组队治疗	
		targetchar.AddSkill(30016,_level); //	火精通	
		targetchar.AddSkill(30017,_level); //	冰精通	
		targetchar.AddSkill(30018,_level); //	雷精通	
		targetchar.AddSkill(30019,_level); //	箭 精通	
		targetchar.AddSkill(30101,_level); //	雷箭	
		targetchar.AddSkill(30102,_level); //	雷击	
		targetchar.AddSkill(30201,_level); //	火箭	
		targetchar.AddSkill(30202,_level); //	火球	
		targetchar.AddSkill(30301,_level); //	冰箭	
		targetchar.AddSkill(30302,_level); //	冰刃	
		targetchar.AddSkill(30307,_level); //	冰雹	
		targetchar.AddSkill(30453,_level); //	箭魔法 组合	
		targetchar.AddSkill(30460,_level); //	火魔法防护	
		targetchar.AddSkill(30461,_level); //	冰魔法防护	
		targetchar.AddSkill(30462,_level); //	雷魔法防护	
		targetchar.AddSkill(30463,_level); //	自然魔法防护	
		if (_level > 1)
			targetchar.AddSkill(30464, 10); //	魔法盾
		else
			targetchar.AddSkill(30464, 1); //	魔法盾
		targetchar.AddSkill(30470,_level); //	爆裂	
		targetchar.AddSkill(30022,_level); //	魔法武器精通	
		targetchar.AddSkill(30106,_level); //	电磁风暴
		targetchar.AddSkill(30205,_level); //	流星	
		targetchar.AddSkill(30480,_level); //	移动施法	
		targetchar.AddSkill(30481,_level); //	瞬间施法	
		targetchar.AddSkill(30482,_level); //	魔法恢复
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活魔法技能");
	}
	if (_kind == "alchemy" || _kind == "all")//炼金
	{
		targetchar.AddSkill(10030,_level); //	分解	
		targetchar.AddSkill(10031,_level); //	合成
		targetchar.AddSkill(35001,_level); //	魔法组合	
		targetchar.AddSkill(35002,_level); //	吸取生命	
		targetchar.AddSkill(35003,_level); //	炼金术精通	
		targetchar.AddSkill(35004,_level); //	水炮	
		targetchar.AddSkill(35006,_level); //	栅栏	
		targetchar.AddSkill(35007,_level); //	旋风炮	
		targetchar.AddSkill(35008,_level); //	火焰喷射	
		targetchar.AddSkill(35009,_level); //	沙暴	
		targetchar.AddSkill(35010,_level); //	雷暴雨	
		targetchar.AddSkill(35011,_level); //	风暴	
		targetchar.AddSkill(35012,_level); //	金属转换	
		//targetchar.AddSkill(35013,_level); //	电火花		
		targetchar.AddSkill(35014,_level); //	高温爆发	
		targetchar.AddSkill(35015,_level); //	链式铳炮	
		targetchar.AddSkill(35016,_level); //	火 炼金术 精通	
		targetchar.AddSkill(35017,_level); //	水 炼金术 精通	
		targetchar.AddSkill(35018,_level); //	土 炼金术 精通	
		targetchar.AddSkill(35019,_level); //	风 炼金术 精通	
		targetchar.AddSkill(35021,_level); //	炼成精通	
		targetchar.AddSkill(50032,_level); //	石巨人炼成	
		targetchar.AddSkill(35022,_level); //	元素波动	
		targetchar.AddSkill(35023,_level); //	黄金时刻	
		targetchar.AddSkill(35024,_level); //	海德拉炼成	
		targetchar.AddSkill(35025,_level); //	盾铳精通			
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活炼金技能");
	}
	if (_kind == "fight" || _kind == "all")//格斗
	{
		targetchar.AddSkill(23063,_level); //	拳套精通	
		targetchar.AddSkill(24001,_level); //	连续技精通	
		targetchar.AddSkill(24101,_level); //	连续技 : 突进刺拳	
		targetchar.AddSkill(24102,_level); //	连续技 : 裂空闪	
		targetchar.AddSkill(24201,_level); //	连续技 : 升龙裂破	
		targetchar.AddSkill(24202,_level); //	连续技 : 月轮	
		targetchar.AddSkill(24301,_level); //	连续技 : 飞身踢	
		targetchar.AddSkill(24302,_level); //	连续技 : 猛袭	
		targetchar.AddSkill(25000,_level); //	运气调息	
		targetchar.AddSkill(25001,_level); //	后撤步	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活格斗技能");
	}
	if (_kind == "music" || _kind == "all")//音乐
	{
		targetchar.AddSkill(10006,_level); //	音乐知识	
		targetchar.AddSkill(10003,_level); //	乐器演奏	
		targetchar.AddSkill(10005,_level); //	作曲	
		targetchar.AddSkill(53001,_level); //	旋律冲击	
		targetchar.AddSkill(53101,_level); //	战争序曲	
		targetchar.AddSkill(53102,_level); //	摇篮曲	
		targetchar.AddSkill(53103,_level); //	活跃进行曲	
		targetchar.AddSkill(53104,_level); //	忍耐之歌	
		targetchar.AddSkill(53105,_level); //	丰收之歌	
		targetchar.AddSkill(53106,_level); //	行进曲	
		targetchar.AddSkill(30015,_level); //	迷惑的演奏	
		targetchar.AddSkill(53003,_level); //	梦幻合唱	
		targetchar.AddSkill(53002,_level); //	重唱	
		targetchar.AddSkill(53107,_level); //	舞力全开	
		targetchar.AddSkill(53200,_level); //	演唱	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活音乐技能");
	}
	if (_kind == "marionette" || _kind == "all")//人偶
	{
		targetchar.AddSkill(54001,_level); //	人偶操纵术	
		targetchar.AddSkill(54081,_level); //	皮埃萝	
		targetchar.AddSkill(54082,_level); //	克罗修斯	
		targetchar.AddSkill(54101,_level); //	第2幕: 怒气上涌	
		targetchar.AddSkill(54102,_level); //	第1幕: 偶然的冲突	
		targetchar.AddSkill(54103,_level); //	第4幕: 嫉妒的化身	
		targetchar.AddSkill(54104,_level); //	第6幕: 诱惑陷阱	
		targetchar.AddSkill(54105,_level); //	第7幕: 疯狂地疾走	
		targetchar.AddSkill(54106,_level); //	第9幕: 唤醒的生命	
		targetchar.AddSkill(54201,_level); //	人偶牵引术	
		targetchar.AddSkill(54202,_level); //	人偶捆绑术	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活人偶技能");
	}
	if (_kind == "gun" || _kind == "all")//双枪
	{
		targetchar.AddSkill(54302,_level); //	双枪精通	
		targetchar.AddSkill(54303,_level); //	十字破坏者	
		targetchar.AddSkill(54304,_level); //	迫近	
		targetchar.AddSkill(54305,_level); //	撤离射击	
		targetchar.AddSkill(54306,_level); //	冲锋射击	
		targetchar.AddSkill(54307,_level); //	子弹风暴	
		targetchar.AddSkill(54401,_level); //	装弹	
		targetchar.AddSkill(54402,_level); //	狂乱	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活双枪技能");
	}
	if (_kind == "ninja" || _kind == "all")//忍者
	{
		targetchar.AddSkill(26000,_level); //	手里剑精通	
		targetchar.AddSkill(26001,_level); //	螺旋斩	
		targetchar.AddSkill(26002,_level); //	手里剑风暴	
		targetchar.AddSkill(26003,_level); //	影子束缚术	
		targetchar.AddSkill(26004,_level); //	影子隐身术	
		targetchar.AddSkill(26005,_level); //	手里剑爆破术	
		targetchar.AddSkill(26006,_level); //	烟幕术	
		targetchar.AddSkill(26007,_level); //	奥义：樱时雨	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活忍者技能");
	}
	if (_kind == "blade" || _kind == "all")//链刃
	{
		targetchar.AddSkill(27000,_level); //	多尔卡精通	
		targetchar.AddSkill(27001,_level); //	链刃精通	
		targetchar.AddSkill(27002,_level); //	链击	
		targetchar.AddSkill(27003,_level); //	链刃突刺	
		targetchar.AddSkill(27004,_level); //	狂暴突进	
		targetchar.AddSkill(27005,_level); //	飓风之链	
		targetchar.AddSkill(27010,_level); //	死亡锁定	
		targetchar.AddSkill(27006,_level); //	毁灭之链	
		targetchar.AddSkill(27007,_level); //	链舞	
		targetchar.AddSkill(27008,_level); //	多尔卡转换	
		targetchar.AddSkill(27009,_level); //	链钩	
		targetchar.AddSkill(27012,_level); //	托亚灵震爆	
		targetchar.AddSkill(27011,_level); //	强化链刃	
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活链刃技能");
	}
	if (_kind == "hide" || _kind == "all")//隐藏才能
	{
		targetchar.AddSkill(10039,_level); //	研究 : 药水中毒	
		targetchar.AddSkill(23107,_level); //	嗜血狂暴
		targetchar.AddSkill(24103,_level); //	连续技 : 逆龙袭	
		targetchar.AddSkill(30105,_level); //	雷霆万钧	
		targetchar.AddSkill(23058,_level); //	分身术
	}
	if (_kind == "all")
	{
		targetchar.ShowTalkMessage(me, "已激活隐藏才能");
	}
}
///////////////////////////////////////////////////////////////
//g22
server void OnSkipG22(character me, character player)
{
	if (player.HaveKeyword(`g22_complete`) && !player.HaveKeyword(`show_techduinn`))
	{
		player.AddSpecialization(10000, 1);
		player.AddSpecialization(10001, 1);
		player.AddSpecialization(10002, 1);
		player.AddSpecialization(10003, 1);
		player.AddSpecialization(10004, 1);
		player.DoStript(`addtitle(16000)`);
		player.AddKeyword(`show_techduinn_mr`);
		player.AddKeyword(`show_techduinn_pr`);
		player.AddKeyword(`show_techduinn_guard`);
		player.AddKeyword(`show_techduinn`);	// 센마이 평원에서 테흐두인 입구 보이는 키워드 (g22 완료 시 삭제 안함)
		player.AddKeyword(`show_techduinn_altar_book`);	// 테흐 두인 제단 위의 책 보이는 키워드 (g22 완료 시 삭제 안함)
		if (!player.AchievementHas(1214))	{ player.AchievementAdd(1214); }//通关日志
		player.EndTalk(me, "");
		return;
	}
	if (player.HaveKeyword(`g22_complete`))
	{
		player.EndTalk(me, "G22已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000015) < 1)
	{
		player.EndTalk(me, "需要G22主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(820001);_mustlist.Add(820002);_mustlist.Add(820003);_mustlist.Add(820004);_mustlist.Add(820005);
	_mustlist.Add(820006);_mustlist.Add(820007);_mustlist.Add(820008);_mustlist.Add(820009);_mustlist.Add(820010);
	_mustlist.Add(820011);_mustlist.Add(820012);_mustlist.Add(820013);_mustlist.Add(820014);_mustlist.Add(820015);
	_mustlist.Add(820016);_mustlist.Add(820017);_mustlist.Add(820018);_mustlist.Add(820019);_mustlist.Add(820020);
	_mustlist.Add(820021);_mustlist.Add(820022);_mustlist.Add(820023);_mustlist.Add(820024);_mustlist.Add(820025);
	_mustlist.Add(820026);_mustlist.Add(820027);_mustlist.Add(820028);_mustlist.Add(820029);_mustlist.Add(820030);
	_mustlist.Add(820031);_mustlist.Add(820032);

	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g22_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 22);
	
	//主线获得
	player.AddSpecialization(10000, 1);
	player.AddSpecialization(10001, 1);
	player.AddSpecialization(10002, 1);
	player.AddSpecialization(10003, 1);
	player.AddSpecialization(10004, 1);
	
	player.DoStript(`addtitle(16000)`);
	player.AddKeyword(`show_techduinn_mr`);
	player.AddKeyword(`show_techduinn_pr`);
	player.AddKeyword(`show_techduinn_guard`);
	player.AddKeyword(`show_techduinn`);	// 센마이 평원에서 테흐두인 입구 보이는 키워드 (g22 완료 시 삭제 안함)
	player.AddKeyword(`show_techduinn_altar_book`);	// 테흐 두인 제단 위의 책 보이는 키워드 (g22 완료 시 삭제 안함)
	if (!player.AchievementHas(1214))	{ player.AchievementAdd(1214); }//通关日志

	//时间扭曲技能任务
	if (!player.HaveQuestTemplate(2001) && !player.IsQuestCompleted(2001))
	{
		player.AddQuest(2001);
	}
	
	player.RemoveItemCls(40000015, 1);
	player.EndTalk(me, "G22跳过完毕");
}
///////////////////////////////////////////////////////////////
//g21
server void OnSkipG21(character me, character player)
{
	if (player.HaveKeyword(`g21_complete`))
	{
		player.EndTalk(me, "G21已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000014) < 1)
	{
		player.EndTalk(me, "需要G21主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(810301);_mustlist.Add(810302);_mustlist.Add(810303);_mustlist.Add(810304);_mustlist.Add(810305);
	_mustlist.Add(810306);_mustlist.Add(810307);_mustlist.Add(810308);_mustlist.Add(810309);_mustlist.Add(810310);
	_mustlist.Add(810311);_mustlist.Add(810312);_mustlist.Add(810313);_mustlist.Add(810314);_mustlist.Add(810315);
	_mustlist.Add(810316);_mustlist.Add(810317);_mustlist.Add(810318);_mustlist.Add(810319);_mustlist.Add(810320);
	_mustlist.Add(810321);_mustlist.Add(810322);_mustlist.Add(810323);_mustlist.Add(810324);_mustlist.Add(810325);
	_mustlist.Add(810326);_mustlist.Add(810327);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g21_complete`);
	player.AddKeyword(`g21_complete_s2`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 21);
	
	//主线获得
	player.AddSkill(46005, 1);
	player.AddSkill(46006, 1);
	player.AddSkill(46007, 1);
	player.AddSkill(46008, 1);
	player.DoStript(`addtitle(15033)`);
	if (!player.AchievementHas(1213)){player.AchievementAdd(1213);}//通关日志

	player.RemoveItemCls(40000014, 1);
	player.EndTalk(me, "G21跳过完毕");
}
///////////////////////////////////////////////////////////////
//g20
server void OnSkipG20(character me, character player)
{
	if (player.HaveKeyword(`g20_complete`))
	{
		player.EndTalk(me, "G20已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000013) < 1)
	{
		player.EndTalk(me, "需要G20主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(810201);_mustlist.Add(810202);_mustlist.Add(810203);_mustlist.Add(810204);_mustlist.Add(810205);
	_mustlist.Add(810206);_mustlist.Add(810207);_mustlist.Add(810208);_mustlist.Add(810209);_mustlist.Add(810210);
	_mustlist.Add(810211);_mustlist.Add(810212);_mustlist.Add(810213);_mustlist.Add(810214);_mustlist.Add(810215);
	_mustlist.Add(810216);_mustlist.Add(810217);_mustlist.Add(810218);_mustlist.Add(810219);_mustlist.Add(810220);
	_mustlist.Add(810221);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g20_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 20);
	
	//主线获得
	player.AddSkill(46004, 1);
	player.DoStript(`additemex(id:95105 rewardview:true)`);
	player.DoStript(`addtitle(15024)`);
	player.DoStript(`addtitle(15025)`);
	player.DoStript(`addtitle(15026)`);
	player.DoStript(`addtitle(15027)`);
	player.DoStript(`addtitle(15028)`);
	player.DoStript(`addtitle(15034)`);
	if(!player.AchievementHas(1209)){player.AchievementAdd(1209);}// g20 通关日志

	player.RemoveItemCls(40000013, 1);
	player.EndTalk(me, "G20跳过完毕");
}
///////////////////////////////////////////////////////////////
//g19
server void OnSkipG19(character me, character player)
{
	if (player.HaveKeyword(`g19_complete`))
	{
		player.EndTalk(me, "G19已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000012) < 1)
	{
		player.EndTalk(me, "需要G19主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(810101);_mustlist.Add(810102);_mustlist.Add(810103);_mustlist.Add(810104);_mustlist.Add(810105);
	_mustlist.Add(810106);_mustlist.Add(810107);_mustlist.Add(810108);_mustlist.Add(810109);_mustlist.Add(810110);
	_mustlist.Add(810111);_mustlist.Add(810112);_mustlist.Add(810113);_mustlist.Add(810114);_mustlist.Add(810115);
	_mustlist.Add(810116);_mustlist.Add(810117);_mustlist.Add(810118);_mustlist.Add(810119);_mustlist.Add(810120);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g19_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 19);
	
	//主线获得
	player.AddSkill(46001, 1);
	player.AddSkill(46002, 1);
	player.AddSkill(46003, 1);
	player.AddKeyword(`g19_can_touch_symbol`);
	player.AddKeyword(`gfG19OrderQuest_start`);
	player.AddOrderQuest(1378);
	player.AddOrderQuest(1379);
	player.StartSelfDestroyQuest();
	player.SubSkillKnow(2);
	if(!player.AchievementHas(1208)){player.AchievementAdd(1208);}// g19 通关日志

	player.RemoveItemCls(40000012, 1);
	player.EndTalk(me, "G19跳过完毕");
}
///////////////////////////////////////////////////////////////
//G16
server void OnSkipG16(character me, character player)
{
	if (player.HaveKeyword(`g16_complete`))
	{
		player.EndTalk(me, "G16已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000011) < 1)
	{
		player.EndTalk(me, "需要G16主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(297001);_mustlist.Add(297101);_mustlist.Add(297002);_mustlist.Add(297003);_mustlist.Add(297102);
	_mustlist.Add(297004);_mustlist.Add(297103);_mustlist.Add(297005);_mustlist.Add(297104);_mustlist.Add(297006);
	_mustlist.Add(297105);_mustlist.Add(297007);_mustlist.Add(297008);_mustlist.Add(297009);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g16_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 16);
	
	//主线获得
	player.DoStript(`additemex(id:52152 rewardview:true)`);
	if(!player.AchievementHas(1147)){player.AchievementAdd(1147);}// g16获得通关日志

	player.RemoveItemCls(40000011, 1);
	player.EndTalk(me, "G16跳过完毕");
}
///////////////////////////////////////////////////////////////
//G15
server void OnSkipG15(character me, character player)
{
	if (player.HaveKeyword(`g15_complete`))
	{
		player.EndTalk(me, "G15已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000010) < 1)
	{
		player.EndTalk(me, "需要G15主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(296001);_mustlist.Add(296002);_mustlist.Add(296003);_mustlist.Add(296004);_mustlist.Add(296005);
	_mustlist.Add(296006);_mustlist.Add(296007);_mustlist.Add(296008);_mustlist.Add(296011);_mustlist.Add(296012);
	_mustlist.Add(296013);_mustlist.Add(296014);_mustlist.Add(296015);_mustlist.Add(296016);_mustlist.Add(296017);
	_mustlist.Add(296050);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g15_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 15);
	
	//主线获得
	player.AddSkill(51007, 0);
	player.DoStript(`addtitle(10152)`);
	player.DoStript(`addtitle(10153)`);
	player.DoStript(`additemex(id:62005 suffix:30654 suffixexpire:600 rewardview:true)`);
	if(!player.AchievementHas(1146)){player.AchievementAdd(1146);}// g15获得通关日志

	player.RemoveItemCls(40000010, 1);
	player.EndTalk(me, "G15跳过完毕");
}
///////////////////////////////////////////////////////////////
//g14
server void OnSkipG14(character me, character player)
{
	if (player.HaveKeyword(`g14_complete`))
	{
		player.EndTalk(me, "G14已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000009) < 1)
	{
		player.EndTalk(me, "需要G14主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(295001);_mustlist.Add(295002);_mustlist.Add(295016);_mustlist.Add(295004);_mustlist.Add(295005);
	_mustlist.Add(295006);_mustlist.Add(295007);_mustlist.Add(295008);_mustlist.Add(295009);_mustlist.Add(295010);
	_mustlist.Add(295011);_mustlist.Add(295012);_mustlist.Add(295013);_mustlist.Add(295014);_mustlist.Add(295050);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g14_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 14);
	
	//主线获得
	player.AddSkill(51004, 0);
	player.AddSkill(51005, 0);
	player.AddSkill(51006, 0);

	player.RemoveItemCls(40000009, 1);
	player.EndTalk(me, "G14跳过完毕");
}
///////////////////////////////////////////////////////////////
//g13
server void OnSkipG13(character me, character player)
{
	if (player.HaveKeyword(`g13_complete`))
	{
		player.EndTalk(me, "G13已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000008) < 1)
	{
		player.EndTalk(me, "需要G13主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(294201);_mustlist.Add(294202);_mustlist.Add(294203);_mustlist.Add(294204);_mustlist.Add(294205);
	_mustlist.Add(294206);_mustlist.Add(294303);_mustlist.Add(294221);_mustlist.Add(294208);_mustlist.Add(294209);
	_mustlist.Add(294210);_mustlist.Add(294211);_mustlist.Add(294212);_mustlist.Add(294213);_mustlist.Add(294214);
	_mustlist.Add(294215);_mustlist.Add(294216);_mustlist.Add(294217);_mustlist.Add(294218);_mustlist.Add(294219);
	_mustlist.Add(294250);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g13_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 13);
	
	//主线获得
	player.AddSkill(51001, 0);
	player.AddSkill(51002, 0);
	player.AddSkill(51003, 0);
	player.AddSkill(30015, 1);
	if (player.GetItemNoWithClassId(75462) < 1){player.DoStript(`additemex(id:75462 rewardview:true)`);}
	if (player.GetItemNoWithClassId(75478) < 1){player.DoStript(`additemex(id:75478 rewardview:true)`);}
	if (!player.AchievementHas(1137)){player.AchievementAdd(1137);}

	// 튜토리얼 리뉴얼 유저인데 하다 말고 왔으면 다시 튜토리얼 이어짐
	if (!player.IsQuestTried(202065) && player.HaveKeyword(`character_new_tutorial_2010`))
	{
		player.AddGameQuest(202065, 6);		// 1분 후에 배달. 열매 채집 퀘스트
	}
	
	player.RemoveItemCls(40000008, 1);
	player.EndTalk(me, "G13跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g12
server void OnSkipG12(character me, character player)
{
	if (player.HaveKeyword(`g12_complete`))
	{
		player.EndTalk(me, "G12已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000007) < 1)
	{
		player.EndTalk(me, "需要G12主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(293001);_mustlist.Add(293002);_mustlist.Add(293003);_mustlist.Add(293004);_mustlist.Add(293005);
	_mustlist.Add(293006);_mustlist.Add(293007);_mustlist.Add(293008);_mustlist.Add(293009);_mustlist.Add(293010);
	_mustlist.Add(293011);_mustlist.Add(293012);_mustlist.Add(293013);_mustlist.Add(293014);_mustlist.Add(293015);
	_mustlist.Add(293016);_mustlist.Add(293017);_mustlist.Add(293018);_mustlist.Add(293019);_mustlist.Add(293020);
	_mustlist.Add(293021);_mustlist.Add(293022);_mustlist.Add(293023);_mustlist.Add(293024);_mustlist.Add(293025);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g12_complete`);
	player.AddKeyword(`treasure_slot1`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 12);
	
	//主线获得
	player.AddSkill(35014, 1);
	player.AddSkill(45008, 1);
	player.AddSkill(45009, 1);
	player.SetDemiGodSupportType(2);

	player.RemoveItemCls(40000007, 1);
	player.EndTalk(me, "G12跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g11
server void OnSkipG11(character me, character player)
{
	if (player.HaveKeyword(`g11_complete`))
	{
		player.EndTalk(me, "G11已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000006) < 1)
	{
		player.EndTalk(me, "需要G11主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(292001);_mustlist.Add(292002);_mustlist.Add(292003);_mustlist.Add(292004);_mustlist.Add(292005);
	_mustlist.Add(292006);_mustlist.Add(292007);_mustlist.Add(292008);_mustlist.Add(292009);_mustlist.Add(292010);
	_mustlist.Add(292011);_mustlist.Add(292012);_mustlist.Add(292013);_mustlist.Add(292014);_mustlist.Add(292015);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g11_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 11);
	
	//主线获得
	player.AddSkill(45007, 1);
	player.AddSkill(35013, 1);
	player.DoStript(`additemex(id:62005 suffix:30317 timelimit:3600)`);
	if (player.GetItemNoWithClassId(40319) < 1){player.DoStript(`additemex(id:40319 col1:C0C0C0 col2:EFD871 col3:CC8F00 rewardview:true)`);}

	player.RemoveItemCls(40000006, 1);
	player.EndTalk(me, "G11跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g10
server void OnSkipG10(character me, character player)
{
	if (player.HaveKeyword(`g10_complete`))
	{
		player.EndTalk(me, "G10已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000005) < 1)
	{
		player.EndTalk(me, "需要G10主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(291001);_mustlist.Add(291002);_mustlist.Add(291003);_mustlist.Add(291008);_mustlist.Add(291009);
	_mustlist.Add(291010);_mustlist.Add(291011);_mustlist.Add(291012);_mustlist.Add(291013);_mustlist.Add(291014);
	_mustlist.Add(291015);_mustlist.Add(291016);_mustlist.Add(291017);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g10_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 10);
	
	//主线获得
	player.AddSkill(45001, 1);
	player.AddSkill(45002, 1);
	player.AddSkill(45003, 1);
	player.AddSkill(35012, 1);
	player.AddSkill(35010, 1);
	player.SetDemiGodSupportType(1);

	player.RemoveItemCls(40000005, 1);
	player.EndTalk(me, "G10跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g9
server void OnSkipG9(character me, character player)
{
	if (player.HaveKeyword(`g9_complete`))
	{
		player.EndTalk(me, "G9已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000004) < 1)
	{
		player.EndTalk(me, "需要G9主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(290001);_mustlist.Add(290101);_mustlist.Add(290102);_mustlist.Add(290501);_mustlist.Add(290003);
	_mustlist.Add(290004);_mustlist.Add(290005);_mustlist.Add(290006);_mustlist.Add(290007);_mustlist.Add(290307);
	_mustlist.Add(290207);_mustlist.Add(290008);_mustlist.Add(290108);_mustlist.Add(290208);_mustlist.Add(290009);
	_mustlist.Add(290010);_mustlist.Add(290109);_mustlist.Add(290011);_mustlist.Add(290111);_mustlist.Add(290012);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g9_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 9);
	
	//主线获得
	player.AddSkill(35001, 1);
	player.AddSkill(35002, 1);
	player.AddSkill(35006, 1);
	if (player.GetItemNoWithClassId(73181) < 1){player.AddItemEx("id:73181", true);}
	player.DoStript(`addtitle(11010)`);
	player.DoStript(`additemex(id:62005 suffix:30419 suffixexpire:600 rewardview:true)`);

	player.RemoveItemCls(40000004, 1);
	player.EndTalk(me, "G9跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g3
server void OnSkipG3(character me, character player)
{
	if (player.HaveKeyword(`g3_complete`))
	{
		if(player.IsHuman())//人类
		{
			player.ShowTalkMessage(me, "已完成G3, 是否在暗黑骑士与神圣骑士之间进行转职?<br/>"+
									"<button title='转职为暗黑骑士' keyword='@dk'/>"+
									"<button title='转职为神圣骑士' keyword='@pld'/>"+
									"<button title='结束对话' keyword='@end'/>");
			string _selectbutton = player.SelectInTalk();
			if (_selectbutton == `@end`)
			{
				player.EndTalk(me, "");
				return;
			}
			
			int _curlevel;
			if (_selectbutton == `@dk`)
			{
				if (player.GetSkillLevel(41001) > 0)
				{
					player.EndTalk(me, "已经是暗黑骑士");
					return;
				}
				
				_curlevel = player.GetSkillLevel(40001);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41001, _curlevel);
				player.AddSkill(41002, _curlevel);
				_curlevel = player.GetSkillLevel(40002);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41011, _curlevel);
				_curlevel = player.GetSkillLevel(40003);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41012, _curlevel);
				_curlevel = player.GetSkillLevel(40004);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41013, _curlevel);
				_curlevel = player.GetSkillLevel(40011);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41021, _curlevel);
				_curlevel = player.GetSkillLevel(40012);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41022, _curlevel);
				_curlevel = player.GetSkillLevel(40013);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(41023, _curlevel);
				player.ForgetSkill(40001);player.ForgetSkill(40002);player.ForgetSkill(40003);player.ForgetSkill(40004);
				player.ForgetSkill(40011);player.ForgetSkill(40012);player.ForgetSkill(40013);
				
				player.EndTalk(me, "完成");
				return;
			}
			if (_selectbutton == `@pld`)
			{
				if (player.GetSkillLevel(40001) > 0)
				{
					player.EndTalk(me, "已经是神圣骑士");
					return;
				}
				
				_curlevel = player.GetSkillLevel(41001);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40001, _curlevel);
				_curlevel = player.GetSkillLevel(41011);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40002, _curlevel);
				_curlevel = player.GetSkillLevel(41012);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40003, _curlevel);
				_curlevel = player.GetSkillLevel(41013);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40004, _curlevel);
				_curlevel = player.GetSkillLevel(41021);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40011, _curlevel);
				_curlevel = player.GetSkillLevel(41022);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40012, _curlevel);
				_curlevel = player.GetSkillLevel(41023);if (_curlevel < 1){_curlevel = 1;}player.AddSkill(40013, _curlevel);
				player.ForgetSkill(41001);player.ForgetSkill(41002);player.ForgetSkill(41011);player.ForgetSkill(41012);
				player.ForgetSkill(41013);player.ForgetSkill(41021);player.ForgetSkill(41022);player.ForgetSkill(41023);
				
				player.EndTalk(me, "完成");
				return;
			}
		}
	
		player.EndTalk(me, "G3已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000003) < 1)
	{
		player.EndTalk(me, "需要G3主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(231001);_mustlist.Add(231002);_mustlist.Add(231003);_mustlist.Add(231004);_mustlist.Add(231005);
	_mustlist.Add(231006);_mustlist.Add(231007);_mustlist.Add(231008);_mustlist.Add(231009);_mustlist.Add(231010);
	_mustlist.Add(231011);_mustlist.Add(231012);_mustlist.Add(231013);_mustlist.Add(231022);_mustlist.Add(231016);
	_mustlist.Add(231025);_mustlist.Add(231026);_mustlist.Add(231018);_mustlist.Add(231019);_mustlist.Add(231050);
	_mustlist.Add(231027);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g3_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 3);
	
	//主线获得
	player.DoStript(`addtitle(11002)`);
	player.DoStript(`additemex(id:62005 suffix:30312 timelimit:3600)`);
	
	//暗黑骑士任务
	if (player.IsHuman() && player.GetSkillLevel(40001) != 0 && !player.HaveKeyword(`G3_DarkKnight_Start_hidden`) && !player.HaveKeyword(`G3_DarkKnight_Complete_hidden`))
	{
		player.AddGameQuest(230101, 0);
	}

	player.RemoveItemCls(40000003, 1);
	player.EndTalk(me, "G3跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g2
server void OnSkipG2(character me, character player)
{
	if (player.HaveKeyword(`g2_complete`))
	{
		if(player.IsHuman())//人类
		{
			if (player.GetSkillLevel(40001) < 1 && player.GetSkillLevel(41001) < 1)
			{
				player.AddSkill(40001, 1);
				player.AddSkill(40002, 1);
				player.AddSkill(40003, 1);
				player.AddSkill(40004, 1); 
				player.AddSkill(40011, 1);
				player.AddSkill(40012, 1);
				player.AddSkill(40013, 1);
			}
		}
		else if (player.IsElf())//精灵
		{
			if (player.GetSkillLevel(43001) < 1)
			{
				player.AddSkill(43001,1);
				player.AddSkill(43002,1);
				player.AddSkill(43011,1);
				player.AddSkill(43012,1);	
				player.AddSkill(43013,1);	
				player.AddSkill(43021,1);	
				player.AddSkill(43022,1);	
				player.AddSkill(43023,1);
			}
		}
		else//巨人
		{
			if (player.GetSkillLevel(44001) < 1)
			{
				player.AddSkill(44001,1);
				player.AddSkill(44002,1);
				player.AddSkill(44011,1);
				player.AddSkill(44012,1);	
				player.AddSkill(44013,1);	
				player.AddSkill(44021,1);	
				player.AddSkill(44022,1);	
				player.AddSkill(44023,1);
			}
		}
		player.EndTalk(me, "G2已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000002) < 1)
	{
		player.EndTalk(me, "需要G2主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(223001);_mustlist.Add(223002);_mustlist.Add(223003);_mustlist.Add(223004);_mustlist.Add(223005);
	_mustlist.Add(223006);_mustlist.Add(223007);_mustlist.Add(223008);_mustlist.Add(223009);_mustlist.Add(223010);
	_mustlist.Add(223011);_mustlist.Add(223012);_mustlist.Add(223013);

	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g2_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 2);
	
	//主线获得
	if(player.IsHuman())//人类
	{
		player.AddSkill(40001, 1);
		player.AddSkill(40002, 1);
		player.AddSkill(40003, 1);
		player.AddSkill(40004, 1); 
		player.AddSkill(40011, 1);
		player.AddSkill(40012, 1);
		player.AddSkill(40013, 1); 
	}
	else if (player.IsElf())//精灵
	{
		player.AddSkill(43001,1);
		player.AddSkill(43002,1);
		player.AddSkill(43011,1);
		player.AddSkill(43012,1);	
		player.AddSkill(43013,1);	
		player.AddSkill(43021,1);	
		player.AddSkill(43022,1);	
		player.AddSkill(43023,1);	
	}
	else//巨人
	{
		player.AddSkill(44001,1);
		player.AddSkill(44002,1);
		player.AddSkill(44011,1);
		player.AddSkill(44012,1);	
		player.AddSkill(44013,1);	
		player.AddSkill(44021,1);	
		player.AddSkill(44022,1);	
		player.AddSkill(44023,1);
	}
	
	//G3开始
	if(!player.HaveKeyword(`g3_complete`) && !player.IsQuestCompleted(231001) && !player.HaveQuestTemplate(231001))
	{
		player.AddGameQuest(231001,0);
	}
	
	player.RemoveItemCls(40000002, 1);
	player.EndTalk(me, "G2跳过完毕");
}
//////////////////////////////////////////////////////////////////////
//g1
server void OnSkipG1(character me, character player)
{
	if (player.HaveKeyword(`g1_complete`))
	{
		
	
		player.EndTalk(me, "G1已完成,无需跳过");
		return;
	}
	if (player.GetItemNoWithClassId(40000001) < 1)
	{
		player.EndTalk(me, "需要G1主线任务记忆石");
		return;
	}
	
	//任务清理
	meta_array _mustlist;
	_mustlist.Add(213001);_mustlist.Add(213002);_mustlist.Add(213003);_mustlist.Add(213004);_mustlist.Add(213005);
	_mustlist.Add(213006);_mustlist.Add(213007);_mustlist.Add(213008);_mustlist.Add(213009);_mustlist.Add(213010);
	_mustlist.Add(213011);_mustlist.Add(213012);_mustlist.Add(213013);_mustlist.Add(213014);_mustlist.Add(213015);
	_mustlist.Add(213016);_mustlist.Add(213017);_mustlist.Add(213018);_mustlist.Add(213019);_mustlist.Add(213020);
	_mustlist.Add(213021);_mustlist.Add(213022);_mustlist.Add(213023);_mustlist.Add(213024);_mustlist.Add(213025);
	_mustlist.Add(213026);_mustlist.Add(213027);_mustlist.Add(213028);_mustlist.Add(213029);_mustlist.Add(213030);
	_mustlist.Add(213031);
	
	int _size = _mustlist.GetSize();
	int _idx = 0;
	int _index;
	for (_idx=0; _idx<_size; _idx++)
	{
		_index = (int)_mustlist.Get(_idx);
		if (player.HaveQuestTemplate(_index)){player.RemoveQuestTemplate(_index);}
		player.CleanQuestHistory(_index);
	}
	
	//完成key
	player.AddKeyword(`g1_complete`);
	
	//移除key 主线item
	OnRemoveMainKey(player, 1);
	
	//主线获得
	player.DoStript(`addtitle(11001)`);
	player.DoStript(`additemex(id:62005 prefix:30310 timelimit:3600)`);
	
	//G2开始
	if(!player.HaveKeyword(`g2_complete`) && !player.IsQuestCompleted(223001) && !player.HaveQuestTemplate(223001))
	{
		player.AddGameQuest(223001,0);
	}
	
	player.RemoveItemCls(40000001, 1);
	player.EndTalk(me, "G1跳过完毕");
}
////////////////////////////////////////////////////////////////////////////
//跳主线需要处理key等
server void OnRemoveMainKey(character me, int _type)
{
	if (_type == 1)//G1
	{
		me.RemoveItemCls(73057); //复仇之书第三卷

		me.RemoveKeyword(`g1`);
		me.RemoveKeyword(`g1_01`);
		me.RemoveKeyword(`g1_02_1`);
		me.RemoveKeyword(`g1_02`);
		me.RemoveKeyword(`g1_03`);
		me.RemoveKeyword(`g1_04`);
		me.RemoveKeyword(`g1_05`);
		me.RemoveKeyword(`g1_06`);
		me.RemoveKeyword(`g1_07`);
		me.RemoveKeyword(`g1_08`);
		me.RemoveKeyword(`g1_09`);
		me.RemoveKeyword(`g1_10`);
		me.RemoveKeyword(`g1_11_1`);
		me.RemoveKeyword(`g1_11_2`);
		me.RemoveKeyword(`g1_11`);
		me.RemoveKeyword(`g1_12`);
		me.RemoveKeyword(`g1_13`);
		me.RemoveKeyword(`g1_14`);
		me.RemoveKeyword(`g1_15`);
		me.RemoveKeyword(`g1_16`);
		me.RemoveKeyword(`g1_17_1`);
		me.RemoveKeyword(`g1_17_2`);
		me.RemoveKeyword(`g1_17_3`);
		me.RemoveKeyword(`g1_17_4`);
		me.RemoveKeyword(`g1_17_5`);
		me.RemoveKeyword(`g1_17`);
		me.RemoveKeyword(`g1_18`);
		me.RemoveKeyword(`g1_19`);
		me.RemoveKeyword(`g1_20`);
		me.RemoveKeyword(`g1_21`);
		me.RemoveKeyword(`g1_22`);
		me.RemoveKeyword(`g1_23`);
		me.RemoveKeyword(`g1_24`);
		me.RemoveKeyword(`g1_25`);
		me.RemoveKeyword(`g1_26`);
		me.RemoveKeyword(`g1_27`);
		me.RemoveKeyword(`g1_28_1`);
		me.RemoveKeyword(`g1_28`);
		me.RemoveKeyword(`g1_29`);
		me.RemoveKeyword(`g1_30`);
		me.RemoveKeyword(`g1_31`);
		me.RemoveKeyword(`g1_32`);
		me.RemoveKeyword(`g1_33_1`);
		me.RemoveKeyword(`g1_33_2`);
		me.RemoveKeyword(`g1_33`);
		me.RemoveKeyword(`g1_34_1`);
		me.RemoveKeyword(`g1_34_2`);
		me.RemoveKeyword(`g1_34`);
		me.RemoveKeyword(`g1_35`);
		me.RemoveKeyword(`g1_36`);
		me.RemoveKeyword(`g1_37_1`);
		me.RemoveKeyword(`g1_37_2`);
		me.RemoveKeyword(`g1_37`);
		me.RemoveKeyword(`g1_38`);
		me.RemoveKeyword(`g1_black_rose`);
		me.RemoveKeyword(`g1_bone_of_glasgavelen`);
		me.RemoveKeyword(`g1_book_of_glasgavelen`);
		me.RemoveKeyword(`g1_book1`);
		me.RemoveKeyword(`g1_cichol`);
		me.RemoveKeyword(`g1_dulbrau1`);
		me.RemoveKeyword(`g1_dulbrau2`);
		me.RemoveKeyword(`g1_ending_cutscene`);
		me.RemoveKeyword(`g1_glasgavelen`);
		me.RemoveKeyword(`g1_goddess_morrighan1`);
		me.RemoveKeyword(`g1_goddess_morrighan2`);
		me.RemoveKeyword(`g1_goddess`);
		me.RemoveKeyword(`g1_mari`);
		me.RemoveKeyword(`g1_medal_of_fomor`);
		me.RemoveKeyword(`g1_memo_of_lost_thing`);
		me.RemoveKeyword(`g1_memo_of_parcelman`);
		me.RemoveKeyword(`g1_memorial4`);
		me.RemoveKeyword(`g1_message_of_kristell`);
		me.RemoveKeyword(`g1_mores_gwydion`);
		me.RemoveKeyword(`g1_mores`);
		me.RemoveKeyword(`g1_paradise`);
		me.RemoveKeyword(`g1_request_from_goddess`);
		me.RemoveKeyword(`g1_revive_of_glasgavelen`);
		me.RemoveKeyword(`g1_ruairi`);
		me.RemoveKeyword(`g1_succubus`);
		me.RemoveKeyword(`g1_tarlach_of_lughnasadh`);
		me.RemoveKeyword(`g1_tarlach1`);
		me.RemoveKeyword(`g1_tarlach2`);
		me.RemoveKeyword(`g1_tirnanog_seal_breaker`);
		me.RemoveKeyword(`g1_voucher_of_priest`);
	}
	else if (_type == 2)//G2
	{
		me.RemoveItemCls(74161); //티르코네일 주민들의 이상형 쪽지
		me.RemoveItemCls(74162); //던바튼 주민들의 이상형 쪽지
		me.RemoveItemCls(74163); //반호르 주민들의 이상형 쪽지
		me.RemoveItemCls(74164); //이멘마하 주민들의 이상형 쪽지
		me.RemoveItemCls(74012); //진정한 선행을 위한 마음의 양식
		me.RemoveItemCls(74001 );
		me.RemoveItemCls(74002 );
		me.RemoveItemCls(74003 );
		me.RemoveItemCls(74004 );
		me.RemoveItemCls(74005 );
		me.RemoveItemCls(74006 );
		me.RemoveItemCls(74007 );
		me.RemoveItemCls(74011 );
		me.RemoveItemCls(74013 );
		me.RemoveItemCls(74014 );
		me.RemoveItemCls(74015 );
		me.RemoveItemCls(74016 );
		me.RemoveItemCls(74017 );
		me.RemoveItemCls(74018 );
		me.RemoveItemCls(74019 );
		me.RemoveItemCls(74021 );
		me.RemoveItemCls(74022 );
		me.RemoveItemCls(74023 );
		me.RemoveItemCls(74024 );
		me.RemoveItemCls(74025 );
		me.RemoveItemCls(74026 );
		me.RemoveItemCls(74060 );
		me.RemoveItemCls(74101 );
		me.RemoveItemCls(74102 );
		me.RemoveItemCls(74103 );
		me.RemoveItemCls(74104 );
		me.RemoveItemCls(74105 );
		me.RemoveItemCls(74106 );
		me.RemoveItemCls(74107 );
		me.RemoveItemCls(74108 );
		me.RemoveItemCls(74109 );
		me.RemoveItemCls(74110 );
		me.RemoveItemCls(74111 );
		me.RemoveItemCls(74112 );
		me.RemoveItemCls(74113 );
		me.RemoveItemCls(74114 );
		me.RemoveItemCls(74115 );
		me.RemoveItemCls(74116 );
		me.RemoveItemCls(74117 );
		me.RemoveItemCls(74118 );
		me.RemoveItemCls(74119 );
		me.RemoveItemCls(74120 );
		me.RemoveItemCls(74121 );
		me.RemoveItemCls(74122 );
		me.RemoveItemCls(74123 );
		me.RemoveItemCls(74124 );
		me.RemoveItemCls(74125 );
		me.RemoveItemCls(74126 );
		me.RemoveItemCls(74127 );
		me.RemoveItemCls(74128 );
		me.RemoveItemCls(74129 );
		me.RemoveItemCls(74130 );
		me.RemoveItemCls(74131 );
		me.RemoveItemCls(74132 );
		me.RemoveItemCls(74133 );
		me.RemoveItemCls(74134 );
		me.RemoveItemCls(74135 );
		me.RemoveItemCls(74136 );
		me.RemoveItemCls(74137 );
		me.RemoveItemCls(74138 );
		me.RemoveItemCls(74139 );
		me.RemoveItemCls(74140 );
		me.RemoveItemCls(74141 );
		me.RemoveItemCls(74142 );
		me.RemoveItemCls(74143 );
		me.RemoveItemCls(74144 );
		me.RemoveItemCls(74145 );
		me.RemoveItemCls(74146 );
		me.RemoveItemCls(74147 );
		me.RemoveItemCls(74148 );
		me.RemoveItemCls(74149 );
		me.RemoveItemCls(74150 );
		me.RemoveItemCls(74151 );
		me.RemoveItemCls(74152 );
		me.RemoveItemCls(74153 );
		me.RemoveItemCls(74154 );
		me.RemoveItemCls(74155 );
		me.RemoveItemCls(74156 );
		me.RemoveItemCls(74157 );
		me.RemoveItemCls(74158 );
		me.RemoveItemCls(74159 );
		me.RemoveItemCls(74160 );		
		me.RemoveItemCls(74165 );
		me.RemoveItemCls(74166 );

		me.RemoveKeyword(`g2`);
		me.RemoveKeyword(`g2_01`);
		me.RemoveKeyword(`g2_02`);
		me.RemoveKeyword(`g2_02_Paladin`);
		me.RemoveKeyword(`g2_03`);
		me.RemoveKeyword(`g2_04`);
		me.RemoveKeyword(`g2_05`);
		me.RemoveKeyword(`g2_06`);
		me.RemoveKeyword(`g2_07`);
		me.RemoveKeyword(`g2_08`);
		me.RemoveKeyword(`g2_09`);
		me.RemoveKeyword(`g2_10`);
		me.RemoveKeyword(`g2_10_KnightOfTheLight_Lough`);
		me.RemoveKeyword(`g2_10_Ridire`);
		me.RemoveKeyword(`g2_11`);
		me.RemoveKeyword(`g2_11a`);
		me.RemoveKeyword(`g2_12`);
		me.RemoveKeyword(`g2_12_LoughGhost`);
		me.RemoveKeyword(`g2_13`);
		me.RemoveKeyword(`g2_13_DeathOfRidire`);
		me.RemoveKeyword(`g2_14`);
		me.RemoveKeyword(`g2_14_PaladinNDarkKnight`);
		me.RemoveKeyword(`g2_15`);
		me.RemoveKeyword(`g2_16`);
		me.RemoveKeyword(`g2_16_1`);
		me.RemoveKeyword(`g2_16_2`);
		me.RemoveKeyword(`g2_16_GoodDeed01`);
		me.RemoveKeyword(`g2_16_GoodDeed02`);
		me.RemoveKeyword(`g2_16_GoodDeed03`);
		me.RemoveKeyword(`g2_16_GoodDeed04`);
		me.RemoveKeyword(`g2_16_GoodDeed05`);
		me.RemoveKeyword(`g2_16_GoodDeed06`);
		me.RemoveKeyword(`g2_16_GoodDeed07`);
		me.RemoveKeyword(`g2_16_GoodDeedEnd`);
		me.RemoveKeyword(`g2_16_readbookok`);
		me.RemoveKeyword(`g2_17`);
		me.RemoveKeyword(`g2_18`);
		me.RemoveKeyword(`g2_19`);
		me.RemoveKeyword(`g2_19_MeaningOfPaladin`);
		me.RemoveKeyword(`g2_20`);
		me.RemoveKeyword(`g2_21`);
		me.RemoveKeyword(`g2_21_Spirit`);
		me.RemoveKeyword(`g2_22`);
		me.RemoveKeyword(`g2_22_IdealAppearance`);
		me.RemoveKeyword(`g2_22_SpiritOfWaterAer`);
		me.RemoveKeyword(`g2_23`);
		me.RemoveKeyword(`g2_24`);
		me.RemoveKeyword(`g2_24_1`);
		me.RemoveKeyword(`g2_24_2`);
		me.RemoveKeyword(`g2_24_3`);
		me.RemoveKeyword(`g2_24_4`);
		me.RemoveKeyword(`g2_24_5`);
		me.RemoveKeyword(`g2_24_6`);
		me.RemoveKeyword(`g2_24_fin`);
		me.RemoveKeyword(`g2_24_MythrilMine`);
		me.RemoveKeyword(`g2_25`);
		me.RemoveKeyword(`g2_26`);
		me.RemoveKeyword(`g2_27`);
		me.RemoveKeyword(`g2_27_MythrilArmor`);
		me.RemoveKeyword(`g2_28`);
		me.RemoveKeyword(`g2_29`);
		me.RemoveKeyword(`g2_29_SpiritOfPaladin`);
		me.RemoveKeyword(`g2_30`);
		me.RemoveKeyword(`g2_31`);
		me.RemoveKeyword(`g2_32`);
		me.RemoveKeyword(`g2_33`);
		me.RemoveKeyword(`g2_34`);
		me.RemoveKeyword(`g2_35`);
		me.RemoveKeyword(`g2_36`);
		me.RemoveKeyword(`g2_36_PurposeOfEsras`);
		me.RemoveKeyword(`g2_37`);
		me.RemoveKeyword(`g2_38`);
		me.RemoveKeyword(`g2_ideal_alissa`);
		me.RemoveKeyword(`g2_ideal_bebhinn`);
		me.RemoveKeyword(`g2_ideal_deian`);
		me.RemoveKeyword(`g2_ideal_dilys`);
		me.RemoveKeyword(`g2_ideal_duncan`);
		me.RemoveKeyword(`g2_ideal_endelyon`);
		me.RemoveKeyword(`g2_ideal_ferghus`);
		me.RemoveKeyword(`g2_ideal_lassar`);
		me.RemoveKeyword(`g2_ideal_malcolm`);
		me.RemoveKeyword(`g2_ideal_nora`);
		me.RemoveKeyword(`g2_ideal_piaras`);
		me.RemoveKeyword(`g2_ideal_ranald`);
		me.RemoveKeyword(`g2_ideal_trefor`);
		me.RemoveKeyword(`g2_ideal_aeira`);
		me.RemoveKeyword(`g2_ideal_austeyn`);
		me.RemoveKeyword(`g2_ideal_glenis`);
		me.RemoveKeyword(`g2_ideal_kristell`);
		me.RemoveKeyword(`g2_ideal_manus`);
		me.RemoveKeyword(`g2_ideal_simon`);
		me.RemoveKeyword(`g2_ideal_stewart`);
		me.RemoveKeyword(`g2_ideal_bryce`);
		me.RemoveKeyword(`g2_ideal_comgan`);
		me.RemoveKeyword(`g2_ideal_edern`);
		me.RemoveKeyword(`g2_ideal_elen`);
		me.RemoveKeyword(`g2_ideal_gilmore`);
		me.RemoveKeyword(`g2_ideal_ibbie`);
		me.RemoveKeyword(`g2_ideal_jenifer`);
		me.RemoveKeyword(`g2_ideal_riocard`);
		me.RemoveKeyword(`g2_ideal_sion`);
		me.RemoveKeyword(`g2_ideal_agnes`);
		me.RemoveKeyword(`g2_ideal_ailionoa`);
		me.RemoveKeyword(`g2_ideal_aodhan`);
		me.RemoveKeyword(`g2_ideal_del`);
		me.RemoveKeyword(`g2_ideal_delen`);
		me.RemoveKeyword(`g2_ideal_galvin`);
		me.RemoveKeyword(`g2_ideal_gordon`);
		me.RemoveKeyword(`g2_ideal_james`);
		me.RemoveKeyword(`g2_ideal_jocelin`);
		me.RemoveKeyword(`g2_ideal_lucas`);
		me.RemoveKeyword(`g2_ideal_muro`);
		me.RemoveKeyword(`g2_ideal_osla`);
		me.RemoveKeyword(`g2_ideal_shena`);
	}
	else if (_type == 3)//G3
	{
		me.RemoveItemCls(75001);	// 이멘 마하 사람들이 이야기하는 마하
		me.RemoveItemCls(75024);	// 아그네서의 대답이 적힌 쪽지
		me.RemoveItemCls(75025);	// 엘레노아의 대답이 적힌 쪽지
		me.RemoveItemCls(75026);	// 아이던의 대답이 적힌 쪽지
		me.RemoveItemCls(75027);	// 크레이그의 대답이 적힌 쪽지
		me.RemoveItemCls(75028);	// 델의 대답이 적힌 쪽지
		me.RemoveItemCls(75029);	// 델렌의 대답이 적힌 쪽지
		me.RemoveItemCls(75030);	// 프레이저의 대답이 적힌 쪽지
		me.RemoveItemCls(75031);	// 갈빈의 대답이 적힌 쪽지
		me.RemoveItemCls(75032);	// 고든의 대답이 적힌 쪽지
		me.RemoveItemCls(75033);	// 제임스의 대답이 적힌 쪽지
		me.RemoveItemCls(75034);	// 조셀린의 대답이 적힌 쪽지
		me.RemoveItemCls(75035);	// 루카스의 대답이 적힌 쪽지
		me.RemoveItemCls(75036);	// 네일의 대답이 적힌 쪽지
		me.RemoveItemCls(75037);	// 오슬라의 대답이 적힌 쪽지
		me.RemoveItemCls(75038);	// 루아의 대답이 적힌 쪽지
		me.RemoveItemCls(75039);	// 셰나의 대답이 적힌 쪽지
		me.RemoveItemCls(75040);	// 티론의 대답이 적힌 쪽지
		me.RemoveItemCls(75041);	// 윌로우의 대답이 적힌 쪽지
		me.RemoveItemCls(75042);	// 마족의 지령서	(	알비	던전)
		me.RemoveItemCls(75043);	// 마족의 지령서	(	키아	던전)
		me.RemoveItemCls(75044);	// 마족의 지령서	(	라비	던전)
		me.RemoveItemCls(75045);	// 마족의 지령서	(	마스	던전)
		me.RemoveItemCls(75046);	// 마족의 지령서	(	피오드	던전)
		me.RemoveItemCls(75047);	// 마족의 지령서	(	코일	던전)
		me.RemoveItemCls(75048);	// 마족의 지령서	(	룬다	던전)
		me.RemoveItemCls(75049);	// 마족의 지령서	(	페카	던전)
		me.RemoveItemCls(75050);	// 마족의 지령서	(	바리	던전)
		me.RemoveItemCls(75014);	// 부서진 여신상이 있는	알비	던전 통행증
		me.RemoveItemCls(75015);	// 부서진 여신상이 있는	키아	던전 통행증
		me.RemoveItemCls(75016);	// 부서진 여신상이 있는	라비	던전 통행증
		me.RemoveItemCls(75017);	// 부서진 여신상이 있는	마스	던전 통행증
		me.RemoveItemCls(75018);	// 부서진 여신상이 있는	피오드	던전 통행증
		me.RemoveItemCls(75019);	// 부서진 여신상이 있는	코일	던전 통행증
		me.RemoveItemCls(75020);	// 부서진 여신상이 있는	룬다	던전 통행증
		me.RemoveItemCls(75021);	// 부서진 여신상이 있는	페카	던전 통행증
		me.RemoveItemCls(75022);	// 부서진 여신상이 있는	바리	던전 통행증
		me.RemoveItemCls(75002);	// 마리의 화살
		me.RemoveItemCls(75003);	// 영혼의 포션
		me.RemoveItemCls(75053);	// 영혼의 모습을 보는 가루
		me.RemoveItemCls(75053);	// 영혼의 모양을 담는 병
		me.RemoveItemCls(75054);	// 영혼의 소리를 듣는 물
		me.RemoveItemCls(75004);	// 정체불명의 마족 스크롤
		me.RemoveItemCls(75005);	// 무로의 통행증
		me.RemoveItemCls(75052);	// 타르라크의 기록
		me.RemoveItemCls(19011);	// 항마의 로브
		me.RemoveItemCls(75006);	// 잠입용 통행증
		me.RemoveItemCls(75056);	// 아이던의 칼조각
		me.RemoveItemCls(75057);	// 에반의 책갈피
		me.RemoveItemCls(75023);	// 바올 던전 통행증
		me.RemoveItemCls(75012);	// 아이던의 반지
		me.RemoveItemCls(75011);	// 에반의 반지
		me.RemoveItemCls(75010);	// 아이던의 반지로 만든 수호의 부적
		me.RemoveItemCls(75013);	// 에반의 반지로 만든 수호의 부적

		me.RemoveKeyword(`g3`);
		me.RemoveKeyword(`g3_01`);
		me.RemoveKeyword(`g3_01_BrokenSeal`);
		me.RemoveKeyword(`g3_02`);
		me.RemoveKeyword(`g3_02_dungeonpass`);
		me.RemoveKeyword(`g3_03`);
		me.RemoveKeyword(`g3_04`);
		me.RemoveKeyword(`g3_04_GoddessMacha`);
		me.RemoveKeyword(`g3_05`);
		me.RemoveKeyword(`g3_05_cutscene`);
		me.RemoveKeyword(`g3_06`);
		me.RemoveKeyword(`g3_06_Broken_Alby`);
		me.RemoveKeyword(`g3_06_Broken_Barri`);
		me.RemoveKeyword(`g3_06_Broken_Ciar`);
		me.RemoveKeyword(`g3_06_Broken_Coil`);
		me.RemoveKeyword(`g3_06_Broken_Fiodh`);
		me.RemoveKeyword(`g3_06_Broken_Math`);
		me.RemoveKeyword(`g3_06_Broken_Peaca`);
		me.RemoveKeyword(`g3_06_Broken_Rabbie`);
		me.RemoveKeyword(`g3_06_Broken_Runda`);
		me.RemoveKeyword(`g3_06_Complete_Cbook`);
		me.RemoveKeyword(`g3_06_Receive_Tarlach_Cbook`);
		me.RemoveKeyword(`g3_06_Recover_Alby_F1`);
		me.RemoveKeyword(`g3_06_Recover_Aodhan`);
		me.RemoveKeyword(`g3_06_Recover_Barri_F1`);
		me.RemoveKeyword(`g3_06_Recover_Barri_F2`);
		me.RemoveKeyword(`g3_06_Recover_Barri_F3`);
		me.RemoveKeyword(`g3_06_Recover_Ciar_F1`);
		me.RemoveKeyword(`g3_06_Recover_Ciar_F2`);
		me.RemoveKeyword(`g3_06_Recover_Ciar_F3`);
		me.RemoveKeyword(`g3_06_Recover_Coill_F1`);
		me.RemoveKeyword(`g3_06_Recover_Coill_F2`);
		me.RemoveKeyword(`g3_06_Recover_Eavan`);
		me.RemoveKeyword(`g3_06_Recover_Fiodh_F1`);
		me.RemoveKeyword(`g3_06_Recover_Math_F1`);
		me.RemoveKeyword(`g3_06_Recover_Peaca_F1`);
		me.RemoveKeyword(`g3_06_Recover_Peaca_F2`);
		me.RemoveKeyword(`g3_06_Recover_Peaca_F3`);
		me.RemoveKeyword(`g3_06_Recover_Rabbie_F1`);
		me.RemoveKeyword(`g3_06_Recover_Rabbie_F2`);
		me.RemoveKeyword(`g3_06_Recover_Rabbie_F3`);
		me.RemoveKeyword(`g3_06_Recover_Runda_F1`);
		me.RemoveKeyword(`g3_06_Recover_Runda_F2`);
		me.RemoveKeyword(`g3_06_Recover_Seumas`);
		me.RemoveKeyword(`g3_06_Recover_Trefor`);
		me.RemoveKeyword(`g3_06_Recovered_Alby`);
		me.RemoveKeyword(`g3_06_Recovered_Barri`);
		me.RemoveKeyword(`g3_06_Recovered_Ciar`);
		me.RemoveKeyword(`g3_06_Recovered_Coill`);
		me.RemoveKeyword(`g3_06_Recovered_Fiodh`);
		me.RemoveKeyword(`g3_06_Recovered_Math`);
		me.RemoveKeyword(`g3_06_Recovered_Peaca`);
		me.RemoveKeyword(`g3_06_Recovered_Rabbie`);
		me.RemoveKeyword(`g3_06_Recovered_Runda`);
		me.RemoveKeyword(`g3_07`);
		me.RemoveKeyword(`g3_07_DorcaFeadhain`);
		me.RemoveKeyword(`g3_08`);
		me.RemoveKeyword(`g3_08_LiaFail`);
		me.RemoveKeyword(`g3_09`);
		me.RemoveKeyword(`g3_09_DungeonPass`);
		me.RemoveKeyword(`g3_09_GiveTarbook_To_Aodhan`);
		me.RemoveKeyword(`g3_09_GiveTarbook_To_Eavan`);
		me.RemoveKeyword(`g3_10`);
		me.RemoveKeyword(`g3_11`);
		me.RemoveKeyword(`g3_11_DungeonPass`);
		me.RemoveKeyword(`g3_11_Not_Talk_Kristell_Yet`);
		me.RemoveKeyword(`g3_11_Talk_Kristell_Already`);
		me.RemoveKeyword(`g3_12`);
		me.RemoveKeyword(`g3_12_CrommCruaich`);
		me.RemoveKeyword(`g3_13`);
		me.RemoveKeyword(`g3_13_HiddenA`);
		me.RemoveKeyword(`g3_13_LoveStory_HiddenA`);
		me.RemoveKeyword(`g3_13_TalkedToSeumas`);
		me.RemoveKeyword(`g3_14`);
		me.RemoveKeyword(`g3_14_PreventionOfResurrection`);
		me.RemoveKeyword(`g3_15`);
		me.RemoveKeyword(`g3_15_HiddenB`);
		me.RemoveKeyword(`g3_15_LoveStory_HiddenB`);
		me.RemoveKeyword(`g3_16`);
		me.RemoveKeyword(`g3_17`);
		me.RemoveKeyword(`g3_18`);
		me.RemoveKeyword(`g3_19`);
		me.RemoveKeyword(`g3_CheckTransGenderStart`);
		me.RemoveKeyword(`g3_erase_AmuletQuest`);
		me.RemoveKeyword(`g3_erase_ThankQuest`);
		me.RemoveKeyword(`g3_LoveStory_StartAsFemale`);
		me.RemoveKeyword(`g3_LoveStory_StartAsMale`);
		me.RemoveKeyword(`g3_LoveStory_TransGender`);
		me.RemoveKeyword(`g3_Reward`);
	}
	else if (_type == 9)//G9
	{
		me.RemoveKeyword(`g9_09`);
		me.RemoveKeyword(`g9_20`);
		me.RemoveKeyword(`g9_21`);
		me.RemoveKeyword(`get_shadow_mirror`);
		me.RemoveKeyword(`experiment_clue1`);
		me.RemoveKeyword(`experiment_clue2`);
		me.RemoveKeyword(`experiment_clue3`);
		me.RemoveKeyword(`experiment_clue4`);
		me.RemoveKeyword(`experiment_clue5`);
		me.RemoveKeyword(`experiment_clue6`);
		me.RemoveKeyword(`experiment_clue7`);
		me.RemoveKeyword(`experiment_clue8`);
		me.RemoveKeyword(`mission_clear_01`);
		me.RemoveKeyword(`mission_clear_02`);
		me.RemoveKeyword(`mission_clear_03`);
		me.RemoveKeyword(`mission_clear_04`);
		me.RemoveKeyword(`mission_clear_05`);
		me.RemoveKeyword(`NoitarArat`);
		me.RemoveKeyword(`experiment_mission8`);
		me.RemoveKeyword(`sketch_heart`);
		me.RemoveItemCls(75223);
	}
	else if (_type == 10)//G10
	{
		me.RemoveKeyword(`g10`);
		me.RemoveKeyword(`g10_01`);
		me.RemoveKeyword(`g10_02`);
		me.RemoveKeyword(`g10_03`);
		me.RemoveKeyword(`g10_04`);
		me.RemoveKeyword(`g10_05`);
		me.RemoveKeyword(`g10_06`);
		me.RemoveKeyword(`g10_07`);
		me.RemoveKeyword(`g10_08`);
		me.RemoveKeyword(`g10_09`);
		me.RemoveKeyword(`g10_10`);
		me.RemoveKeyword(`g10_11`);
		me.RemoveKeyword(`g10_12`);
		me.RemoveKeyword(`g10_13`);
		me.RemoveKeyword(`g10_14`);
		me.RemoveKeyword(`g10_15`); 
		me.RemoveKeyword(`g10_16`);
		me.RemoveKeyword(`g10_17`);
		me.RemoveKeyword(`g10_18`);
		me.RemoveKeyword(`g10_19`);
		me.RemoveKeyword(`g10_20`);
		me.RemoveKeyword(`g10_21`);
		me.RemoveKeyword(`about_Neamhain`);
		me.RemoveKeyword(`honeydrink`);
	}
	else if (_type == 11)//G11
	{
		me.RemoveItemCls(75371); // 혹시 여신의 바늘 남았다면 여기서 지워주자.
		me.RemoveItemCls(75372); // 혹시 칼리번 통행증 남았다면 지워줘요.

		me.RemoveKeyword(`g11`);
		me.RemoveKeyword(`g11_01`);
		me.RemoveKeyword(`g11_02`);
		me.RemoveKeyword(`g11_03`);
		me.RemoveKeyword(`g11_04`);
		me.RemoveKeyword(`g11_05`);
		me.RemoveKeyword(`g11_06`);
		me.RemoveKeyword(`g11_07`);
		me.RemoveKeyword(`g11_08`);
		me.RemoveKeyword(`g11_09`);
		me.RemoveKeyword(`g11_10`);
		me.RemoveKeyword(`g11_11`);
		me.RemoveKeyword(`g11_12`);
		me.RemoveKeyword(`g11_13`);
		me.RemoveKeyword(`g11_14`);
		me.RemoveKeyword(`g11_15`);
		me.RemoveKeyword(`g11_16`);
		me.RemoveKeyword(`g11_17`);
		me.RemoveKeyword(`g11_aer`);
		me.RemoveKeyword(`g11_book`);
		me.RemoveKeyword(`brionac`);
		me.RemoveKeyword(`uroboros`);
		me.RemoveKeyword(`g11_uroboros`);
		me.RemoveKeyword(`g11_recipe`);
		me.RemoveKeyword(`g11_jenna`);
		me.RemoveKeyword(`g11_python_knight_battle`);
		me.RemoveKeyword(`g11_python_knight_battle_light`);
		me.RemoveKeyword(`g11_python_knight_battle_shadow`);
	}
	else if (_type == 12)//G12
	{
		me.RemoveItemCls(75420); //  바이브 카흐의 수호부 (1)
		me.RemoveItemCls(75421); //  기사단의 문장
		me.RemoveItemCls(75422); //  모이투라 전쟁사
		me.RemoveItemCls(75423); //  아르의 은신처 통행증
		me.RemoveItemCls(75424); //  비밀 지부 통행증
		me.RemoveItemCls(75425); //  기사단의 문장 재료
		me.RemoveItemCls(75426); //  신들의 보물 컬렉션북
		me.RemoveItemCls(75427); //  마법의 곤봉
		me.RemoveItemCls(75428); //  파리니스
		me.RemoveItemCls(75429); //  마법의 흉갑
		me.RemoveItemCls(75430); //  황금 사과
		me.RemoveItemCls(75431); //  수면의 지팡이
		me.RemoveItemCls(75432); //  와드네
		me.RemoveItemCls(75433); //  진실의 컵
		me.RemoveItemCls(75434); //  파도의 진정
		me.RemoveItemCls(75435); //  누아자의 수호부
		me.RemoveItemCls(75436); //  팔리아스의 성수
		me.RemoveItemCls(75437); //  바이브 카흐의 수호부 (2)
		me.RemoveItemCls(75438); //  바이브 카흐의 수호부 (3)
		me.RemoveItemCls(75439); //  모리안의 깃털 (1)
		me.RemoveItemCls(75440); //  모리안의 깃털 (2)
		me.RemoveItemCls(75441); //  팔리아스의 미끼
		me.RemoveItemCls(75442); //  리리스의 기부금
		me.RemoveItemCls(75443); //  헬베티우스의 친서
		me.RemoveItemCls(75451); //  팔리아스의 조각

		me.RemoveKeyword(`g12`);
		me.RemoveKeyword(`g12_01`);
		me.RemoveKeyword(`g12_02`);
		me.RemoveKeyword(`g12_03`);
		me.RemoveKeyword(`g12_04`);
		me.RemoveKeyword(`g12_05`);
		me.RemoveKeyword(`g12_06`);
		me.RemoveKeyword(`g12_07`);
		me.RemoveKeyword(`g12_08`);
		me.RemoveKeyword(`g12_09`);
		me.RemoveKeyword(`g12_09_1`);   // 제너에게 와펜을 받음
		me.RemoveKeyword(`g12_09_2`);   // 고해소에 들어갈 수 있게 해주는 키워드, 이후에는 g12_complete를 사용
		me.RemoveKeyword(`g12_10`);
		me.RemoveKeyword(`g12_11`);
		me.RemoveKeyword(`g12_12`);
		me.RemoveKeyword(`g12_13`);
		me.RemoveKeyword(`g12_14`);
		me.RemoveKeyword(`g12_15`);
		me.RemoveKeyword(`g12_16`);
		me.RemoveKeyword(`g12_17`);
		me.RemoveKeyword(`g12_18`);
		me.RemoveKeyword(`g12_19`);
		me.RemoveKeyword(`g12_20`);
		me.RemoveKeyword(`g12_treasure01`);
		me.RemoveKeyword(`g12_treasure02`);
		me.RemoveKeyword(`g12_treasure03`);
		me.RemoveKeyword(`g12_treasure04`);
		me.RemoveKeyword(`g12_treasure05`);
		me.RemoveKeyword(`g12_treasure06`);
		me.RemoveKeyword(`g12_treasure07`);
		me.RemoveKeyword(`g12_treasure08`);
		me.RemoveKeyword(`g12_treasure_complete`);
		me.RemoveKeyword(`g12_lileas`);
		me.RemoveKeyword(`g12_lileas_money`);
		me.RemoveKeyword(`g12_lileas_set`);
		me.RemoveKeyword(`g12_eabha`);
		me.RemoveKeyword(`g12_eabha_2`);
		me.RemoveKeyword(`g12_morrighan_rp_clear`);
		me.RemoveKeyword(`g12_aer`);
		me.RemoveKeyword(`g12_lennox`);
		me.RemoveKeyword(`g12_final_spark`);
		me.RemoveKeyword(`g12_lileas_padan`);
		me.RemoveKeyword(`g12_lileas_keith`);
		me.RemoveKeyword(`g12_lileas_colm`);
		me.RemoveKeyword(`g12_lileas_lezard`);
	}
	else if (_type == 13)//G13
	{
		me.RemoveKeyword(`g13`);
		me.RemoveKeyword(`g13_01`);
		me.RemoveKeyword(`g13_02`);
		me.RemoveKeyword(`g13_03`);
		me.RemoveKeyword(`g13_04`);
		me.RemoveKeyword(`g13_05`);
		me.RemoveKeyword(`g13_06`);
		me.RemoveKeyword(`g13_07_1`);   
		me.RemoveKeyword(`g13_07_2`); 
		me.RemoveKeyword(`g13_08`);
		me.RemoveKeyword(`g13_09`);
		me.RemoveKeyword(`g13_10`);
		me.RemoveKeyword(`g13_11`);
		me.RemoveKeyword(`g13_12`);
		me.RemoveKeyword(`g13_13`);
		me.RemoveKeyword(`g13_14`);

		me.RemoveKeyword(`g13_01_01`);
		me.RemoveKeyword(`g13_01_02`);
		me.RemoveKeyword(`g13_02_01`);
		me.RemoveKeyword(`g13_03_01`);
		me.RemoveKeyword(`g13_04_01`);
		me.RemoveKeyword(`g13_05_01`);
		me.RemoveKeyword(`g13_05_02`);
		me.RemoveKeyword(`g13_06_01`);
		me.RemoveKeyword(`g13_07_01`);
		me.RemoveKeyword(`g13_08_01`);
		me.RemoveKeyword(`g13_08_02`);
		me.RemoveKeyword(`g13_09_01`);
		me.RemoveKeyword(`g13_10_01`);
		me.RemoveKeyword(`g13_11_01`);
		me.RemoveKeyword(`g13_12_01`);
		me.RemoveKeyword(`g13_13_01`);
		me.RemoveKeyword(`g13_14_01`);
		me.RemoveKeyword(`g13_15_01`);
		me.RemoveKeyword(`g13_16_01`);
		me.RemoveKeyword(`g13_17_01`);
		me.RemoveKeyword(`g13_18_01`);
		me.RemoveKeyword(`g13_19_01`);	
	}
	else if (_type == 14)//G14
	{
		me.RemoveKeyword(`g14`);
		me.RemoveKeyword(`g14_01`);
		me.RemoveKeyword(`g14_02`);
		me.RemoveKeyword(`g14_03`);
		me.RemoveKeyword(`g14_04`);
		me.RemoveKeyword(`g14_05`);
		me.RemoveKeyword(`g14_06`);
		me.RemoveKeyword(`g14_07`);   
		me.RemoveKeyword(`g14_07`); 
		me.RemoveKeyword(`g14_08`);
		me.RemoveKeyword(`g14_09`);
		me.RemoveKeyword(`g14_10`);
		me.RemoveKeyword(`g14_11`);
		me.RemoveKeyword(`g14_12`);
		me.RemoveKeyword(`g14_13`);
		me.RemoveKeyword(`g14_14`);
		me.RemoveKeyword(`g14_01_01`);
		me.RemoveKeyword(`g14_01_02`);
		me.RemoveKeyword(`g14_02_01`);
		me.RemoveKeyword(`g14_03_01`);
		me.RemoveKeyword(`g14_04_01`);
		me.RemoveKeyword(`g14_05_01`);
		me.RemoveKeyword(`g14_05_02`);
		me.RemoveKeyword(`g14_06_01`);
		me.RemoveKeyword(`g14_07_01`);
		me.RemoveKeyword(`g14_08_01`);
		me.RemoveKeyword(`g14_08_02`);
		me.RemoveKeyword(`g14_09_01`);
		me.RemoveKeyword(`g14_10_01`);
		me.RemoveKeyword(`g14_11_01`);
		me.RemoveKeyword(`g14_12_01`);
		me.RemoveKeyword(`g14_13_01`);
		me.RemoveKeyword(`g14_14_01`);
		me.RemoveKeyword(`g14_15_01`);
		me.RemoveKeyword(`g14_16_01`);
		me.RemoveKeyword(`g14_17_01`);
		me.RemoveKeyword(`g14_18_01`);
		me.RemoveKeyword(`g14_19_01`);
		
		me.RemoveItemCls(51112);
	}
	else if (_type == 15)//G15
	{
		me.RemoveKeyword(`g15`);
		me.RemoveKeyword(`g15_01`);
		me.RemoveKeyword(`g15_02`);
		me.RemoveKeyword(`g15_03`);
		me.RemoveKeyword(`g15_04`);
		me.RemoveKeyword(`g15_05`);
		me.RemoveKeyword(`g15_06`);
		me.RemoveKeyword(`g15_07`);
		me.RemoveKeyword(`g15_08`);
		me.RemoveKeyword(`g15_09`);
		me.RemoveKeyword(`g15_10`);
		me.RemoveKeyword(`g15_11`);
		me.RemoveKeyword(`g15_12`);
		me.RemoveKeyword(`g15_13`);
		me.RemoveKeyword(`g15_14`);
		me.RemoveKeyword(`g15_15`);
		me.RemoveKeyword(`g15_16`);
		me.RemoveKeyword(`g15_17`);
		me.RemoveKeyword(`g15_18`);
		me.RemoveKeyword(`g15_19`);
		me.RemoveKeyword(`g15_objectclear_01`);
		me.RemoveKeyword(`g15_objectclear_02`);
		me.RemoveKeyword(`g15_objectclear_03`);
		me.RemoveKeyword(`g15_objectclear_04`);
		me.RemoveKeyword(`g15_objectclear_05`);
		me.RemoveKeyword(`g15_objectclear_06`);
		me.RemoveKeyword(`g15_objectclear_07`);
		me.RemoveKeyword(`g15_08_gold`);
		me.RemoveKeyword(`g15_08_silver`);
		me.RemoveKeyword(`g15_08_lead`);
		me.RemoveKeyword(`g15_09_gold`);
		me.RemoveKeyword(`g15_09_silver`);
		me.RemoveKeyword(`g15_09_lead`);
		me.RemoveKeyword(`g15_03_03`);
		me.RemoveKeyword(`g15_03_04`);
		me.RemoveKeyword(`g15_04_01`);
		me.RemoveKeyword(`g15_05_01`);
		me.RemoveKeyword(`g15_05_02`);
		me.RemoveKeyword(`g15_05_04`);
		me.RemoveKeyword(`g15_07_02`);
		me.RemoveKeyword(`g15_07_04`);
		me.RemoveKeyword(`g15_08_01`);
		me.RemoveKeyword(`g15_08_03`);
		me.RemoveKeyword(`g15_08_04`);
		me.RemoveKeyword(`g15_09_01`);
		me.RemoveKeyword(`g15_09_02`);
		me.RemoveKeyword(`g15_09_03`);
		me.RemoveKeyword(`g15_09_04`);
		me.RemoveKeyword(`g15_11_01`);
		me.RemoveKeyword(`g15_11_02`);
		me.RemoveKeyword(`g15_12_01`);
		me.RemoveKeyword(`g15_12_03`);
		me.RemoveKeyword(`g15_14_01`);
		me.RemoveKeyword(`g15_14_03`);
		me.RemoveKeyword(`g15_15_01`);
		me.RemoveKeyword(`g15_15_02`);
		me.RemoveKeyword(`g15_bassanio_cobh`);
		me.RemoveKeyword(`g15_bassanio_belfast`);
		me.RemoveKeyword(`g15_bassanio_livingroom`);
		me.RemoveKeyword(`g15_antonio_belfast`);
		me.RemoveKeyword(`g15_antonio_belfastprison`);
		me.RemoveKeyword(`g15_shylock_belfast`);
		me.RemoveKeyword(`g15_shylock_alby`);
		me.RemoveKeyword(`g15_portia_bedroom`);
		me.RemoveKeyword(`g15_bassanio_bedroom`);
		me.RemoveKeyword(`g15_shylock_belfastprison`);
		me.RemoveKeyword(`g15_antonio_belfast2`);
		me.RemoveKeyword(`g15_epilogue`);
	}
	else if (_type == 16)//G16
	{
		me.RemoveKeyword(`g16`);
		me.RemoveKeyword(`g16_01_01`);
		me.RemoveKeyword(`g16_01_02`);
		me.RemoveKeyword(`g16_01_03`);
		me.RemoveKeyword(`g16_101_01`);
		me.RemoveKeyword(`g16_02_02`);
		me.RemoveKeyword(`g16_02_03`);
		me.RemoveKeyword(`g16_02_04`);
		me.RemoveKeyword(`g16_03_01`);
		me.RemoveKeyword(`g16_03_02`);
		me.RemoveKeyword(`g16_03_03`);
		me.RemoveKeyword(`g16_03_04`);
		me.RemoveKeyword(`g16_102_01`);
		me.RemoveKeyword(`g16_04_01`);
		me.RemoveKeyword(`g16_04_02`);
		me.RemoveKeyword(`g16_04_03`);
		me.RemoveKeyword(`g16_04_04`);
		me.RemoveKeyword(`g16_103_01`);
		me.RemoveKeyword(`g16_05_01`);
		me.RemoveKeyword(`g16_05_02`);
		me.RemoveKeyword(`g16_05_03`);
		me.RemoveKeyword(`g16_104_01`);
		me.RemoveKeyword(`g16_06_01`);
		me.RemoveKeyword(`g16_06_03`);
		me.RemoveKeyword(`g16_06_04`);
		me.RemoveKeyword(`g16_06_05`);
		me.RemoveKeyword(`g16_105_01`);
		me.RemoveKeyword(`g16_07_01`);
		me.RemoveKeyword(`g16_07_02`);
		me.RemoveKeyword(`g16_07_03`);
		me.RemoveKeyword(`g16_08_01`);
		me.RemoveKeyword(`g16_08_02`);
		me.RemoveKeyword(`g16_08_04`);
		me.RemoveKeyword(`g16_09_01`);
		me.RemoveKeyword(`g16_09_02`);
		me.RemoveKeyword(`g16_08_03`);
		me.RemoveKeyword(`g16_Tales_of_Gods01`);		
		me.RemoveKeyword(`g16_Tales_of_Gods02`);
		me.RemoveKeyword(`g16_Tales_of_Gods03`);
		me.RemoveKeyword(`g16_Tales_of_Gods04`);
		me.RemoveKeyword(`g16_07_04`);
	}
	else if (_type == 19)//G19
	{
		me.RemoveKeyword(`g19`);
		me.RemoveKeyword(`g19_01_01`);
		me.RemoveKeyword(`g19_01_02`);
		me.RemoveKeyword(`g19_01_03`);
		me.RemoveKeyword(`g19_02_01`);
		me.RemoveKeyword(`g19_02_02`);
		me.RemoveKeyword(`g19_03_01`);
		me.RemoveKeyword(`g19_03_02`);
		me.RemoveKeyword(`g19_04_01`);
		me.RemoveKeyword(`g19_04_02`);
		me.RemoveKeyword(`g19_04_03`);
		me.RemoveKeyword(`g19_04_04`);
		me.RemoveKeyword(`g19_04_05`);
		me.RemoveKeyword(`g19_05_01`);
		me.RemoveKeyword(`g19_05_02`);
		me.RemoveKeyword(`g19_05_03`);
		me.RemoveKeyword(`g19_05_04`);
		me.RemoveKeyword(`g19_06_01`);
		me.RemoveKeyword(`g19_06_02`);
		me.RemoveKeyword(`g19_06_03`);
		me.RemoveKeyword(`g19_06_04`);
		me.RemoveKeyword(`g19_07_01`);
		me.RemoveKeyword(`g19_07_02`);
		me.RemoveKeyword(`g19_07_03`);
		me.RemoveKeyword(`g19_08_01`);
		me.RemoveKeyword(`g19_08_02`);
		me.RemoveKeyword(`g19_08_03`);
		me.RemoveKeyword(`g19_08_04`);
		me.RemoveKeyword(`g19_08_05`);
		me.RemoveKeyword(`g19_09_01`);
		me.RemoveKeyword(`g19_09_02`);
		me.RemoveKeyword(`g19_09_03`);
		me.RemoveKeyword(`g19_10_01`);
		me.RemoveKeyword(`g19_10_02`);
		me.RemoveKeyword(`g19_10_03`);
		me.RemoveKeyword(`g19_11_01`);
		me.RemoveKeyword(`g19_11_02`);
		me.RemoveKeyword(`g19_11_03`);
		me.RemoveKeyword(`g19_12_01`);
		me.RemoveKeyword(`g19_12_02`);
		me.RemoveKeyword(`g19_12_03`);
		me.RemoveKeyword(`g19_12_04`);
		me.RemoveKeyword(`g19_12_05`);
		me.RemoveKeyword(`g19_13_01`);
		me.RemoveKeyword(`g19_13_02`);
		me.RemoveKeyword(`g19_13_03`);
		me.RemoveKeyword(`g19_14_01`);
		me.RemoveKeyword(`g19_14_02`);
		me.RemoveKeyword(`g19_15_01`);
		me.RemoveKeyword(`g19_15_02`);
		me.RemoveKeyword(`g19_15_03`);
		me.RemoveKeyword(`g19_15_04`);
		me.RemoveKeyword(`g19_16_01`);
		me.RemoveKeyword(`g19_16_02`);
		me.RemoveKeyword(`g19_16_03`);
		me.RemoveKeyword(`g19_16_04`);
		me.RemoveKeyword(`g19_17_01`);
		me.RemoveKeyword(`g19_17_02`);
		me.RemoveKeyword(`g19_18_01`);
		me.RemoveKeyword(`g19_18_02`);
		me.RemoveKeyword(`g19_19_01`);
		me.RemoveKeyword(`g19_19_02`);
		me.RemoveKeyword(`g19_19_03`);
		me.RemoveKeyword(`g19_19_04`);
		me.RemoveKeyword(`g19_20_01`);
		me.RemoveKeyword(`g19_20_02`);
		me.RemoveKeyword(`g19_20_03`);
		me.RemoveKeyword(`g19_view_mad_prophet_tirchonaill`);
		me.RemoveKeyword(`g19_view_farm_worker_dunbarton_s`);
		me.RemoveKeyword(`g19_view_alltur_tara`);
		me.RemoveKeyword(`g19_view_alltur_tirchonaill`);
		me.RemoveKeyword(`g19_view_alltur_aveline_sidhesneachta_s`);
		me.RemoveKeyword(`g19_view_lassar_sidhesneachta`);
		me.RemoveKeyword(`g19_view_alltur_aveline_sidhesneachta_n`);
		me.RemoveKeyword(`g19_view_farm_owner_dunbarton_n`);
		me.RemoveKeyword(`g19_view_bounty_hunter_dunbarton`);
		me.RemoveKeyword(`g19_view_aveline_gairech`);
		me.RemoveKeyword(`g19_view_torvish_gairech`);
		me.RemoveKeyword(`g19_view_aveline_emainmach_symbol`);
		me.RemoveKeyword(`g19_view_torvish_emainmach_symbol`);
		me.RemoveKeyword(`g19_view_alltur_emainmach_symbol`);
		me.RemoveKeyword(`g19_view_tolvish_abbneagh_bard_camp`);
		me.RemoveKeyword(`g19_view_aveline_abbneagh_bard_camp`);
		me.RemoveKeyword(`g19_view_alltur_aveline_tara_n`);
		me.RemoveKeyword(`g19_view_alltur_aveline_corrib_valley`);
		me.RemoveKeyword(`g19_view_alltur_aveline_taillteann`);
		me.RemoveKeyword(`g19_view_alltur_aveline_taillteann_ne`);
		me.RemoveKeyword(`g19_view_alltur_aveline_morvaaisle`);
		me.RemoveKeyword(`g19_view_alban_ceannharbor`);
		me.RemoveKeyword(`g19_view_aveline_tolvish_abbneagh_n`);
		me.RemoveKeyword(`g19_play_cutscene_on_enter_region`);
		me.RemoveKeyword(`g19_19_endcutscenereplay`);
		me.RemoveKeyword(`g19_view_eremon_tara_rath`);
		if(me.IsInCondition(304)){me.RemoveCondition(304);}
	}
	else if (_type == 20)//G20
	{
		if(!me.HaveKeyword(`g20_view_alltur`)) { me.AddKeyword(`g20_view_alltur`); }
		if(!me.HaveKeyword(`g20_view_aveline`)) { me.AddKeyword(`g20_view_aveline`); }
		if(!me.HaveKeyword(`alltur`)) { me.AddKeyword(`alltur`); }
		if(!me.HaveKeyword(`aveline`)) { me.AddKeyword(`aveline`); }
		if(me.HaveKeyword(`g20`)) { me.RemoveKeyword(`g20`); }
		if(me.HaveKeyword(`g20_01_01`)) { me.RemoveKeyword(`g20_01_01`); }
		if(me.HaveKeyword(`g20_01_02`)) { me.RemoveKeyword(`g20_01_02`); }
		if(me.HaveKeyword(`g20_01_03`)) { me.RemoveKeyword(`g20_01_03`); }
		if(me.HaveKeyword(`g20_01_04`)) { me.RemoveKeyword(`g20_01_04`); }
		if(me.HaveKeyword(`g20_02_01`)) { me.RemoveKeyword(`g20_02_01`); }
		if(me.HaveKeyword(`g20_02_02`)) { me.RemoveKeyword(`g20_02_02`); }
		if(me.HaveKeyword(`g20_03_01`)) { me.RemoveKeyword(`g20_03_01`); }
		if(me.HaveKeyword(`g20_03_02`)) { me.RemoveKeyword(`g20_03_02`); }
		if(me.HaveKeyword(`g20_03_03`)) { me.RemoveKeyword(`g20_03_03`); }
		if(me.HaveKeyword(`g20_03_04`)) { me.RemoveKeyword(`g20_03_04`); }
		if(me.HaveKeyword(`g20_03_05`)) { me.RemoveKeyword(`g20_03_05`); }
		if(me.HaveKeyword(`g20_04_01`)) { me.RemoveKeyword(`g20_04_01`); }
		if(me.HaveKeyword(`g20_04_02`)) { me.RemoveKeyword(`g20_04_02`); }
		if(me.HaveKeyword(`g20_04_03`)) { me.RemoveKeyword(`g20_04_03`); }
		if(me.HaveKeyword(`g20_04_04`)) { me.RemoveKeyword(`g20_04_04`); }
		if(me.HaveKeyword(`g20_05_01`)) { me.RemoveKeyword(`g20_05_01`); }
		if(me.HaveKeyword(`g20_05_02`)) { me.RemoveKeyword(`g20_05_02`); }
		if(me.HaveKeyword(`g20_05_03`)) { me.RemoveKeyword(`g20_05_03`); }
		if(me.HaveKeyword(`g20_05_04`)) { me.RemoveKeyword(`g20_05_04`); }
		if(me.HaveKeyword(`g20_05_05`)) { me.RemoveKeyword(`g20_05_05`); }
		if(me.HaveKeyword(`g20_05_06`)) { me.RemoveKeyword(`g20_05_06`); }
		if(me.HaveKeyword(`g20_06_01`)) { me.RemoveKeyword(`g20_06_01`); }
		if(me.HaveKeyword(`g20_06_02`)) { me.RemoveKeyword(`g20_06_02`); }
		if(me.HaveKeyword(`g20_06_03`)) { me.RemoveKeyword(`g20_06_03`); }
		if(me.HaveKeyword(`g20_06_04`)) { me.RemoveKeyword(`g20_06_04`); }
		if(me.HaveKeyword(`g20_06_05`)) { me.RemoveKeyword(`g20_06_05`); }
		if(me.HaveKeyword(`g20_07_01`)) { me.RemoveKeyword(`g20_07_01`); }
		if(me.HaveKeyword(`g20_07_02`)) { me.RemoveKeyword(`g20_07_02`); }
		if(me.HaveKeyword(`g20_07_03`)) { me.RemoveKeyword(`g20_07_03`); }
		if(me.HaveKeyword(`g20_07_04`)) { me.RemoveKeyword(`g20_07_04`); }
		if(me.HaveKeyword(`g20_07_05`)) { me.RemoveKeyword(`g20_07_05`); }
		if(me.HaveKeyword(`g20_07_06`)) { me.RemoveKeyword(`g20_07_06`); }
		if(me.HaveKeyword(`g20_08_01`)) { me.RemoveKeyword(`g20_08_01`); }
		if(me.HaveKeyword(`g20_08_02`)) { me.RemoveKeyword(`g20_08_02`); }
		if(me.HaveKeyword(`g20_08_03`)) { me.RemoveKeyword(`g20_08_03`); }
		if(me.HaveKeyword(`g20_08_04`)) { me.RemoveKeyword(`g20_08_04`); }
		if(me.HaveKeyword(`g20_09_01`)) { me.RemoveKeyword(`g20_09_01`); }
		if(me.HaveKeyword(`g20_09_02`)) { me.RemoveKeyword(`g20_09_02`); }
		if(me.HaveKeyword(`g20_09_03`)) { me.RemoveKeyword(`g20_09_03`); }
		if(me.HaveKeyword(`g20_09_04`)) { me.RemoveKeyword(`g20_09_04`); }
		if(me.HaveKeyword(`g20_10_01`)) { me.RemoveKeyword(`g20_10_01`); }
		if(me.HaveKeyword(`g20_10_02`)) { me.RemoveKeyword(`g20_10_02`); }
		if(me.HaveKeyword(`g20_10_03`)) { me.RemoveKeyword(`g20_10_03`); }
		if(me.HaveKeyword(`g20_10_04`)) { me.RemoveKeyword(`g20_10_04`); }
		if(me.HaveKeyword(`g20_10_05`)) { me.RemoveKeyword(`g20_10_05`); }
		if(me.HaveKeyword(`g20_11_01`)) { me.RemoveKeyword(`g20_11_01`); }
		if(me.HaveKeyword(`g20_11_02`)) { me.RemoveKeyword(`g20_11_02`); }
		if(me.HaveKeyword(`g20_11_03`)) { me.RemoveKeyword(`g20_11_03`); }
		if(me.HaveKeyword(`g20_11_04`)) { me.RemoveKeyword(`g20_11_04`); }
		if(me.HaveKeyword(`g20_11_05`)) { me.RemoveKeyword(`g20_11_05`); }
		if(me.HaveKeyword(`g20_12_01`)) { me.RemoveKeyword(`g20_12_01`); }
		if(me.HaveKeyword(`g20_12_02`)) { me.RemoveKeyword(`g20_12_02`); }
		if(me.HaveKeyword(`g20_12_03`)) { me.RemoveKeyword(`g20_12_03`); }
		if(me.HaveKeyword(`g20_12_04`)) { me.RemoveKeyword(`g20_12_04`); }
		if(me.HaveKeyword(`g20_12_05`)) { me.RemoveKeyword(`g20_12_05`); }
		if(me.HaveKeyword(`g20_13_01`)) { me.RemoveKeyword(`g20_13_01`); }
		if(me.HaveKeyword(`g20_13_02`)) { me.RemoveKeyword(`g20_13_02`); }
		if(me.HaveKeyword(`g20_13_03`)) { me.RemoveKeyword(`g20_13_03`); }
		if(me.HaveKeyword(`g20_13_04`)) { me.RemoveKeyword(`g20_13_04`); }
		if(me.HaveKeyword(`g20_13_05`)) { me.RemoveKeyword(`g20_13_05`); }
		if(me.HaveKeyword(`g20_14_01`)) { me.RemoveKeyword(`g20_14_01`); }
		if(me.HaveKeyword(`g20_14_02`)) { me.RemoveKeyword(`g20_14_02`); }
		if(me.HaveKeyword(`g20_14_03`)) { me.RemoveKeyword(`g20_14_03`); }
		if(me.HaveKeyword(`g20_14_04`)) { me.RemoveKeyword(`g20_14_04`); }
		if(me.HaveKeyword(`g20_14_05`)) { me.RemoveKeyword(`g20_14_05`); }
		if(me.HaveKeyword(`g20_15_01`)) { me.RemoveKeyword(`g20_15_01`); }
		if(me.HaveKeyword(`g20_15_02`)) { me.RemoveKeyword(`g20_15_02`); }
		if(me.HaveKeyword(`g20_15_03`)) { me.RemoveKeyword(`g20_15_03`); }
		if(me.HaveKeyword(`g20_15_04`)) { me.RemoveKeyword(`g20_15_04`); }
		if(me.HaveKeyword(`g20_16_01`)) { me.RemoveKeyword(`g20_16_01`); }
		if(me.HaveKeyword(`g20_16_02`)) { me.RemoveKeyword(`g20_16_02`); }
		if(me.HaveKeyword(`g20_16_03`)) { me.RemoveKeyword(`g20_16_03`); }
		if(me.HaveKeyword(`g20_16_04`)) { me.RemoveKeyword(`g20_16_04`); }
		if(me.HaveKeyword(`g20_17_01`)) { me.RemoveKeyword(`g20_17_01`); }
		if(me.HaveKeyword(`g20_17_02`)) { me.RemoveKeyword(`g20_17_02`); }
		if(me.HaveKeyword(`g20_17_03`)) { me.RemoveKeyword(`g20_17_03`); }
		if(me.HaveKeyword(`g20_17_04`)) { me.RemoveKeyword(`g20_17_04`); }
		if(me.HaveKeyword(`g20_17_05`)) { me.RemoveKeyword(`g20_17_05`); }
		if(me.HaveKeyword(`g20_17_06`)) { me.RemoveKeyword(`g20_17_06`); }
		if(me.HaveKeyword(`g20_18_01`)) { me.RemoveKeyword(`g20_18_01`); }
		if(me.HaveKeyword(`g20_18_02`)) { me.RemoveKeyword(`g20_18_02`); }
		if(me.HaveKeyword(`g20_18_03`)) { me.RemoveKeyword(`g20_18_03`); }
		if(me.HaveKeyword(`g20_18_04`)) { me.RemoveKeyword(`g20_18_04`); }
		if(me.HaveKeyword(`g20_19_01`)) { me.RemoveKeyword(`g20_19_01`); }
		if(me.HaveKeyword(`g20_19_02`)) { me.RemoveKeyword(`g20_19_02`); }
		if(me.HaveKeyword(`g20_19_03`)) { me.RemoveKeyword(`g20_19_03`); }
		if(me.HaveKeyword(`g20_19_04`)) { me.RemoveKeyword(`g20_19_04`); }
		if(me.HaveKeyword(`g20_19_05`)) { me.RemoveKeyword(`g20_19_05`); }
		if(me.HaveKeyword(`g20_20_01`)) { me.RemoveKeyword(`g20_20_01`); }
		if(me.HaveKeyword(`g20_20_02`)) { me.RemoveKeyword(`g20_20_02`); }
		if(me.HaveKeyword(`g20_20_03`)) { me.RemoveKeyword(`g20_20_03`); }
		if(me.HaveKeyword(`g20_20_04`)) { me.RemoveKeyword(`g20_20_04`); }
		if(me.HaveKeyword(`g20_20_05`)) { me.RemoveKeyword(`g20_20_05`); }
		if(me.HaveKeyword(`g20_21_01`)) { me.RemoveKeyword(`g20_21_01`); }
		if(me.HaveKeyword(`g20_21_02`)) { me.RemoveKeyword(`g20_21_02`); }
		if(me.HaveKeyword(`g20_21_03`)) { me.RemoveKeyword(`g20_21_03`); }
		if(me.HaveKeyword(`g20_flag_01`)) { me.RemoveKeyword(`g20_flag_01`); }
	}
	else if (_type == 21)//G21
	{
		if (me.HaveKeyword(`g21`))		{ me.RemoveKeyword(`g21`); }
		if (me.HaveKeyword(`g21_s2`))		{ me.RemoveKeyword(`g21_s2`); }

		if (me.HaveKeyword(`g21_01_01`))		{ me.RemoveKeyword(`g21_01_01`); }
		if (me.HaveKeyword(`g21_01_02`))		{ me.RemoveKeyword(`g21_01_02`); }
		if (me.HaveKeyword(`g21_01_03`))		{ me.RemoveKeyword(`g21_01_03`); }
		if (me.HaveKeyword(`g21_01_04`))		{ me.RemoveKeyword(`g21_01_04`); }
		if (me.HaveKeyword(`g21_01_05`))		{ me.RemoveKeyword(`g21_01_05`); }
		if (me.HaveKeyword(`g21_01_06`))		{ me.RemoveKeyword(`g21_01_06`); }
		if (me.HaveKeyword(`g21_02_01`))		{ me.RemoveKeyword(`g21_02_01`); }
		if (me.HaveKeyword(`g21_02_02`))		{ me.RemoveKeyword(`g21_02_02`); }
		if (me.HaveKeyword(`g21_02_03`))		{ me.RemoveKeyword(`g21_02_03`); }
		if (me.HaveKeyword(`g21_02_04`))		{ me.RemoveKeyword(`g21_02_04`); }
		if (me.HaveKeyword(`g21_02_05`))		{ me.RemoveKeyword(`g21_02_05`); }
		if (me.HaveKeyword(`g21_03_01`))		{ me.RemoveKeyword(`g21_03_01`); }
		if (me.HaveKeyword(`g21_03_02`))		{ me.RemoveKeyword(`g21_03_02`); }
		if (me.HaveKeyword(`g21_03_03`))		{ me.RemoveKeyword(`g21_03_03`); }
		if (me.HaveKeyword(`g21_03_04`))		{ me.RemoveKeyword(`g21_03_04`); }
		if (me.HaveKeyword(`g21_04_01`))		{ me.RemoveKeyword(`g21_04_01`); }
		if (me.HaveKeyword(`g21_04_02`))		{ me.RemoveKeyword(`g21_04_02`); }
		if (me.HaveKeyword(`g21_04_03`))		{ me.RemoveKeyword(`g21_04_03`); }
		if (me.HaveKeyword(`g21_04_04`))		{ me.RemoveKeyword(`g21_04_04`); }
		if (me.HaveKeyword(`g21_05_01`))		{ me.RemoveKeyword(`g21_05_01`); }
		if (me.HaveKeyword(`g21_05_02`))		{ me.RemoveKeyword(`g21_05_02`); }
		if (me.HaveKeyword(`g21_05_03`))		{ me.RemoveKeyword(`g21_05_03`); }
		if (me.HaveKeyword(`g21_05_04`))		{ me.RemoveKeyword(`g21_05_04`); }
		if (me.HaveKeyword(`g21_05_05`))		{ me.RemoveKeyword(`g21_05_05`); }
		if (me.HaveKeyword(`g21_05_06`))		{ me.RemoveKeyword(`g21_05_06`); }
		if (me.HaveKeyword(`g21_05_07`))		{ me.RemoveKeyword(`g21_05_07`); }
		if (me.HaveKeyword(`g21_06_01`))		{ me.RemoveKeyword(`g21_06_01`); }
		if (me.HaveKeyword(`g21_06_02`))		{ me.RemoveKeyword(`g21_06_02`); }
		if (me.HaveKeyword(`g21_06_03`))		{ me.RemoveKeyword(`g21_06_03`); }
		if (me.HaveKeyword(`g21_06_04`))		{ me.RemoveKeyword(`g21_06_04`); }
		if (me.HaveKeyword(`g21_07_01`))		{ me.RemoveKeyword(`g21_07_01`); }
		if (me.HaveKeyword(`g21_07_02`))		{ me.RemoveKeyword(`g21_07_02`); }
		if (me.HaveKeyword(`g21_07_03`))		{ me.RemoveKeyword(`g21_07_03`); }
		if (me.HaveKeyword(`g21_07_04`))		{ me.RemoveKeyword(`g21_07_04`); }
		if (me.HaveKeyword(`g21_07_05`))		{ me.RemoveKeyword(`g21_07_05`); }
		if (me.HaveKeyword(`g21_07_06`))		{ me.RemoveKeyword(`g21_07_06`); }
		if (me.HaveKeyword(`g21_07_07`))		{ me.RemoveKeyword(`g21_07_07`); }
		if (me.HaveKeyword(`g21_08_01`))		{ me.RemoveKeyword(`g21_08_01`); }
		if (me.HaveKeyword(`g21_08_02`))		{ me.RemoveKeyword(`g21_08_02`); }
		if (me.HaveKeyword(`g21_08_03`))		{ me.RemoveKeyword(`g21_08_03`); }
		if (me.HaveKeyword(`g21_08_04`))		{ me.RemoveKeyword(`g21_08_04`); }
		if (me.HaveKeyword(`g21_08_05`))		{ me.RemoveKeyword(`g21_08_05`); }
		if (me.HaveKeyword(`g21_08_06`))		{ me.RemoveKeyword(`g21_08_06`); }
		if (me.HaveKeyword(`g21_08_07`))		{ me.RemoveKeyword(`g21_08_07`); }
		if (me.HaveKeyword(`g21_08_08`))		{ me.RemoveKeyword(`g21_08_08`); }
		if (me.HaveKeyword(`g21_08_09`))		{ me.RemoveKeyword(`g21_08_09`); }
		if (me.HaveKeyword(`g21_09_01`))		{ me.RemoveKeyword(`g21_09_01`); }
		if (me.HaveKeyword(`g21_09_02`))		{ me.RemoveKeyword(`g21_09_02`); }
		if (me.HaveKeyword(`g21_09_03`))		{ me.RemoveKeyword(`g21_09_03`); }
		if (me.HaveKeyword(`g21_09_04`))		{ me.RemoveKeyword(`g21_09_04`); }
		if (me.HaveKeyword(`g21_09_05`))		{ me.RemoveKeyword(`g21_09_05`); }
		if (me.HaveKeyword(`g21_10_01`))		{ me.RemoveKeyword(`g21_10_01`); }
		if (me.HaveKeyword(`g21_10_02`))		{ me.RemoveKeyword(`g21_10_02`); }
		if (me.HaveKeyword(`g21_10_03`))		{ me.RemoveKeyword(`g21_10_03`); }
		if (me.HaveKeyword(`g21_11_01`))		{ me.RemoveKeyword(`g21_11_01`); }
		if (me.HaveKeyword(`g21_11_02`))		{ me.RemoveKeyword(`g21_11_02`); }
		if (me.HaveKeyword(`g21_11_03`))		{ me.RemoveKeyword(`g21_11_03`); }
		if (me.HaveKeyword(`g21_12_01`))		{ me.RemoveKeyword(`g21_12_01`); }
		if (me.HaveKeyword(`g21_12_02`))		{ me.RemoveKeyword(`g21_12_02`); }
		if (me.HaveKeyword(`g21_12_03`))		{ me.RemoveKeyword(`g21_12_03`); }
		if (me.HaveKeyword(`g21_12_04`))		{ me.RemoveKeyword(`g21_12_04`); }
		if (me.HaveKeyword(`g21_13_01`))		{ me.RemoveKeyword(`g21_13_01`); }
		if (me.HaveKeyword(`g21_13_02`))		{ me.RemoveKeyword(`g21_13_02`); }
		if (me.HaveKeyword(`g21_13_03`))		{ me.RemoveKeyword(`g21_13_03`); }
		if (me.HaveKeyword(`g21_13_04`))		{ me.RemoveKeyword(`g21_13_04`); }
		if (me.HaveKeyword(`g21_14_01`))		{ me.RemoveKeyword(`g21_14_01`); }
		if (me.HaveKeyword(`g21_14_02`))		{ me.RemoveKeyword(`g21_14_02`); }
		if (me.HaveKeyword(`g21_14_03`))		{ me.RemoveKeyword(`g21_14_03`); }
		if (me.HaveKeyword(`g21_14_04`))		{ me.RemoveKeyword(`g21_14_04`); }
		if (me.HaveKeyword(`g21_14_05`))		{ me.RemoveKeyword(`g21_14_05`); }
		if (me.HaveKeyword(`g21_15_01`))		{ me.RemoveKeyword(`g21_15_01`); }
		if (me.HaveKeyword(`g21_15_02`))		{ me.RemoveKeyword(`g21_15_02`); }
		if (me.HaveKeyword(`g21_15_03`))		{ me.RemoveKeyword(`g21_15_03`); }
		if (me.HaveKeyword(`g21_15_04`))		{ me.RemoveKeyword(`g21_15_04`); }
		if (me.HaveKeyword(`g21_15_05`))		{ me.RemoveKeyword(`g21_15_05`); }
		if (me.HaveKeyword(`g21_15_06`))		{ me.RemoveKeyword(`g21_15_06`); }
		if (me.HaveKeyword(`g21_16_01`))		{ me.RemoveKeyword(`g21_16_01`); }
		if (me.HaveKeyword(`g21_16_02`))		{ me.RemoveKeyword(`g21_16_02`); }
		if (me.HaveKeyword(`g21_16_03`))		{ me.RemoveKeyword(`g21_16_03`); }
		if (me.HaveKeyword(`g21_16_04`))		{ me.RemoveKeyword(`g21_16_04`); }
		if (me.HaveKeyword(`g21_16_05`))		{ me.RemoveKeyword(`g21_16_05`); }
		if (me.HaveKeyword(`g21_16_06`))		{ me.RemoveKeyword(`g21_16_06`); }
		if (me.HaveKeyword(`g21_08_08_arbeit`))		{ me.RemoveKeyword(`g21_08_08_arbeit`); }
		if (me.HaveKeyword(`g21_17_01`))		{ me.RemoveKeyword(`g21_17_01`); }
		if (me.HaveKeyword(`g21_17_02`))		{ me.RemoveKeyword(`g21_17_02`); }
		if (me.HaveKeyword(`g21_17_03`))		{ me.RemoveKeyword(`g21_17_03`); }
		if (me.HaveKeyword(`g21_17_04`))		{ me.RemoveKeyword(`g21_17_04`); }
		if (me.HaveKeyword(`g21_17_05`))		{ me.RemoveKeyword(`g21_17_05`); }
		if (me.HaveKeyword(`g21_18_01`))		{ me.RemoveKeyword(`g21_18_01`); }
		if (me.HaveKeyword(`g21_18_02`))		{ me.RemoveKeyword(`g21_18_02`); }
		if (me.HaveKeyword(`g21_18_03`))		{ me.RemoveKeyword(`g21_18_03`); }
		if (me.HaveKeyword(`g21_18_04`))		{ me.RemoveKeyword(`g21_18_04`); }
		if (me.HaveKeyword(`g21_18_05`))		{ me.RemoveKeyword(`g21_18_05`); }
		if (me.HaveKeyword(`g21_18_06`))		{ me.RemoveKeyword(`g21_18_06`); }
		if (me.HaveKeyword(`g21_19_01`))		{ me.RemoveKeyword(`g21_19_01`); }
		if (me.HaveKeyword(`g21_19_02`))		{ me.RemoveKeyword(`g21_19_02`); }
		if (me.HaveKeyword(`g21_19_03`))		{ me.RemoveKeyword(`g21_19_03`); }
		if (me.HaveKeyword(`g21_19_04`))		{ me.RemoveKeyword(`g21_19_04`); }
		if (me.HaveKeyword(`g21_20_01`))		{ me.RemoveKeyword(`g21_20_01`); }
		if (me.HaveKeyword(`g21_20_02`))		{ me.RemoveKeyword(`g21_20_02`); }
		if (me.HaveKeyword(`g21_20_03`))		{ me.RemoveKeyword(`g21_20_03`); }
		if (me.HaveKeyword(`g21_20_04`))		{ me.RemoveKeyword(`g21_20_04`); }
		if (me.HaveKeyword(`g21_20_05`))		{ me.RemoveKeyword(`g21_20_05`); }
		if (me.HaveKeyword(`g21_21_01`))		{ me.RemoveKeyword(`g21_21_01`); }
		if (me.HaveKeyword(`g21_21_02`))		{ me.RemoveKeyword(`g21_21_02`); }
		if (me.HaveKeyword(`g21_21_03`))		{ me.RemoveKeyword(`g21_21_03`); }
		if (me.HaveKeyword(`g21_21_04`))		{ me.RemoveKeyword(`g21_21_04`); }
		if (me.HaveKeyword(`g21_22_01`))		{ me.RemoveKeyword(`g21_22_01`); }
		if (me.HaveKeyword(`g21_22_02`))		{ me.RemoveKeyword(`g21_22_02`); }
		if (me.HaveKeyword(`g21_22_03`))		{ me.RemoveKeyword(`g21_22_03`); }
		if (me.HaveKeyword(`g21_23_01`))		{ me.RemoveKeyword(`g21_23_01`); }
		if (me.HaveKeyword(`g21_23_02`))		{ me.RemoveKeyword(`g21_23_02`); }
		if (me.HaveKeyword(`g21_23_03`))		{ me.RemoveKeyword(`g21_23_03`); }
		if (me.HaveKeyword(`g21_23_04`))		{ me.RemoveKeyword(`g21_23_04`); }
		if (me.HaveKeyword(`g21_23_05`))		{ me.RemoveKeyword(`g21_23_05`); }
		if (me.HaveKeyword(`g21_24_01`))		{ me.RemoveKeyword(`g21_24_01`); }
		if (me.HaveKeyword(`g21_24_02`))		{ me.RemoveKeyword(`g21_24_02`); }
		if (me.HaveKeyword(`g21_25_01`))		{ me.RemoveKeyword(`g21_25_01`); }
		if (me.HaveKeyword(`g21_25_02`))		{ me.RemoveKeyword(`g21_25_02`); }
		if (me.HaveKeyword(`g21_25_03`))		{ me.RemoveKeyword(`g21_25_03`); }
		if (me.HaveKeyword(`g21_25_04`))		{ me.RemoveKeyword(`g21_25_04`); }
		if (me.HaveKeyword(`g21_25_05`))		{ me.RemoveKeyword(`g21_25_05`); }
		if (me.HaveKeyword(`g21_25_06`))		{ me.RemoveKeyword(`g21_25_06`); }
		if (me.HaveKeyword(`g21_26_01`))		{ me.RemoveKeyword(`g21_26_01`); }
		if (me.HaveKeyword(`g21_26_02`))		{ me.RemoveKeyword(`g21_26_02`); }
		if (me.HaveKeyword(`g21_26_03`))		{ me.RemoveKeyword(`g21_26_03`); }
		if (me.HaveKeyword(`g21_26_04`))		{ me.RemoveKeyword(`g21_26_04`); }
		if (me.HaveKeyword(`g21_27_01`))		{ me.RemoveKeyword(`g21_27_01`); }
		if (me.HaveKeyword(`g21_27_02`))		{ me.RemoveKeyword(`g21_27_02`); }
		if (me.HaveKeyword(`g21_27_03`))		{ me.RemoveKeyword(`g21_27_03`); }
		if (me.HaveKeyword(`g21_27_04`))		{ me.RemoveKeyword(`g21_27_04`); }
		if (me.HaveKeyword(`g21_27_05`))		{ me.RemoveKeyword(`g21_27_05`); }
		if (me.HaveKeyword(`g21_27_06`))		{ me.RemoveKeyword(`g21_27_06`); }
		if (me.HaveKeyword(`g21_27_07`))		{ me.RemoveKeyword(`g21_27_07`); }
		if (me.HaveKeyword(`g21_27_08`))		{ me.RemoveKeyword(`g21_27_08`); }

		if (me.HaveKeyword(`g21_view_spot01`))		{ me.RemoveKeyword(`g21_view_spot01`); }
		if (me.HaveKeyword(`g21_view_spot02`))		{ me.RemoveKeyword(`g21_view_spot02`); }
		if (me.HaveKeyword(`g21_view_spot03`))		{ me.RemoveKeyword(`g21_view_spot03`); }
		if (me.HaveKeyword(`g21_view_spot04`))		{ me.RemoveKeyword(`g21_view_spot04`); }
		if (me.HaveKeyword(`g21_view_spot05`))		{ me.RemoveKeyword(`g21_view_spot05`); }
		if (me.HaveKeyword(`g21_view_spot06`))		{ me.RemoveKeyword(`g21_view_spot06`); }
		if (me.HaveKeyword(`g21_view_spot07`))		{ me.RemoveKeyword(`g21_view_spot07`); }
		if (me.HaveKeyword(`g21_view_spot08`))		{ me.RemoveKeyword(`g21_view_spot08`); }
		if (me.HaveKeyword(`g21_view_spot09`))		{ me.RemoveKeyword(`g21_view_spot09`); }
		if (me.HaveKeyword(`g21_view_spot10`))		{ me.RemoveKeyword(`g21_view_spot10`); }
		if (me.HaveKeyword(`g21_view_spot11`))		{ me.RemoveKeyword(`g21_view_spot11`); }
		if (me.HaveKeyword(`g21_view_spot12`))		{ me.RemoveKeyword(`g21_view_spot12`); }
		if (me.HaveKeyword(`g21_view_spot13`))		{ me.RemoveKeyword(`g21_view_spot13`); }
		if (me.HaveKeyword(`g21_view_spot14`))		{ me.RemoveKeyword(`g21_view_spot14`); }
		if (me.HaveKeyword(`g21_view_spot15`))		{ me.RemoveKeyword(`g21_view_spot15`); }
		if (me.HaveKeyword(`g21_view_spot16`))		{ me.RemoveKeyword(`g21_view_spot16`); }
		if (me.HaveKeyword(`g21_view_spot17`))		{ me.RemoveKeyword(`g21_view_spot17`); }
		if (me.HaveKeyword(`g21_view_spot18`))		{ me.RemoveKeyword(`g21_view_spot18`); }
		if (me.HaveKeyword(`g21_view_spot19`))		{ me.RemoveKeyword(`g21_view_spot19`); }
		if (me.HaveKeyword(`g21_view_spot20`))		{ me.RemoveKeyword(`g21_view_spot20`); }
		if (me.HaveKeyword(`g21_view_spot21`))		{ me.RemoveKeyword(`g21_view_spot21`); }
		if (me.HaveKeyword(`g21_view_spot22`))		{ me.RemoveKeyword(`g21_view_spot22`); }
		if (me.HaveKeyword(`g21_view_spot23`))		{ me.RemoveKeyword(`g21_view_spot23`); }
		if (me.HaveKeyword(`g21_view_spot24`))		{ me.RemoveKeyword(`g21_view_spot24`); }
		if (me.HaveKeyword(`g21_view_spot25`))		{ me.RemoveKeyword(`g21_view_spot25`); }
		if (me.HaveKeyword(`g21_view_spot26`))		{ me.RemoveKeyword(`g21_view_spot26`); }
		if (me.HaveKeyword(`g21_view_spot27`))		{ me.RemoveKeyword(`g21_view_spot27`); }
		if (me.HaveKeyword(`g21_view_spot28`))		{ me.RemoveKeyword(`g21_view_spot28`); }
		if (me.HaveKeyword(`g21_view_spot29_l`))		{ me.RemoveKeyword(`g21_view_spot29_l`); }
		if (me.HaveKeyword(`g21_view_spot30_l`))		{ me.RemoveKeyword(`g21_view_spot30_l`); }
		if (me.HaveKeyword(`g21_view_spot31_l`))		{ me.RemoveKeyword(`g21_view_spot31_l`); }
		if (me.HaveKeyword(`g21_view_spot29`))		{ me.RemoveKeyword(`g21_view_spot29`); }
		if (me.HaveKeyword(`g21_view_spot30`))		{ me.RemoveKeyword(`g21_view_spot30`); }
		if (me.HaveKeyword(`g21_view_spot31`))		{ me.RemoveKeyword(`g21_view_spot31`); }
		if (me.HaveKeyword(`g21_view_spot32`))		{ me.RemoveKeyword(`g21_view_spot32`); }
		if (me.HaveKeyword(`g21_view_spot33`))		{ me.RemoveKeyword(`g21_view_spot33`); }
		if (me.HaveKeyword(`g21_view_spot34`))		{ me.RemoveKeyword(`g21_view_spot34`); }
		if (me.HaveKeyword(`g21_view_spot35`))		{ me.RemoveKeyword(`g21_view_spot35`); }
		if (me.HaveKeyword(`g21_view_spot15_p`))		{ me.RemoveKeyword(`g21_view_spot15_p`); }
		if (me.HaveKeyword(`g21_view_spot29_p`))		{ me.RemoveKeyword(`g21_view_spot29_p`); }
		if (me.HaveKeyword(`g21_view_spot30_p`))		{ me.RemoveKeyword(`g21_view_spot30_p`); }
		if (me.HaveKeyword(`g21_view_spot31_p`))		{ me.RemoveKeyword(`g21_view_spot31_p`); }
		if (me.HaveKeyword(`g21_view_spot08_p`))		{ me.RemoveKeyword(`g21_view_spot08_p`); }
		if (me.HaveKeyword(`g21_view_spot18_p`))		{ me.RemoveKeyword(`g21_view_spot18_p`); }
		if (me.HaveKeyword(`g21_view_spot28_p`))		{ me.RemoveKeyword(`g21_view_spot28_p`); }
		if (me.HaveKeyword(`g21_view_spot36`))		{ me.RemoveKeyword(`g21_view_spot36`); }
		if (me.HaveKeyword(`g21_view_spot37`))		{ me.RemoveKeyword(`g21_view_spot37`); }
		if (me.HaveKeyword(`g21_view_spot38`))		{ me.RemoveKeyword(`g21_view_spot38`); }
		if (me.HaveKeyword(`g21_view_spot39`))		{ me.RemoveKeyword(`g21_view_spot39`); }
		if (me.HaveKeyword(`g21_view_spot40`))		{ me.RemoveKeyword(`g21_view_spot40`); }
		if (me.HaveKeyword(`g21_view_spot41`))		{ me.RemoveKeyword(`g21_view_spot41`); }
		if (me.HaveKeyword(`g21_view_spot42`))		{ me.RemoveKeyword(`g21_view_spot42`); }
		if (me.HaveKeyword(`g21_view_spot43`))		{ me.RemoveKeyword(`g21_view_spot43`); }
		if (me.HaveKeyword(`g21_view_spot44`))		{ me.RemoveKeyword(`g21_view_spot44`); }
		if (me.HaveKeyword(`g21_view_spot45`))		{ me.RemoveKeyword(`g21_view_spot45`); }
		if (me.HaveKeyword(`g21_view_spot46`))		{ me.RemoveKeyword(`g21_view_spot46`); }
		if (me.HaveKeyword(`g21_view_spot47`))		{ me.RemoveKeyword(`g21_view_spot47`); }
		if (me.HaveKeyword(`g21_view_spot48`))		{ me.RemoveKeyword(`g21_view_spot48`); }
		if (me.HaveKeyword(`g21_view_spot49`))		{ me.RemoveKeyword(`g21_view_spot49`); }
		if (me.HaveKeyword(`g21_view_spot50`))		{ me.RemoveKeyword(`g21_view_spot50`); }
		if (me.HaveKeyword(`g21_view_spot51`))		{ me.RemoveKeyword(`g21_view_spot51`); }
		if (me.HaveKeyword(`g21_view_spot52`))		{ me.RemoveKeyword(`g21_view_spot52`); }
		if (me.HaveKeyword(`g21_view_spot53`))		{ me.RemoveKeyword(`g21_view_spot53`); }
		if (me.HaveKeyword(`g21_view_spot54`))		{ me.RemoveKeyword(`g21_view_spot54`); }
		if (me.HaveKeyword(`g21_view_spot55`))		{ me.RemoveKeyword(`g21_view_spot55`); }
		if (me.HaveKeyword(`g21_view_spot56`))		{ me.RemoveKeyword(`g21_view_spot56`); }
		if (me.HaveKeyword(`g21_view_spot57`))		{ me.RemoveKeyword(`g21_view_spot57`); }
		if (me.HaveKeyword(`g21_view_spot58`))		{ me.RemoveKeyword(`g21_view_spot58`); }
		if (me.HaveKeyword(`g21_view_spot59`))		{ me.RemoveKeyword(`g21_view_spot59`); }
		if (me.HaveKeyword(`g21_view_spot60`))		{ me.RemoveKeyword(`g21_view_spot60`); }
		if (me.HaveKeyword(`g21_view_spot61`))		{ me.RemoveKeyword(`g21_view_spot61`); }
		if (me.HaveKeyword(`g21_view_spot62`))		{ me.RemoveKeyword(`g21_view_spot62`); }
		if (me.HaveKeyword(`g21_view_spot63`))		{ me.RemoveKeyword(`g21_view_spot63`); }
		if (me.HaveKeyword(`g21_view_spot64`))		{ me.RemoveKeyword(`g21_view_spot64`); }
		if (me.HaveKeyword(`g21_view_spot65`))		{ me.RemoveKeyword(`g21_view_spot65`); }
		if (me.HaveKeyword(`g21_view_spot66`))		{ me.RemoveKeyword(`g21_view_spot66`); }
		if (me.HaveKeyword(`g21_view_spot67`))		{ me.RemoveKeyword(`g21_view_spot67`); }
		if (me.HaveKeyword(`g21_view_spot68`))		{ me.RemoveKeyword(`g21_view_spot68`); }
		if (me.HaveKeyword(`g21_view_spot69`))		{ me.RemoveKeyword(`g21_view_spot69`); }
		if (me.HaveKeyword(`g21_view_spot70`))		{ me.RemoveKeyword(`g21_view_spot70`); }
		if (me.HaveKeyword(`g21_view_spot71`))		{ me.RemoveKeyword(`g21_view_spot71`); }
		if (me.HaveKeyword(`g21_view_spot72`))		{ me.RemoveKeyword(`g21_view_spot72`); }
		if (me.HaveKeyword(`g21_view_spot73`))		{ me.RemoveKeyword(`g21_view_spot73`); }
	}
	else if (_type == 22)//G22
	{
		meta_array keyword_list;
		keyword_list.Add(`g22_start`); keyword_list.Add(`show_techduinn_altar_book`);
		keyword_list.Add(`g22_dunba_pr`); keyword_list.Add(`g22_dunba_mr`);
		keyword_list.Add(`g22_abb_pr`);
		keyword_list.Add(`g22_garden_erw`); keyword_list.Add(`g22_garden_lwl`); keyword_list.Add(`g22_garden_pr`); keyword_list.Add(`g22_garden_mr`);
		keyword_list.Add(`g22_castlehall_lwl`); keyword_list.Add(`g22_castlehall_mr`);
		keyword_list.Add(`g22_senmag_pr`); keyword_list.Add(`g22_senmag_mr`);
		keyword_list.Add(`g22_enterlobby_stone`); keyword_list.Add(`g22_enterlobby_pr`); keyword_list.Add(`g22_enterlobby_mr`);
		keyword_list.Add(`g22_enterlobby_guard`); keyword_list.Add(`g22_enterlobby_guard2`); keyword_list.Add(`g22_enterlobby_bn`);
		keyword_list.Add(`g22_techduinn_mr`); keyword_list.Add(`g22_techduinn_bn`); keyword_list.Add(`g22_techduinn_pr`); keyword_list.Add(`g22_techduinn_pr2`);
		keyword_list.Add(`g22_techduinn_guard`); keyword_list.Add(`g22_techduinn_guard2`);
		keyword_list.Add(`g22_balordungeon_pr`); keyword_list.Add(`g22_balordungeon_mr`);
		keyword_list.Add(`g22_sdsnt_pr`); keyword_list.Add(`g22_sdsnt_mr`); keyword_list.Add(`g22_sdsnt_statue2`);
		keyword_list.Add(`g22_emain_pr`); keyword_list.Add(`g22_emain_mr`); keyword_list.Add(`g22_emain_statue3`);
		keyword_list.Add(`g22_tt_pr`); keyword_list.Add(`g22_tt_mr`);
		keyword_list.Add(`g22_belfast_pr`); keyword_list.Add(`g22_belfast_mr`); keyword_list.Add(`g22_belfast_bn`);
		keyword_list.Add(`g22_enterbfmp_bn`); keyword_list.Add(`g22_bfmp_statue5`); keyword_list.Add(`g22_bfmp_key`);
		keyword_list.Add(`g22_bfmp_bn`); keyword_list.Add(`g22_bfmp_pr`); keyword_list.Add(`g22_bfmp_pr2`); keyword_list.Add(`g22_bfmp_mr`); keyword_list.Add(`g22_bfmp_mr2`);
		keyword_list.Add(`g22_castlehall_soldier`); keyword_list.Add(`g22_castlehall_aristocrat`);
		keyword_list.Add(`g22_techduinn_erw`); keyword_list.Add(`g22_techduinn_prbr`);
		keyword_list.Add(`g22_q1_1`); keyword_list.Add(`g22_q1_2`); keyword_list.Add(`g22_q1_3`);
		keyword_list.Add(`g22_q2_1`); keyword_list.Add(`g22_q2_2`);
		keyword_list.Add(`g22_q3_1`); keyword_list.Add(`g22_q3_2`); keyword_list.Add(`g22_q3_3`); keyword_list.Add(`g22_q3_4`);
		keyword_list.Add(`g22_q4_1`); keyword_list.Add(`g22_q4_2`); keyword_list.Add(`g22_q4_3`);
		keyword_list.Add(`g22_q4_4`); keyword_list.Add(`g22_q4_5`); keyword_list.Add(`g22_q4_6`);
		keyword_list.Add(`g22_q5_1`); keyword_list.Add(`g22_q5_2`); keyword_list.Add(`g22_q5_3`);
		keyword_list.Add(`g22_q5_4`); keyword_list.Add(`g22_q5_5`); keyword_list.Add(`g22_q5_6`); keyword_list.Add(`g22_q5_7`);
		keyword_list.Add(`g22_q6_1`); keyword_list.Add(`g22_q6_2`); keyword_list.Add(`g22_q6_3`);
		keyword_list.Add(`g22_q7`); keyword_list.Add(`g22_q8`); keyword_list.Add(`g22_q9`); keyword_list.Add(`g22_q10`);
		keyword_list.Add(`g22_q11`); keyword_list.Add(`g22_q12`); keyword_list.Add(`g22_q13`); keyword_list.Add(`g22_q14`); keyword_list.Add(`g22_q15`);
		keyword_list.Add(`g22_q16_1`); keyword_list.Add(`g22_q16_2`); keyword_list.Add(`g22_q16_3`);
		keyword_list.Add(`g22_q16_4`); keyword_list.Add(`g22_q16_5`); keyword_list.Add(`g22_q16_6`);
		keyword_list.Add(`g22_q17_1`); keyword_list.Add(`g22_q17_2`); keyword_list.Add(`g22_q17_3`);
		keyword_list.Add(`g22_q17_4`); keyword_list.Add(`g22_q17_5`); keyword_list.Add(`g22_q17_6`);
		keyword_list.Add(`g22_q18_1`); keyword_list.Add(`g22_q18_2`); keyword_list.Add(`g22_q18_3`);
		keyword_list.Add(`g22_q18_4`); keyword_list.Add(`g22_q18_5`);
		keyword_list.Add(`g22_q19_1`); keyword_list.Add(`g22_q19_2`); keyword_list.Add(`g22_q19_3`);
		keyword_list.Add(`g22_q19_4`); keyword_list.Add(`g22_q19_5`);
		keyword_list.Add(`g22_q20_1`); keyword_list.Add(`g22_q20_2`); keyword_list.Add(`g22_q20_3`);
		keyword_list.Add(`g22_q21_1`); keyword_list.Add(`g22_q21_2`); keyword_list.Add(`g22_q21_3`);
		keyword_list.Add(`g22_q21_4`); keyword_list.Add(`g22_q21_5`); keyword_list.Add(`g22_q21_6`);
		keyword_list.Add(`g22_q22_1`); keyword_list.Add(`g22_q22_2`); keyword_list.Add(`g22_q22_3`);
		keyword_list.Add(`g22_q22_4`); keyword_list.Add(`g22_q22_5`);
		keyword_list.Add(`g22_q23_1`); keyword_list.Add(`g22_q23_2`); keyword_list.Add(`g22_q23_3`); keyword_list.Add(`g22_q23_4`);
		keyword_list.Add(`g22_q24_1`); keyword_list.Add(`g22_q24_2`); keyword_list.Add(`g22_q24_3`); keyword_list.Add(`g22_q24_4`);
		keyword_list.Add(`g22_q25_1`); keyword_list.Add(`g22_q25_2`); keyword_list.Add(`g22_q25_3`);
		keyword_list.Add(`g22_q26_1`); keyword_list.Add(`g22_q26_2`); keyword_list.Add(`g22_q26_3`);
		keyword_list.Add(`g22_q26_4`); keyword_list.Add(`g22_q26_5`); keyword_list.Add(`g22_q26_6`);
		keyword_list.Add(`g22_q27_1`); keyword_list.Add(`g22_q27_2`); keyword_list.Add(`g22_q27_3`);
		keyword_list.Add(`g22_q27_4`); keyword_list.Add(`g22_q27_5`); keyword_list.Add(`g22_q27_6`);
		keyword_list.Add(`g22_q28_1`); keyword_list.Add(`g22_q28_2`); keyword_list.Add(`g22_q28_3`);
		keyword_list.Add(`g22_q29_1`); keyword_list.Add(`g22_q29_2`);
		keyword_list.Add(`g22_q30_1`); keyword_list.Add(`g22_q30_2`); keyword_list.Add(`g22_q30_3`); keyword_list.Add(`g22_q30_4`);
		keyword_list.Add(`g22_q31_1`); keyword_list.Add(`g22_q31_2`); keyword_list.Add(`g22_q31_3`);
		keyword_list.Add(`g22_q32_1`); keyword_list.Add(`g22_q32_2`); keyword_list.Add(`g22_q32_3`);
		keyword_list.Add(`g22_sub_16`); keyword_list.Add(`g22_q18_sub_1`);
		keyword_list.Add(`g22_sub_17`); keyword_list.Add(`g22_sub_18`); keyword_list.Add(`g22_sub_19`); keyword_list.Add(`g22_sub_20`);
		keyword_list.Add(`g22_sub_21`); keyword_list.Add(`g22_sub_22`); keyword_list.Add(`g22_sub_23`); keyword_list.Add(`g22_sub_24`);
		keyword_list.Add(`g22_sub_25`); keyword_list.Add(`g22_sub_26`); keyword_list.Add(`g22_sub_27`); keyword_list.Add(`g22_sub_28`);
		keyword_list.Add(`g22_sub_29`); keyword_list.Add(`g22_sub_30`); keyword_list.Add(`g22_sub_31`); keyword_list.Add(`g22_sub_32`);
		keyword_list.Add(`g22_sub_33`); keyword_list.Add(`g22_sub_34`); keyword_list.Add(`g22_sub_35`); keyword_list.Add(`g22_sub_36`);
		keyword_list.Add(`g22_sub_37`); keyword_list.Add(`g22_sub_38`); keyword_list.Add(`g22_sub_39`); keyword_list.Add(`g22_sub_40`);
		keyword_list.Add(`g22_hym_01`); keyword_list.Add(`g22_hym_02`); keyword_list.Add(`g22_hym_03`);
		keyword_list.Add(`g22_hym_04`); keyword_list.Add(`g22_hym_05`); keyword_list.Add(`g22_hym_06`);
		keyword_list.Add(`g22_hym_07`); keyword_list.Add(`g22_hym_08`); keyword_list.Add(`g22_hym_09`);
		
		meta_array item_list;
		item_list.Add(95145);	item_list.Add(95146);	item_list.Add(95147);	item_list.Add(95148);
		item_list.Add(95149);	item_list.Add(95150);	item_list.Add(95151);	item_list.Add(95152);
		item_list.Add(95153);	item_list.Add(95154);	item_list.Add(95155);	item_list.Add(95156);
		item_list.Add(95157);	item_list.Add(95158);	item_list.Add(95159);	item_list.Add(95160);
		
		int _idx;
		for (_idx=0; _idx<keyword_list.GetSize(); _idx++)
		{
			string keywordName = (string)keyword_list.Get(_idx);
			if (me.HaveKeyword(keywordName))	{ me.RemoveKeyword(keywordName); }
		}

		int _idx2;
		for (_idx2=0; _idx2<item_list.GetSize(); _idx2++)
		{
			dword itemID = (dword)item_list.Get(_idx2);
			if (me.GetItemNoWithClassId(itemID) > 0)	{ me.RemoveItemCls(itemID); }
		}
	}
}



