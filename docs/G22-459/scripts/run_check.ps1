# G22-459 门禁执行器（run_check.ps1）—— 迭代至双检全 PASS，并生成本轮 CHECK.log
# 说明：CHECK.log 由本脚本用「全 PASS 那一轮」的实测输出写入；任何失败轮次的输出都保留在 logs\ 下，不删除。
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-459'
)
$ErrorActionPreference = 'Stop'
$logs = Join-Path $Root 'logs'
if (-not (Test-Path -LiteralPath $logs)) { New-Item -ItemType Directory -Path $logs -Force | Out-Null }
$logPath = Join-Path $Root 'CHECK.log'

function RunPs1([string]$file) {
    $out = & pwsh -NoProfile -File (Join-Path $Root "scripts\$file") 2>&1
    @{ text = ($out | Out-String); code = $LASTEXITCODE; exit = $LASTEXITCODE }
}

function Regen-Sums {
    $lines = @(
        Get-ChildItem -LiteralPath $Root -Recurse -File |
            Where-Object { $_.Name -ne 'SHA256SUMS.txt' -and $_.FullName -notlike "*\logs\*" } |
            Sort-Object FullName | ForEach-Object {
                $rel = $_.FullName.Substring($Root.Length + 1)
                "$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)  $rel"
            }
    )
    $lines | Set-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt') -Encoding ascii
    return $lines.Count
}

if (-not (Test-Path -LiteralPath $logPath)) {
    "G22-459 CHECK.log 引导占位（由 run_check.ps1 覆盖为实测版）`r`nSELFCHECK 尚未执行`r`nEXIT=BOOTSTRAP" |
        Set-Content -LiteralPath $logPath -Encoding utf8
}

$done = $false
for ($i = 1; $i -le 3; $i++) {
    $cnt = Regen-Sums
    $c = RunPs1 'check.ps1'
    $s = RunPs1 'selfcheck.ps1'
    "轮次 $i : SHA256SUMS=$cnt  check EXIT=$($c.code) selfcheck EXIT=$($s.code)"
    $c.text | Set-Content -LiteralPath "$logs\iter${i}_check.log" -Encoding utf8
    $s.text | Set-Content -LiteralPath "$logs\iter${i}_selfcheck.log" -Encoding utf8

    if ($c.code -eq 0 -and $s.code -eq 0) {
        # 用全 PASS 的实测输出写 CHECK.log
        $sb = New-Object Text.StringBuilder
        [void]$sb.AppendLine('G22-459 CHECK.log — 门禁实测记录（可独立复核）')
        [void]$sb.AppendLine("生成时间(本地): $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  时区: Asia/Shanghai")
        [void]$sb.AppendLine("执行主机: $env:COMPUTERNAME  用户: $env:USERNAME  PowerShell: $($PSVersionTable.PSVersion)")
        [void]$sb.AppendLine("交付根目录: $Root")
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('【执行说明】')
        [void]$sb.AppendLine('  本文件由 scripts\run_check.ps1 生成：每次迭代先刷新 SHA256SUMS.txt，再跑 check.ps1 与 selfcheck.ps1，')
        [void]$sb.AppendLine('  取"双检均全 PASS"那一轮的原始输出写入本文件（未做任何改写）。失败轮次输出保留在 logs\iterN_*.log。')
        [void]$sb.AppendLine("  本次写入轮次: $i")
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('==================== SECTION 1: check.ps1 实测输出 ====================')
        [void]$sb.AppendLine($c.text)
        [void]$sb.AppendLine("CHECK EXIT=$($c.code)")
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('==================== SECTION 2: selfcheck.ps1 实测输出 ====================')
        [void]$sb.AppendLine($s.text)
        [void]$sb.AppendLine("SELFCHECK EXIT=$($s.code)")
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('RESULT: 双检 PASS（check 退出码 0，selfcheck 退出码 0）')
        $sb.ToString() | Set-Content -LiteralPath $logPath -Encoding utf8

        # 写入后刷新清单并做最终一致性复核
        $cnt2 = Regen-Sums
        $cv = RunPs1 'check.ps1'
        $sv = RunPs1 'selfcheck.ps1'
        $cv.text | Set-Content -LiteralPath "$logs\verify_check.log" -Encoding utf8
        $sv.text | Set-Content -LiteralPath "$logs\verify_selfcheck.log" -Encoding utf8
        "写入后复核: SHA256SUMS=$cnt2 check EXIT=$($cv.code) selfcheck EXIT=$($sv.code)"
        if ($cv.code -eq 0 -and $sv.code -eq 0) { $done = $true; break }
    } else {
        # 让 CHECK.log 至少反映本轮真实结果，便于下一轮 L-01/X-04 判定
        $sb = New-Object Text.StringBuilder
        [void]$sb.AppendLine('G22-459 CHECK.log — 中间轮次（尚未达成双 PASS）')
        [void]$sb.AppendLine("轮次 $i  check EXIT=$($c.code)  selfcheck EXIT=$($s.code)")
        [void]$sb.AppendLine('==================== check.ps1 ====================')
        [void]$sb.AppendLine($c.text)
        [void]$sb.AppendLine("CHECK EXIT=$($c.code)")
        [void]$sb.AppendLine('==================== selfcheck.ps1 ====================')
        [void]$sb.AppendLine($s.text)
        [void]$sb.AppendLine("SELFCHECK EXIT=$($s.code)")
        $sb.ToString() | Set-Content -LiteralPath $logPath -Encoding utf8
    }
}

if ($done) { "RUN_CHECK RESULT=PASS"; "EXIT=0"; exit 0 } else { "RUN_CHECK RESULT=FAIL"; "EXIT=1"; exit 1 }
