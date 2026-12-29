# G22-460R-1 证据/产物清单生成（EVIDENCE_MANIFEST.csv）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-460R-1')
$ErrorActionPreference = 'Stop'

$script:acc = [System.Collections.Generic.List[object]]::new()
function Add($id, $rel, $source, $note) {
    $full = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $full)) { throw "清单项缺失: $rel" }
    $script:acc.Add([pscustomobject]@{
        id     = $id
        path   = $full
        sha256 = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
        source = $source
        note   = $note
    })
}

Add 'E-01' 'evidence\E02_ORIGINAL_ERROR.txt'        'G22-460 交付原样复制' '460 E02 原文（保留错误的 onuse_client=0）'
Add 'E-02' 'evidence\E02R_xml_stats_corrected.txt'  'Production itemdb 只读解析' '四方法统计与交叉判定（1049 / 0）'
Add 'E-03' 'evidence\E12_expire_scope.txt'          'mint 脚本 + 官方 NPC 脚本只读' '期限三层分离（无 expire / expiring / BLOCKED）'
Add 'E-04' 'evidence\E13_price_currency_scope.txt'  'itemdb + mint + 460 E05 只读' '货币未确认、比值离散度、官方锚点'
Add 'E-05' 'evidence\E14_id_mapping.txt'            '460 与本目录脚本/清单只读' '门禁编号一致性映射'

Add 'S-01' 'scripts\xml_stats.ps1'         '本任务产物' '补正 1：XML 转义统计（可重跑）'
Add 'S-02' 'scripts\collect_corrections.ps1' '本任务产物' '补正 2/3/4 证据采集'
Add 'S-03' 'scripts\make_manifest.ps1'     '本任务产物' '清单生成'
Add 'S-04' 'scripts\check.ps1'             '本任务产物' '门禁 33 项'
Add 'S-05' 'scripts\selfcheck.ps1'         '本任务产物' '交付自检 10 项'
Add 'S-06' 'scripts\run_check.ps1'         '本任务产物' '迭代执行 + CHECK.log + 刷清单'

Add 'D-01' 'REPORT.md'         '本任务产物' '补正报告'
Add 'D-02' 'CORRECTION_LOG.md' '本任务产物' '逐项补正记录'
Add 'D-03' 'ROLLBACK.md'       '本任务产物' '只读补正，无生产回滚（P-11..P-19）'

$csv = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
$script:acc | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
"EVIDENCE_MANIFEST.csv 已生成: $($script:acc.Count) 行"
$script:acc | ForEach-Object { '{0}  {1}' -f $_.id, $_.note }
