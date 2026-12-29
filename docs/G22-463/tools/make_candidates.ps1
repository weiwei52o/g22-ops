# G22-463 make_candidates.ps1
# 只在 D:\G22_CENTER\07_Deploy\G22-463\candidate 下生成候选文件；生产文件只读。
# 行级最小改动 + 编码/BOM/换行保持 + 函数外字节完全一致校验。
param(
  [string]$Prod = 'D:\G22_CENTER\01_Server\Production',
  [string]$Task = 'D:\G22_CENTER\07_Deploy\G22-463'
)
$ErrorActionPreference = 'Stop'
$TAB = [string][char]9
$IND1 = $TAB
$IND2 = $TAB + $TAB
$IND3 = $TAB + $TAB + $TAB
$CRLF = [string][char]13 + [string][char]10

function Read-TextEx($path) {
  $b = [IO.File]::ReadAllBytes($path)
  $bom = ''
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $bom = 'UTF8BOM'; $enc = [Text.UTF8Encoding]::new($false); $off = 3 }
  elseif ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $bom = 'UTF16LE'; $enc = [Text.UnicodeEncoding]::new($false, $false); $off = 2 }
  else { throw "unsupported BOM: $path" }
  $text = $enc.GetString($b, $off, $b.Length - $off)
  return [pscustomobject]@{ Bytes = $b; Bom = $bom; Enc = $enc; Off = $off; Text = $text }
}

function Write-TextEx($obj, $text, $dst) {
  $body = $obj.Enc.GetBytes($text)
  $prefix = if ($obj.Bom -eq 'UTF8BOM') { [byte[]](0xEF,0xBB,0xBF) } else { [byte[]](0xFF,0xFE) }
  $all = New-Object byte[] ($prefix.Length + $body.Length)
  [Array]::Copy($prefix, 0, $all, 0, $prefix.Length)
  [Array]::Copy($body, 0, $all, $prefix.Length, $body.Length)
  [IO.File]::WriteAllBytes($dst, $all)
}

# ---------- comReward.mint::RewardMessage ----------
function PatchRewardMessage([string]$text) {
  $f0 = $text.IndexOf('server void RewardMessage')
  $f1 = $text.IndexOf('server void AddSaodangData')
  if ($f0 -lt 0 -or $f1 -le $f0) { throw 'RewardMessage region not found' }
  $region = $text.Substring($f0, $f1 - $f0)
  $lines = $region.Split([string[]]@($CRLF), [StringSplitOptions]::None)
  $out = New-Object System.Collections.Generic.List[string]
  $stat = @{ AddInit = 0; DelInit = 0; Branch1 = 0; Branch2 = 0 }
  $i = 0
  while ($i -lt $lines.Count) {
    $l = $lines[$i]
    # 1) 函数体开头插入 _iskorea/_temp 初始化
    if ($l -eq 'server void RewardMessage(character _player, int _needcount, int _keyid)') {
      $out.Add($l); $out.Add('{')
      $out.Add($IND1 + 'int _iskorea = 0;if (_player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}')
      $out.Add($IND1 + 'string _temp1,_temp2;')
      $stat.AddInit = 1
      $i += 2   # 跳过原 '{' 行
      continue
    }
    # 2) 删除原来的两行初始化
    if ($l -eq ($IND1 + 'int _iskorea = 0;if (_player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}')) { $stat.DelInit++; $i++; continue }
    if ($l -eq ($IND1 + 'string _temp1,_temp2;')) { $stat.DelInit++; $i++; continue }
    # 3) 分支①：删旧钥匙 + void 加新钥匙 → 删旧 + AddItemEx 判空 + 失败补回
    if ($l -eq ($IND2 + '_player.RemoveItemCls(_keyid);') -and $i + 1 -lt $lines.Count -and $lines[$i+1] -eq ($IND2 + '_player.AddItemWithEffect("id:"+ToString(_keyid)+" lock:chest");')) {
      $out.Add($IND2 + '_player.RemoveItemCls(_keyid);')
      $out.Add($IND2 + 'item _newkey = _player.AddItemEx("id:"+ToString(_keyid)+" lock:chest", false);')
      $out.Add($IND2 + 'if (_newkey.IsNull())')
      $out.Add($IND2 + '{')
      $out.Add($IND3 + '//原钥匙已删除：立即补回不加锁的原钥匙，避免丢道具（补回后若仍失败，行为等同改动前）')
      $out.Add($IND3 + '_player.AddItemEx("id:"+ToString(_keyid), false);')
      $out.Add($IND3 + '_temp1 = "背包已满\n无法转换钥匙";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n열쇠를 변환할 수 없습니다";}')
      $out.Add($IND3 + '_player.ShowCaptionEx(_temp1, "region", 9000, 0);')
      $out.Add($IND3 + 'return;')
      $out.Add($IND2 + '}')
      $stat.Branch1++
      $i += 2
      continue
    }
    # 4) 分支②：扣材料 + void 加钥匙 → AddItemEx 判空 + 扣材料 + 实扣不足回收
    if ($l -eq ($IND1 + '_player.RemoveItemCls(40000041, _needcount);') -and $i + 1 -lt $lines.Count -and $lines[$i+1] -eq ($IND1 + '_player.AddItemWithEffect("id:"+ToString(_keyid)+" lock:chest");')) {
      $out.Add($IND1 + 'item _castkey = _player.AddItemEx("id:"+ToString(_keyid)+" lock:chest", false);')
      $out.Add($IND1 + 'if (_castkey.IsNull())')
      $out.Add($IND1 + '{')
      $out.Add($IND2 + '_temp1 = "背包已满\n无法铸造钥匙";if (_iskorea > 0){_temp1 = "가방이 가득 찼습니다\n열쇠를 주조할 수 없습니다";}')
      $out.Add($IND2 + '_player.ShowCaptionEx(_temp1, "region", 9000, 0);')
      $out.Add($IND2 + 'return;')
      $out.Add($IND1 + '}')
      $out.Add($IND1 + 'int _removed = _player.RemoveItemCls(40000041, _needcount);')
      $out.Add($IND1 + 'if (_removed < _needcount)')
      $out.Add($IND1 + '{')
      $out.Add($IND2 + '//材料实扣不足（并发/异常）：回收刚创建的钥匙，保证"不扣材料不给钥匙"')
      $out.Add($IND2 + '_player.RemoveItemCls(_keyid);')
      $out.Add($IND2 + 'return;')
      $out.Add($IND1 + '}')
      $stat.Branch2++
      $i += 2
      continue
    }
    $out.Add($l)
    $i++
  }
  $newRegion = ($out -join $CRLF)
  $newText = $text.Substring(0, $f0) + $newRegion + $text.Substring($f1)
  return [pscustomobject]@{ Text = $newText; Stat = $stat; Start = $f0; End = $f1; OldRegion = $region; NewRegion = $newRegion }
}

