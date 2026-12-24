// Field Quest Sequence Sample

/*
	[Function]
	Activate()
	Complete()
	
	[Property]
	ScriptPath
	
	[Flow]
	1. Activate
	2. Comple
*/

////////////////////////////////////////////////////////////////////////////////
server void OnActivateSequence(fieldquest _fieldQuest)
{
	if(_fieldQuest.IsValid()) 
	{
		_fieldQuest.AllocMonster(`Boss`,`single(Field_Fianna:1)`,0,0,0,180); //召唤BOSS
		object_list	Boss = _fieldQuest.GetMonsterList(`Boss`);
		if(Boss.GetSize() > 0)
		{
			return;
		}
		character fieldBoss = (character)Boss.GetValue(0);
		//fieldBoss.AddCondition(277,60000); //1分钟无敌时间,避免BOSS一出现就打死
		_fieldQuest.SetTimer(`home`, `::checkEscape`,10000); //每10秒检查一次(例如范围or特殊事件)
		AnnounceAllChannel(7, "深渊德鲁伊 已出现");

	}
}

////////////////////////////////////////////////////////////////////////////////
server void OnCompleteSequence(fieldquest _fieldQuest)
{
	if(_fieldQuest.IsValid()) 
	{

	}
}

////////////////////////////////////////////////////////////////////////////////
server void UpdateTimer(fieldquest _fieldQuest, string _timerName)
{
	if(!_fieldQuest.IsValid()){return;}
	_fieldQuest.SetTimer(`home`, `::UpdateTimer`,1000);
	
	int _timer = 0;_fieldQuest.GetData("skillTimer", _timer);
	_timer = _timer + 1;_fieldQuest.SetData("skillTimer", _timer);
	
	int _usemsg = 0;int _useskill = 0;
	if (_timer % 120 == 117){_usemsg = 1;}
	if (_timer % 120 == 0){_useskill = 1;}
	if (_usemsg < 1 && _useskill < 1){return;}
	
	object_list _charList = _fieldQuest.GetCharList();
	character _player;
	int _size = _charList.GetSize();
	int _idx,_honor;
	for (_idx=0; _idx<_size; _idx++)
	{
		_player = (character)_charList.GetValue(_idx);
		if (!_player.IsValid()){continue;}
		_honor = _fieldQuest.GetCharacterHonor(_player);
		if (_honor < 1){continue;}
		
		if (_usemsg > 0){_player.ChatWhisper(_player, "冰霜!");}
		if (_useskill > 0){_player.AddCondition(76, 5000);}
	}
}

////////////////////////////////////////////////////////////////////////////////
server void Boss_OnEnter(fieldquest _fieldQuest, character _cNpc)
{
	if(_fieldQuest.IsValid()) 
	{
		//BOSS进入 注册timer
		int _isInit = 0;
		_fieldQuest.GetData("isInited", _isInit);
		if (_isInit < 1)
		{
			_fieldQuest.SetTimer(`home`, `::UpdateTimer`,5000);
			_fieldQuest.SetData("isInited", 1);
		}
		
		int _raceid = _cNpc.GetRaceId();
		if (_raceid == 9110001)
		{
			//disciple_Def:f:1 = 總傷害減少99%，數字越高 可以對王造成傷害越高
			//disciple_DefHeal:f:2 這一段參數 我沒研究過，不太明白
			_cNpc.AddCondition(293, 1000000000, "disciple_Def:f:1;disciple_DefHeal:f:2");//异界护甲 1000000000	状态持续时间
			_fieldQuest.SetData("tarBoss", _cNpc);
			_fieldQuest.SetData("skillTimer", 0);
		}
	}
}

////////////////////////////////////////////////////////////////////////////////
server void checkEscape(
		fieldquest _fieldQuest,
		string _timerName)
////////////////////////////////////////////////////////////////////////////////
{
	//DebugOut(`드래곤 사라짐 체크`);
	
	if(_fieldQuest.IsValid()) 
	{
		object_list	Boss = _fieldQuest.GetMonsterList(`Boss`);
		character fieldBoss = (character)Boss.GetValue(0);
		/*這邊可以設計每x秒觸發何種條件，或者檢查boss是否跑出特定範圍*/
		_fieldQuest.SetTimer(`home`, `::checkEscape`,10000); //每次都必須要重新call此timer
	}
	
}

