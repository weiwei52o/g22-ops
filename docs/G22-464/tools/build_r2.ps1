# G22-464 build_revision_candidates (v2)
# 只读生产原件，另建 candidate_r2；不覆盖 G22-463 候选件
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out  = 'D:\G22_CENTER\07_Deploy\G22-464'

function ReadTextFile([string]$p, [string]$enc) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($enc -eq 'utf8') {
    $t = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3)
  } else {
    $t = [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2)
  }
  return @{ bytes = $b; text = $t; enc = $enc }
}

function WriteTextFile([string]$p, [string]$text, [string]$enc) {
  if ($enc -eq 'utf8') { $bom = [byte[]](0xEF,0xBB,0xBF); $payload = [Text.Encoding]::UTF8.GetBytes($text) }
  else { $bom = [byte[]](0xFF,0xFE); $payload = [Text.Encoding]::Unicode.GetBytes($text) }
  $all = New-Object byte[] ($bom.Length + $payload.Length)
  [Array]::Copy($bom, 0, $all, 0, $bom.Length)
  [Array]::Copy($payload, 0, $all, $bom.Length, $payload.Length)
  [IO.File]::WriteAllBytes($p, $all)
}

function NormalizeCrlf([string]$s) { return (($s -replace "`r`n", "`n") -replace "`n", "`r`n") }

function FindFunctionSpan([string]$text, [string]$startMark) {
  $i = $text.IndexOf($startMark)
  if ($i -lt 0) { throw "start mark not found: $startMark" }
  $j = $text.IndexOf('{', $i)
  $depth = 0; $end = -1
  for ($k = $j; $k -lt $text.Length; $k++) {
    $ch = $text[$k]
    if ($ch -eq '{') { $depth++ }
    elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $end = $k; break } }
  }
  if ($end -lt 0) { throw "unbalanced braces for $startMark" }
  return @{ start = $i; end = $end + 1 }
}

# ============================ comReward.mint ============================
$crSrcPath = "$prod\GameServer64_ch1\data\script\dungeon2\comReward.mint"
$cr = ReadTextFile $crSrcPath 'utf8'
$spanCR = FindFunctionSpan $cr.text 'server void RewardMessage'

