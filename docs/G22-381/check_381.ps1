# G22-381：379 部署前最终决策核对（只读）
param([string]$Out = '<DEPLOY-ROOT>\G22-381')
$ErrorActionPreference = 'Stop'
$P379 = '<DEPLOY-ROOT>\G22-379'
$PROD = '<SERVER-ROOT>\wwwroot\web\gm'
$Ev = Join-Path $Out 'EVIDENCE'
foreach ($d in @($Out, $Ev)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok, $msg) { $script:rows.Add(('  ' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '  ' + $msg)); if (-not $ok) { $script:fail++ } }
function Note($m) { $script:rows.Add('  NOTE  ' + $m) }
$rows.Add("G22-381 部署前最终核对 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') 模式=只读")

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

$rows.Add('')
$rows.Add('---- 1. 生产三页仍为部署前基线 ----')
foreach ($k in $BASE.Keys) {
  $h = (Get-FileHash -LiteralPath (Join-Path $PROD $k) -Algorithm SHA256).Hash
  Chk ($h -eq $BASE[$k]) ("$k = 基线（{0} B，{1}…）" -f (Get-Item (Join-Path $PROD $k)).Length, $h.Substring(0, 16))
}
$rows.Add('---- 1b. 其余 GM 文件与五个 .bak_* 未变 ----')
$others = @{
  'RechargeAdmin.aspx'    = '54EBC6C2（前 8 位；完整值仅本地保留）'
  'RechargeAdmin.aspx.cs' = '8722CF95（前 8 位；完整值仅本地保留）'
}
foreach ($k in $others.Keys) {
  $h = (Get-FileHash -LiteralPath (Join-Path $PROD $k) -Algorithm SHA256).Hash
  Chk ($h -eq $others[$k]) "$k 未变"
}
$baks = @{
  'default.aspx.bak_pushlink_20261204' = '7F06A75B（前 8 位；完整值仅本地保留）'
  'dl.aspx.bak_fp_1204'                = 'EF4BB301（前 8 位；完整值仅本地保留）'
  'dl.aspx.bak_pushtoggle_20261204'    = '9C7579DE（前 8 位；完整值仅本地保留）'
  'dlzip.aspx.bak_fp_1204'             = '97FF8384（前 8 位；完整值仅本地保留）'
  'push.aspx.bak_moved_20261204'       = 'BF8E9EC8（前 8 位；完整值仅本地保留）'
}
foreach ($k in $baks.Keys) {
  $p = Join-Path $PROD $k
  Chk ((Test-Path -LiteralPath $p) -and ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq $baks[$k])) "$k 在位且哈希未变"
}

$rows.Add('')
$rows.Add('---- 2. 379 候选包三页与清单 ----')
foreach ($k in $CAND.Keys) {
  $p = Join-Path $P379 "payload\gm\$k"
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  Chk ($h -eq $CAND[$k]) ("候选 $k = 登记值（{0} B）" -f (Get-Item $p).Length)
}
foreach ($n in @('apply_379.ps1', 'rollback_379.ps1', 'check_379.ps1', 'clear_gm_fail.ps1', 'REPORT.md', 'ROLLBACK_PLAN.md', 'VERIFY_PLAN.md', 'SHA256SUMS.txt')) {
  Chk (Test-Path -LiteralPath (Join-Path $P379 $n)) "379 包含 $n"
}
$su = Join-Path $P379 'SHA256SUMS.txt'
if (Test-Path -LiteralPath $su) {
  $lines = Get-Content -LiteralPath $su | Where-Object { $_.Trim() }
  $bad = 0
  foreach ($ln in $lines) {
    $m = [regex]::Match($ln, '^([0-9A-Fa-f]{64})\s+(.+?)\s+\(\d+ B\)\s*$')
    if (-not $m.Success) { Note ("无法解析清单行: " + $ln.Trim()); $bad++; continue }
    $want = $m.Groups[1].Value.ToUpper(); $rel = $m.Groups[2].Value.Trim()
    $fp = Join-Path $P379 $rel
    if (-not (Test-Path -LiteralPath $fp)) { $bad++; continue }
    if ((Get-FileHash -LiteralPath $fp -Algorithm SHA256).Hash -ne $want) { $bad++; Note "哈希不符: $rel" }
  }
  Chk ($bad -eq 0) "379 SHA256SUMS 逐项复核（$($lines.Count) 项，不符 $bad）"
}

$rows.Add('')
$rows.Add('---- 3. 回滚与 ACL 双重保险（静态断言） ----')
$rb = [IO.File]::ReadAllText((Join-Path $P379 'rollback_379.ps1'), [Text.Encoding]::UTF8)
Chk ($rb -match '\[switch\]\$RemoveState') 'rollback_379 支持 -RemoveState'
Chk ($rb -match '\$leaf\s+-ne\s+''_gmfail''') '保险一：状态目录名必须恰为 _gmfail'
Chk ($rb -match '三页未全部回到基线——拒绝清理状态目录') '保险二：三页未回基线则拒绝清理'
Chk ($rb -match "state\.tsv\.bak_") '清理前自动备份 state.tsv'
Chk ($rb -match '\$BASE\[' -and $rb -match '拒绝回滚') '回滚只接受哈希=基线的备份'
$ap = [IO.File]::ReadAllText((Join-Path $P379 'apply_379.ps1'), [Text.Encoding]::UTF8)
Chk ($ap -match 'IIS APPPOOL\\\$\{AppPool\}:\(OI\)\(CI\)M') 'apply 授权用 ${AppPool} 写法（避免作用域变量）'
Chk ($ap -match '/inheritance:r') 'apply 对新状态目录断开继承'
Chk ($ap -match 'state\.tsv.*:M|:M"') 'apply 给 state.tsv 文件级修改权'
Chk ($ap -match 'IsAdmin') 'apply 有管理员门禁'
$apLines = (Get-Content -LiteralPath (Join-Path $P379 'apply_379.ps1')) | Where-Object { $_.Trim() -notmatch '^#' }
$apCode = $apLines -join "`n"
$apPassHits = @($apLines | Where-Object { $_ -match 'gm\.pass' -and $_ -notmatch '\$rows\.Add|Write-Host|Write-Output' }).Count
Chk ($apPassHits -eq 0) "apply 可执行语句不读写 gm.pass（注释/输出文案里提到不算，实际命中 $apPassHits）"

$rows.Add('')
$rows.Add('---- 4. 复跑离线校验 ----')
$pwsh = (Get-Command pwsh).Source
$ck = & $pwsh -NoProfile -File (Join-Path $P379 'check_379.ps1') 2>&1 | Out-String
$ckExit = $LASTEXITCODE
[IO.File]::WriteAllText((Join-Path $Ev '02-check379-rerun-381.txt'), ("exit=$ckExit`r`n" + $ck), (New-Object Text.UTF8Encoding($false)))
Chk ($ckExit -eq 0) 'check_379.ps1 exit=0'
$summary = (($ck -split "`r?`n") | Where-Object { $_ -match '^\s*PASS|^\s*FAIL|结论' })
Chk ((@($ck -split "`r?`n" | Where-Object { $_ -match '^\s*FAIL\s{2,}' }).Count) -eq 0) 'check 输出无 FAIL 项（“fail-corrupt”等字样不算）'

$rows.Add('')
$rows.Add("SUMMARY FAIL=$fail")
$txt = $rows -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Ev '01-deploy-readiness-check.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
