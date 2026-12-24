param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$Deploy = 'D:\G22_CENTER\07_Deploy\G22-317',
  [switch]$Apply
)
$ErrorActionPreference = 'Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)

$srvRoot = "$Root\01_Server\Production"
$stage = Join-Path $Deploy 'staged'
function Read-MintText([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return @{ text = [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2); enc = 'UTF16LE'; bom = 2 } }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return @{ text = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3); enc = 'UTF8BOM'; bom = 3 } }
  return @{ text = [Text.Encoding]::UTF8.GetString($b); enc = 'UTF8'; bom = 0 }
}
function Write-MintText([string]$p, [string]$text, [string]$enc) {
  $dir = Split-Path -Parent $p
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $body = switch ($enc) {
    'UTF16LE' { [Text.Encoding]::Unicode.GetBytes($text) }
    'UTF8BOM' { [Text.Encoding]::UTF8.GetBytes($text) }
    default { (New-Object System.Text.UTF8Encoding($false)).GetBytes($text) }
  }
  $pre = switch ($enc) { 'UTF16LE' { [byte[]](0xFF, 0xFE) } 'UTF8BOM' { [byte[]](0xEF, 0xBB, 0xBF) } default { [byte[]]@() } }
  $out = New-Object byte[] ($pre.Length + $body.Length)
  [Array]::Copy($pre, 0, $out, 0, $pre.Length)
  [Array]::Copy($body, 0, $out, $pre.Length, $body.Length)
  [IO.File]::WriteAllBytes($p, $out)
}

# ---------- 补丁定义（按原始行号，自下而上应用） ----------
$T = [char]9
$p1new = @(
  ($T + '_temp2 = "背包空间不足, 请整理背包后再领取（委托券未扣除）";if (_iskorea > 0){_temp2 = "인벤토리 공간이 부족합니다. 정리 후 다시 받아주세요. (의뢰권 미차감)";}'),
  ($T + 'item _moneyitem = player.AddItemEx("id:"+ToString(_moneyid)+" count:"+ToString(_moneycount), true);'),
  ($T + 'if (_moneyitem.IsNull())'),
  ($T + '{'),
  ($T + $T + 'player.EndTalk(me, _temp2);'),
  ($T + $T + 'return 0;'),
  ($T + '}'),
  ($T + 'item _markitem = player.AddItemEx("id:40101002", false);'),
  ($T + 'if (_markitem.IsNull())'),
  ($T + '{'),
  ($T + $T + 'player.RemoveItemCls(_moneyid, _moneycount);'),
  ($T + $T + 'player.EndTalk(me, _temp2);'),
  ($T + $T + 'return 0;'),
  ($T + '}'),
  ($T + 'item _stoneitem = player.AddItemEx("id:50100102 count:"+ToString(_stonecount)+" expire:1200", true);'),
  ($T + 'if (_stoneitem.IsNull())'),
  ($T + '{'),
  ($T + $T + 'player.RemoveItemCls(40101002, 1);'),
  ($T + $T + 'player.RemoveItemCls(_moneyid, _moneycount);'),
  ($T + $T + 'player.EndTalk(me, _temp2);'),
  ($T + $T + 'return 0;'),
  ($T + '}'),
  ($T + 'player.RemoveItemCls(40101001);')
)

$p2old = @(
  'int _update = UpdateData(_role, _base);',
  'if (_update < 1){player.EndTalk(me, "Error");return;}',
  '',
  'string _data = "";',
  '_data = "<color=5>活动邀请人:"+_nick;',
  'if (_iskorea > 0){_data = "<color=5>행사 초청인:"+_nick;}',
  '',
  'player.RemoveItemCls(50002014);',
  'item _item = player.AddItemEx("id:50002015", true);',
  '_item.SetExtraDesc(_data);',
  'player.InventorySynchItem(_item);'
)
$p2new = @(
  ($T + 'item _item = player.AddItemEx("id:50002015", true);'),
  ($T + 'if (_item.IsNull())'),
  ($T + '{'),
  ($T + $T + '_temp2 = "背包空间不足, 请整理背包后再参加（萌新凭证未消耗）";if (_iskorea > 0){_temp2 = "인벤토리 공간이 부족합니다. 정리 후 다시 참가해주세요. (새 자격 증명 미소모)";}'),
  ($T + $T + 'player.EndTalk(me, _temp2);'),
  ($T + $T + 'return;'),
  ($T + '}'),
  '',
  ($T + 'int _update = UpdateData(_role, _base);'),
  ($T + 'if (_update < 1)'),
  ($T + '{'),
  ($T + $T + 'player.RemoveItemCls(50002015);'),
  ($T + $T + 'player.EndTalk(me, "Error");'),
  ($T + $T + 'return;'),
  ($T + '}'),
  '',
  ($T + 'string _data = "";'),
  ($T + '_data = "<color=5>活动邀请人:"+_nick;'),
  ($T + 'if (_iskorea > 0){_data = "<color=5>행사 초청인:"+_nick;}'),
  '',
  ($T + 'player.RemoveItemCls(50002014);'),
  ($T + '_item.SetExtraDesc(_data);'),
  ($T + 'player.InventorySynchItem(_item);')
)