$crNew = @'
server void RewardMessage(character _player, int _needcount, int _keyid)
{
<TAB>int _iskorea = 0;if (_player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}
<TAB>string _temp1,_temp2;
<TAB>//已持有钥匙：显式删除 1 把旧钥匙，再建 1 把带锁钥匙；建失败则按原样补回旧钥匙
<TAB>if (_player.GetItemNoWithClassId(_keyid) > 0)
<TAB>{
<TAB><TAB>int _oldremoved = _player.RemoveItemCls(_keyid, 1);
<TAB><TAB>if (_oldremoved > 0)
<TAB><TAB>{
<TAB><TAB><TAB>item _newkey = _player.AddItemEx("id:"+ToString(_keyid)+" lock:chest", false);
<TAB><TAB><TAB>if (_newkey.IsNull())
<TAB><TAB><TAB>{
<TAB><TAB><TAB><TAB>//删除已释放 2x2 空位，同尺寸补回应可容纳；补回结果单独核对，不再对钥匙做二次删改
<TAB><TAB><TAB><TAB>item _oldback = _player.AddItemEx("id:"+ToString(_keyid), false);
<TAB><TAB><TAB><TAB>_temp1 = "背包已满\n无法转换钥匙";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n열쇠를 변환할 수 없습니다";}
<TAB><TAB><TAB><TAB>if (_oldback.IsNull())
<TAB><TAB><TAB><TAB>{
<TAB><TAB><TAB><TAB><TAB>_temp1 = "背包已满\n无法转换钥匙，请联系GM";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n열쇠 변환 실패";}
<TAB><TAB><TAB><TAB>}
<TAB><TAB><TAB><TAB>_player.ShowCaptionEx(_temp1, "region", 9000, 0);
<TAB><TAB><TAB><TAB>return;
<TAB><TAB><TAB>}
<TAB><TAB>}
<TAB>}
<TAB>
<TAB>_temp1 = "星辰矿石不足\n无法铸造钥匙";if (_iskorea > 0){_temp1 = "성신 광석 부족\n열쇠를 주조할 수 없습니다";}
<TAB>//钥匙材料不足
<TAB>if (_player.GetItemNoWithClassId(40000041) < _needcount)
<TAB>{
<TAB><TAB>_player.ShowCaptionEx(_temp1, "region", 9000, 0);
<TAB><TAB>return;
<TAB>}
<TAB>//先建钥匙：空位不足时在建钥匙阶段失败，不消耗矿石
<TAB>item _castkey = _player.AddItemEx("id:"+ToString(_keyid)+" lock:chest", false);
<TAB>if (_castkey.IsNull())
<TAB>{
<TAB><TAB>_temp1 = "背包已满\n无法铸造钥匙";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n열쇠를 주조할 수 없습니다";}
<TAB><TAB>_player.ShowCaptionEx(_temp1, "region", 9000, 0);
<TAB><TAB>return;
<TAB>}
<TAB>//扣矿石：显式数量，并按返回值核对实扣数
<TAB>int _removed = _player.RemoveItemCls(40000041, _needcount);
<TAB>if (_removed < _needcount)
<TAB>{
<TAB><TAB>//实扣不足：先回收本次新建的 1 把钥匙（释放 2x2 空位），再按差额补回矿石
<TAB><TAB>int _keyremoved = _player.RemoveItemCls(_keyid, 1);
<TAB><TAB>if (_keyremoved > 0)
<TAB><TAB>{
<TAB><TAB><TAB>int _short = _needcount - _removed;
<TAB><TAB><TAB>if (_short > 0){item _oreback = _player.AddItemEx("id:40000041 count:"+ToString(_short), false);}
<TAB><TAB><TAB>_temp1 = "背包已满\n铸造失败，材料已退回";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n주조 실패, 재료 반환";}
<TAB><TAB><TAB>_player.ShowCaptionEx(_temp1, "region", 9000, 0);
<TAB><TAB><TAB>return;
<TAB><TAB>}
<TAB><TAB>//钥匙回收失败：保留已扣材料对应的钥匙，不再补矿，避免"既给钥匙又退矿"
<TAB><TAB>_temp1 = "背包已满\n铸造异常，请重试";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n주조 오류";}
<TAB><TAB>_player.ShowCaptionEx(_temp1, "region", 9000, 0);
<TAB><TAB>return;
<TAB>}
<TAB>_temp1 = "已消耗";if (_iskorea > 0){_temp1 = "소모됨";}
<TAB>_temp2 = "星辰矿石铸造钥匙";if (_iskorea > 0){_temp2 = "성신 광석 주조 열쇠";}
<TAB>_player.ShowCaptionEx(_temp1+ToString(_needcount)+_temp2, "region", 9000, 0);
}
'@
$crNew = (NormalizeCrlf $crNew.Replace('<TAB>', "`t"))
WriteTextFile "$out\candidate_r2\ch1\comReward.mint" ($cr.text.Substring(0, $spanCR.start) + $crNew + $cr.text.Substring($spanCR.end)) 'utf8'

# ============================ prop_event.mint ============================
$peSrcPath = "$prod\GameServer64_ch1\data\script\Event\prop_event.mint"
$pe = ReadTextFile $peSrcPath 'utf16'
$text = $pe.text

$delBlock = @'
<TAB><TAB>// 아이템 삭제：显式数量并按返回值核对实扣数；扣不足则把已扣的签补回，不发放奖励
<TAB><TAB>int _removed = me.RemoveItemCls(_itemClassId, __N__);
<TAB><TAB>if (_removed < __N__)
<TAB><TAB>{
<TAB><TAB><TAB>if (_removed > 0){me.AddItemEx("id:"+ToString(_itemClassId)+" count:"+ToString(_removed), false);}
<TAB><TAB><TAB>me.ShowCaption(["event.prop_event.299"]);
<TAB><TAB><TAB>return;
<TAB><TAB>}
'@
$delBlock = NormalizeCrlf $delBlock.Replace('<TAB>', "`t")

