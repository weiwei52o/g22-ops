# G22-460 迭代门禁：清单 -> SUMS -> check/selfcheck -> CHECK.log -> 复核
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460')
$ErrorActionPreference = 'Stop'

$logs = Join-Path $Root 'logs'
$sums = Join-Path $Root 'SHA256SUMS.txt'
$checkLog = Join-Path $Root 'CHECK.log'
function Write-Sums {
    $files = Get-ChildItem -LiteralPath $Root -Recurse -File |
        Where-Object { $_.FullName -ne $sums -and $_.FullName -notlike "$logs\*" } |
        Sort-Object FullName
    $lines = foreach ($f in $files) {
        '{0}  {1}' -f (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash, $f.FullName
    }
    Set-Content -LiteralPath $sums -Value $lines -Encoding UTF8
    "SHA256SUMS: $($files.Count) 条"
}

& pwsh -NoProfile -File (Join-Path $Root 'scripts\make_manifest.ps1') -Root $Root | Out-Null
Write-Sums

$final1 = 1; $final2 = 1; $finalOut1 = ''; $finalOut2 = ''
for ($round = 1; $round -le 3; $round++) {
    Write-Output ("--- ROUND $round ---")
    $out1 = & pwsh -NoProfile -File (Join-Path $Root 'scripts\check.ps1') -Root $Root 2>&1 | Out-String
    $ec1 = $LASTEXITCODE
    $out2 = & pwsh -NoProfile -File (Join-Path $Root 'scripts\selfcheck.ps1') -Root $Root 2>&1 | Out-String
    $ec2 = $LASTEXITCODE
    Set-Content -LiteralPath (Join-Path $logs ("round{0}_check.log" -f $round)) -Value $out1 -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $logs ("round{0}_selfcheck.log" -f $round)) -Value $out2 -Encoding UTF8
    Write-Output ("round {0}: check EXIT={1}  selfcheck EXIT={2}" -f $round, $ec1, $ec2)

    $final1 = $ec1; $final2 = $ec2; $finalOut1 = $out1; $finalOut2 = $out2
    if ($ec1 -eq 0 -and $ec2 -eq 0) {
        $head = @(
            'G22-460 CHECK.log',
            '任务：蜜蜡翅膀商城配置方案调查（只读）',
            ('生成时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)'),
            '性质：只读调查，未改生产、未启停服务、未跑 BAT、未入游戏',
            ''
        ) -join "`r`n"
        $body = $head + "`r`n[SECTION 1] check.ps1（门禁 31 项）EXIT=$ec1`r`n" + $out1 +
                "`r`n[SECTION 2] selfcheck.ps1（交付自检 10 项）EXIT=$ec2`r`n" + $out2 +
                "`r`n[RESULT] 双检 PASS (check EXIT=0, selfcheck EXIT=0)  `r`n"
        Set-Content -LiteralPath $checkLog -Value $body -Encoding UTF8
        Write-Sums
        # 写入 CHECK.log 之后再做一次写入后复核
        $v1 = & pwsh -NoProfile -File (Join-Path $Root 'scripts\check.ps1') -Root $Root 2>&1 | Out-String
        $vec1 = $LASTEXITCODE
        $v2 = & pwsh -NoProfile -File (Join-Path $Root 'scripts\selfcheck.ps1') -Root $Root 2>&1 | Out-String
        $vec2 = $LASTEXITCODE
        Set-Content -LiteralPath (Join-Path $logs 'verify_after_log_check.log') -Value $v1 -Encoding UTF8
        Set-Content -LiteralPath (Join-Path $logs 'verify_after_log_selfcheck.log') -Value $v2 -Encoding UTF8
        Write-Output ("写入后复核: check EXIT={0}  selfcheck EXIT={1}" -f $vec1, $vec2)
        if ($vec1 -eq 0 -and $vec2 -eq 0) {
            Write-Output 'FINAL RESULT: PASS (双检 + 写入后复核)'
            exit 0
        }
        $final1 = $vec1; $final2 = $vec2
    }
}

Write-Output ("FINAL RESULT: FAIL (check EXIT={0}, selfcheck EXIT={1})" -f $final1, $final2)
Write-Output '见 logs\round*_check.log / round*_selfcheck.log'
exit 1
