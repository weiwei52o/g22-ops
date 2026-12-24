# G22-357A｜A tailormgr.mint 改前改后完整代码

- 目标文件（生产相对路径）：`Zhengzong\castlenpc\tailormgr.mint`
- 改前来源（原件备份）：`_backups\20261225_G22-357\ch1__Zhengzong_castlenpc_tailormgr.mint`
  - 字节 16462，行数 365，SHA256 `90EA7F39D9AD6ED2816087DFFDC99CAE213EFD9C09BC9219C1905E1C1A38327F`
- 改后来源（staged）：`07_Deploy\G22-357\staged\ch1\Zhengzong\castlenpc\tailormgr.mint`
  - 字节 16462，行数 365，SHA256 `2F83F52322231B3CC21A8BA83BCFDC68A7494820C6C7CCE839D4D570087DE729`
- 说明：本文件是**只读摘录**，代码逐字取自上述两份文件，未做任何改写；行号为源文件真实行号。完整整文件差异见 `diff\` 目录下对应 unified diff。
- 重点复核：改前 L349 用 `_needitemid1` 校验 `_usecount2`；改后改为 `_needitemid2`。L354 发成品 `AddItemEx` 仍不判空（既有 P1，本轮未改）。

## OnExchange（改前 L284-L357 / 改后 L284-L357）

### 改前（74 行）

```cpp
 284: server void OnExchange(character me, character player, dungeon2 _dungeon, int _level, int _iskorea)
 285: {
 286: 	string _temp1;
 287: 	int _useitemid = 40040008;
 288: 	int _needitemid1 = 40040006;
 289: 	int _needitemid2 = 40040007;
 290: 	int _needitemcount1 = 50 - _level * 2;
 291: 	int _needitemcount2 = 50 - _level * 2;
 292: 	int _hascount1 = player.GetItemNoWithClassId(_needitemid1);
 293: 	int _hascount2 = player.GetItemNoWithClassId(_needitemid2);
 294: 	
 295: 	string _nick = GetItemClass(_useitemid).GetLocalName();
 296: 	string _itemnick1 = GetItemClass(_needitemid1).GetLocalName();
 297: 	string _itemnick2 = GetItemClass(_needitemid2).GetLocalName();
 298: 	
 299: 	_temp1 = "请选择制作种类";if (_iskorea > 0){_temp1 = "제작 종류를 선택해주세요.";}
 300: 	string _desc;
 301: 	_desc = "";
 302: 	_desc += _temp1+"<br/>";
 303: 	_desc += "<listbox page_size = '10' title = 'Select' cancel = '@end'>";
 304: 	_desc += "<button title='"+_nick+"' keyword='@use001' />";
 305: 	_desc += "</listbox>";
 306: 	player.ShowTalkMessage(me, _desc);
 307: 	string _select = player.SelectInTalk();
 308: 	if (_select == "@end"){return;}
 309: 	string _kindstr = _select.Right(3);
 310: 	int _kindid = _kindstr.GetInteger();
 311: 	if (_kindid < 1 || _kindid > 1){return;}
 312: 	
 313: 	_desc = "";
 314: 	_desc += "制作 "+_nick+"<br/>";
 315: 	if (_level < 10){_desc += "升级裁缝可降低制作材料需求数量<br/>";}
 316: 	_desc += "需要物品:<br/>";
 317: 	_desc += _itemnick1 + " ×"+ToString(_needitemcount1)+"　(背包数量: "+ToString(_hascount1)+")<br/>";
 318: 	_desc += _itemnick2 + " ×"+ToString(_needitemcount2)+"　(背包数量: "+ToString(_hascount2)+")<br/>";
 319: 	_desc += "<button title='制作1次' keyword='@use001' />";
 320: 	_desc += "<button title='制作2次' keyword='@use002' />";
 321: 	_desc += "<button title='制作5次' keyword='@use005' />";
 322: 	_desc += "<button title='制作10次' keyword='@use010' />";
 323: 	_desc += "<button title='Close' keyword='@close' />";
 324: 	if (_iskorea > 0)
 325: 	{
 326: 		_desc = "";
 327: 		_desc += "제작 "+_nick+"<br/>";
 328: 		if (_level < 10){_desc += "재봉사를 업그레이드하면 제작 재료 수요량을 줄일 수 있다<br/>";}
 329: 		_desc += "필요한 물품:<br/>";
 330: 		_desc += _itemnick1 + " ×"+ToString(_needitemcount1)+"　(가방 수량: "+ToString(_hascount1)+")<br/>";
 331: 		_desc += _itemnick2 + " ×"+ToString(_needitemcount2)+"　(가방 수량: "+ToString(_hascount2)+")<br/>";
 332: 		_desc += "<button title='1회 만들기' keyword='@use001' />";
 333: 		_desc += "<button title='2번 만들기' keyword='@use002' />";
 334: 		_desc += "<button title='5회 만들기' keyword='@use005' />";
 335: 		_desc += "<button title='10회 만들기' keyword='@use010' />";
 336: 		_desc += "<button title='Close' keyword='@close' />";
 337: 	}
 338: 	player.ShowTalkMessage(me, _desc);
 339: 	_select = player.SelectInTalk();
 340: 	if (_select == "@close"){return;}
 341: 	_kindstr = _select.Right(3);
 342: 	_kindid = _kindstr.GetInteger();
 343: 	if (_kindid < 1 || _kindid > 10){return;}
 344: 	
 345: 	int _usecount1 = _kindid * _needitemcount1;
 346: 	int _usecount2 = _kindid * _needitemcount2;
 347: 	_temp1 = "物质不足";if (_iskorea > 0){_temp1 = "물질 부족";}
 348: 	if (player.GetItemNoWithClassId(_needitemid1) < _usecount1){player.EndTalk(me, _temp1);return;}
 349: 	if (player.GetItemNoWithClassId(_needitemid1) < _usecount2){player.EndTalk(me, _temp1);return;}
 350: 	
 351: 	player.RemoveItemCls(_needitemid1, _usecount1);
 352: 	player.RemoveItemCls(_needitemid2, _usecount2);
 353: 	
 354: 	player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);
 355: 	
 356: 	player.EndTalk(me, "Finish");
 357: }