$deletePattern = '(?m)^[ \t]*// 아이템을 삭제한다\.\r\n[ \t]*me\.RemoveItemCls\(_itemClassId, (?<cnt>\d+)\);'
$deleteEval = {
  param($m)
  $n = $m.Groups['cnt'].Value
  return $delBlock.Replace('__N__', $n)
}
$text = [regex]::Replace($text, $deletePattern, [Text.RegularExpressions.MatchEvaluator]$deleteEval)
$delCount = ([regex]::Matches($text, 'int _removed = me\.RemoveItemCls\(_itemClassId, ')).Count

$giftBlock = @'
<TAB><TAB>// 선물 지급：发放失败时按 __N__ 张签原数补回（删签释放的同尺寸空位足以容纳补回）
<TAB><TAB>item _gift = me.AddItemEx(`id:`+giftId+` count:`+ToString(count)+` rewardview:true`, true);
<TAB><TAB>if (_gift.IsNull())
<TAB><TAB>{
<TAB><TAB><TAB>me.AddItemEx("id:"+ToString(_itemClassId)+" count:__N__", false);
<TAB><TAB><TAB>me.ShowCaption(["event.prop_event.299"]);
<TAB><TAB><TAB>return;
<TAB><TAB>}
'@
$giftBlock = NormalizeCrlf $giftBlock.Replace('<TAB>', "`t")

$giftPattern = '(?m)^[ \t]*me\.DoStript\(`additemex\(id:`\+giftId\+` count:`\+ToString\(count\)\+` rewardview:true\)`\);'
$counts = @(30, 15, 30)
$gi = 0
$giftEval = {
  param($m)
  $script:gi++
  $n = $script:counts[$script:gi - 1]
  return $script:giftBlock.Replace('__N__', $n)
}
$script:gi = 0
$text = [regex]::Replace($text, $giftPattern, [Text.RegularExpressions.MatchEvaluator]$giftEval)
$g1 = $script:gi

$b4Pattern = '(?m)^[ \t]*me\.RcvItemWithRewardView\(me, giftId\);'
$b4Block = @'
<TAB><TAB>// 선물 지급：发放失败时按 50 张签原数补回
<TAB><TAB>item _gift = me.AddItemEx("id:"+ToString(giftId)+" count:1 rewardview:true", true);
<TAB><TAB>if (_gift.IsNull())
<TAB><TAB>{
<TAB><TAB><TAB>me.AddItemEx("id:"+ToString(_itemClassId)+" count:50", false);
<TAB><TAB><TAB>me.ShowCaption(["event.prop_event.299"]);
<TAB><TAB><TAB>return;
<TAB><TAB>}
'@
$b4Block = NormalizeCrlf $b4Block.Replace('<TAB>', "`t")
$b4 = ([regex]::Matches($text, $b4Pattern)).Count
$text = $text -replace $b4Pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) return $b4Block }

WriteTextFile "$out\candidate_r2\ch1\prop_event.mint" $text 'utf16'

Copy-Item -LiteralPath "$out\candidate_r2\ch1\comReward.mint" -Destination "$out\candidate_r2\house\comReward.mint" -Force
Copy-Item -LiteralPath "$out\candidate_r2\ch1\prop_event.mint" -Destination "$out\candidate_r2\house\prop_event.mint" -Force

Write-Host ("delete blocks=$delCount  DoStript gift blocks=$g1  RcvItem block=$b4")
Write-Host '--- hashes ---'
Get-ChildItem -LiteralPath "$out\candidate_r2" -Recurse -File | Get-FileHash -Algorithm SHA256 | ForEach-Object { Write-Host ($_.Hash + ' ' + $_.Path.Replace($out,'')) }
