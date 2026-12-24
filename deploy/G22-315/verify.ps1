# G22-315 verify：部署后核验（双服哈希 / 只改一位 / 双服逐字节一致 / deepcheck 115）
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$SkipDeepcheck
)
$ErrorActionPreference = 'Stop'
$deploy = "$Root\07_Deploy\G22-315"
$bases = @{
  CH1   = "$Root\01_Server\Production\GameServer64_ch1\data\script\FieldQuest"
  HOUSE = "$Root\01_Server\Production\GameServer64_house\data\script\FieldQuest"
}
$man = Import-Csv "$deploy\MANIFEST.csv"
$fail = New-Object System.Collections.Generic.List[string]

Write-Host '== [1/4] 改后哈希 =='
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -eq $r.改后SHA256) { Write-Host ('OK   {0} {1}' -f $r.服, $r.文件) }
  else { $fail.Add("哈希不符 $($r.服) $($r.文件) 实际=$h"); Write-Host ('FAIL {0} {1}' -f $r.服, $r.文件) }
}

Write-Host '== [2/4] 只改一位 / 其余字节零变化 =='
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  $b = [IO.File]::ReadAllBytes($p)
  $bk = [IO.File]::ReadAllBytes($r.备份路径)
  if ($b.Length -ne $bk.Length) { $fail.Add("长度变化 $($r.文件)"); continue }
  $diff = 0; $offs = @()
  for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -ne $bk[$i]) { $diff++; $offs += $i } }
  $isBom = ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE)
  $t = if ($isBom) { [Text.Encoding]::Unicode.GetString($b) } else { [Text.Encoding]::UTF8.GetString($b) }
  $cNew = ([regex]::Matches($t, '40000042')).Count
  $cOld = ([regex]::Matches($t, '40010042')).Count
  $ok = ($diff -eq 1 -and $cNew -eq 1 -and $cOld -eq 0)
  if (-not $ok) { $fail.Add("差异异常 $($r.服) $($r.文件) diff=$diff new=$cNew old=$cOld") }
  Write-Host ('{0} {1} {2} 差异字节={3}@{4} 40000042x{5} 40010042x{6}' -f $(if ($ok) { 'OK  ' } else { 'FAIL' }), $r.服, $r.文件, $diff, ($offs -join '/'), $cNew, $cOld)
}

Write-Host '== [3/4] CH1 与 HOUSE 逐字节一致 =='
foreach ($n in ($man.文件 | Sort-Object -Unique)) {
  $a = [IO.File]::ReadAllBytes((Join-Path $bases['CH1'] $n))
  $c = [IO.File]::ReadAllBytes((Join-Path $bases['HOUSE'] $n))
  $same = ($a.Length -eq $c.Length)
  if ($same) { for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $c[$i]) { $same = $false; break } } }
  if ($same) { Write-Host "OK   $n" } else { $fail.Add("双服不一致 $n"); Write-Host "FAIL $n" }
}

Write-Host '== [4/4] deepcheck（CH1 树，预期 悬空行 115 / 唯一文件 28）=='
if (-not $SkipDeepcheck) {
  $tool = "$Root\05_Tools\Scripts\_tools\g22_deepcheck.ps1"
  & 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe' -NoProfile -File $tool -Server "$Root\01_Server\Production\GameServer64_ch1" -OutDir "$deploy\_deepcheck_after" 2>&1 | Select-Object -Last 4 | Write-Host
}

if ($fail.Count) {
  Write-Host '== 结果：FAIL =='
  $fail | ForEach-Object { Write-Host $_ }
  exit 1
}
Write-Host '== 结果：PASS（静态）——实机奖励到账仍未验证，勿当实机通过 =='
exit 0