$p3body = @(
  ($T + 'int _iskorea = 0;if (player.GetItemNoWithClassId(40101006) > 0){_iskorea = 1;}'),
  ($T + 'string _temp1;'),
  ($T + 'object_list _oldtotemlist = player.GetItemList(30000012);'),
  ($T + 'int _oldtotemsize = _oldtotemlist.GetSize();'),
  ($T + 'int _oldidx;'),
  ($T + 'item _oldtotem;'),
  ($T + 'item _item = player.AddItemEx("id:30000012", true);'),
  ($T + 'if (_item.IsNull())'),
  ($T + '{'),
  ($T + $T + '_temp1 = "背包空间不足, 图腾未变更, 原图腾与属性完整保留";if (_iskorea > 0){_temp1 = "인벤토리 공간이 부족합니다. 토템은 변경되지 않았습니다.";}'),
  ($T + $T + 'player.EndTalk(me, _temp1);'),
  ($T + $T + 'return 0;'),
  ($T + '}'),
  ($T + 'for (_oldidx=0; _oldidx<_oldtotemsize; _oldidx++)'),
  ($T + '{'),
  ($T + $T + '_oldtotem = (item)_oldtotemlist.GetValue(_oldidx);'),
  ($T + $T + 'if (!_oldtotem.IsValid()){continue;}'),
  ($T + $T + 'player.DestroyItem(_oldtotem);'),
  ($T + '}')
)

$files = @(
  @{ rel = 'Zhengzong\questnpc.mint'
     edits = @(
      @{ from = 268; to = 271; expect = @('player.RemoveItemCls(40101001);', 'player.AddItemEx("id:"+ToString(_moneyid)+" count:"+ToString(_moneycount), true);', 'player.AddItemEx("id:40101002", false);', 'player.AddItemEx("id:50100102 count:"+ToString(_stonecount)+" expire:1200", true);'); new = $p1new; tag = 'V-01' }
    )
  },
  @{ rel = 'Zhengzong\itemnpc\invitation.mint'
    edits = @(@{ from = 64; to = 74; expect = $p2old; new = $p2new; tag = 'V-02' })
  },
  @{ rel = 'Zhengzong\itemnpc\effecttool.mint'
    edits = @(
      @{ from = 827; to = 827; expect = @('AddTotem(me, player, _usedata);'); new = @($T + 'if (AddTotem(me, player, _usedata) < 1){return 0;}'); tag = 'V-03-call5' },
      @{ from = 755; to = 755; expect = @('AddTotem(me, player, _usedata);'); new = @($T + 'if (AddTotem(me, player, _usedata) < 1){return 0;}'); tag = 'V-03-call4' },
      @{ from = 447; to = 447; expect = @('player.InventorySynchItem(_item);'); new = @(($T + 'player.InventorySynchItem(_item);'), ($T + 'return 1;')); tag = 'V-03-ret' },
      @{ from = 388; to = 389; expect = @('player.RemoveItemCls(30000012);', 'item _item = player.AddItemEx("id:30000012", true);'); new = $p3body; tag = 'V-03-body' },
      @{ from = 375; to = 375; expect = @('server void AddTotem(character me, character player, string _data)'); new = @($T + 'server int AddTotem(character me, character player, string _data)'); tag = 'V-03-sig' },
      @{ from = 204; to = 204; expect = @('AddTotem(me, player, _usedata);'); new = @($T + 'if (AddTotem(me, player, _usedata) < 1){return 0;}'); tag = 'V-03-call3' },
      @{ from = 137; to = 137; expect = @('AddTotem(me, player, _usedata);'); new = @($T + 'if (AddTotem(me, player, _usedata) < 1){return 0;}'); tag = 'V-03-call2' },
      @{ from = 72;  to = 72;  expect = @('if (_select == `@totem`){AddTotem(me, player, _data);_open = 0;}'); new = @($T + $T + 'if (_select == `@totem`){if (AddTotem(me, player, _data) < 1){return;}_open = 0;}'); tag = 'V-03-call1' }
    )
  }
)