# ---------- prop_event.mint::OnExchangeWishToGift ----------
function PatchWishToGift([string]$text) {
  $f0 = $text.IndexOf('server void OnExchangeWishToGift')
  $f1 = $text.IndexOf('server void OnPutItemCherryTree')
  if ($f0 -lt 0 -or $f1 -le $f0) { throw 'OnExchangeWishToGift region not found' }
  $region = $text.Substring($f0, $f1 - $f0)
  $lines = $region.Split([string[]]@($CRLF), [StringSplitOptions]::None)
  $out = New-Object System.Collections.Generic.List[string]
  $stat = @{ Removals = 0; GiftBlocks = 0; Branch4 = 0; CommentMoved = 0 }
  $pendingN = ''
  $i = 0
  while ($i -lt $lines.Count) {
    $l = $lines[$i]
    $tl = $l.Trim()
    if ($tl -eq '// 아이템을 삭제한다.') {
      # 原"删除道具"注释随扣签语句下移，避免注释与代码错位
      $out.Add($IND2 + '// 아이템 삭제는 아래에서 선물 지급 성공 후에 처리한다.')
      $stat.CommentMoved++
      $i++
      continue
    }
    if ($tl -match '^me\.RemoveItemCls\(_itemClassId,\s*(\d+)\);$') {
      $pendingN = $Matches[1]
      $stat.Removals++
      # 同时删掉紧随其后的注释行 "// 아이템을 삭제한다."（保留空行与原注释顺序无影响，此处仅删除删除语句本身）
      $i++
      continue
    }
    if ($tl.StartsWith('me.DoStript')) {
      if ($pendingN -eq '') { throw 'gift block without pending removal count' }
      $out.Add($IND2 + 'item _gift = me.AddItemEx(`id:`+giftId+` count:`+ToString(count)+` rewardview:true`, true);')
      $out.Add($IND2 + 'if (_gift.IsNull())')
      $out.Add($IND2 + '{')
      $out.Add($IND3 + 'me.ShowCaption(["event.prop_event.299"]);')
      $out.Add($IND3 + 'return;')
      $out.Add($IND2 + '}')
      $out.Add($IND2 + 'me.RemoveItemCls(_itemClassId, ' + $pendingN + ');')
      $stat.GiftBlocks++
      $pendingN = ''
      $i++
      continue
    }
    if ($tl -eq 'me.RcvItemWithRewardView(me, giftId);') {
      if ($pendingN -eq '') { throw 'branch4 without pending removal count' }
      $out.Add($IND2 + 'item _gift = me.AddItemEx(`id:`+ToString(giftId)+` count:1 rewardview:true`, true);')
      $out.Add($IND2 + 'if (_gift.IsNull())')
      $out.Add($IND2 + '{')
      $out.Add($IND3 + 'me.ShowCaption(["event.prop_event.299"]);')
      $out.Add($IND3 + 'return;')
      $out.Add($IND2 + '}')
      $out.Add($IND2 + 'me.RemoveItemCls(_itemClassId, ' + $pendingN + ');')
      $stat.Branch4++
      $pendingN = ''
      $i++
      continue
    }
    $out.Add($l)
    $i++
  }
  $newRegion = ($out -join $CRLF)
  $newText = $text.Substring(0, $f0) + $newRegion + $text.Substring($f1)
  return [pscustomobject]@{ Text = $newText; Stat = $stat; Start = $f0; End = $f1; OldRegion = $region; NewRegion = $newRegion }
}

