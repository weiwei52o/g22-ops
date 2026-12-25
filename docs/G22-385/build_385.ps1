# G22-385 构建候选补丁（只读源、只写 07_Deploy\G22-385）
# 实测：目标 .mint 为 UTF-16LE + BOM（FF FE）。做法=按真实编码解码→仅替换两条引用名→同编码回写。
# 三重断言：①解码-编码往返逐字节一致 ②替换次数等于登记值 ③逐行比对，除登记行外无任何字符变化
$ErrorActionPreference = 'Stop'
$Root = '<CENTER>\07_Deploy\G22-385'
$Ch1  = '<CENTER>\01_Server\Production\GameServer64_ch1\data\script\dungeon2'
$Hou  = '<CENTER>\01_Server\Production\GameServer64_house\data\script\dungeon2'
$Pair = @(
  @{ File = '794013_Final.mint';               Old = '794013_GhostAtCastle.mint';      New = '794013_Final.mint';               Expect = 3 },
  @{ File = '780406_G22_Clue_Tracking_2.mint'; Old = '80406_G22_Clue_Tracking_2.mint'; New = '780406_G22_Clue_Tracking_2.mint'; Expect = 2 }
)
foreach ($d in 'backup\ch1','backup\house','payload\ch1','payload\house','EVIDENCE') { New-Item -ItemType Directory -Force -Path (Join-Path $Root $d) | Out-Null }

function Get-Enc([byte[]]$b) {
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return @{ Enc = [Text.UnicodeEncoding]::new($false,$true); Name='UTF-16LE+BOM' } }
  if ($b.Length -ge 2 -and $b[0] -eq 0xFE -and $b[1] -eq 0xFF) { return @{ Enc = [Text.UnicodeEncoding]::new($true,$true);  Name='UTF-16BE+BOM' } }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return @{ Enc = [Text.UTF8Encoding]::new($true); Name='UTF-8+BOM' } }
  return @{ Enc = [Text.UTF8Encoding]::new($false); Name='UTF-8(no BOM)' }
}
function Test-Same([byte[]]$a,[byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  for ($i=0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
  return $true
}

$log = New-Object System.Collections.Generic.List[string]
$log.Add("G22-385 构建  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  根=$Root")
$log.Add('编码策略：按真实编码解码 → 仅替换两条引用名 → 同编码同 BOM 回写；三重断言不过即 throw')
foreach ($p in $Pair) {
  foreach ($side in @(@{ K='ch1'; Dir=$Ch1 }, @{ K='house'; Dir=$Hou })) {
    $src = Join-Path $side.Dir $p.File
    if (-not (Test-Path -LiteralPath $src)) { throw "源文件不存在: $src" }
    $bytes = [IO.File]::ReadAllBytes($src)
    $e = Get-Enc $bytes
    $text = $e.Enc.GetString($bytes)
    if (-not (Test-Same $bytes ($e.Enc.GetBytes($text)))) { throw "编码往返不一致，拒绝继续: $($p.File)/$($side.K)" }
    # 关键：错误名是正确名的子串（80406_ 是 780406_ 的后半段），必须用"前面不是数字"的边界匹配，
    # 否则朴素替换会把 6 处本来就正确的 780406_ 改坏（首版已被次数断言拦下）
    $pat = '(?<![0-9])' + [regex]::Escape($p.Old)
    $cnt = ([regex]::Matches($text, $pat)).Count
    if ($cnt -ne $p.Expect) { throw "替换次数不符: $($p.File)/$($side.K) 期望 $($p.Expect) 实际 $cnt" }

    [IO.File]::WriteAllBytes((Join-Path $Root "backup\$($side.K)\$($p.File)"), $bytes)
    $new = [regex]::Replace($text, $pat, $p.New.Replace('$','$$'))
    if (([regex]::Matches($new, $pat)).Count -ne 0) { throw "候选仍残留旧引用: $($p.File)/$($side.K)" }

    # 逐行比对：除登记行外不允许任何字符变化
    $ol = $text -split "`r`n", 0, 'SimpleMatch'
    $nl = $new  -split "`r`n", 0, 'SimpleMatch'
    if ($ol.Count -ne $nl.Count) { throw "行数变化，拒绝: $($p.File)/$($side.K)" }
    $diff = 0; $diffLines = New-Object System.Collections.Generic.List[string]
    for ($i=0; $i -lt $ol.Count; $i++) {
      if ($ol[$i] -ne $nl[$i]) {
        if ($nl[$i] -ne [regex]::Replace($ol[$i], $pat, $p.New.Replace('$','$$'))) { throw "第 $($i+1) 行出现非目标改动: $($p.File)/$($side.K)" }
        $diff++; $diffLines.Add(('L{0}' -f ($i+1)))
      }
    }
    if ($diff -ne $p.Expect) { throw "变更行数不符: $($p.File)/$($side.K) 期望 $($p.Expect) 实际 $diff" }

    $nb = $e.Enc.GetBytes($new)
    [IO.File]::WriteAllBytes((Join-Path $Root "payload\$($side.K)\$($p.File)"), $nb)
    $log.Add(("  [{0}] {1}  编码={2}  {3} B -> {4} B  替换 {5} 处  行 {6}  行数不变 {7}" -f $side.K, $p.File, $e.Name, $bytes.Length, $nb.Length, $cnt, ($diffLines -join ','), $ol.Count))
    $log.Add(("      {0}  ->  {1}" -f $p.Old, $p.New))
    $log.Add(("      原 SHA256 {0}" -f (Get-FileHash $src -Algorithm SHA256).Hash))
    $log.Add(("      新 SHA256 {0}" -f (Get-FileHash (Join-Path $Root "payload\$($side.K)\$($p.File)") -Algorithm SHA256).Hash))
  }
}
$log.Add('构建结论：4 文件（ch1+house 各 2）候选生成完成；每文件替换 3+2=5 处，行数不变，逐行比对仅有登记行变化')
$txt = $log -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Root 'EVIDENCE\01-build.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
