# G22-373 gen_hashes.ps1 —— 生成 HASHES.txt 与 SHA256SUMS.txt（只读计算）
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-373'
$Pkg  = 'D:\G22_CENTER\07_Deploy\G22-372'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Sec  = 'D:\g22\_newshop\server\server_gmsecret'
$Quar = 'D:\G22_CENTER\08_Quarantine\G22-372-gm-bak'
function H($p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } else { '(缺失)' } }
function S($p) { if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length } else { 0 } }

$L = New-Object System.Collections.Generic.List[string]
$L.Add("G22-373 HASHES.txt  —— 部署前/后 SHA256 对照  生成时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$L.Add("说明：不含 gm.pass 明文与哈希（口令文件按任务书不进入任何清单）；gm.allow.txt 只登记哈希")
$L.Add("")
$L.Add("[一] 生产 5 件：部署前(BEFORE=372 rollback 基线) / 部署后(372 payload v2 已上线)")
foreach ($f in 'dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs','RechargeAdmin.aspx') {
    $L.Add(("{0,-24} BEFORE {1} {2,7} B" -f $f, (H (Join-Path "$Pkg\rollback\gm" ($f + '.BEFORE'))), (S (Join-Path "$Pkg\rollback\gm" ($f + '.BEFORE')))))
    $L.Add(("{0,-24} NOW    {1} {2,7} B" -f '', (H (Join-Path $Prod $f)), (S (Join-Path $Prod $f))))
    $L.Add(("{0,-24} V3候选 {1} {2,7} B" -f '', $(if (Test-Path (Join-Path $Root "fix_v3\payload\gm\$f")) { H (Join-Path $Root "fix_v3\payload\gm\$f") } else { '(本次不涉及)' }), $(if (Test-Path (Join-Path $Root "fix_v3\payload\gm\$f")) { S (Join-Path $Root "fix_v3\payload\gm\$f") } else { 0 })))
    $L.Add("")
}
$L.Add("[二] 部署前备份（apply 自动生成）")
$bk = Get-ChildItem -LiteralPath (Join-Path $Pkg 'rollback') -Directory | Where-Object { $_.Name -like 'at_*' } | Sort-Object Name -Descending | Select-Object -First 1
if ($bk) {
    $L.Add("  快照目录: " + $bk.FullName)
    Get-ChildItem -LiteralPath (Join-Path $bk.FullName 'gm') -File | ForEach-Object {
        $L.Add(("  {0,-24} {1} {2,7} B" -f $_.Name, (H $_.FullName), $_.Length))
    }
} else { $L.Add("  (未找到 at_* 快照)") }
$L.Add("")
$L.Add("[三] 密钥目录（不输出 gm.pass 哈希与内容）")
foreach ($n in 'gm.allow.txt','_gm_auth.log') {
    $p = Join-Path $Sec $n
    $L.Add(("  {0,-16} 存在={1} {2,6} B {3}" -f $n, (Test-Path -LiteralPath $p), (S $p), $(if(Test-Path -LiteralPath $p){H $p}else{''})))
}
$L.Add("  gm.pass          存在=" + (Test-Path -LiteralPath (Join-Path $Sec 'gm.pass')) + " " + (S (Join-Path $Sec 'gm.pass')) + " B （哈希按纪律不登记）")
$L.Add("")
$L.Add("[四] 五个 .bak_* 源件与隔离副本（只复制，源未动）")
foreach ($n in 'default.aspx.bak_pushlink_20261204','dl.aspx.bak_fp_1204','dl.aspx.bak_pushtoggle_20261204','dlzip.aspx.bak_fp_1204','push.aspx.bak_moved_20261204') {
    $sp = Join-Path $Prod $n; $qp = Join-Path $Quar $n
    $hs = H $sp; $hq = H $qp
    $L.Add(("  {0,-40} 源 {1} {2}   副本 {3}" -f $n, $hs, $(if($hs -eq $hq){'(一致)'}else{'(不一致!)'}), $hq))
}
$L.Add("")
$L.Add("[五] 交付物与脚本")
foreach ($f in 'REPORT.md','DEPLOY_READINESS.md','ROLLBACK_PLAN.md','VERIFY_PLAN.md','SHA256SUMS.txt','GIT_STATUS.txt') {
    $p = Join-Path $Root $f
    $L.Add(("  {0,-22} {1,7} B {2}" -f $f, (S $p), $(if(Test-Path -LiteralPath $p){H $p}else{'(待生成)'})))
}
foreach ($f in 'apply_v3.ps1','rollback_v3.ps1','build_v3.ps1','compile_check_v3.ps1','verify_fixed.ps1','run_elevated_apply.ps1','probe_http.ps1') {
    $p = Join-Path $Root $f
    $L.Add(("  {0,-22} {1,7} B {2}" -f $f, (S $p), (H $p)))
}
$L.Add("")
$L.Add("[六] EVIDENCE")
Get-ChildItem -LiteralPath (Join-Path $Root 'EVIDENCE') -File | Sort-Object Name | ForEach-Object {
    $L.Add(("  {0,-32} {1,7} B {2}" -f $_.Name, $_.Length, (H $_.FullName)))
}
$L -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root 'HASHES.txt') -Encoding UTF8

# SHA256SUMS.txt：交付物/脚本/payload/证据 逐件登记（格式：HASH  长度  相对路径）
$S2 = New-Object System.Collections.Generic.List[string]
$S2.Add("# G22-373 SHA256SUMS  生成=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$S2.Add("# 格式：<SHA256>  <字节数>  <相对 G22-373 的路径>")
$S2.Add("# 不含 gm.pass（口令文件按纪律不登记）")
$S2.Add("")
$S2.Add("[一] 交付文档")
foreach ($f in 'REPORT.md','DEPLOY_READINESS.md','ROLLBACK_PLAN.md','VERIFY_PLAN.md','HASHES.txt','GIT_STATUS.txt') {
    $p = Join-Path $Root $f
    if (Test-Path -LiteralPath $p) { $S2.Add(("{0}  {1}  {2}" -f (H $p), (S $p), $f)) }
}
$S2.Add("")
$S2.Add("[二] 脚本")
foreach ($f in 'apply_v3.ps1','rollback_v3.ps1','build_v3.ps1','compile_check_v3.ps1','verify_fixed.ps1','run_elevated_apply.ps1','probe_http.ps1') {
    $p = Join-Path $Root $f
    if (Test-Path -LiteralPath $p) { $S2.Add(("{0}  {1}  {2}" -f (H $p), (S $p), $f)) }
}
$S2.Add("")
$S2.Add("[三] v3 候选包（payload）")
Get-ChildItem -LiteralPath (Join-Path $Root 'fix_v3\payload\gm') -File | Sort-Object Name | ForEach-Object {
    $S2.Add(("{0}  {1}  fix_v3\payload\gm\{2}" -f (H $_.FullName), $_.Length, $_.Name))
}
$S2.Add("")
$S2.Add("[四] 证据 EVIDENCE")
Get-ChildItem -LiteralPath (Join-Path $Root 'EVIDENCE') -File | Sort-Object Name | ForEach-Object {
    $S2.Add(("{0}  {1}  EVIDENCE\{2}" -f (H $_.FullName), $_.Length, $_.Name))
}
$S2 -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt') -Encoding UTF8
Write-Host ("HASHES.txt = " + (S (Join-Path $Root 'HASHES.txt')) + " B")
Write-Host ("SHA256SUMS.txt = " + (S (Join-Path $Root 'SHA256SUMS.txt')) + " B")
