# G22-464 make_sums : 证据清单与全量校验和
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-464'
$ev   = "$root\evidence"

$desc = @{
  'FUNCTION_EXTERNAL_EQUALITY.txt' = '函数外字节一致性判定（含函数首偏移、前后全等、尾部SHA256）'
  'R2_BUILD_STATS.csv'             = 'R2 构建统计（bytes/sha256/编码/BOM/CRLF/裸LF/前后段全等）'
  'SRC_UpdateTool_raw.txt'         = 'effecttool.mint 的 UpdateTool 原文段'
  'EFFECTTOOL_CALLSITE.txt'        = '30000011 全库引用分布 + effecttool 调用点上下文 + UpdateTool 全文'
  'REMOVEITEMCLS_RETURN_SAMPLES.txt' = '双参 RemoveItemCls 接收/判断返回值的样本'
  'REMOVEITEMCLS_SEMANTICS.txt'    = 'RemoveItemCls 调用形态统计、原生签名、无实例级API、ItemDropMgr使用面'
  'ITEMDROPTYPE_INSTANCES.csv'      = '六实例 ItemDropType.xml 的字节/时间/哈希'
  'ITEMDROPTYPE_DIFF_SUMMARY.txt'   = '三版行集字段对照与 771 条差异分布/样本'
  'ITEMDB_KEY_PROPS.csv'           = '关键道具属性（30000011/40000041/40100013/51070/50100950/60010031 等）'
}

$rows = @()
Get-ChildItem -LiteralPath $ev -File | Sort-Object Name | ForEach-Object {
  $d = $desc[$_.Name]
  if (-not $d) { $d = '（未登记说明）' }
  $rows += [pscustomobject]@{
    file = $_.Name
    bytes = $_.Length
    sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash
    description = $d
    mtime = $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
  }
}
$rows | Export-Csv -Path "$root\EVIDENCE_MANIFEST.csv" -NoTypeInformation -Encoding UTF8

# 全量校验和（排除 logs 与 tools\_tmp）
$all = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {
  $_.FullName -notmatch '\\logs\\' -and $_.FullName -notmatch '\\_tmp\\' -and $_.Name -ne 'SHA256SUMS.txt'
} | Sort-Object FullName
$lines = @()
foreach ($f in $all) {
  $rel = $f.FullName.Substring($root.Length + 1)
  $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $f.FullName).Hash
  $lines += ("{0}  {1}  {2}" -f $h, $f.Length, $rel)
}
[IO.File]::WriteAllLines("$root\SHA256SUMS.txt", $lines, (New-Object Text.UTF8Encoding($false)))
Write-Host ("evidence files = " + $rows.Count)
Write-Host ("sums entries   = " + $lines.Count)
$rows | Format-Table -AutoSize file,bytes | Out-String -Width 120
