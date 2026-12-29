# G22-460R-2 门禁级负向控制：注入"两方法不一致"的结果，check.ps1 必须退出码 1 且 C-22 FAIL
# 成功 = 门禁正确拦截（BLOCKED）；失败 = 门禁放过不一致（说明 C-22 仍是提示而非闸门）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2')
$ErrorActionPreference = 'Stop'

$inj = Join-Path $Root 'tests\samples\E_injected_mismatch.json'
$inner = Join-Path $Root 'logs\gate_negative_control_inner.log'
$out = Join-Path $Root 'evidence\E04_gate_negative_control.txt'
$acc = [System.Collections.Generic.List[string]]::new()
function W([string]$t) { $script:acc.Add($t); Write-Output $t }

W 'G22-460R-2 E04 门禁级负向控制（人为制造方法3/方法4 统计差异）'
W ('执行时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
W ('注入样本: ' + $inj + '（仅 onuse_client 一字段不同: M3=1049 / M4=1048）')
W ('注入样本 SHA256: ' + (Get-FileHash -LiteralPath $inj -Algorithm SHA256).Hash)
W ''

$log = & pwsh -NoProfile -File (Join-Path $Root 'scripts\check.ps1') -Root $Root -StatsJson $inj -LogPath $inner 2>&1
$code = $LASTEXITCODE
$c22 = @($log | Where-Object { $_ -like '*C-22*' })
$blocked = ($code -eq 1) -and ($c22.Count -gt 0) -and ((($c22 -join ' ') -like '*[FAIL]*') -or (($c22 -join ' ').Contains('[FAIL]')))

W ('check.ps1 退出码 = ' + $code + '（期望 1）')
W ('EXIT=' + $code)
W 'C-22 输出行:'
foreach ($l in $c22) { W ('  ' + $l) }
W ''
if ($blocked) {
    W 'GATE_BLOCKED: 门禁成功拦截不一致统计（C-22 FAIL，退出码 1）'
    W 'RESULT: PASS（负向控制生效）'
} else {
    W 'GATE_PASSED_BADLY: 门禁未拦截不一致统计，C-22 仍为提示而非闸门'
    W 'RESULT: FAIL（负向控制失效，必须修门禁）'
}
W ''
W '说明: 本次为故意失败运行，其内层日志见 logs\gate_negative_control_inner.log；该次 FAIL 属预期结果，不计入正式双检。'
$acc | Set-Content -LiteralPath $out -Encoding UTF8
if (-not $blocked) { exit 1 }
exit 0
