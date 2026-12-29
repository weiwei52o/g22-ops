$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script'
$files=Get-ChildItem -LiteralPath $root -Recurse -Filter *.mint -File
$apis='AddItemEx','AddItemWithEffect','AddItem','DoStript','RcvItemWithRewardView','RcvItem','RemoveItemCls'
$res=@{}; foreach($a in $apis){ $res[$a]=@{Call=0;Cap=0;Files=New-Object 'System.Collections.Generic.HashSet[string]';Samples=New-Object System.Collections.Generic.List[string]} }
$lockHits=New-Object System.Collections.Generic.List[string]
$rwApi=0; $rwCmd=0; $rwSamples=New-Object System.Collections.Generic.List[string]
foreach($f in $files){
  $b=[IO.File]::ReadAllBytes($f.FullName)
  $t = if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){ [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
       elseif($b.Length -ge 3 -and $b[0] -eq 0xEF){ [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
       else { [Text.Encoding]::UTF8.GetString($b) }
  foreach($a in $apis){
    $ms=[regex]::Matches($t, $a + '\s*\(')
    if($ms.Count -gt 0){ $res[$a].Call += $ms.Count; [void]$res[$a].Files.Add($f.Name) }
    $cs=[regex]::Matches($t, '=\s*[^=;]*' + $a + '\s*\(')
    if($cs.Count -gt 0){
      $res[$a].Cap += $cs.Count
      if($res[$a].Samples.Count -lt 3){
        $m=$cs[0]
        $s=[Math]::Max(0,$m.Index-40); $len=[Math]::Min(160,$t.Length-$s)
        $res[$a].Samples.Add($f.Name + ' :: ' + (($t.Substring($s,$len) -replace "`r?`n",' ').Trim()))
      }
    }
  }
  foreach($m in [regex]::Matches($t,'AddItemEx\s*\([^\)]{0,120}?lock:')){
    $s=[Math]::Max(0,$m.Index-20); $len=[Math]::Min(160,$t.Length-$s)
    $lockHits.Add($f.Name + ' :: ' + (($t.Substring($s,$len) -replace "`r?`n",' ').Trim()))
  }
  $rwCmd += ([regex]::Matches($t,'DoStript\s*\([^\)]{0,200}?rewardview')).Count
  $m2=[regex]::Matches($t,'AddItemEx\s*\([^\)]{0,200}?rewardview')
  $rwApi += $m2.Count
  if($m2.Count -gt 0 -and $rwSamples.Count -lt 3){
    $m=$m2[0]; $s=[Math]::Max(0,$m.Index-10); $len=[Math]::Min(200,$t.Length-$s)
    $rwSamples.Add($f.Name + ' :: ' + (($t.Substring($s,$len) -replace "`r?`n",' ').Trim()))
  }
}
$o=New-Object System.Collections.Generic.List[string]
function W($s){ $script:o.Add($s); Write-Host $s }
W ('扫描 .mint 文件数=' + $files.Count + '（ch1 data\script 全量，含子目录；正则 (?<![\w.])API\s*\( 计数）')
W ''
W '| API | 调用数 | 被赋值接收(=' + ' | 涉及文件数 |'
W '|---|---|---|---|'
foreach($a in $apis){ W ('| ' + $a + ' | ' + $res[$a].Call + ' | ' + $res[$a].Cap + ' | ' + $res[$a].Files.Count + ' |') }
W ''
W ('rewardview：DoStript 命令串内=' + $rwCmd + '；AddItemEx 参数内=' + $rwApi)
foreach($s in $rwSamples){ W ('  样本: ' + $s) }
W ''
W ('AddItemEx + lock: 先例=' + $lockHits.Count)
$lockHits | Select-Object -First 6 | ForEach-Object { W ('  ' + $_) }
W ''
W '===== 赋值接收样本 ====='
foreach($a in $apis){ foreach($s in $res[$a].Samples){ W ('  [' + $a + '] ' + $s) } }
[IO.File]::WriteAllLines((Join-Path $ev 'P1_API_EVIDENCE_table.md'),$o,[Text.UTF8Encoding]::new($false))

