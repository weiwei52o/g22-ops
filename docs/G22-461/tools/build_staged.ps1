# G22-461 候选修复包生成器（只读生产 + 写入本交付目录 payload/）
# 读取生产 .mint / FieldQuestServer.xml -> 应用定点行替换 -> 写出到 07_Deploy\G22-461\payload\
# 生产目录零写入。每个补丁在替换前对旧行做锚点断言，不匹配即抛错中止。
$ErrorActionPreference = 'Stop'
$Prod = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1'
$Out  = 'D:\G22_CENTER\07_Deploy\G22-461\payload'

function Read-TextFile([string]$path) {
    $b = [IO.File]::ReadAllBytes($path)
    if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) {
        return @{ Text = [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2); Enc = 'utf16le' }
    }
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
        return @{ Text = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3); Enc = 'utf8bom' }
    }
    throw "no BOM: $path"
}
function Write-TextFile([string]$path, [string]$text, [string]$enc) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    if ($enc -eq 'utf16le') { $bytes = [byte[]](@(0xFF,0xFE) + [Text.Encoding]::Unicode.GetBytes($text)) }
    elseif ($enc -eq 'utf8bom') { $bytes = [byte[]](@(0xEF,0xBB,0xBF) + [Text.Encoding]::UTF8.GetBytes($text)) }
    else { throw "bad enc $enc" }
    [IO.File]::WriteAllBytes($path, $bytes)
}

function Apply-Ops([string]$text, [object[]]$ops) {
    $nl = "`r`n"
    if (([regex]::Matches($text, "(?<!`r)`n")).Count -gt 0) { throw "mixed/LF newline not expected" }
    $lines = $text -split "`r`n"
    foreach ($op in ($ops | Sort-Object -Property Start -Descending)) {
        foreach ($k in $op.Anchors.Keys) {
            $idx = [int]$k - 1
            if ($idx -lt 0 -or $idx -ge $lines.Length) { throw "anchor line out of range $k" }
            if ($lines[$idx].Trim() -ne $op.Anchors[$k]) {
                throw "anchor mismatch at line $k : expected [$($op.Anchors[$k])] got [$($lines[$idx].Trim())]"
            }
        }
        $newLines = [string[]]$op.New
        $out = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $op.Start - 1; $i++) { $out.Add($lines[$i]) }
        foreach ($n in $newLines) { $out.Add($n) }
        for ($i = $op.End; $i -lt $lines.Length; $i++) { $out.Add($lines[$i]) }
        $lines = $out.ToArray()
    }
    return ($lines -join $nl)
}
function Braces([string]$t) { return @{ L = ([regex]::Matches($t, '\{')).Count; R = ([regex]::Matches($t, '\}')).Count } }

