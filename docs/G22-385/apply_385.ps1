# G22-385 apply：仅替换 4 个 .mint 候选文件（默认 Sandbox，Prod 需显式 -Commit）
param(
  [ValidateSet('Sandbox','Prod')][string]$Mode = 'Sandbox',
  [switch]$Commit
)
$ErrorActionPreference = 'Stop'
$Root = '<CENTER>\07_Deploy\G22-385'
$P = '<CENTER>\01_Server\Production'
$exp = @{
  '794013_Final.mint'             = 'AEC6C91DA2689A428A33EB1C13D5D54056C064FE164504798508613442CA6F95'
  '780406_G22_Clue_Tracking_2.mint' = 'FA0FDA59A357AF24D70F63A2F8F09FAB7B3AA4E5F24E3045A8153B36FC52EDD2'
}
$new = @{
  '794013_Final.mint'             = 'B75DC240663AFF74F889CF24BE4C0B661E735F11F9A927BE99A8AC0208995E6C'
  '780406_G22_Clue_Tracking_2.mint' = '318E44CD1A9FABCA2B0C5AB4617FFB5A836647CD05AA0A6DC69AE92C31651966'
}
if ($Mode -eq 'Prod' -and -not $Commit) { throw 'Prod 模式必须显式加 -Commit（本任务卡不含部署授权，默认仅 Sandbox）' }
function TargetRoot($ch) {
  if ($Mode -eq 'Prod') {
    $base = if ($ch -eq 'ch1') { Join-Path $P 'GameServer64_ch1' } else { Join-Path $P 'GameServer64_house' }
    return (Join-Path $base 'data\script\dungeon2')
  }
  return (Join-Path $Root "sandbox\$ch\script\dungeon2")
}
$log = New-Object System.Collections.Generic.List[string]
$log.Add("G22-385 apply 模式=$Mode  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
foreach ($ch in 'ch1','house') {
  $tgt = TargetRoot $ch
  foreach ($n in '794013_Final.mint','780406_G22_Clue_Tracking_2.mint') {
    $dst = Join-Path $tgt $n
    if (-not (Test-Path -LiteralPath $dst)) { throw "目标缺失: $dst" }
    $h0 = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if ($h0 -ne $exp[$n]) { throw "基线哈希不符，拒绝覆盖: $dst  实际=$h0" }
    Copy-Item -LiteralPath (Join-Path $Root "payload\$ch\$n") -Destination $dst -Force
    $h1 = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if ($h1 -ne $new[$n]) { throw "部署后哈希不符: $dst 实际=$h1" }
    $log.Add(("[{0}] {1}  {2} -> {3}  OK" -f $ch, $n, $h0.Substring(0,16), $h1.Substring(0,16)))
  }
}
$log.Add('结果：全部 4 个文件替换并通过哈希校验')
$t = $log -join "`r`n"
if ($Mode -eq 'Sandbox') {
  [IO.File]::WriteAllText((Join-Path $Root 'EVIDENCE\04-apply-sandbox.txt'), $t, (New-Object Text.UTF8Encoding($false)))
}
$t
