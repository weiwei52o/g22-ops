# G22-383 回滚脚本 rollback_383.ps1（默认 DRY-RUN，-Commit 才写）
# 把三个 GM 页从 383 候选值回滚到 382 基线值；优先用 apply_383.ps1 的备份，缺失时用 work\*.BASE382
param(
  [switch]$Commit,
  [string]$TargetRoot = '<SERVER-ROOT>\wwwroot\web\gm',
  [string]$BackupDir  = ''
)
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$REAL = '<SERVER-ROOT>\wwwroot\web\gm'
$EvDir = Join-Path $Out 'EVIDENCE'
$Sandbox = ($TargetRoot -ne $REAL)
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok,$msg){ $script:rows.Add(('  ' + $(if($ok){'PASS'}else{'FAIL'}) + '  ' + $msg)); if(-not $ok){ $script:fail++ } }

$bak = @(
  @{ N='default.aspx'; Base='1FB1F854（前 8 位；完整值仅本地保留）'; Cand='5FB3E284（前 8 位；完整值仅本地保留）' },
  @{ N='dl.aspx';      Base='6DC589E5（前 8 位；完整值仅本地保留）'; Cand='7F25F14A（前 8 位；完整值仅本地保留）' },
  @{ N='dlzip.aspx';   Base='081C776F（前 8 位；完整值仅本地保留）'; Cand='A170C51D（前 8 位；完整值仅本地保留）' }
)
if (-not $BackupDir) {
  $cands = @(Get-ChildItem -LiteralPath (Join-Path $Out 'backup') -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
  foreach ($c in $cands) {
    $okAll = $true
    foreach ($j in $bak) { $f = Join-Path $c.FullName ($j.N + '.BAK'); if (-not (Test-Path -LiteralPath $f)) { $okAll = $false; break }; if ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne $j.Base) { $okAll = $false; break } }
    if ($okAll) { $BackupDir = $c.FullName; break }
  }
}
$rows.Add("G22-383 rollback 模式=$(if($Commit){'COMMIT'}else{'DRY-RUN'}) 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') 目标=$TargetRoot")
$rows.Add("备份来源=" + $(if ($BackupDir) { $BackupDir } else { '(无合格备份，将用 work\*.BASE382)' }) + "  沙箱=$Sandbox")
$rows.Add('')
$srcBase = $false
if (-not $BackupDir) { $srcBase = $true }
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
foreach ($j in $bak) {
  $dst = Join-Path $TargetRoot $j.N
  $src = if ($srcBase) { Join-Path $Out ('work\' + $j.N + '.BASE382') } else { Join-Path $BackupDir ($j.N + '.BAK') }
  Chk (Test-Path -LiteralPath $src) "回滚源存在 $($j.N)"
  if (Test-Path -LiteralPath $src) { Chk ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -eq $j.Base) "回滚源哈希=382 基线 $($j.N)" }
  Chk (Test-Path -LiteralPath $dst) "目标存在 $($j.N)"
  if (Test-Path -LiteralPath $dst) {
    $hp = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    Chk ($hp -eq $j.Cand -or $hp -eq $j.Base) ("目标当前哈希属于已知状态 $($j.N)（" + $hp.Substring(0,16) + "…）")
    if ($hp -eq $j.Base) { $rows.Add("  NOTE $($j.N) 已是 382 基线（无需回滚）") }
  }
}
$rows.Add('')
$rows.Add('说明：状态文件 state.tsv 不随页面回滚变动（379 起格式相同，383 未改字段结构，可被 382 页面直接读取）')
if (-not $Commit) {
  $rows.Add(''); $rows.Add("DRY-RUN 结束：未写入任何文件  FAIL=$fail")
  $txt = $rows -join "`r`n"
  if (-not (Test-Path -LiteralPath $EvDir)) { New-Item -ItemType Directory -Path $EvDir -Force | Out-Null }
  $txt | Set-Content -LiteralPath (Join-Path $EvDir ("08-rollback383-dryrun_$stamp.txt")) -Encoding utf8
  $txt; exit $(if($fail -gt 0){1}else{0})
}
if ($fail -gt 0) { $rows.Add('前置检查 FAIL —— 拒绝回滚'); $txt=$rows -join "`r`n"; $txt | Set-Content -LiteralPath (Join-Path $EvDir ("08-rollback383-abort_$stamp.txt")) -Encoding utf8; $txt; exit 2 }
$rows.Add(''); $rows.Add('---- 执行回滚 ----')
foreach ($j in $bak) {
  $dst = Join-Path $TargetRoot $j.N
  $src = if ($srcBase) { Join-Path $Out ('work\' + $j.N + '.BASE382') } else { Join-Path $BackupDir ($j.N + '.BAK') }
  Copy-Item -LiteralPath $src -Destination $dst -Force
  Chk ((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -eq $j.Base) "回滚后哈希=382 基线 $($j.N)"
}
$rows.Add("回滚结束 FAIL=$fail")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $EvDir ("08-rollback383-commit_$stamp.txt")) -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
