# G22-385R 候选包最终复核（只读）：双频道一致性 / 10 处修改归属 / 编码与函数匹配 / 哈希登记核对
$ErrorActionPreference = 'Stop'
$R  = '<CENTER>\07_Deploy\G22-385'
$Ev = Join-Path $R 'EVIDENCE'
$P  = '<CENTER>\01_Server\Production'
$reg = @{
  '794013_Final.mint'               = @{ orig='AEC6C91DA2689A428A33EB1C13D5D54056C064FE164504798508613442CA6F95'; cand='B75DC240663AFF74F889CF24BE4C0B661E735F11F9A927BE99A8AC0208995E6C'; n=3; from='794013_GhostAtCastle.mint'; to='794013_Final.mint' }
  '780406_G22_Clue_Tracking_2.mint' = @{ orig='FA0FDA59A357AF24D70F63A2F8F09FAB7B3AA4E5F24E3045A8153B36FC52EDD2'; cand='318E44CD1A9FABCA2B0C5AB4617FFB5A836647CD05AA0A6DC69AE92C31651966'; n=2; from='80406_G22_Clue_Tracking_2.mint'; to='780406_G22_Clue_Tracking_2.mint' }
}
$o = New-Object System.Collections.Generic.List[string]
function L($t){ $o.Add([string]$t); Write-Host $t }
L "G22-385R 候选包最终复核  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
L ''
L '=== 1. 4 个候选文件 SHA256 与登记值 ==='
$okHash = $true
foreach($n in $reg.Keys){
  foreach($ch in 'ch1','house'){
    $f = Join-Path $R "payload\$ch\$n"
    $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
    $e = $h -eq $reg[$n].cand
    if(-not $e){ $okHash = $false }
    L ("  [{0}] {1}  {2}  登记={3}  匹配={4}" -f $ch,$n,$h,$reg[$n].cand,$e)
  }
}
L ''
L '=== 2. 双频道逐字节一致性（ch1 vs house 候选件） ==='
$okByte = $true
foreach($n in $reg.Keys){
  $a = [IO.File]::ReadAllBytes((Join-Path $R "payload\ch1\$n"))
  $b = [IO.File]::ReadAllBytes((Join-Path $R "payload\house\$n"))
  $same = ($a.Length -eq $b.Length) -and ([Convert]::ToBase64String($a) -eq [Convert]::ToBase64String($b))
  if(-not $same){ $okByte = $false }
  L ("  {0}: ch1={1} B / house={2} B  逐字节相同={3}" -f $n,$a.Length,$b.Length,$same)
  $ba = [IO.File]::ReadAllBytes((Join-Path $R "backup\ch1\$n"))
  $bb = [IO.File]::ReadAllBytes((Join-Path $R "backup\house\$n"))
  L ("     备份件同样比对：原 ch1={0} B / 原 house={1} B  逐字节相同={2}" -f $ba.Length,$bb.Length,(([Convert]::ToBase64String($ba)) -eq ([Convert]::ToBase64String($bb))))
}
L ''
L '=== 3. 编码与 BOM（应为 UTF-16LE + FF FE 保持不变） ==='
$okEnc = $true
foreach($n in $reg.Keys){
  foreach($ch in 'ch1','house'){
    foreach($kind in 'backup','payload'){
      $f = Join-Path $R "$kind\$ch\$n"
      $b = [IO.File]::ReadAllBytes($f)
      $bom = ($b[0] -eq 0xFF -and $b[1] -eq 0xFE)
      # UTF-16LE 判定：BOM 之后 高字节（奇数位）应几乎全 0（ASCII 文本），非零比例 < 5%
      $hiNonZero = 0; $samples = 0
      for($i=3;$i -lt [Math]::Min($b.Length,4000);$i+=2){ $samples++; if($b[$i] -ne 0){ $hiNonZero++ } }
      $le = ($samples -gt 0 -and ($hiNonZero / $samples) -lt 0.05)
      # 往返校验：用 Unicode 解码再回到字节必须逐字节一致（证明编码判断正确、无信息丢失）
      $rt = [Text.Encoding]::Unicode.GetBytes([Text.Encoding]::Unicode.GetString($b))
      $roundTrip = ([Convert]::ToBase64String($rt)) -eq ([Convert]::ToBase64String($b))
      if(-not ($bom -and $le -and $roundTrip)){ $okEnc = $false }
      L ("  [{0}/{1}] {2}  BOM={3}  高字节非零样本={4}/{5}  UTF-16LE={6}  往返一致={7}  大小={8}" -f $ch,$kind,$n,$bom,$hiNonZero,$samples,$le,$roundTrip,$b.Length)
    }
  }
}
L ''
L '=== 4. 10 处修改清单（逐行，来源=备份 vs 候选） ==='
$total = 0; $okScope = $true
foreach($n in $reg.Keys){
  foreach($ch in 'ch1','house'){
    $la = ([IO.File]::ReadAllText((Join-Path $R "backup\$ch\$n"))) -split "`r`n"
    $lb = ([IO.File]::ReadAllText((Join-Path $R "payload\$ch\$n"))) -split "`r`n"
    L ("  --- [{0}] {1}  行数 {2} -> {3}" -f $ch,$n,$la.Count,$lb.Count)
    if($la.Count -ne $lb.Count){ $okScope = $false }
    for($i=0;$i -lt $la.Count;$i++){
      if($la[$i] -ne $lb[$i]){
        $total++
        $exp = $la[$i].Replace($reg[$n].from, $reg[$n].to)
        $exact = ($exp -eq $lb[$i])
        if(-not $exact){ $okScope = $false }
        $onlyApproved = ($la[$i].Contains($reg[$n].from)) -and (-not $la[$i].Contains('794003')) 
        if(-not $onlyApproved){ $okScope = $false }
        L ("     L{0}  精确等于同一替换={1}  仅涉及批准引用名={2}" -f ($i+1),$exact,$onlyApproved)
        L ("        - " + $la[$i].Trim())
        L ("        + " + $lb[$i].Trim())
      }
    }
  }
}
L ("  合计变更行 = {0}（期望 10 = (3+2) x 2 频道）  全部符合批准范围={1}" -f $total,$okScope)
L ''
L '=== 5. 引用目标与函数定义匹配 ==='
$c1 = Join-Path $P 'GameServer64_ch1\data\script\dungeon2'
$hs = Join-Path $P 'GameServer64_house\data\script\dungeon2'
$f13 = Join-Path $c1 '794013_Final.mint'; $f46 = Join-Path $c1 '780406_G22_Clue_Tracking_2.mint'
$okFn = $true
foreach($fn in 'OnNpcDie','OnKillMonster','OnKillMonster2'){
  $h = Select-String -LiteralPath $f13 -Pattern ("server\s+void\s+{0}\b" -f $fn)
  if(-not $h){ $okFn = $false }
  L ("  794013_Final.mint :: {0} -> {1}" -f $fn, $(if($h){"存在 L$($h[0].LineNumber)"} else {'缺失'}))
}
$h = Select-String -LiteralPath $f46 -Pattern 'server\s+void\s+TracePlayer\b'
if(-not $h){ $okFn = $false }
L ("  780406_G22_Clue_Tracking_2.mint :: TracePlayer -> {0}" -f $(if($h){"存在 L$($h[0].LineNumber)"} else {'缺失'}))
# 两个目标文件在两频道都存在
foreach($t in '794013_Final.mint','780406_G22_Clue_Tracking_2.mint'){
  $e1 = Test-Path -LiteralPath (Join-Path $c1 $t); $e2 = Test-Path -LiteralPath (Join-Path $hs $t)
  if(-not ($e1 -and $e2)){ $okFn = $false }
  L ("  目标文件 {0}: ch1={1}  house={2}" -f $t,$e1,$e2)
}
# 794003 不参与本次修改（反证）
$bad = ([regex]::Matches(([IO.File]::ReadAllText((Join-Path $R 'payload\ch1\794013_Final.mint'))),'794003')).Count
L ("  候选内 794003 出现次数 = {0}（应为 0，证明未按 384 旧结论改）" -f $bad)
if($bad -ne 0){ $okScope = $false }
L ''
L '=== 6. 生产文件零写入核对 ==='
$okProd = $true
foreach($n in $reg.Keys){
  foreach($ch in 'ch1','house'){
    $f = Join-Path $P ("GameServer64_$ch\data\script\dungeon2\$n")
    $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
    $mt = (Get-Item $f).LastWriteTime.ToString('yyyy/MM/dd HH:mm:ss')
    $same = $h -eq $reg[$n].orig
    if(-not $same){ $okProd = $false }
    L ("  [{0}] {1}  {2}  mtime={3}  等于原值={4}" -f $ch,$n,$h,$mt,$same)
  }
}
L ''
$verdict = if($okHash -and $okByte -and $okEnc -and $okScope -and $okFn -and $okProd -and $total -eq 10){ 'PASS' } else { 'FAIL' }
L ("结论：$verdict    （哈希={0} 双频道一致={1} 编码={2} 范围={3} 目标函数={4} 生产零写入={5} 变更行={6}）" -f $okHash,$okByte,$okEnc,$okScope,$okFn,$okProd,$total)
[IO.File]::WriteAllText((Join-Path $Ev '06-final-review-385r.txt'), ($o -join "`r`n"), (New-Object Text.UTF8Encoding($false)))
