# G22-461 只读校验：候选件完整性 + 修复点静态断言 + 生产现役状态
param([string]$PayloadDir = 'D:\G22_CENTER\07_Deploy\G22-461\payload')
$ErrorActionPreference = 'Stop'
$ProdRoot = 'D:\G22_CENTER\01_Server\Production'
$Summary = Import-Csv -LiteralPath (Join-Path $PayloadDir 'BUILD_SUMMARY.csv')
$pass = 0; $fail = 0; $lines = New-Object System.Collections.Generic.List[string]
function Assert($cond, $name) {
    if ($cond) { $script:pass++; $script:lines.Add("PASS  $name") }
    else { $script:fail++; $script:lines.Add("FAIL  $name") }
}
function Dec([string]$p) {
    $b = [IO.File]::ReadAllBytes($p)
    if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
    if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
    throw "no BOM $p"
}
$T = @{}
foreach ($row in $Summary) {
    $sp = Join-Path $PayloadDir $row.Rel
    $hp = (Get-FileHash -LiteralPath $sp -Algorithm SHA256).Hash
    $op = Join-Path $ProdRoot ("GameServer64_ch1\" + $row.Rel)
    $hp0 = (Get-FileHash -LiteralPath $op -Algorithm SHA256).Hash
    Assert ($hp -eq $row.NewSHA256) "payload hash = registered  $($row.Rel)"
    Assert ((Get-Item -LiteralPath $sp).Length -eq [int64]$row.NewBytes) "payload size = registered  $($row.Rel)"
    Assert ($hp0 -eq $row.OrigSHA256) "production ch1 hash = pre-change baseline  $($row.Rel)"
    $T[$row.Rel] = Dec $sp
}
$peel = $T['data\script\Zhengzong\itemnpc\peelspecial.mint']
$i1 = $peel.IndexOf('item _item = player.AddItemEx("id:40101007", true);')
$i2 = $peel.IndexOf('if (_item.IsNull()){player.EndTalk(me, "背包已满");return 1;}')
$i3 = $peel.IndexOf('player.RemoveItemCls(50002006, 1);')
Assert ($i1 -ge 0 -and $i2 -gt $i1 -and $i3 -gt $i2) 'peelspecial: AddItemEx -> IsNull guard -> RemoveItemCls(50002006)'

$tail = $T['data\script\Zhengzong\castlenpc\tailormgr.mint']
Assert ($tail.Contains('if (player.GetItemNoWithClassId(_needitemid2) < _usecount2){player.EndTalk(me, _temp1);return;}')) 'tailormgr: L349 material check fixed to _needitemid2'
$t1 = $tail.IndexOf('item _outitem = player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);')
$t2 = $tail.IndexOf('if (_outitem.IsNull()){player.EndTalk(me, "背包已满");return;}')
$t3 = $tail.IndexOf('player.RemoveItemCls(_needitemid1, _usecount1);')
Assert ($t1 -ge 0 -and $t2 -gt $t1 -and $t3 -gt $t2) 'tailormgr: AddItemEx -> IsNull guard -> RemoveItemCls'

$jin = $T['data\script\Zhengzong\jinjienpc.mint']
$j1 = $jin.IndexOf('item _relicitem = player.AddItemEx("id:"+ToString(_tarid), true);')
$j2 = $jin.IndexOf('if (_relicitem.IsNull()){player.EndTalk(me, "背包已满");return;}')
$j3 = $jin.IndexOf('player.RemoveItemCls(_needitemid, _needcount);', $j2)
Assert ($j1 -ge 0 -and $j2 -gt $j1 -and $j3 -gt $j2) 'jinjienpc OnRelic: AddItemEx -> IsNull guard -> RemoveItemCls'
Assert ($jin.Contains('int _extraid = 0;') -and $jin.Contains('bool _extraok = true;') -and $jin.Contains('if (_extraok && _extraid > 0){player.RemoveItemCls(_extraid, 1);}')) 'jinjienpc OnWeapon: extra item rollback logic present'
Assert (-not $jin.Contains("`tplayer.RemoveItemCls(_needitemid, _needcount);`r`n`r`n`t_temp1 = `"请拿好`"")) 'jinjienpc OnWeapon: old unconditional pre-deduction removed'
Assert ($jin.Contains('item _stoneitem = player.AddItemEx("id:"+ToString(_stoneid), true);')) 'jinjienpc OnWeapon: stone branch AddItemEx guarded'

$tot = $T['data\script\dungeon2\comTotem.mint']
Assert ($tot.Contains("item _item = player.AddItemEx(`"id:`"+ToString(_itemid), true);`r`n`tif (_item.IsNull()){return;}")) 'comTotem onCreateTotem: IsNull guard'
Assert ($tot.Contains('if (player.GetItemNoWithClassId(_tarid) < 1){player.ShowCaptionEx("背包已满", "region", 5000, 0);return;}')) 'comTotem onOpenBox: verify created totem before box removal'
Assert ($tot.Contains('item _crystal = player.AddItemEx("id:40000043 count:100", true);')) 'comTotem onOpenBox: crystal branch guarded'
Assert ($tot.Contains('item _newtotem = player.AddItemEx("id:"+ToString(_needitemid), true);')) 'comTotem onOpenBox: duplicate-convert branch guarded'

$sk = $T['data\script\Event\Skill\Skill50063.mint']
$s1 = $sk.IndexOf('invitorItem = invitor.AddItemEx(`id:52163`, true);')
$s2 = $sk.IndexOf('if (!invitorItem.IsNull() && !targetItem.IsNull())')
$s3 = $sk.IndexOf('invitor.RemoveItemCls(52162);')
Assert ($s1 -ge 0 -and $s2 -gt $s1 -and $s3 -gt $s2) 'Skill50063: pendant AddItemEx -> IsNull guard -> RemoveItemCls(52162)'
Assert ($sk.Contains('invitor.RemoveItemCls(52163, 1);') -and $sk.Contains('target.RemoveItemCls(52164, 1);')) 'Skill50063: rollback on bonding failure present'

$du = $T['data\script\Zhengzong\duanzaoshi.mint']
Assert (-not $du.Contains('player.RemoveItemCls(_needitemid, _needcoin);')) 'duanzaoshi ComposeGem: upfront coin deduction removed'
Assert ($du.Contains('if (PlayerAddGem(player, _kind1, _level2) < 1)') -and $du.Contains('item _gemout = player.AddItemEx("id:"+ToString(_useitemid), true);')) 'duanzaoshi ComposeGem: per-iteration create-then-deduct'
Assert ($du.Contains('server int PlayerAddGem(character player, int _kind, int _level)') -and $du.Contains('if (_newgem.IsNull()){return 0;}')) 'duanzaoshi PlayerAddGem: returns success/failure with null check'
Assert (([regex]::Matches($du, [regex]::Escape('if (_item.IsNull()){player.ShowTalkMessage(me, "背包已满");return 1;}'))).Count -eq 5) 'duanzaoshi 5 mint-item guards present (OnPomie/OnDuohe/ForgeAcc/ForgeArmor51/ForgeArmor41)'
Assert (([regex]::Matches($du, [regex]::Escape('item _item = player.AddItemEx("id:"+ToString(_itemid), true);'))).Count -eq 2) 'duanzaoshi ForgeAccKnight/ForgeArmor41 create-before-deduct (2)'
Assert (([regex]::Matches($du, [regex]::Escape('if (craftedItem.IsNull()) {'))).Count -eq 2) 'duanzaoshi CraftWeapon/OnWeaponForge guards (2)'
# 逐函数顺序断言：在函数体内，RemoveItemCls 全部位于 AddItemEx 判空之后
foreach ($fn in 'server int OnPomieLevel','server int OnDuoheLevel','server int ForgeAccKnight','server int ForgeArmor51','server int ForgeArmor41') {
    $fs = $du.IndexOf($fn); $fe = $du.IndexOf("`r`n}", $fs)
    $body = $du.Substring($fs, $fe - $fs)
    $a = $body.IndexOf('player.AddItemEx(')
    $g = $body.IndexOf('.IsNull()', $a)
    $rm = $body.IndexOf('player.RemoveItemCls(', $fs - $fs)
    Assert ($a -ge 0 -and $g -gt $a -and $rm -gt $g) "duanzaoshi $fn : AddItemEx -> IsNull -> RemoveItemCls"
}
$fq = $T['data\db\FieldQuestServer.xml']
$xml = [xml]$fq
$zones = $xml.SelectNodes('//QuestZone')
Assert ($zones.Count -eq 21) 'FieldQuestServer: 21 QuestZone parsed'
Assert ($zones[0].Sequence -eq 'Raid_Fianna_seq1.mint' -and $zones[1].Sequence -eq 'Raid_Gemini_seq1.mint') 'FieldQuestServer: zone1/zone2 Sequence without trailing semicolon'
$semi = @($zones | Where-Object { $_.Sequence -and $_.Sequence.EndsWith(';') }).Count
Assert ($semi -eq 0) 'FieldQuestServer: no Sequence with trailing semicolon'
foreach ($rel in $T.Keys) {
    $tx = $T[$rel]
    if ($rel -like '*.mint') { Assert ((([regex]::Matches($tx,'\{')).Count) -eq (([regex]::Matches($tx,'\}')).Count)) "braces balanced  $rel" }
}
$lines.Add("SUMMARY PASS=$pass FAIL=$fail")
$lines | ForEach-Object { Write-Output $_ }
if ($fail -gt 0) { exit 1 } else { exit 0 }
