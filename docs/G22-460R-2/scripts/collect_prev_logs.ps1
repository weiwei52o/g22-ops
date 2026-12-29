# G22-460R-2 原始失败日志归集（来自 460R-1 的真实 FAIL 轮，逐字节复制，不修改来源）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2')
$ErrorActionPreference = 'Stop'
$src = 'D:\G22_CENTER\07_Deploy\G22-460R-1\logs'
$files = @('round2_check.log', 'round2_selfcheck.log', 'round3_check.log', 'round3_selfcheck.log')
$acc = [System.Collections.Generic.List[string]]::new()
$acc.Add('G22-460R-2 E01 原始失败日志归集（来源: 460R-1 真实 FAIL 轮，逐字节复制）')
$acc.Add('归集时间: ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' (Asia/Shanghai)')
$acc.Add('说明: 460R-1 早期轮的 X-04（CHECK.log 未生成）判定为 FAIL，属真实记录，保留不删、不改写为 PASS。')
$acc.Add('')
foreach ($f in $files) {
    $p = Join-Path $src $f
    if (-not (Test-Path -LiteralPath $p)) { $acc.Add("!! 缺失: $p"); continue }
    $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $len = (Get-Item -LiteralPath $p).Length
    $acc.Add(('=' * 70))
    $acc.Add("来源文件: $p")
    $acc.Add("SHA256: $h    字节: $len")
    $acc.Add(('-' * 70))
    foreach ($l in (Get-Content -LiteralPath $p -Encoding UTF8)) { $acc.Add($l) }
    $acc.Add('')
}
$out = Join-Path $Root 'evidence\E01_r1_failure_logs.txt'
$acc | Set-Content -LiteralPath $out -Encoding UTF8
Write-Output ('归集完成: ' + $out + ' 字节=' + (Get-Item -LiteralPath $out).Length)
exit 0
