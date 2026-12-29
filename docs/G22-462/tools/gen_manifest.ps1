# G22-462 gen_manifest.ps1 -- generates EVIDENCE_MANIFEST.csv + SHA256SUMS.txt (read-only on Production)
param(
  [string]$BaseDir = 'D:\G22_CENTER\07_Deploy\G22-462'
)
$ErrorActionPreference = 'Stop'
$now = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$docMap = @{
  'REPORT.md'             = 'MAIN|报告正文'
  'OPEN_ISSUES.csv'       = 'MAIN|剩余问题总表'
  'NEXT_FIX_PLAN.md'      = 'MAIN|下一批修复建议'
  'BLOCKED_ITEMS.md'      = 'MAIN|阻塞与证据不足项'
  'evidence\LIVE_DEPLOY_STATE.csv'                    = 'EVID|12 目标文件当前哈希 vs R3 AfterSHA256'
  'evidence\PROBE_API_STATS.txt'                      = 'EVID|API 大小写敏感统计/rewardview/IsNull 范式'
  'evidence\PROBE_FIELDQUEST_05.txt'                  = 'EVID|G419-05 QuestZone 21 条 + 尾分号'
  'evidence\PROBE_ITEMDB_VERSIONS.txt'                = 'EVID|G419-06 itemdb 四版本条目/ID/保护ID'
  'evidence\PROBE_DUNGEONDB_MISSING.txt'              = 'EVID|DungeonDB 83/316/648 引用缺失核对'
  'evidence\PROBE_RUNTIME_STATE.txt'                   = 'EVID|进程/端口/日志/今日写入'
  'evidence\PROBE_SHUTDOWN.txt'                        = 'EVID|端口归属/dmp/应用错误事件'
  'evidence\PROBE_NPCCLIENT_LOGS.txt'                  = 'EVID|NpcClient 日志关键字计数'
  'evidence\HASH_TABLE.csv'                            = 'EVID|FQS/itemdb/AU三表 完整 SHA256 对照'
  'evidence\SRC_comReward_RewardMessage.txt'           = 'SRC |comReward.RewardMessage 源码摘录'
  'evidence\SRC_prop_event_OnExchangeWishToGift.txt'   = 'SRC |prop_event.OnExchangeWishToGift 源码摘录'
  'evidence\SRC_effecttool_UpdateTool.txt'              = 'SRC |effecttool.UpdateTool 源码摘录'
}
$rows = New-Object System.Collections.Generic.List[object]
$i = 0
foreach ($k in $docMap.Keys | Sort-Object) {
  $p = Join-Path $BaseDir $k
  if (-not (Test-Path -LiteralPath $p)) { continue }
  $it = Get-Item -LiteralPath $p
  $i++
  $rows.Add([pscustomobject]@{
    ID          = ('E{0:D2}' -f $i)
    Kind        = $docMap[$k].Split('|')[0].Trim()
    RelPath     = $k
    Bytes       = $it.Length
    SHA256      = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    FileMTime   = $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    RegisteredAt= $now
    Note        = $docMap[$k].Split('|')[1]
  })
}
$rows | Export-Csv -LiteralPath (Join-Path $BaseDir 'EVIDENCE_MANIFEST.csv') -NoTypeInformation -Encoding UTF8

# SHA256SUMS.txt  (sha256 * relpath)
$sums = New-Object System.Collections.Generic.List[string]
foreach ($r in $rows) { $sums.Add(('{0} *{1}' -f $r.SHA256, $r.RelPath)) }
$sums | Set-Content -LiteralPath (Join-Path $BaseDir 'SHA256SUMS.txt') -Encoding ASCII
Write-Output ("manifest rows={0} at {1}" -f $rows.Count, $now)
