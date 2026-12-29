# G22-460R-2 一键执行：统计 -> 回归 -> 门禁负向控制 -> 清单 -> 双检 -> CHECK.log
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2',
    [int]$Round = 1
)
$ErrorActionPreference = 'Stop'
$logs = Join-Path $Root 'logs'
New-Item -ItemType Directory -Path $logs -Force | Out-Null

$sections = [System.Collections.Generic.List[string]]::new()
function W([string]$t) { $script:sections.Add($t); Write-Output $t }

W '=============================================================='
W ('G22-460R-2 CHECK  Round=' + $Round + '   ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
W ('Root = ' + $Root)
W '=============================================================='

W ''
W '[0] 原始失败日志归集'
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\collect_prev_logs.ps1') -Root $Root 2>&1
$c0 = $LASTEXITCODE
foreach ($l in $o) { W ('  ' + $l) }
W ('  退出码 = ' + $c0)

W ''
W '[1] 生产 itemdb 双方法统计（方法3 逐节点 / 方法4 XmlReader）'
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\xml_stats.ps1') -Root $Root 2>&1
$c1 = $LASTEXITCODE
foreach ($l in $o) { W ('  ' + $l) }
W ('  退出码 = ' + $c1)

W ''
W '[2] 回归测试 A/B/C/D/F + 负向控制 N-1..N-5'
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\regress_xml_stats.ps1') -Root $Root 2>&1
$c2 = $LASTEXITCODE
$o | Set-Content -LiteralPath (Join-Path $logs ("round{0}_regression.log" -f $Round)) -Encoding UTF8
foreach ($l in $o) { W ('  ' + $l) }
W ('  退出码 = ' + $c2)

W ''
W '[3] 门禁级负向控制（注入不一致 -> check.ps1 必须 FAIL）'
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\gate_negative_control.ps1') -Root $Root 2>&1
$c3 = $LASTEXITCODE
# 只摘录结论行，避免把"预期内的 C-22 FAIL 文本"混进正式 CHECK.log 干扰 X-05
$o | Set-Content -LiteralPath (Join-Path $logs ("round{0}_gate_negative.log" -f $Round)) -Encoding UTF8
foreach ($l in $o) {
    if ($l -match '注入样本|退出码 =|GATE_BLOCKED|GATE_PASSED_BADLY|RESULT:') { W ('  ' + $l) }
}
W ('  完整输出见 logs\round' + $Round + '_gate_negative.log 与 evidence\E04_gate_negative_control.txt')
W ('  退出码 = ' + $c3 + '（0 = 门禁成功拦截）')

W ''
W '[4] 生成 EVIDENCE_MANIFEST.csv 与 SHA256SUMS.txt'
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\make_manifest.ps1') -Root $Root 2>&1
$c4 = $LASTEXITCODE
foreach ($l in $o) { W ('  ' + $l) }
W ('  退出码 = ' + $c4)

W ''
W '[5] 门禁检查 check.ps1'
$chkLog = Join-Path $logs ("round{0}_check.log" -f $Round)
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\check.ps1') -Root $Root -LogPath $chkLog 2>&1
$c5 = $LASTEXITCODE
foreach ($l in $o) { W ('  ' + $l) }

W ''
W '[6] 自检 selfcheck.ps1'
$sfLog = Join-Path $logs ("round{0}_selfcheck.log" -f $Round)
$o = & pwsh -NoProfile -File (Join-Path $Root 'scripts\selfcheck.ps1') -Root $Root -LogPath $sfLog 2>&1
$c6 = $LASTEXITCODE
foreach ($l in $o) { W ('  ' + $l) }

W ''
W '--------------------------------------------------------------'
W ('退出码汇总: 归集=' + $c0 + ' 统计=' + $c1 + ' 回归=' + $c2 + ' 负向控制=' + $c3 + ' 清单=' + $c4 + ' 门禁=' + $c5 + ' 自检=' + $c6)
$allOk = ($c0 -eq 0) -and ($c1 -eq 0) -and ($c2 -eq 0) -and ($c3 -eq 0) -and ($c4 -eq 0) -and ($c5 -eq 0) -and ($c6 -eq 0)
W ('ROUND' + $Round + ' RESULT: ' + $(if ($allOk) { 'PASS' } else { 'FAIL' }))
$sections | Set-Content -LiteralPath (Join-Path $Root 'CHECK.log') -Encoding UTF8

if (-not $allOk) { exit 1 }
exit 0
