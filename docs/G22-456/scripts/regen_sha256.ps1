# G22-456 / regen_sha256.ps1
# 重算 SHA256SUMS.txt（排除 CHECK.log 与自身），并重生 EVIDENCE_MANIFEST.csv（含每件证据 SHA256/字节数/用途）。
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-456')
$ErrorActionPreference = 'Stop'
function Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

# ---- 1. EVIDENCE_MANIFEST.csv ----
$purpose = @{
    'E01_baseline.txt'            = 'P0 基线：三端提交 224fa71、备份件与改前哈希、Junction 发现、进程/端口'
    'E02_pack_probe_470SQ.txt'    = 'P1 只读探测 470_SQ.pack：包头参数、itemdb 条目元数据、解码链、sq00443 命中行'
    'E03_pack_itemdb_decoded.txt' = 'P1 包内 itemdb.china.txt 解码全文（8.6MB，供复核 sq00443 及 23 行差异）'
    'E04_post_change_checks.txt'  = 'P2/P3/P4 63 条修改后断言（3 目标 x 21 条）'
    'E05_diff_before_after.txt'   = '修改前后逐行差异（正好 4 行：L16/L111/L128/L129）'
    'E06_items_75_compare.txt'    = 'P4 75 条 AddItemEx 全表与修改前逐条比对'
    'E07_env_baseline.txt'        = '执行环境：用户/主机/pwsh/管理员/仓库 HEAD/三端 main/Junction'
    'E08_pack_vs_loose.txt'       = 'pack 内 itemdb 与 data 松散表行级差异（23 行韩文残留）与 sq00443 两侧取值'
    'E09_rollback_replay.txt'     = '回滚可复算性：备份件在 %TEMP% 沙箱重放补丁 == 现役文件'
}
$rows = @('编号,文件,SHA256,字节数,用途')
foreach ($kv in @(
        @('E01', 'E01_baseline.txt'), @('E02', 'E02_pack_probe_470SQ.txt'), @('E03', 'E03_pack_itemdb_decoded.txt'),
        @('E04', 'E04_post_change_checks.txt'), @('E05', 'E05_diff_before_after.txt'), @('E06', 'E06_items_75_compare.txt'),
        @('E07', 'E07_env_baseline.txt'), @('E08', 'E08_pack_vs_loose.txt'), @('E09', 'E09_rollback_replay.txt'))) {
    $rel = 'evidence/' + $kv[1]
    $fp = Join-Path $Root ('evidence\' + $kv[1])
    if (-not (Test-Path -LiteralPath $fp)) { throw "证据缺失：$rel" }
    $rows += ('{0},{1},{2},{3},"{4}"' -f $kv[0], $rel, (Sha $fp), (Get-Item -LiteralPath $fp).Length, $purpose[$kv[1]])
}
$manPath = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
[IO.File]::WriteAllText($manPath, (($rows -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
"WROTE EVIDENCE_MANIFEST.csv  rows=" + ($rows.Count - 1)

# ---- 2. SHA256SUMS.txt ----
$all = @(Get-ChildItem -LiteralPath $Root -Recurse -File | Where-Object { $_.Name -ne 'CHECK.log' -and $_.Name -ne 'SHA256SUMS.txt' } | Sort-Object FullName)
$lines = @()
foreach ($f in $all) {
    $rel = $f.FullName.Substring($Root.Length + 1) -replace '\\', '/'
    $lines += ('{0}  {1}' -f (Sha $f.FullName), $rel)
}
$sumPath = Join-Path $Root 'SHA256SUMS.txt'
[IO.File]::WriteAllText($sumPath, (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false)))
"WROTE SHA256SUMS.txt  entries=" + $lines.Count
$lines | ForEach-Object { "  " + $_ }