////////////////////////////////////////////////////////////////////////////////
server void Monsters1_OnDie(
		fieldquest _fieldQuest,
		character _killer,
		character _monster,
		int _iRemain)
////////////////////////////////////////////////////////////////////////////////
{
	if(_fieldQuest.IsValid()) 
	{
		
	}
}

////////////////////////////////////////////////////////////////////////////////
server void OnTimer(
		fieldquest _fieldQuest,
		string _timerName)
////////////////////////////////////////////////////////////////////////////////
{
	if(_fieldQuest.IsValid()) 
	{
	}
}
////////////////////////////////////////////////////////////////////////////////
server void OnRewardEvent(fieldquest _fieldQuest)
{
	object_list _charList = _fieldQuest.GetCharList();
	character _player;
	int _size = _charList.GetSize();
	int _idx;
	int _honor;
	int _iRandom;
	int _end;
	int _count;
	int _count2;
	int _count3;
	int _itemid;
	int _reward1charcount = 0;//可参与低级奖励的数量
	
	int _tophonor1=0;int _tophonor2=0;int _tophonor3=0;int _tophonor4=0;int _tophonor5=0;int _tophonor6=0;int _tophonor7=0;int _tophonor8=0;int _tophonor9=0;int _tophonor10=0;
	int _topidx1=-1;int _topidx2=-1;int _topidx3=-1;int _topidx4=-1;int _topidx5=-1;int _topidx6=-1;int _topidx7=-1;int _topidx8=-1;int _topidx9=-1;int _topidx10=-1;
	int _temphonor;
	int _tempidx;
	
	for (_idx=0; _idx<_size; _idx++)
	{
		_player = (character)_charList.GetValue(_idx);
		if (!_player.IsValid()){continue;}
		
		_honor = 0;
		_honor = _fieldQuest.GetCharacterHonor(_player);
		
		_player.AddItemEx("id:85783 count:10", true);//冒险家印章
		_player.AddItemEx("id:2000 count:50000", true);//5w金币
		
		if (_honor < 1000){continue;}//小于1000不参与更高奖励
		
		_count = 1;
		_player.AddItemEx("id:50110001 count:"+ToString(_count), true);//纳乐章
		_count = 1 + Random(8);
		_player.AddItemEx("id:40010001 count:"+ToString(_count), true);//3阶
		_count = 1 + Random(3);
		_player.AddItemEx("id:40010002 count:"+ToString(_count), true);//4阶
		_count = 50+ Random(50);
		_player.AddItemEx("id:40000041 count:"+ToString(_count), true);//星辰矿石
		_count = 1 + Random(3);
		_player.AddItemEx("id:40000042 count:"+ToString(_count), true);//远古银币
		
		
		if (_honor < 10000){continue;}//小于10000不参与更高奖励
		_reward1charcount = _reward1charcount + 1;
		
		//记录前10
		if (_honor > _tophonor10){_tophonor10 = _honor;_topidx10 = _idx;}
		if (_honor > _tophonor9)
		{
			_temphonor = _tophonor9;_tempidx = _topidx9;
			_tophonor10 = _temphonor;_topidx10 = _tempidx;
			_tophonor9 = _honor;_topidx9 = _idx;
		}
		if (_honor > _tophonor8)
		{
			_temphonor = _tophonor8;_tempidx = _topidx8;
			_tophonor9 = _temphonor;_topidx9 = _tempidx;
			_tophonor8 = _honor;_topidx8 = _idx;
		}
		if (_honor > _tophonor7)
		{
			_temphonor = _tophonor7;_tempidx = _topidx7;
			_tophonor8 = _temphonor;_topidx8 = _tempidx;
			_tophonor7 = _honor;_topidx7 = _idx;
		}
		if (_honor > _tophonor6)
		{
			_temphonor = _tophonor6;_tempidx = _topidx6;
			_tophonor7 = _temphonor;_topidx7 = _tempidx;
			_tophonor6 = _honor;_topidx6 = _idx;
		}
		if (_honor > _tophonor5)
		{
			_temphonor = _tophonor5;_tempidx = _topidx5;
			_tophonor6 = _temphonor;_topidx6 = _tempidx;
			_tophonor5 = _honor;_topidx5 = _idx;
		}
		if (_honor > _tophonor4)
		{
			_temphonor = _tophonor4;_tempidx = _topidx4;
			_tophonor5 = _temphonor;_topidx5 = _tempidx;
			_tophonor4 = _honor;_topidx4 = _idx;
		}
		if (_honor > _tophonor3)
		{
			_temphonor = _tophonor3;_tempidx = _topidx3;
			_tophonor4 = _temphonor;_topidx4 = _tempidx;
			_tophonor3 = _honor;_topidx3 = _idx;
		}
		if (_honor > _tophonor2)
		{
			_temphonor = _tophonor2;_tempidx = _topidx2;
			_tophonor3 = _temphonor;_topidx3 = _tempidx;
			_tophonor2 = _honor;_topidx2 = _idx;
		}
		if (_honor > _tophonor1)
		{
			_temphonor = _tophonor1;_tempidx = _topidx1;
			_tophonor2 = _temphonor;_topidx2 = _tempidx;
			_tophonor1 = _honor;_topidx1 = _idx;
		}
	}
	
	//前10
	int _topcount = 0;
	int _totalhonor = 0;
	meta_array _idxlist,_honorlist;
	if (_tophonor1 > 9999 && _topidx1 > -1){_idxlist.Add(_topidx1);_honorlist.Add(_tophonor1);_totalhonor = _totalhonor + _tophonor1;}
	if (_tophonor2 > 9999 && _topidx2 > -1){_idxlist.Add(_topidx2);_honorlist.Add(_tophonor2);_totalhonor = _totalhonor + _tophonor2;}
	if (_tophonor3 > 9999 && _topidx3 > -1){_idxlist.Add(_topidx3);_honorlist.Add(_tophonor3);_totalhonor = _totalhonor + _tophonor3;}
	if (_tophonor4 > 9999 && _topidx4 > -1){_idxlist.Add(_topidx4);_honorlist.Add(_tophonor4);_totalhonor = _totalhonor + _tophonor4;}
	if (_tophonor5 > 9999 && _topidx5 > -1){_idxlist.Add(_topidx5);_honorlist.Add(_tophonor5);_totalhonor = _totalhonor + _tophonor5;}
	if (_tophonor6 > 9999 && _topidx6 > -1){_idxlist.Add(_topidx6);_honorlist.Add(_tophonor6);_totalhonor = _totalhonor + _tophonor6;}
	if (_tophonor7 > 9999 && _topidx7 > -1){_idxlist.Add(_topidx7);_honorlist.Add(_tophonor7);_totalhonor = _totalhonor + _tophonor7;}
	if (_tophonor8 > 9999 && _topidx8 > -1){_idxlist.Add(_topidx8);_honorlist.Add(_tophonor8);_totalhonor = _totalhonor + _tophonor8;}
	if (_tophonor9 > 9999 && _topidx9 > -1){_idxlist.Add(_topidx9);_honorlist.Add(_tophonor9);_totalhonor = _totalhonor + _tophonor9;}
	if (_tophonor10 > 9999 && _topidx10 > -1){_idxlist.Add(_topidx10);_honorlist.Add(_tophonor10);_totalhonor = _totalhonor + _tophonor10;}
	_topcount = _idxlist.GetSize();
	if (_topcount < 1){return;}
	
	//高级改造石平分概率
	int _prostone = 10000 / _topcount;
	//5阶平分概率
	int _prometal = 20000 / _topcount;
	//鉴定抽离工具
	int _protool = 5000 / _topcount;
	
	int _charidx;
	string _charnick;
	for (_idx=0; _idx<_topcount; _idx++)
	{
		_charidx = (int)_idxlist.Get(_idx);
		_player = (character)_charList.GetValue(_charidx);
		if (!_player.IsValid()){continue;}
		
		//星辰矿石
		_count = (1 + Random(2)) * 50;
		_player.AddItemEx("id:40000041 count:"+ToString(_count), true);
		
		//高级改造石(瓜分)
		_iRandom = Random(10000);
		if (_iRandom < _prostone)
		{
			_player.AddItemEx("id:40011005", true);
			_prostone = _prostone - 10000;
		}
		
		//5阶(瓜分)
		_iRandom = Random(10000);
		if (_iRandom < _prometal)
		{
			_player.AddItemEx("id:40010003", true);
			_prometal = _prometal - 10000;
			_charnick = _player.GetDisplayName();
			AnnounceAllChannel(7, _charnick + "　成功击败深渊德鲁伊获得战利品 传说鉴定工具");
		}
		
		//鉴定抽离工具(瓜分)
		_iRandom = Random(10000);
		if (_iRandom < _protool)
		{
			_player.AddItemEx("id:50002004", true);
			_protool = _protool - 10000;
			_charnick = _player.GetDisplayName();
			AnnounceAllChannel(2, _charnick + "　成功击败深渊德鲁伊获得战利品 鉴定抽离工具");
		}
	}
	
	//尔格抽离工具
	int _proerge = 100;
	//特别改造抽离工具
	int _prosp = 100;
	//前3
	for (_idx=0; _idx<_topcount; _idx++)
	{
		_charidx = (int)_idxlist.Get(_idx);
		_player = (character)_charList.GetValue(_charidx);
		if (!_player.IsValid()){continue;}
		//前三
		if(_idx == 0){
			_player.AddItemEx("id:40010004 count:2", true);
			int iRandom = Random(9999);
			//10%几率给 随机王座骑士圣物箱
			if(iRandom<=999){
				_player.AddItemEx("id:50100106 count:1", true);
			}
			//1%几率给 自选湮灭武器箱
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:50100906 count:1", true);
			}
			
		}
		if(_idx == 1){
			_player.AddItemEx("id:40010004 count:1", true);
			int iRandom = Random(9999);
			//10%几率给 随机王座骑士圣物箱
			if(iRandom<=999){
				_player.AddItemEx("id:50100106 count:1", true);
			}
			//1%几率给 自选湮灭武器合金箱
			if(iRandom<=99){
				_player.AddItemEx("id:50100903 count:1", true);
			}

		}
		if(_idx == 2){
			_player.AddItemEx("id:40010003 count:4", true);
			int iRandom = Random(9999);
			//10%几率给 神圣硬币ABCD
			if(iRandom<=999){
				_player.AddItemEx("id:40019101 count:40", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019102 count:40", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019103 count:40", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019104 count:40", true);
			}
			//1% 暗影龙血矿*10
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011016 count:10", true);
			}
			//1% 暗影龙逆鳞*10
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011017 count:10", true);
			}
			//1% 暗影龙精华*10
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011018 count:10", true);
			}


		}
		if(_idx == 3){
			_player.AddItemEx("id:40010003 count:3", true);
			int iRandom = Random(9999);
			//10%几率给 神圣硬币ABCD
			if(iRandom<=999){
				_player.AddItemEx("id:40019101 count:20", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019102 count:20", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019103 count:20", true);
			}
			iRandom = Random(9999);
			if(iRandom<=999){
				_player.AddItemEx("id:40019104 count:20", true);
			}
			//1% 暗影龙血矿*5
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011016 count:5", true);
			}
			//1% 暗影龙逆鳞*5
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011017 count:5", true);
			}
			//1% 暗影龙精华*5
			iRandom = Random(9999);
			if(iRandom<=99){
				_player.AddItemEx("id:40011018 count:5", true);
			}
		}
		if (_idx < 3){
			
			//灵魂水晶
			_count = (1 + Random(10)) * 10;
			_player.AddItemEx("id:40000043 count:"+ToString(_count), true);
			
			_iRandom = Random(10000);
			if (_iRandom < _proerge)
			{
				_player.AddItemEx("id:50002005", true);
				_proerge = _proerge - 10000;
				_charnick = _player.GetDisplayName();
				AnnounceAllChannel(2, _charnick + "　成功击败深渊德鲁伊获得战利品 尔格抽离工具");
			}
			_iRandom = Random(10000);
			if (_iRandom < _prosp)
			{
				_player.AddItemEx("id:50002006", true);
				_prosp = _prosp - 10000;
				_charnick = _player.GetDisplayName();
				AnnounceAllChannel(2, _charnick + "　成功击败深渊德鲁伊获得战利品 特别改造抽离工具");
			}
		}
		
	}
}
////////////////////////////////////////////////////////////////////////////////
server void Boss_OnDie(
		fieldquest _fieldQuest,
		character _killer,
		character _monster,
		int _iRemain)
////////////////////////////////////////////////////////////////////////////////
{
	if(_fieldQuest.IsValid()) 
	{
		OnRewardEvent(_fieldQuest);
		_fieldQuest.Success();
	}
}