扫描 .mint 文件数=8608（ch1 data\script 全量，含子目录；正则 (?<![\w.])API\s*\( 计数）

| API | 调用数 | 被赋值接收(=
|---|---|---|---|
| AddItemEx | 8971 | 3266 | 1590 |
| AddItemWithEffect | 446 | 14 | 403 |
| AddItem | 28588 | 2098 | 938 |
| DoStript | 21202 | 3028 | 3852 |
| RcvItemWithRewardView | 160 | 9 | 82 |
| RcvItem | 1033 | 306 | 137 |
| RemoveItemCls | 4898 | 896 | 879 |

rewardview：DoStript 命令串内=14564；AddItemEx 参数内=22
  样本: item50100039.mint :: player.AddItemEx("id:40000040 count:1 rewardview:true", true);     // 格瑞德尼鉴定工具     player.AddItemEx("id:85567 count:300 rewardview:true", true);     // 高级鉴定工具     player.AddItemEx("id:85566 cou
  样本: item50100041.mint :: player.AddItemEx("id:50100943 count:10 rewardview:true", true);     // 高级结尾DIY释放卷10个     player.AddItemEx("id:50100944 count:10 rewardview:true", true);     // UR鉴定工具     player.AddItemEx("id:4
  样本: item96242.mint :: player.AddItemEx(`id:63252 rewardview:true`, true);	// 엘리트 통행증 - 파르홀론의 유령 	player.AddItemEx(`id:63251 rewardview:true`, true);	// 엘리트 통행증 - 또 다른 연금술사들 	player.AddItemEx(`id:63250 rewardview:true`

AddItemEx + lock: 先例=3
  puzzle_HalloweenBossEvent.mint :: {	 						cChar.AddItemEx(`id:70028 lock:chest`, false);	// 열쇠 2개 지급 					} 					else if(waveNumber == 4) // 마지막까지 완료 					{	 						cChar.AddItemEx(`id:
  puzzle_HalloweenBossEvent.mint :: {	 						cChar.AddItemEx(`id:70028 lock:chest`, false);	// 열쇠 2개 지급 						cChar.AddItemEx(`id:70028 lock:chest`, false); // 열쇠 3개 지급 					}					  				}
  puzzle_HalloweenBossEvent.mint :: 2개 지급 						cChar.AddItemEx(`id:70028 lock:chest`, false); // 열쇠 3개 지급 					}					  				}  				for (j = 0; j < boxNum;  j++) 				{ 					if(j < 9)

===== 赋值接收样本 =====
  [AddItemEx] Race191730.mint :: dex); 					item newItem; 					newItem = _idAttacker.AddItemEx(itemString, true);  					bool announce_all = IsRandomItemNeedToAnnounceAllChannel(randomSetId,
  [AddItemEx] Race191731.mint :: dex); 					item newItem; 					newItem = _idAttacker.AddItemEx(itemString, true);  					bool announce_all = IsRandomItemNeedToAnnounceAllChannel(randomSetId,
  [AddItemEx] Race191732.mint :: dex); 					item newItem; 					newItem = _idAttacker.AddItemEx(itemString, true);  					bool announce_all = IsRandomItemNeedToAnnounceAllChannel(randomSetId,
  [AddItemWithEffect] 712000_UCD_AlbanTrainingCenter.mint :: 색 주화 * 10 					 					if(_invokerRGID == cChar.GetRegionId()) // 방안에 있는 친구들에게만 열쇠 지급... 으어 복잡하다! 					{ 						cChar.AddItemWithEffect(`id:70028 lock:chest`);
  [AddItemWithEffect] 714001_GD1_Balor.mint :: etValue(j); 				if( _OnCreateDgPlayer == cPlayer) 				{ 					////////////////////////////////////////////////////////////////////////////////////////////////
  [AddItemWithEffect] 714002_GD1_SevenNightmares.mint :: etValue(j); 				if( _OnCreateDgPlayer == cPlayer) 				{ 					////////////////////////////////////////////////////////////////////////////////////////////////
  [AddItem] TirCho_Alby_Dungeon_Tutorial_2010_Malcolm.mint :: && player.GetItemNoWithClassId(63257)==0 		)	// 통행증이 없다 	{ 		player.AddItem(63257); 	} }
  [AddItem] TirCho_Alby_Dungeon_Tutorial_2010_rescuekid.mint :: && (player.GetItemNoWithClassId(63256)==0) 	) 	{ 		player.AddItem(63256); 	} }
  [AddItem] TirCho_Alby_Dungeon_Tutorial_Malcolm.mint :: && (player.GetItemNoWithClassId(63181)==0)	// 통행증이 없다 	) 	{ 		player.AddItem(63181); 	} }
  [DoStript] Race191979.mint :: ========================================= 미션 별 처리 시작  			// 생명력 포션이 하나도 없다면 한 뭉씩 채워준다. 			if (!_Attacker.GetItemNoWithClassId(51127) > 0) 			{ 				_Attacke
  [DoStript] Race191980.mint :: ========================================= 미션 별 처리 시작  			// 생명력 포션이 하나도 없다면 한 뭉씩 채워준다. 			if (!_Attacker.GetItemNoWithClassId(51127) > 0) 			{ 				_Attacke
  [DoStript] season1episode0.mint :: } 			} 		} 		else if (startType==2) 		{ 			//player.DoStript(`additemex(id:91747 rewardview:true)`);		// 드라마 1화 스페셜 상자 		} 	} }  ////////////////
  [RcvItemWithRewardView] testserver_setting.mint :: if(me.GetItemNoWithClassId(63227) == 0)	me.RcvItemWithRewardView(me, 63227); 			} 		}  		//G12S2 신스킬 지급 		if(!me.IsGiant() && IsFeatureEnable(`gfG12S2
  [RcvItemWithRewardView] eavan.mint :: == `japan` || GetLocale().LowerCase() == `taiwan`) 						{ 						   player.RcvItemWithRewardView(me,91349);	// 고대의 하급 보물 상자 준다. 						   player.RcvItemWithR
  [RcvItemWithRewardView] voight.mint :: Figure = false; 		} 		else if (reply == `@Map_voight`) 		{ 			player.RcvItemWithRewardView(me, 91107); //지도 주기 			player.AddGameQuest(601001, 0); //카라젝에게 보
  [RcvItem] ego_female_blunt.mint :: } 		else //G3 정령의 눈물 		if (keyword == `ego_eyedrop`) 		{ 			if(!CommentByDesire(player,message)) 			{ 			//DoneDeed(8) 				if(player.IsEnableDeed(8))
  [RcvItem] ego_female_bow.mint :: } 		else //G3 정령의 눈물 		if (keyword == `ego_eyedrop`) 		{ 			if(!CommentByDesire(player,message)) 			{ 			//DoneDeed(8) 				if(player.IsEnableDeed(8))
  [RcvItem] ego_female_cylinder.mint :: } 		else //G3 정령의 눈물 		if (keyword == `ego_eyedrop`) 		{ 			if(!CommentByDesire(player,message)) 			{ 			//DoneDeed(8) 				if(player.IsEnableDeed(8))
  [RemoveItemCls] 2006001Perish.mint :: _player.GetItemNoWithClassId(40101005) != _useday) 		{ 			_player.RemoveItemCls(40101005); 			_player.AddItemEx("id:40101005 count:"+ToString(_useday), false
  [RemoveItemCls] 720010_CombatContest.mint :: //  1차전만 빼고 입장 통행증 제거. 	if(missionID!=720010) 	{ 		if(_player.GetItemNoWithClassId(63553) > 0) {	_player.RemoveItemCls(63553);		} 		if(_player.GetItemNoWi
  [RemoveItemCls] 730108_EventCastle.mint :: if (me.GetItemNoWithClassId(chestkey) >= 1) 			{ 				// 여기에서 열쇠를 없애고 아이템을 준다. 				if (me.RemoveItemCls(chestkey, 1) == 1) 				{ 					ProcessItemDrop(_ches
