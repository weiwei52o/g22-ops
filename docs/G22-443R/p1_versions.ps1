$ErrorActionPreference = 'Stop'
$M = 'D:\G22_CENTER\03_Project_Memory'
$base = Join-Path $M '_backups\003_20261222_162546\01_当前项目状态.md'
$v690 = 'D:\G22_CENTER\07_Deploy\G22-443\backup\01_before_backfill_20261228_103446.md'
$v748 = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\_prewrite\20261228_104106_004\01_当前项目状态.md'   # 751089 之前？先核
$cur  = Join-Path $M '01_当前项目状态.md'
$snap1 = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\20261228_103940_G22-443-加固前基线\files\01_当前项目状态.md'
$snap2 = 'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\20261228_104438_G22-443-收尾\files\01_当前项目状态.md'

function Info($p, $label) {
  if (-not (Test-Path -LiteralPath $p)) { return [pscustomobject]@{ 标签 = $label; 路径 = $p; 存在 = $false } }
  $i = Get-Item -LiteralPath $p
  [pscustomobject]@{
    标签 = $label; 路径 = $p; 存在 = $true; 字节 = $i.Length
    SHA256 = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    H2 = ([regex]::Matches([IO.File]::ReadAllText($p, [Text.Encoding]::UTF8), '(?m)^## ')).Count
    最后写 = $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
  }
}
$rows = @(
  (Info $base 'V1 12-21 17:42 快照底本'),
  (Info $v690 'V2 442 还原+442条目+⚠说明（回填前）'),
  (Info $snap1 'V2b 443 基线快照内 01'),
  (Info $snap2 'V4 443 收尾快照内 01'),
  (Info $cur 'V5 现行 01')
)
$rows | Format-List
$rows | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-443R\evidence\p1_versions.json' -Encoding utf8

# 结构保全证明：底本每个二级标题是否都在现行文件里
$tb = [IO.File]::ReadAllText($base, [Text.Encoding]::UTF8)
$tc = [IO.File]::ReadAllText($cur, [Text.Encoding]::UTF8)
$hb = [regex]::Matches($tb, '(?m)^## .*$') | ForEach-Object { $_.Value.Trim() }
$hc = [regex]::Matches($tc, '(?m)^## .*$') | ForEach-Object { $_.Value.Trim() }
$miss = @($hb | Where-Object { $hc -notcontains $_ })
"底本 H2 = $($hb.Count)；现行 H2 = $($hc.Count)；缺失 = $($miss.Count)"
$miss | Select-Object -First 10 | ForEach-Object { "  MISS: $_" }
# 底本正文是否整体包含（除插入段）：去掉插入段后是否逐字符等于底本+442段
$markers = @('ℹ **回填说明', '〔事故重建条目·非原文〕')
"现行是否含 442 段标记 CHG-20261228-004：$($tc.Contains('CHG-20261228-004'))"
"现行是否含 443 段标记 CHG-20261228-005：$($tc.Contains('CHG-20261228-005'))"
"现行是否含 442 的 ⚠ 说明：$($tc.Contains('⚠ **文件丢失与重建说明'))"
