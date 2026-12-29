# G22-465 build_effecttool.ps1 : 生成 UpdateTool 修复候选件（仅写 07_Deploy\G22-465，不动生产）
# 做法：从生产原件出发，只替换两处区域（调用点 1 行 + UpdateTool 整个函数），其余字节逐字保留
# 编码要求：UTF-8 + BOM，CRLF，无裸 LF
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out  = 'D:\G22_CENTER\07_Deploy\G22-465'
$rel  = 'data\script\Zhengzong\itemnpc\effecttool.mint'

$callOld = "<TAB>if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}"

$callNew = @'
<TAB>if (_find < 0)
<TAB>{
<TAB><TAB>if (UpdateTool(me, player, _data, _iskorea) < 1){return;}
<TAB><TAB>// 更新后重新取一次手册句柄，绝不沿用函数返回值，避免空句柄流入后续特效流程
<TAB><TAB>object_list _updlist = player.GetItemList(30000011);
<TAB><TAB>int _updsize = _updlist.GetSize();
<TAB><TAB>int _picked = 0;
<TAB><TAB>int _idx = 0;
<TAB><TAB>item _newtool;
<TAB><TAB>while (_idx < _updsize)
<TAB><TAB>{
<TAB><TAB><TAB>_newtool = (item)_updlist.GetValue(_idx);
<TAB><TAB><TAB>_idx++;
<TAB><TAB><TAB>if (_newtool.IsNull()){continue;}
<TAB><TAB><TAB>if (!_newtool.IsValid()){continue;}
<TAB><TAB><TAB>string _sc = _newtool.GetString("SCORE") + "";
<TAB><TAB><TAB>if (_sc.Find(",") > -1){_picked = 1;break;}
<TAB><TAB>}
<TAB><TAB>if (_picked < 1){player.EndTalk(me, "Error");return;}
<TAB><TAB>_item = _newtool;
<TAB>}
'@