$report = New-Object System.Collections.Generic.List[object]
$spec = New-Object System.Collections.Generic.List[object]
foreach ($f in $files) {
  $src = Join-Path $srvRoot "GameServer64_ch1\data\script\$($f.rel)"
  $r = Read-MintText $src
  $text = $r.text
  $eol = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
  $lines = New-Object System.Collections.Generic.List[string]
  foreach ($l in ($text -split "`r?`n")) { $lines.Add($l) }

  $cap = @{}
  foreach ($e in ($f.edits | Sort-Object { $_.from } -Descending)) {
    # 校验锚点（trim 比较；空串当空行）
    $ok = $true
    for ($k = 0; $k -lt $e.expect.Count; $k++) {
      $idx = $e.from - 1 + $k
      $exp = $e.expect[$k]
      $act = $lines[$idx].Trim()
      if ($exp -eq '') { if ($act -ne '') { $ok = $false; break } }
      elseif ($act -ne $exp) { $ok = $false; break }
    }
    if (-not $ok) { throw ("锚点不匹配: {0} {1} 行{2}  期望[{3}]  实际[{4}]" -f $f.rel, $e.tag, $e.from, $exp, $act) }
    $cap[$e.tag] = @($lines.GetRange($e.from - 1, $e.to - $e.from + 1))
    $lines.RemoveRange($e.from - 1, $e.to - $e.from + 1)
    $lines.InsertRange($e.from - 1, [string[]]$e.new)
  }

  $newText = ($lines -join $eol)
  foreach ($e in $f.edits) {
    if ($newText -notmatch [regex]::Escape(($e.new[-1].Trim()))) { throw ("改后回读失败: {0} {1}" -f $f.rel, $e.tag) }
  }

  $outCh1 = Join-Path $stage "CH1\$($f.rel)"
  $outHouse = Join-Path $stage "HOUSE\$($f.rel)"
  Write-MintText $outCh1 $newText $r.enc
  $hd = Split-Path -Parent $outHouse
  if (-not (Test-Path -LiteralPath $hd)) { New-Item -ItemType Directory -Path $hd -Force | Out-Null }
  Copy-Item -LiteralPath $outCh1 -Destination $outHouse -Force

  $b1 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
  $b2 = (Get-FileHash -LiteralPath $outCh1 -Algorithm SHA256).Hash
  $b3 = (Get-FileHash -LiteralPath $outHouse -Algorithm SHA256).Hash
  if ($b2 -ne $b3) { throw "CH1/HOUSE staged 不一致: $($f.rel)" }
  $ob = [IO.File]::ReadAllBytes($outCh1); $cr = 0; $lf = 0; $step = if ($r.enc -eq 'UTF16LE') { 2 } else { 1 }
  for ($i = 0; $i -lt $ob.Length; $i += $step) {
    if ($ob[$i] -eq 0x0A) { if ($i -ge $step -and $ob[$i - $step] -eq 0x0D) { $cr++ } else { $lf++ } }
  }
  $eolLabel = if ($cr -gt 0 -and $lf -eq 0) { 'CRLF' } elseif ($lf -gt 0 -and $cr -eq 0) { 'LF' } else { "混合(CRLF=$cr,LF=$lf)" }
  $report.Add([pscustomobject]@{
      补丁     = ($f.edits.tag -join ',')
      文件     = $f.rel
      编码     = $r.enc
      换行     = $eolLabel
      改前字节 = (Get-Item -LiteralPath $src).Length
      改后字节 = (Get-Item -LiteralPath $outCh1).Length
      改前行数 = ($text -split "`r?`n").Count
      改后行数 = $lines.Count
      改前SHA  = $b1
      改后SHA  = $b2
      编辑点   = $f.edits.Count
    })
  $spec.Add([pscustomobject]@{
      文件   = $f.rel
      编码   = $r.enc
      换行   = $eolLabel
      改前行 = ($text -split "`r?`n").Count
      改后行 = $lines.Count
      edits  = @($f.edits | Sort-Object { $_.from } | ForEach-Object { [pscustomobject]@{ tag = $_.tag; old = @($cap[$_.tag]); new = @($_.new) } })
    })
}
$spec | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $Deploy 'patchspec.json') -Encoding utf8
$report | Export-Csv -LiteralPath (Join-Path $Deploy 'preview_changes.csv') -NoTypeInformation -Encoding utf8
$report | Format-Table 补丁, 文件, 编码, 换行, 改前字节, 改后字节, 改前行数, 改后行数, 改后SHA -AutoSize
Write-Host "staged 输出目录: $stage"