$patches = @(
    @{
        Rel = 'data\script\Zhengzong\itemnpc\peelspecial.mint'
        Ops = @(
            @{ Start = 103; End = 105
               Anchors = @{ 103 = 'player.RemoveItemCls(50002006, 1);'; 104 = ''; 105 = 'item _item = player.AddItemEx("id:40101007", true);' }
               New = @(
'	item _item = player.AddItemEx("id:40101007", true);',
'	if (_item.IsNull()){player.EndTalk(me, "背包已满");return 1;}',
'	player.RemoveItemCls(50002006, 1);'
               ) }
        )
    },
    @{
        Rel = 'data\script\Zhengzong\castlenpc\tailormgr.mint'
        Ops = @(
            @{ Start = 348; End = 355
               Anchors = @{ 348 = 'if (player.GetItemNoWithClassId(_needitemid1) < _usecount1){player.EndTalk(me, _temp1);return;}'; 349 = 'if (player.GetItemNoWithClassId(_needitemid1) < _usecount2){player.EndTalk(me, _temp1);return;}'; 351 = 'player.RemoveItemCls(_needitemid1, _usecount1);'; 352 = 'player.RemoveItemCls(_needitemid2, _usecount2);'; 354 = 'player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);' }
               New = @(
'	if (player.GetItemNoWithClassId(_needitemid1) < _usecount1){player.EndTalk(me, _temp1);return;}',
'	if (player.GetItemNoWithClassId(_needitemid2) < _usecount2){player.EndTalk(me, _temp1);return;}',
'	',
'	item _outitem = player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);',
'	if (_outitem.IsNull()){player.EndTalk(me, "背包已满");return;}',
'	player.RemoveItemCls(_needitemid1, _usecount1);',
'	player.RemoveItemCls(_needitemid2, _usecount2);',
'	'
               ) }
        )
    },
    @{
        Rel = 'data\script\Zhengzong\jinjienpc.mint'
        Ops = @(
            @{ Start = 647; End = 648
               Anchors = @{ 647 = 'player.RemoveItemCls(_needitemid, _needcount);'; 648 = 'player.AddItemEx("id:"+ToString(_tarid), true);' }
               New = @(
'	item _relicitem = player.AddItemEx("id:"+ToString(_tarid), true);',
'	if (_relicitem.IsNull()){player.EndTalk(me, "背包已满");return;}',
'	player.RemoveItemCls(_needitemid, _needcount);'
               ) },
            @{ Start = 540; End = 556
               Anchors = @{ 540 = 'player.RemoveItemCls(_needitemid, _needcount);'; 542 = '_temp1 = "请拿好";if (_iskorea > 0){_temp1 = "받으세요";}'; 543 = 'if (_hascount1 > 0 && _hascount1 + _hascount2 < 5)'; 553 = 'player.AddItemEx("id:"+ToString(_tarid), true);'; 556 = '}' }
               New = @(
'	_temp1 = "请拿好";if (_iskorea > 0){_temp1 = "받으세요";}',
'	if (_hascount1 > 0 && _hascount1 + _hascount2 < 5)',
'	{',
'		item _stoneitem = player.AddItemEx("id:"+ToString(_stoneid), true);',
'		if (_stoneitem.IsNull()){player.EndTalk(me, "背包已满");return;}',
'		player.RemoveItemCls(_needitemid, _needcount);',
'		player.EndTalk(me, _temp1);',
'		return;',
'	}',
'	int _extraid = 0;',
'	if(_useid == 0 && player.IsGiant() && player.GetItemNoWithClassId(10020105) < 1){_extraid = 10020105;}',
'	else if(_useid == 2 && player.GetItemNoWithClassId(10020106) < 1){_extraid = 10020106;}',
'	else if(_useid == 3 && player.GetItemNoWithClassId(10020105) < 1){_extraid = 10020105;}',
'	else if(_useid == 5 && player.GetItemNoWithClassId(10020105) < 1){_extraid = 10020105;}',
'	bool _extraok = true;',
'	if (_extraid > 0)',
'	{',
'		item _extraitem = player.AddItemEx("id:"+ToString(_extraid), true);',
'		if (_extraitem.IsNull()){_extraok = false;}',
'	}',
'	item _weaponitem = player.AddItemEx("id:"+ToString(_tarid), true);',
'	if (_weaponitem.IsNull())',
'	{',
'		if (_extraok && _extraid > 0){player.RemoveItemCls(_extraid, 1);}',
'		player.EndTalk(me, "背包已满");',
'		return;',
'	}',
'	player.RemoveItemCls(_needitemid, _needcount);',
'	player.EndTalk(me, _temp1);',
'	return;',
'	',
'}'
               ) }
        )
    },
    @{
        Rel = 'data\script\dungeon2\comTotem.mint'
        Ops = @(
            @{ Start = 510; End = 510
               Anchors = @{ 510 = 'item _item = player.AddItemEx("id:"+ToString(_itemid), true);' }
               New = @(
'	item _item = player.AddItemEx("id:"+ToString(_itemid), true);',
'	if (_item.IsNull()){return;}'
               ) },
            @{ Start = 466; End = 471
               Anchors = @{ 466 = 'if (player.GetItemNoWithClassId(_tarid) < 1)'; 468 = 'onCreateTotem(player, _tarid);'; 469 = 'player.RemoveItemCls(_itemid, 1);'; 471 = '}' }
               New = @(
'	if (player.GetItemNoWithClassId(_tarid) < 1)',
'	{',
'		onCreateTotem(player, _tarid);',
'		if (player.GetItemNoWithClassId(_tarid) < 1){player.ShowCaptionEx("背包已满", "region", 5000, 0);return;}',
'		player.RemoveItemCls(_itemid, 1);',
'		return;',
'	}'
               ) },
            @{ Start = 494; End = 504
               Anchors = @{ 494 = 'if (_grade + _hascount > 9)'; 497 = 'player.AddItemEx("id:40000043 count:100", true);'; 498 = 'player.RemoveItemCls(_itemid, 1);'; 503 = 'player.AddItemEx("id:"+ToString(_needitemid), true);'; 504 = 'player.RemoveItemCls(_itemid, 1);' }
               New = @(
'	if (_grade + _hascount > 9)',
'	{',
'		item _crystal = player.AddItemEx("id:40000043 count:100", true);',
'		if (_crystal.IsNull()){player.ShowCaptionEx("背包已满", "region", 5000, 0);return;}',
'		player.ShowCaptionEx(_tarnick+_temp1, "region", 5000, 0);',
'		player.RemoveItemCls(_itemid, 1);',
'		return;',
'	}',
'	_temp1 = "已存在, 转化为赐福之书, 可以对圣物进行赐福升级";if (_iskorea > 0){_temp1 = "이미 소지중인 성물입니다, 사복의 서로 전환합니다, 성물에 사복 승급 가능";}',
'	item _newtotem = player.AddItemEx("id:"+ToString(_needitemid), true);',
'	if (_newtotem.IsNull()){player.ShowCaptionEx("背包已满", "region", 5000, 0);return;}',
'	player.ShowCaptionEx(_tarnick+_temp1, "region", 5000, 0);',
'	player.RemoveItemCls(_itemid, 1);'
               ) }
        )
    },
    @{
        Rel = 'data\script\Event\Skill\Skill50063.mint'
        Ops = @(
            @{ Start = 65; End = 88
               Anchors = @{ 65 = 'if(invitor.SetBondingTarget(target) &&'; 66 = 'target.SetBondingInvitor(invitor))'; 71 = 'invitor.RemoveItemCls(52162);'; 73 = 'item invitorItem, targetItem;'; 74 = 'invitorItem = invitor.AddItemEx(`id:52163`, true);'; 75 = 'targetItem = target.AddItemEx(`id:52164`, true);'; 85 = 'return;'; 88 = '}' }
               New = @(
'		item invitorItem, targetItem;',
'		invitorItem = invitor.AddItemEx(`id:52163`, true);',
'		targetItem = target.AddItemEx(`id:52164`, true);',
'		if (!invitorItem.IsNull() && !targetItem.IsNull())',
'		{',
'			if(invitor.SetBondingTarget(target) &&',
'				target.SetBondingInvitor(invitor))',
'			{',
'				if(invitor.SetBondingEvent(`ExpLinkCharacterEvent`) &&',
'					target.SetBondingEvent(`ExpLinkCharacterEvent`))',
'				{',
'					invitor.RemoveItemCls(52162);',
'',
'					invitorItem.SetExtraDesc(`<color=3>` + "링크 캐릭터 : " + targetName + `</color>`);',
'					targetItem.SetExtraDesc(`<color=3>` + "링크 캐릭터 : " + invitorName + `</color>`);',
'',
'					invitor.InventorySynchItem(invitorItem);',
'					target.InventorySynchItem(targetItem);',
'',
'					invitor.ShowMessageView("{0}{와} 경험치 링크가 생성되었습니다."<<targetName);',
'					target.ShowMessageView("{0}{와} 경험치 링크가 생성되었습니다."<<invitorName);',
'					return;',
'				}',
'			}',
'			// 링크 형성 실패 시 생성된 펜던트 회수',
'			invitor.RemoveItemCls(52163, 1);',
'			target.RemoveItemCls(52164, 1);',
'		}',
'	}'
               ) }
        )
    },
    @{
        Rel = 'data\script\Zhengzong\duanzaoshi.mint'
        Ops = @(
            @{ Start = 219; End = 236
               Anchors = @{ 219 = 'player.RemoveItemCls(_needitemid, _needcoin);'; 220 = 'int _idx,_random,_useitemid;'; 222 = 'for (_idx=0; _idx<_usetimes; _idx++)'; 225 = 'if (_random > _needrate){player.RemoveItemCls(_gemid2, 1);continue;}'; 232 = 'player.AddItemEx("id:"+ToString(_useitemid), true);'; 235 = 'PlayerAddGem(player, _kind1, _level2);'; 236 = '}' }
               New = @(
'	int _idx,_random,_useitemid;',
'	int _needrate = _userate * 10000;',
'	for (_idx=0; _idx<_usetimes; _idx++)',
'	{',
'		_random = Random(1000000);',
'		if (_random > _needrate)',
'		{',
'			player.RemoveItemCls(_needitemid, _needcount);',
'			player.RemoveItemCls(_gemid2, 1);',
'			continue;',
'		}',
'		if (_userate > 99)',
'		{',
'			_useitemid = _gemid1 + 1;',
'			item _gemout = player.AddItemEx("id:"+ToString(_useitemid), true);',
'			if (_gemout.IsNull()){player.ShowTalkMessage(me, "背包已满，强化已停止");break;}',
'			player.RemoveItemCls(_needitemid, _needcount);',
'			player.RemoveItemCls(_gemid1, 1);',
'			player.RemoveItemCls(_gemid2, 1);',
'			continue;',
'		}',
'		if (PlayerAddGem(player, _kind1, _level2) < 1)',
'		{',
'			player.ShowTalkMessage(me, "背包已满，强化已停止");',
'			break;',
'		}',
'		player.RemoveItemCls(_needitemid, _needcount);',
'		player.RemoveItemCls(_gemid1, 1);',
'		player.RemoveItemCls(_gemid2, 1);',
'	}'
               ) },
            @{ Start = 241; End = 260
               Anchors = @{ 241 = 'server void PlayerAddGem(character player, int _kind, int _level)'; 250 = 'if (_value1 < 1){return;}'; 258 = 'int _itemid = 40050000 + _kind * 1000 + _value2;'; 259 = 'player.AddItemEx("id:"+ToString(_itemid), true);'; 260 = '}' }
               New = @(
'server int PlayerAddGem(character player, int _kind, int _level)',
'{',
'	//40050001 ~ 40050095;',
'	//40051001 ~ 40051140;',
'	//40052001 ~ 40052065;',
'	int _value1 = 0;',
'	if (_kind == 0){_value1 = 95 / 5;}',
'	if (_kind == 1){_value1 = 140 / 5;}',
'	if (_kind == 2){_value1 = 65 / 5;}',
'	if (_value1 < 1){return 0;}',
'	int _index = Random(_value1);',
'	int _value2 = _index * 5 + _level + 1;',
'	if (_kind == 1)',
'	{',
'		if (_value2 < 6){_value2 = _value2 + 5;}//屏蔽重击',
'		if (_value2 > 20 && _value2 < 31){_value2 = _value2 + 10;}//屏蔽穿心',
'	}',
'	int _itemid = 40050000 + _kind * 1000 + _value2;',
'	item _newgem = player.AddItemEx("id:"+ToString(_itemid), true);',
'	if (_newgem.IsNull()){return 0;}',
'	return 1;',
'}'
               ) },
            @{ Start = 780; End = 786
               Anchors = @{ 780 = 'player.RemoveItemCls(_needitem, _needcount);'; 782 = 'int _tarid = (_itemid / 10) * 10 + _level + 1;'; 786 = 'item _item = player.AddItemEx(_itemstring, true);' }
               New = @(
'	int _tarid = (_itemid / 10) * 10 + _level + 1;',
'	string _itemstring = "id:"+ToString(_tarid);',
'	if (_prefixid > 0){_itemstring += " prefix:" + ToString(_prefixid);}',
'	if (_suffixid > 0){_itemstring += " suffix:" + ToString(_suffixid);}',
'	item _item = player.AddItemEx(_itemstring, true);',
'	if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}',
'	player.RemoveItemCls(_needitem, _needcount);'
               ) },
            @{ Start = 916; End = 928
               Anchors = @{ 916 = 'player.RemoveItemCls(_needitem1, _needcount);'; 917 = 'player.RemoveItemCls(_needitem2, _needcount);'; 918 = 'player.RemoveItemCls(_needitem3, _needcount3);'; 920 = 'int _tarid = (_itemid / 10) * 10 + _level + 1;'; 924 = 'item _item = player.AddItemEx(_itemstring, true);'; 926 = '_item.SetString(`MKNAME`, charName);'; 927 = '_item.SetU16(`MKSLV`, 24);' }
               New = @(
'	int _tarid = (_itemid / 10) * 10 + _level + 1;',
'	string _itemstring = "id:"+ToString(_tarid);',
'	if (_prefixid > 0){_itemstring += " prefix:" + ToString(_prefixid);}',
'	if (_suffixid > 0){_itemstring += " suffix:" + ToString(_suffixid);}',
'	item _item = player.AddItemEx(_itemstring, true);',
'	if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}',
'	player.RemoveItemCls(_needitem1, _needcount);',
'	player.RemoveItemCls(_needitem2, _needcount);',
'	player.RemoveItemCls(_needitem3, _needcount3);',
'	string charName = player.GetDisplayName();',
'	_item.SetString(`MKNAME`, charName);',
'	_item.SetU16(`MKSLV`, 24);'
               ) },
            @{ Start = 1229; End = 1236
               Anchors = @{ 1229 = 'player.RemoveItemCls(_needitem1, _needcount);'; 1230 = 'player.RemoveItemCls(_needitem2, _needcount);'; 1231 = 'player.RemoveItemCls(_needitem3, _needcount);'; 1232 = 'player.RemoveItemCls(_needitem4, _needcount4);'; 1234 = 'player.AddItemEx("id:"+ToString(_itemid), true);'; 1236 = 'player.ShowTalkMessage(me, "Finish");' }
               New = @(
'	item _item = player.AddItemEx("id:"+ToString(_itemid), true);',
'	if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}',
'	player.RemoveItemCls(_needitem1, _needcount);',
'	player.RemoveItemCls(_needitem2, _needcount);',
'	player.RemoveItemCls(_needitem3, _needcount);',
'	player.RemoveItemCls(_needitem4, _needcount4);',
'	',
'	player.ShowTalkMessage(me, "Finish");'
               ) },
            @{ Start = 1440; End = 1456
               Anchors = @{ 1440 = 'player.RemoveItemCls(_needitem1, _needcount1);'; 1441 = 'player.RemoveItemCls(_needitem2, _needcount2);'; 1442 = 'player.RemoveItemCls(_needitem3, _needcount3);'; 1444 = '//释放'; 1455 = 'item _item = player.AddItemEx(_itemstring, true);'; 1456 = 'string charName = player.GetDisplayName();' }
               New = @(
'	//释放',
'	int _suffixid = _baseitem.GetSuffix();',
'	int _prefixid = _baseitem.GetPrefix();',
'	//圣火',
'	int _enup = -1;int _hofi = -1;',
'	_baseitem.GetData("ENUP", _enup);',
'	_baseitem.GetData("HOFI", _hofi);',
'	',
'	string _itemstring = "id:"+ToString(_itemid);',
'	if (_prefixid > 0){_itemstring += " prefix:" + ToString(_prefixid);}',
'	if (_suffixid > 0){_itemstring += " suffix:" + ToString(_suffixid);}',
'	item _item = player.AddItemEx(_itemstring, true);',
'	if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}',
'	player.RemoveItemCls(_needitem1, _needcount1);',
'	player.RemoveItemCls(_needitem2, _needcount2);',
'	player.RemoveItemCls(_needitem3, _needcount3);',
'	string charName = player.GetDisplayName();'
               ) },
            @{ Start = 1565; End = 1570
               Anchors = @{ 1565 = 'player.RemoveItemCls(_needitem1, _needcount);'; 1566 = 'player.RemoveItemCls(_needitem2, _needcount);'; 1567 = 'player.RemoveItemCls(_needitem3, _needcount);'; 1568 = 'player.RemoveItemCls(_needitem4, _needcount4);'; 1570 = 'player.AddItemEx("id:"+ToString(_itemid), true);' }
               New = @(
'	item _item = player.AddItemEx("id:"+ToString(_itemid), true);',
'	if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}',
'	player.RemoveItemCls(_needitem1, _needcount);',
'	player.RemoveItemCls(_needitem2, _needcount);',
'	player.RemoveItemCls(_needitem3, _needcount);',
'	player.RemoveItemCls(_needitem4, _needcount4);'
               ) },
            @{ Start = 1611; End = 1620
               Anchors = @{ 1611 = '// Remove the required items'; 1612 = 'player.RemoveItemCls(itemId, requiredAmount);'; 1615 = 'item craftedItem = player.AddItemEx("id:" + ToString(resultId), true);'; 1619 = 'craftedItem.SetString(`MKNAME`, characterName);'; 1620 = 'craftedItem.SetU16(`MKSLV`, 24);' }
               New = @(
'        // Add the crafted item to the player''s inventory',
'        item craftedItem = player.AddItemEx("id:" + ToString(resultId), true);',
'        if (craftedItem.IsNull()) {',
'            player.ShowTalkMessage(me, "背包已满");',
'            return 0;',
'        }',
'        ',
'        // Remove the required items',
'        player.RemoveItemCls(itemId, requiredAmount);',
'        ',
'        // Set crafted item attributes (example)',
'        string characterName = player.GetDisplayName();',
'        craftedItem.SetString(`MKNAME`, characterName);',
'        craftedItem.SetU16(`MKSLV`, 24);'
               ) },
            @{ Start = 1785; End = 1800
               Anchors = @{ 1785 = '// Remove required items'; 1786 = 'player.RemoveItemCls(requiredItem1, requiredItemCount);'; 1787 = 'player.RemoveItemCls(requiredItem2, requiredItemCount);'; 1788 = 'player.RemoveItemCls(requiredItem3, requiredItem3Count);'; 1797 = 'item craftedItem = player.AddItemEx("id:" + ToString(craftedItemId), true);'; 1800 = 'craftedItem.SetU16(`MKSLV`, 24);' }
               New = @(
'		// Item creation logic',
'		int craftedItemId = 10010001 + selectedKindId * 10;',
'		if (selectedKindId > 9) {',
'			craftedItemId = 10010101 + selectedKindId - 10;',
'		}',
'',
'		// Add crafted item to player inventory',
'		item craftedItem = player.AddItemEx("id:" + ToString(craftedItemId), true);',
'		if (craftedItem.IsNull()) {',
'			player.ShowTalkMessage(me, "背包已满");',
'			return 1;',
'		}',
'',
'		// Remove required items',
'		player.RemoveItemCls(requiredItem1, requiredItemCount);',
'		player.RemoveItemCls(requiredItem2, requiredItemCount);',
'		player.RemoveItemCls(requiredItem3, requiredItem3Count);',
'',
'		string characterName = player.GetDisplayName();',
'		craftedItem.SetString(`MKNAME`, characterName);',
'		craftedItem.SetU16(`MKSLV`, 24);'
               ) }
        )
    }
)

