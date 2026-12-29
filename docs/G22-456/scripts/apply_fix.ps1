# G22-456 / apply_fix.ps1
# 定点修改 youyou.mint 四处字面（2 行对话文案 + 2 处分类名），不做任何其他改动。
# 用法：  -DryRun 只看差异；-Apply 实际写入（写入前校验四处旧串各命中 1 次、行数守恒）。
param(
    [string]$File = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint',
    [string]$Backup = '',
    [switch]$Apply
)
$ErrorActionPreference = 'Stop'

$old128 = "`t_desc += ""这里是骑士团过往的一段回忆。<br/>"";"
$new128 = "`t_desc += ""这里是骑士团留下的旧物间，我替他们看着。<br/>"";"
$old129 = "`t_desc += ""踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。<br/>"";"
$new129 = "`t_desc += ""缺什么补给，跟我说一声就好。<br/>"";"
$oldTab = "内文点卷"
$newTab = "内文珍品"

$pairs = @(
    @{ Old = $old128; New = $new128; Tag = 'L128 对话文案' },
    @{ Old = $old129; New = $new129; Tag = 'L129 对话文案' }
)

$bytesBefore = [IO.File]::ReadAllBytes($File)
$text = [IO.File]::ReadAllText($File, [Text.Encoding]::Unicode)
$lines = $text -split "`r`n"

"FILE = $File"
"SIZE_BEFORE = " + $bytesBefore.Length
"SHA_BEFORE = " + (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
"LINES_BEFORE = " + ($lines.Count - 1)
"BOM = " + (('{0:X2} {1:X2}' -f $bytesBefore[0], $bytesBefore[1]))

# 1) 两行对话：全文精确命中必须各 1 次
foreach ($pr in $pairs) {
    $c = ([regex]::Matches($text, [regex]::Escape($pr.Old))).Count
    "PRECHECK {0} 命中 = {1}" -f $pr.Tag, $c
    if ($c -ne 1) { throw "预检失败：$($pr.Tag) 旧串命中 $c 次（应 1 次），中止。" }
}
# 2) 分类名：旧串正好 2 次
$cTab = ([regex]::Matches($text, [regex]::Escape($oldTab))).Count
"PRECHECK 分类名「$oldTab」命中 = $cTab"
if ($cTab -ne 2) { throw "预检失败：分类名「$oldTab」命中 $cTab 次（应 2 次），中止。" }

$newText = $text
foreach ($pr in $pairs) { $newText = $newText.Replace($pr.Old, $pr.New) }
$newText = $newText.Replace($oldTab, $newTab)

$newLines = $newText -split "`r`n"
"LINES_AFTER = " + ($newLines.Count - 1)
if ($newLines.Count -ne $lines.Count) { throw "行数变化（$($lines.Count) -> $($newLines.Count)），中止。" }

# 逐段差异
$diff = @()
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($i -ge $newLines.Count -or $lines[$i] -ne $newLines[$i]) {
        $diff += [pscustomobject]@{ Line = $i + 1; Before = $lines[$i]; After = $(if ($i -lt $newLines.Count) { $newLines[$i] } else { '<缺失>' }) }
    }
}
"DIFF_LINE_COUNT = " + $diff.Count
"-" * 100
foreach ($d in $diff) {
    "L{0}" -f $d.Line
    "  - [" + $d.Before + "]"
    "  + [" + $d.After + "]"
}
"-" * 100

if ($diff.Count -ne 4) { throw "差异行数 $($diff.Count) ≠ 4，超出授权范围，中止。" }
$authorized = @(128, 129, 16, 111)
foreach ($d in $diff) { if ($authorized -notcontains $d.Line) { throw "差异落在未授权行 L$($d.Line)，中止。" } }

# 3) 商品行守恒（AddItemEx / AddTab 结构）
$itemBefore = @($lines | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
$itemAfter = @($newLines | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
"ADDITEMEX_BEFORE = $($itemBefore.Count)  AFTER = $($itemAfter.Count)"
if ($itemBefore.Count -ne $itemAfter.Count) { throw "AddItemEx 行数变化，中止。" }
$itemDiff = 0
for ($i = 0; $i -lt $itemBefore.Count; $i++) { if ($itemBefore[$i] -ne $itemAfter[$i]) { $itemDiff++ } }
"ADDITEMEX_CONTENT_DIFF = $itemDiff"
if ($itemDiff -ne 0) { throw "AddItemEx 内容发生变化，中止。" }
$tabBefore = @($lines | Where-Object { $_ -match 'npcshop\.AddTab\(' })
$tabAfter = @($newLines | Where-Object { $_ -match 'npcshop\.AddTab\(' })
"ADDTAB_BEFORE = $($tabBefore.Count)  AFTER = $($tabAfter.Count)"

if (-not $Apply) { "DRYRUN：未写入。"; return }

# 4) 落盘：先写同目录临时文件，再原子替换
$enc = New-Object Text.UnicodeEncoding($false, $true)
$tmp = $File + '.g22_456.tmp'
[IO.File]::WriteAllText($tmp, $newText, $enc)
$tmpBytes = [IO.File]::ReadAllBytes($tmp)
$rt = [IO.File]::ReadAllText($tmp, [Text.Encoding]::Unicode)
if ($rt -ne $newText) { Remove-Item -LiteralPath $tmp -Force; throw "临时文件回读不一致，中止。" }
Move-Item -LiteralPath $tmp -Destination $File -Force

$bytesAfter = [IO.File]::ReadAllBytes($File)
"SIZE_AFTER = " + $bytesAfter.Length
"SHA_AFTER = " + (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
"BOM_AFTER = " + (('{0:X2} {1:X2}' -f $bytesAfter[0], $bytesAfter[1]))
"WRITE_DONE = $File"