$funcNew = @'
server int UpdateTool(character me, character player, string _data, int _iskorea)
{
<TAB>// 先把新手册要写入的完整数据算出来，再动原手册：删除后若新建失败，用下面算好的值重建
<TAB>string _damagedata = "0=:0:";
<TAB>string _leftdata,_rigtdata;
<TAB>int _find = _data.Find("|117|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>_find = _data.Find("|123|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>_find = _data.Find("|124|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>_find = _data.Find("|125|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>_find = _data.Find("|137|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>_find = _data.Find("|153|");
<TAB>if (_find > -1){_leftdata = _data.Left(_find);_rigtdata = _data.Mid(_find+4);_data = _leftdata + _rigtdata;}
<TAB>
<TAB>string _usedata = _damagedata + "," + _data;
<TAB>string _mied = GetToolMied(_damagedata, _data, _iskorea);
<TAB>
<TAB>// 显式删除 1 件并核对返回：返回 <1 表示没有删到，直接中止，绝不动第二件手册
<TAB>int _oldremoved = player.RemoveItemCls(30000011, 1);
<TAB>if (_oldremoved < 1)
<TAB>{
<TAB><TAB>player.EndTalk(me, "Error");
<TAB><TAB>return 0;
<TAB>}
<TAB>
<TAB>item _item = player.AddItemEx("id:30000011", false);
<TAB>if (_item.IsNull())
<TAB>{
<TAB><TAB>// 新建失败：删除已释放原手册那块 2x2 原位，用原 SCORE 串重建一本等价手册
<TAB><TAB>item _back = player.AddItemEx("id:30000011", false);
<TAB><TAB>if (_back.IsNull())
<TAB><TAB>{
<TAB><TAB><TAB>player.EndTalk(me, "手册更新失败，请联系GM");
<TAB><TAB><TAB>return 0;
<TAB><TAB>}
<TAB><TAB>_back.SetExtraDesc(_mied);
<TAB><TAB>_back.SetString("SCORE", _usedata);
<TAB><TAB>player.InventorySynchItem(_back);
<TAB><TAB>player.EndTalk(me, "手册更新失败，请重新打开");
<TAB><TAB>return 0;
<TAB>}
<TAB>
<TAB>_item.SetExtraDesc(_mied);
<TAB>_item.SetString("SCORE", _usedata);
<TAB>player.InventorySynchItem(_item);
<TAB>return 1;
}
'@

function Fill([string]$s) {
  $x = $s -replace "`r`n", "`n"
  $x = $x -replace "`n", "`r`n"
  return ($x -replace '<TAB>', "`t")
}
function Sha([byte[]]$x) {
  if ($null -eq $x -or $x.Length -eq 0) { return 'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855' }
  return ([BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($x)) -replace '-', '')
}

$rows = @()
foreach ($sys in @('ch1', 'house')) {
  $src = Join-Path $prod "GameServer64_$sys\$rel"
  $b = [IO.File]::ReadAllBytes($src)
  if (-not ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)) { throw "生产文件不是 UTF-8 BOM：$src" }
  $txt = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3)
  $srcBareLf = ([regex]::Matches($txt, "(?<!`r)`n")).Count

  $callOldF = Fill $callOld
  if (([regex]::Matches($txt, [regex]::Escape($callOldF))).Count -ne 1) { throw "调用点原文匹配数不为 1：$sys" }

  $sigOld = 'server item UpdateTool(character me, character player, string _data, int _iskorea)'
  $fStart = $txt.IndexOf($sigOld)
  if ($fStart -lt 0) { throw "找不到 UpdateTool 定义：$sys" }
  $fEnd = $txt.IndexOf("`r`nserver string GetToolMied", $fStart)
  if ($fEnd -lt 0) { throw "找不到函数边界锚点：$sys" }
  $funcOld = $txt.Substring($fStart, $fEnd - $fStart)
  if (-not $funcOld.TrimEnd().EndsWith('}')) { throw "旧函数边界不是 } 结尾：$sys" }

  $funcNewF = Fill $funcNew
  $funcNewF = $funcNewF.TrimEnd("`r", "`n")
  $callNewF = Fill $callNew
  $callNewF = $callNewF.TrimEnd("`r", "`n")

  # 1) 替换函数（位置靠后先算，按偏移拼接）
  $t1 = $txt.Substring(0, $fStart) + $funcNewF + $txt.Substring($fEnd)

  # 2) 替换调用点
  $cStart = $t1.IndexOf($callOldF)
  $t2 = $t1.Substring(0, $cStart) + $callNewF + $t1.Substring($cStart + $callOldF.Length)

  # 3) 区域外字节一致性（三段）
  $fStart2 = $t2.IndexOf('server int UpdateTool(character me, character player, string _data, int _iskorea)')
  $funcNewF2 = $t2.Substring($fStart2, $funcNewF.Length)
  $prefixOk = ($txt.Substring(0, $cStart) -ceq $t2.Substring(0, $cStart))
  $midOld = $txt.Substring($cStart + $callOldF.Length, $fStart - ($cStart + $callOldF.Length))
  $midNew = $t2.Substring($cStart + $callNewF.Length, $fStart2 - ($cStart + $callNewF.Length))
  $middleOk = ($midOld -ceq $midNew)
  $suffixOk = ($txt.Substring($fEnd) -ceq $t2.Substring($fStart2 + $funcNewF2.Length))

  # 4) 新函数花括号净配平
  $fb = ([regex]::Matches($funcNewF2, '\{')).Count - ([regex]::Matches($funcNewF2, '\}')).Count

  $body = [Text.Encoding]::UTF8.GetBytes($t2)
  $bytes = New-Object byte[] ($body.Length + 3)
  $bytes[0] = 0xEF; $bytes[1] = 0xBB; $bytes[2] = 0xBF
  [Array]::Copy($body, 0, $bytes, 3, $body.Length)
  $dst = Join-Path $out "candidate\$sys\effecttool.mint"
  [IO.File]::WriteAllBytes($dst, $bytes)
  $rb = Join-Path $out "rollback\$sys\effecttool.mint"
  Copy-Item -LiteralPath $src -Destination $rb -Force

  $rows += [pscustomobject]@{
    system          = $sys
    src             = $src
    src_bytes       = $b.Length
    src_sha256      = (Get-FileHash -Algorithm SHA256 -LiteralPath $src).Hash
    cand_bytes      = $bytes.Length
    cand_sha256     = (Get-FileHash -Algorithm SHA256 -LiteralPath $dst).Hash
    encoding        = 'UTF-8'
    bom             = 'EF BB BF'
    src_bare_lf     = $srcBareLf
    cand_crlf       = ([regex]::Matches($t2, "`r`n")).Count
    cand_bare_lf    = ([regex]::Matches($t2, "(?<!`r)`n")).Count
    call_old_line   = 34
    func_old_lines  = (($funcOld -split "`r`n").Count)
    func_new_lines  = (($funcNewF2 -split "`r`n").Count)
    func_brace_net  = $fb
    prefix_equal    = $prefixOk
    middle_equal    = $middleOk
    suffix_equal    = $suffixOk
    func_old_sha256 = Sha ([Text.Encoding]::UTF8.GetBytes($funcOld))
    func_new_sha256 = Sha ([Text.Encoding]::UTF8.GetBytes($funcNewF2))
    suffix_sha256   = Sha ([Text.Encoding]::UTF8.GetBytes($txt.Substring($fEnd)))
  }
  Write-Host ("[{0}] {1} -> {2} bytes  prefix={3} middle={4} suffix={5} braceNet={6} bareLF={7}(src {8})" -f $sys, $b.Length, $bytes.Length, $prefixOk, $middleOk, $suffixOk, $fb, $rows[-1].cand_bare_lf, $srcBareLf)
}
$rows | Export-Csv -Path (Join-Path $out 'evidence\EFFECTTOOL_BUILD_STATS.csv') -NoTypeInformation -Encoding UTF8
$rows | Format-Table -AutoSize system, cand_bytes, cand_crlf, cand_bare_lf, func_brace_net, prefix_equal, middle_equal, suffix_equal | Out-String -Width 200
Write-Host ('ch1 cand sha256 : ' + $rows[0].cand_sha256)
Write-Host ('house == ch1 ?  : ' + ($rows[0].cand_sha256 -eq $rows[1].cand_sha256))