$jobs = @(
  @{ Name = 'comReward.mint';        Rel = 'data\script\dungeon2\comReward.mint';        Kind = 'comReward' },
  @{ Name = 'prop_event.mint';       Rel = 'data\script\Event\prop_event.mint';           Kind = 'prop_event' }
)
$rows = New-Object System.Collections.Generic.List[object]
foreach ($srv in @('GameServer64_ch1','GameServer64_house')) {
  foreach ($j in $jobs) {
    $src = Join-Path (Join-Path $Prod $srv) $j.Rel
    $obj = Read-TextEx $src
    if ($j.Kind -eq 'comReward') { $r = PatchRewardMessage $obj.Text } else { $r = PatchWishToGift $obj.Text }
    # 约束：函数外字节完全一致
    $prefixSame = ($obj.Text.Substring(0, $r.Start) -ceq $r.Text.Substring(0, $r.Start))
    $oldTail = $obj.Text.Substring($r.End)
    $newTail = $r.Text.Substring($r.Start + $r.NewRegion.Length)
    $suffixSame = ($oldTail -ceq $newTail)
    if (-not ($prefixSame -and $suffixSame)) { throw "outside-region bytes changed: $src" }
    # 约束：目标 API 全部替换
    $leftAddEffect = ([regex]::Matches($r.NewRegion, 'AddItemWithEffect')).Count
    $leftDoStript = ([regex]::Matches($r.NewRegion, 'DoStript')).Count
    $leftRcv = ([regex]::Matches($r.NewRegion, 'RcvItemWithRewardView')).Count
    $dstDir = Join-Path $Task ('candidate\' + $srv.Replace('GameServer64_',''))
    New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
    $dst = Join-Path $dstDir $j.Name
    Write-TextEx $obj $r.Text $dst
    # 回滚件
    $rbDir = Join-Path $Task ('rollback\' + $srv.Replace('GameServer64_',''))
    New-Item -ItemType Directory -Path $rbDir -Force | Out-Null
    $rb = Join-Path $rbDir $j.Name
    [IO.File]::WriteAllBytes($rb, $obj.Bytes)
    $nb = [IO.File]::ReadAllBytes($dst)
    $rows.Add([pscustomobject]@{
      Server = $srv; File = $j.Name; Rel = $j.Rel
      OrigBytes = $obj.Bytes.Length; NewBytes = $nb.Length
      OrigSHA256 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
      NewSHA256  = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
      Bom = $obj.Bom; Encoding = $obj.Enc.WebName
      Replacements = (($r.Stat.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ';')
      LeftAddItemWithEffect = $leftAddEffect; LeftDoStript = $leftDoStript; LeftRcvItemWithRewardView = $leftRcv
      PrefixSame = $prefixSame; SuffixSame = $suffixSame
      RollbackSHA256 = (Get-FileHash -LiteralPath $rb -Algorithm SHA256).Hash
    })
  }
}
$rows | Format-Table -AutoSize | Out-String -Width 300
$rows | Export-Csv -LiteralPath (Join-Path $Task 'evidence\CANDIDATE_BUILD_STATS.csv') -NoTypeInformation -Encoding UTF8





