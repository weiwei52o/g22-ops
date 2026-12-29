# G22-460R-2 清单生成：动态扫描 证据/脚本/文档 三类，避免手写编号漂移
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-2')
$ErrorActionPreference = 'Stop'

function SourceOf([string]$rel) {
    if ($rel -like 'evidence\E02_xml_stats_v2*') { return 'scripts\xml_stats.ps1 读取生产 itemdb.xml（只读）生成' }
    if ($rel -like 'evidence\E03_regression_report.txt') { return 'scripts\regress_xml_stats.ps1 生成' }
    if ($rel -like 'evidence\E04_gate_negative_control.txt') { return 'scripts\gate_negative_control.ps1 生成' }
    if ($rel -like 'evidence\E01_r1_failure_logs.txt') { return 'D:\G22_CENTER\07_Deploy\G22-460R-1\logs 原始失败日志逐字节复制' }
    if ($rel -like 'tests\samples\*') { return '本任务构造的可控测试样本（仅在 460R-2\tests）' }
    if ($rel -like 'scripts\*') { return '本任务脚本' }
    if ($rel -like '*.md') { return '本任务文档' }
    return '本任务产物'
}

$e = @(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File | Where-Object { $_.Extension -in '.txt', '.json' } | Sort-Object Name)
$s = @(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -Filter *.ps1 -File | Sort-Object Name)
$d = @(Get-ChildItem -LiteralPath $Root -Filter *.md -File | Sort-Object Name)

$list = [System.Collections.Generic.List[object]]::new()
$i = 0
foreach ($f in $e) { $i++; $rel = 'evidence\' + $f.Name; $list.Add([pscustomobject]@{ ID = ('E-{0:D2}' -f $i); Category = 'E'; RelPath = $rel; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash; Source = (SourceOf $rel); Bytes = $f.Length }) }
$i = 0
foreach ($f in $s) { $i++; $rel = 'scripts\' + $f.Name; $list.Add([pscustomobject]@{ ID = ('S-{0:D2}' -f $i); Category = 'S'; RelPath = $rel; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash; Source = (SourceOf $rel); Bytes = $f.Length }) }
$i = 0
foreach ($f in $d) { $i++; $rel = $f.Name; $list.Add([pscustomobject]@{ ID = ('D-{0:D2}' -f $i); Category = 'D'; RelPath = $rel; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash; Source = (SourceOf $rel); Bytes = $f.Length }) }

# tests\samples 单独归入 E 类尾部（样本本体，作为可复核测试输入）
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $Root 'tests\samples') -File | Sort-Object Name)) {
    $i++
    $rel = 'tests\samples\' + $f.Name
    $list.Add([pscustomobject]@{ ID = ('E-{0:D2}' -f $i); Category = 'E'; RelPath = $rel; SHA256 = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash; Source = (SourceOf $rel); Bytes = $f.Length })
}

$csv = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
$list | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8

$sumLines = [System.Collections.Generic.List[string]]::new()
foreach ($r in $list) { $sumLines.Add($r.SHA256 + '  ' + $r.RelPath) }
$sumLines | Set-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt') -Encoding UTF8

Write-Output ('manifest 行数 = ' + $list.Count + '  (E=' + @($list | Where-Object { $_.Category -eq 'E' }).Count + ' S=' + @($list | Where-Object { $_.Category -eq 'S' }).Count + ' D=' + @($list | Where-Object { $_.Category -eq 'D' }).Count + ')')
Write-Output ('scripts\*.ps1 实际条数 = ' + $s.Count)
exit 0