```

### 改后（74 行）

```cpp
 284: server void OnExchange(character me, character player, dungeon2 _dungeon, int _level, int _iskorea)
 285: {
 286: 	string _temp1;
 287: 	int _useitemid = 40040008;
 288: 	int _needitemid1 = 40040006;
 289: 	int _needitemid2 = 40040007;
 290: 	int _needitemcount1 = 50 - _level * 2;
 291: 	int _needitemcount2 = 50 - _level * 2;
 292: 	int _hascount1 = player.GetItemNoWithClassId(_needitemid1);
 293: 	int _hascount2 = player.GetItemNoWithClassId(_needitemid2);
 294: 	
 295: 	string _nick = GetItemClass(_useitemid).GetLocalName();
 296: 	string _itemnick1 = GetItemClass(_needitemid1).GetLocalName();
 297: 	string _itemnick2 = GetItemClass(_needitemid2).GetLocalName();
 298: 	
 299: 	_temp1 = "请选择制作种类";if (_iskorea > 0){_temp1 = "제작 종류를 선택해주세요.";}
 300: 	string _desc;
 301: 	_desc = "";
 302: 	_desc += _temp1+"<br/>";
 303: 	_desc += "<listbox page_size = '10' title = 'Select' cancel = '@end'>";
 304: 	_desc += "<button title='"+_nick+"' keyword='@use001' />";
 305: 	_desc += "</listbox>";
 306: 	player.ShowTalkMessage(me, _desc);
 307: 	string _select = player.SelectInTalk();
 308: 	if (_select == "@end"){return;}
 309: 	string _kindstr = _select.Right(3);
 310: 	int _kindid = _kindstr.GetInteger();
 311: 	if (_kindid < 1 || _kindid > 1){return;}
 312: 	
 313: 	_desc = "";
 314: 	_desc += "制作 "+_nick+"<br/>";
 315: 	if (_level < 10){_desc += "升级裁缝可降低制作材料需求数量<br/>";}
 316: 	_desc += "需要物品:<br/>";
 317: 	_desc += _itemnick1 + " ×"+ToString(_needitemcount1)+"　(背包数量: "+ToString(_hascount1)+")<br/>";
 318: 	_desc += _itemnick2 + " ×"+ToString(_needitemcount2)+"　(背包数量: "+ToString(_hascount2)+")<br/>";
 319: 	_desc += "<button title='制作1次' keyword='@use001' />";
 320: 	_desc += "<button title='制作2次' keyword='@use002' />";
 321: 	_desc += "<button title='制作5次' keyword='@use005' />";
 322: 	_desc += "<button title='制作10次' keyword='@use010' />";
 323: 	_desc += "<button title='Close' keyword='@close' />";
 324: 	if (_iskorea > 0)
 325: 	{
 326: 		_desc = "";
 327: 		_desc += "제작 "+_nick+"<br/>";
 328: 		if (_level < 10){_desc += "재봉사를 업그레이드하면 제작 재료 수요량을 줄일 수 있다<br/>";}
 329: 		_desc += "필요한 물품:<br/>";
 330: 		_desc += _itemnick1 + " ×"+ToString(_needitemcount1)+"　(가방 수량: "+ToString(_hascount1)+")<br/>";
 331: 		_desc += _itemnick2 + " ×"+ToString(_needitemcount2)+"　(가방 수량: "+ToString(_hascount2)+")<br/>";
 332: 		_desc += "<button title='1회 만들기' keyword='@use001' />";
 333: 		_desc += "<button title='2번 만들기' keyword='@use002' />";
 334: 		_desc += "<button title='5회 만들기' keyword='@use005' />";
 335: 		_desc += "<button title='10회 만들기' keyword='@use010' />";
 336: 		_desc += "<button title='Close' keyword='@close' />";
 337: 	}
 338: 	player.ShowTalkMessage(me, _desc);
 339: 	_select = player.SelectInTalk();
 340: 	if (_select == "@close"){return;}
 341: 	_kindstr = _select.Right(3);
 342: 	_kindid = _kindstr.GetInteger();
 343: 	if (_kindid < 1 || _kindid > 10){return;}
 344: 	
 345: 	int _usecount1 = _kindid * _needitemcount1;
 346: 	int _usecount2 = _kindid * _needitemcount2;
 347: 	_temp1 = "物质不足";if (_iskorea > 0){_temp1 = "물질 부족";}
 348: 	if (player.GetItemNoWithClassId(_needitemid1) < _usecount1){player.EndTalk(me, _temp1);return;}
 349: 	if (player.GetItemNoWithClassId(_needitemid2) < _usecount2){player.EndTalk(me, _temp1);return;}
 350: 	
 351: 	player.RemoveItemCls(_needitemid1, _usecount1);
 352: 	player.RemoveItemCls(_needitemid2, _usecount2);
 353: 	
 354: 	player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);
 355: 	
 356: 	player.EndTalk(me, "Finish");
 357: }
```