$rows = @()
foreach ($p in $patches) {
    $src = Join-Path $Prod $p.Rel
    $r = Read-TextFile $src
    $orig = $r.Text
    $new = Apply-Ops $orig $p.Ops
    if ($new -eq $orig) { throw "no change $($p.Rel)" }
    $du = Braces $orig; $dn = Braces $new
    if ($du.L -ne $du.R) { Write-Warning "orig braces unbalanced for $($p.Rel): $($du.L)/$($du.R)" }
    if ($dn.L -ne $dn.R) { throw "staged braces unbalanced $($p.Rel): $($dn.L)/$($dn.R)" }
    $outPath = Join-Path $Out $p.Rel
    Write-TextFile $outPath $new $r.Enc
    $q = Read-TextFile $outPath
    if ($q.Text -ne $new -and $q.Text -ne ($new + '')) { throw "roundtrip mismatch $($p.Rel)" }
    $rows += [pscustomobject]@{
        Rel = $p.Rel; Enc = $r.Enc
        OrigBytes = (Get-Item -LiteralPath $src).Length
        NewBytes  = (Get-Item -LiteralPath $outPath).Length
        OrigSHA256 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
        NewSHA256  = (Get-FileHash -LiteralPath $outPath -Algorithm SHA256).Hash
        OrigBrace = "$($du.L)/$($du.R)"; NewBrace = "$($dn.L)/$($dn.R)"
    }
}
# FieldQuestServer.xml (UTF-16LE BOM, LF newlines)
$fqRel = 'data\db\FieldQuestServer.xml'
$fqSrc = Join-Path $Prod $fqRel
$fb = [IO.File]::ReadAllBytes($fqSrc)
$fqText = [Text.Encoding]::Unicode.GetString($fb, 2, $fb.Length - 2)
foreach ($needle in 'Sequence="Raid_Fianna_seq1.mint;"','Sequence="Raid_Gemini_seq1.mint;"') {
    $c = ([regex]::Matches($fqText, [regex]::Escape($needle))).Count
    if ($c -ne 1) { throw "FieldQuestServer expected 1 occurrence of $needle, got $c" }
    $fqText = $fqText.Replace($needle, $needle.TrimEnd(';"') + '"')
}
# XML well-formed check
try { $xml = [xml]$fqText } catch { throw "FieldQuestServer staged XML parse failed: $_" }
$z1 = ($xml.SelectNodes('//QuestZone') | Where-Object { $_.Sequence -match 'Raid_Fianna' }).Sequence
$z2 = ($xml.SelectNodes('//QuestZone') | Where-Object { $_.Sequence -match 'Raid_Gemini' }).Sequence
if ($z1 -ne 'Raid_Fianna_seq1.mint' -or $z2 -ne 'Raid_Gemini_seq1.mint') { throw "FieldQuestServer verify failed: $z1 / $z2" }
$fqOut = Join-Path $Out $fqRel
if (-not (Test-Path -LiteralPath (Split-Path -Parent $fqOut))) { New-Item -ItemType Directory -Force -Path (Split-Path -Parent $fqOut) | Out-Null }
[IO.File]::WriteAllBytes($fqOut, [byte[]](@(0xFF,0xFE) + [Text.Encoding]::Unicode.GetBytes($fqText)))
$rows += [pscustomobject]@{
    Rel = $fqRel; Enc = 'utf16le(lf)'
    OrigBytes = $fb.Length; NewBytes = (Get-Item -LiteralPath $fqOut).Length
    OrigSHA256 = (Get-FileHash -LiteralPath $fqSrc -Algorithm SHA256).Hash
    NewSHA256  = (Get-FileHash -LiteralPath $fqOut -Algorithm SHA256).Hash
    OrigBrace = '-'; NewBrace = '-'
}
$rows | ForEach-Object { "{0}`t{1}`t{2}->{3}`t{4}`t{5}" -f $_.Rel,$_.Enc,$_.OrigBytes,$_.NewBytes,$_.OrigSHA256,$_.NewSHA256 }
$rows | Export-Csv -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-461\payload\BUILD_SUMMARY.csv' -NoTypeInformation -Encoding UTF8