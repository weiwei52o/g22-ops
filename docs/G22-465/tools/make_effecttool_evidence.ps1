# G22-465 make_effecttool_evidence.ps1 : 生成 diff 与证据文本（只写 07_Deploy\G22-465）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out = 'D:\G22_CENTER\07_Deploy\G22-465'
$tmp = Join-Path $out 'diffs\_tmp'
$rel = 'data\script\Zhengzong\itemnpc\effecttool.mint'
$git = 'C:\Program Files\Git\cmd\git.exe'

if (-not (Test-Path -LiteralPath $tmp)) { New-Item -ItemType Directory -Path $tmp -Force | Out-Null }

function Get-Text([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
  if ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
  return [Text.Encoding]::UTF8.GetString($b)
}

$src = Join-Path $prod "GameServer64_ch1\$rel"
$cand = Join-Path $out 'candidate\ch1\effecttool.mint'
$old = Get-Text $src
$new = Get-Text $cand

# diff 用 LF 临时副本（字节保真以 SHA256 为准，diff 仅用于阅读）
$oldTmp = Join-Path $tmp 'effecttool_before.lf.mint'
$newTmp = Join-Path $tmp 'effecttool_after.lf.mint'
[IO.File]::WriteAllText($oldTmp, ($old -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText($newTmp, ($new -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))

Push-Location $tmp
& $git --no-pager diff --no-index --no-color --minimal -- effecttool_before.lf.mint effecttool_after.lf.mint 2>&1 | Out-File -FilePath (Join-Path $out 'diffs\effecttool.mint.diff') -Encoding utf8
Pop-Location

# 证据：旧/新函数原文 + 调用点对照
$fStart = $old.IndexOf('server item UpdateTool(character me, character player, string _data, int _iskorea)')
$fEnd = $old.IndexOf("`r`nserver string GetToolMied", $fStart)
[IO.File]::WriteAllText((Join-Path $out 'evidence\EFFECTTOOL_OLD_UpdateTool.txt'), $old.Substring($fStart, $fEnd - $fStart), (New-Object Text.UTF8Encoding($false)))

$nStart = $new.IndexOf('server int UpdateTool(character me, character player, string _data, int _iskorea)')
$nEnd = $new.IndexOf("`r`nserver string GetToolMied", $nStart)
[IO.File]::WriteAllText((Join-Path $out 'evidence\EFFECTTOOL_NEW_UpdateTool.txt'), $new.Substring($nStart, $nEnd - $nStart), (New-Object Text.UTF8Encoding($false)))

$oldLine = "$([char]9)if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}"
$nCallStart = $new.IndexOf("$([char]9)if (_find < 0)`r`n$([char]9){")
$nCallEnd = $new.IndexOf("`r`n`r`n", $nCallStart)
$sb = New-Object Text.StringBuilder
[void]$sb.AppendLine('=== 调用点 before (生产 line 34，1 行) ===')
[void]$sb.AppendLine(($oldLine -replace "`t", '<TAB>'))
[void]$sb.AppendLine('')
[void]$sb.AppendLine('=== 调用点 after (候选 line 34-54) ===')
foreach ($ln in ($new.Substring($nCallStart, $nCallEnd - $nCallStart) -split "`r`n")) { [void]$sb.AppendLine(($ln -replace "`t", '<TAB>')) }
[void]$sb.AppendLine('')
[void]$sb.AppendLine('=== 说明 ===')
[void]$sb.AppendLine('1. UpdateTool 返回类型 item -> int：失败一律返回 0，且在函数内已 EndTalk，调用方直接 return。')
[void]$sb.AppendLine('2. 调用方不再使用 UpdateTool 返回值，改从 GetItemList(30000011) 重新取句柄并按 SCORE 含逗号挑出刚更新的那本。')
[void]$sb.AppendLine('3. 因此候选件中不存在任何 null 字面量（mint 全库 return null;/x = null; 均为 0 处）。')
[IO.File]::WriteAllText((Join-Path $out 'evidence\EFFECTTOOL_CALLSITE.txt'), $sb.ToString(), (New-Object Text.UTF8Encoding($false)))

# 语法先例统计
$data = Join-Path $prod 'GameServer64_ch1\data'
$counts = [ordered]@{
  'bare_item_decl'   = '(?m)^[ \t]*item[ \t]+\w+[ \t]*;'
  'continue_kw'      = '(?m)^[ \t]*continue[ \t]*;'
  'break_kw'         = '(?m)^[ \t]*break[ \t]*;'
  'item_cast_getvalue' = '\(item\)\w+\.GetValue\('
  'object_list_getitemlist' = 'object_list\s+\w+\s*=\s*\w+\.GetItemList\('
  'endtalk_me'       = '\.EndTalk\(me'
  'server_int_def'   = '(?m)^server int[ \t]'
  'null_literal'     = '\bnull\b'
}
$res = @{}
foreach ($k in $counts.Keys) { $res[$k] = 0 }
$first = @{}
foreach ($f in (Get-ChildItem -LiteralPath $data -Recurse -Include *.mint -File)) {
  $t = Get-Text $f.FullName
  foreach ($k in $counts.Keys) {
    $m = [regex]::Matches($t, $counts[$k])
    $res[$k] += $m.Count
    if ($m.Count -gt 0 -and -not $first.ContainsKey($k)) { $first[$k] = ('{0}:{1}' -f $f.Name, (($t.Substring(0, $m[0].Index) -split "`n").Count)) }
  }
}
$sb2 = New-Object Text.StringBuilder
[void]$sb2.AppendLine('measure,count,first_sample')
foreach ($k in $counts.Keys) { [void]$sb2.AppendLine(('{0},{1},{2}' -f $k, $res[$k], $first[$k])) }
[IO.File]::WriteAllText((Join-Path $out 'evidence\EFFECTTOOL_SYNTAX_PRECEDENT.csv'), $sb2.ToString(), (New-Object Text.UTF8Encoding($false)))

Write-Host 'diff bytes   : ' + (Get-Item (Join-Path $out 'diffs\effecttool.mint.diff')).Length
Write-Host 'old func sh256: ' + (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $out 'evidence\EFFECTTOOL_OLD_UpdateTool.txt')).Hash
Write-Host 'new func sh256: ' + (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $out 'evidence\EFFECTTOOL_NEW_UpdateTool.txt')).Hash
