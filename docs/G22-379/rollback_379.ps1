# G22-379 回滚 rollback_379.ps1（只认哈希=基线的备份；默认 DRY-RUN）
param(
  [switch]$List,
  [switch]$Last,
  [switch]$Restore,
  [switch]$Commit,
  [string]$Stamp,
  [string]$TargetRoot = '<SERVER-ROOT>\wwwroot\web\gm',
  # G22-380 新增：回滚时可选清掉状态目录（默认保留）。只允许作用于名称为 _gmfail 的目录。
  [switch]$RemoveState,
  [string]$StateDir = '<JUNCTION-SERVER>\server_gmsecret\_gmfail'
)
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-379'
$BakRoot = Join-Path $Out 'backup'
$EvDir = Join-Path $Out 'EVIDENCE'
$BASE = @{
  'default.aspx' = '7895EE5C（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '4F7A2D3D（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '589DB609（前 8 位；完整值仅本地保留）'
}
$CAND = @{
  'default.aspx' = '1FB1F854（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '6DC589E5（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '081C776F（前 8 位；完整值仅本地保留）'
}
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok,$msg){ $script:rows.Add(('  ' + $(if($ok){'PASS'}else{'FAIL'}) + '  ' + $msg)); if(-not $ok){ $script:fail++ } }

$sets = @(Get-ChildItem -LiteralPath $BakRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
if ($List -or (-not $Stamp -and -not $Last)) {
  $rows.Add("可用备份集（$BakRoot）：")
  foreach ($s in $sets) {
    $rows.Add("  $($s.Name)")
    foreach ($f in (Get-ChildItem -LiteralPath $s.FullName -File)) {
      $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
      $k = [IO.Path]::GetFileNameWithoutExtension($f.Name)
      $rows.Add("    $($f.Name)  $($f.Length) B  $($h.Substring(0,16))…  $(if($BASE[$k] -eq $h){'=基线 OK'}elseif($CAND[$k] -eq $h){'=候选值'}else{'!! 未知，回滚会拒绝'})")
    }
  }
  $rows -join "`r`n"
  if (-not $Restore) { exit 0 }
}
if ($Last -and -not $Stamp) { $Stamp = ($sets | Select-Object -First 1).Name }
if (-not $Stamp) { throw '需要 -Stamp <备份集> 或 -Last' }
$dir = Join-Path $BakRoot $Stamp
if (-not (Test-Path -LiteralPath $dir)) { throw "备份集不存在: $dir" }

$mode = if ($Commit) { 'COMMIT' } else { 'DRY-RUN' }
$rows.Add("G22-379 rollback 模式=$mode 备份集=$Stamp 目标=$TargetRoot 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
foreach ($k in $BASE.Keys) {
  $b = Join-Path $dir ($k + '.BAK'); $t = Join-Path $TargetRoot $k
  Chk (Test-Path -LiteralPath $b) "备份存在 $k"
  if (Test-Path -LiteralPath $b) { Chk (((Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash) -eq $BASE[$k]) "备份哈希=基线 $k" }
  Chk (Test-Path -LiteralPath $t) "目标存在 $k"
  if (Test-Path -LiteralPath $t) {
    $ht = (Get-FileHash -LiteralPath $t -Algorithm SHA256).Hash
    if ($ht -eq $BASE[$k]) { $rows.Add("  NOTE $k 已是基线") }
    else { Chk ($ht -eq $CAND[$k]) "目标当前=候选值（可回滚）$k" }
  }
}
if (-not $Commit) { $rows.Add(''); $rows.Add("DRY-RUN：未回滚 FAIL=$fail"); $t=$rows -join "`r`n"; if(-not(Test-Path $EvDir)){New-Item -ItemType Directory $EvDir -Force|Out-Null}; $t | Set-Content -LiteralPath (Join-Path $EvDir ("05-rollback-dryrun_$Stamp.txt")) -Encoding utf8; $t; exit $(if($fail -gt 0){1}else{0}) }
if ($fail -gt 0) { $rows.Add('检查 FAIL —— 拒绝回滚'); $rows -join "`r`n"; exit 2 }
foreach ($k in $BASE.Keys) {
  Copy-Item -LiteralPath (Join-Path $dir ($k + '.BAK')) -Destination (Join-Path $TargetRoot $k) -Force
  Chk (((Get-FileHash -LiteralPath (Join-Path $TargetRoot $k) -Algorithm SHA256).Hash) -eq $BASE[$k]) "已恢复 $k"
}
$rows.Add('  状态目录 _gmfail 保留未删（回滚后三页不再读它；确认无引用后可人工清理）')
if ($RemoveState) {
  # 只有确认三页都已回到基线才允许清状态目录，且只清末尾名为 _gmfail 的目录
  $leaf = Split-Path -Leaf $StateDir.TrimEnd('\')
  if ($leaf -ne '_gmfail') { Chk $false "状态目录名不是 _gmfail（实际 $leaf）——拒绝清理" }
  elseif ($fail -gt 0) { Chk $false '三页未全部回到基线——拒绝清理状态目录' }
  elseif (-not (Test-Path -LiteralPath $StateDir)) { $rows.Add("  NOTE 状态目录不存在，无需清理: $StateDir") }
  else {
    $stFile = Join-Path $StateDir 'state.tsv'
    if (Test-Path -LiteralPath $stFile) {
      $bk = Join-Path $StateDir ('state.tsv.bak_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
      Copy-Item -LiteralPath $stFile -Destination $bk -Force
      $rows.Add("  已备份状态文件: $bk")
    }
    Remove-Item -LiteralPath $StateDir -Recurse -Force
    Chk (-not (Test-Path -LiteralPath $StateDir)) "已清理状态目录（连同 ACL）: $StateDir"
  }
}
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $EvDir ("05-rollback-commit_$Stamp.txt")) -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
