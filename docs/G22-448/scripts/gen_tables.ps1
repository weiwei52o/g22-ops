# G22-448 生成交付表格与证据（只读；仅写本任务目录）
# 输入：work\zips_cloud_rows.json（云盘索引库副本查询结果）
# 输出：ZIP_INVENTORY.csv / SHA256_MANIFEST.csv / SOURCE_EVIDENCE.csv / MISSING_ORIGINALS.csv
#       evidence\E01_cloud_index_rows.txt / E02_local_absence.txt
$ErrorActionPreference = 'Stop'
$dlv = 'D:\G22_CENTER\07_Deploy\G22-448'
$stg = 'D:\G22_ARCHIVE_STAGING\G22-448'
$db  = 'D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\syncdiskDatabase\36a8fe20a8c8699a5184188b5371eba0\3350448\1652224BA4AE981B0B87D7964A3C62B3\syncComplete.db'
$dbh = (Get-FileHash -Algorithm SHA256 -LiteralPath $db).Hash.ToUpper()

$rows = Get-Content -LiteralPath "$dlv\work\zips_cloud_rows.json" -Raw -Encoding utf8 | ConvertFrom-Json
$order = @(
  'publish.zip','wwwroot.zip','wwwroot1.zip','sqlbak最后备份.zip','sqlbak空数据库.zip',
  'Redis-x64-3.2.100.zip','充值系统源码.zip','排行榜服务器代码.zip','新版登录器和源码 仿官方样式.zip'
)

# 云端索引行（E01）
$e1 = New-Object System.Collections.Generic.List[string]
$e1.Add('G22-448 云端索引行提取（只读，来源：天翼云盘本地同步索引库副本）')
$e1.Add('DB_PATH : ' + $db)
$e1.Add('DB_SHA256: ' + $dbh)
$e1.Add('DB_BYTES : ' + (Get-Item -LiteralPath $db).Length)
$e1.Add('QUERY_AT : ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$e1.Add('')
$e1.Add('FileName | CloudPath | Size | SID | Status | SyncTime(ms) | SyncTime(CST) | Hits')
$map = @{}
foreach ($n in $order) {
  $hit = $rows.$n
  $cnt = if ($null -eq $hit) { 0 } else { @($hit).Count }
  if ($cnt -eq 1) {
    $r = @($hit)[0]
    $cst = [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$r.syncTime).ToOffset([TimeSpan]::FromHours(8)).ToString('yyyy-MM-dd HH:mm:ss')
    $map[$n] = @{ path = $r.path; size = [int64]$r.size; sid = [string]$r.sid; status = [int]$r.status; t = $cst }
    $e1.Add(('{0} | {1} | {2} | {3} | {4} | {5} | {6} | 1' -f $n, $r.path, $r.size, $r.sid, $r.status, $r.syncTime, $cst))
  } else {
    $map[$n] = @{ path = ''; size = -1; sid = ''; status = -1; t = '' }
    $e1.Add(('{0} | <NONE> | | | | | | {1}' -f $n, $cnt))
  }
}
Set-Content -LiteralPath "$dlv\evidence\E01_cloud_index_rows.txt" -Value $e1 -Encoding utf8

# 本地四根复核（E02）
$roots = @('D:\G22_CENTER','D:\G22_ORIGINAL_ARCHIVE','D:\g22','D:\天翼云盘','D:\G22_ARCHIVE_STAGING')
$e2 = New-Object System.Collections.Generic.List[string]
$e2.Add('G22-448 本地存在性复核（只读递归按文件名，含新建暂存目录）')
$e2.Add('SCAN_AT : ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$e2.Add('ROOTS   : ' + ($roots -join ' | '))
$e2.Add('')
$e2.Add('FileName | Hits | Paths')
$localHit = @{}
foreach ($n in $order) {
  $found = @()
  foreach ($r in $roots) {
    if (Test-Path -LiteralPath $r) {
      $h = Get-ChildItem -LiteralPath $r -Recurse -File -Filter $n -ErrorAction SilentlyContinue
      foreach ($x in $h) { $found += ($x.FullName + ' (' + $x.Length + ' B)') }
    }
  }
  $localHit[$n] = @($found)
  $e2.Add(('{0} | {1} | {2}' -f $n, @($found).Count, ($(if (@($found).Count -eq 0) { '<none>' } else { ($found -join ' ; ') }))))
}
Set-Content -LiteralPath "$dlv\evidence\E02_local_absence.txt" -Value $e2 -Encoding utf8

# 取件结果登记
$ret = @{}
if (Test-Path -LiteralPath "$dlv\work\retrieved.json") {
  $rj = Get-Content -LiteralPath "$dlv\work\retrieved.json" -Raw -Encoding utf8 | ConvertFrom-Json
  foreach ($p in $rj.PSObject.Properties) { $ret[$p.Name] = $p.Value }
}

# ZIP_INVENTORY.csv
$inv = New-Object System.Collections.Generic.List[object]
$i = 0
foreach ($n in $order) {
  $i++
  $m = $map[$n]
  $got = $ret.ContainsKey($n)
  $inv.Add([pscustomobject][ordered]@{
    No                 = $i
    FileName           = $n
    CloudPath          = $m.path
    CloudSize_20261223 = $(if ($m.size -ge 0) { $m.size } else { '' })
    CloudSID           = $m.sid
    CloudIndexTime     = $m.t
    Retrieved          = $(if ($got) { 'YES' } else { 'NO' })
    LocalPath          = $(if ($got) { $ret[$n].path } else { '' })
    LocalBytes         = $(if ($got) { $ret[$n].bytes } else { '' })
    SizeMatch          = $(if ($got) { $(if ([int64]$ret[$n].bytes -eq $m.size) { 'MATCH' } else { 'MISMATCH' }) } else { 'N/A' })
    SHA256             = $(if ($got) { $ret[$n].sha256 } else { 'N/A' })
    ZipOpenable        = $(if ($got) { $ret[$n].zip } else { 'NOT TESTED' })
    Status             = $(if ($got) { 'CONFIRMED' } else { 'BLOCKED' })
    Blocker            = $(if ($got) { '' } else { 'CLOUD_SESSION_UNAVAILABLE' })
    Note               = $(if ($got) { '网页端取件成功，独立暂存，未进入生产' } else { '云盘网页端未登录、用户接管请求超时，本轮未取件；不使用旧版/重建件冒充实物' })
  })
}
$inv | Export-Csv -LiteralPath "$dlv\ZIP_INVENTORY.csv" -NoTypeInformation -Encoding UTF8

# SHA256_MANIFEST.csv（含 1 行索引库证据件）
$sha = New-Object System.Collections.Generic.List[object]
$sha.Add([pscustomobject][ordered]@{ Kind='CLOUD_INDEX_DB'; Name=(Split-Path $db -Leaf); Bytes=(Get-Item -LiteralPath $db).Length; SHA256=$dbh; Status='CONFIRMED'; Note='只读打开取证，未修改' })
foreach ($n in $order) {
  $got = $ret.ContainsKey($n)
  $sha.Add([pscustomobject][ordered]@{ Kind='ZIP_ORIGINAL'; Name=$n; Bytes=$(if ($got) { $ret[$n].bytes } else { '' }); SHA256=$(if ($got) { $ret[$n].sha256 } else { 'N/A' }); Status=$(if ($got) { 'CONFIRMED' } else { 'BLOCKED' }); Note=$(if ($got) { '独立暂存副本，来源见 SOURCE_EVIDENCE.csv' } else { '未取到实物，不产出哈希（不以其他版本冒充）' }) })
}
$sha | Export-Csv -LiteralPath "$dlv\SHA256_MANIFEST.csv" -NoTypeInformation -Encoding UTF8

# SOURCE_EVIDENCE.csv
$src = New-Object System.Collections.Generic.List[object]
foreach ($n in $order) {
  $m = $map[$n]
  $src.Add([pscustomobject][ordered]@{
    FileName        = $n
    EvidenceType    = 'CLOUD_SYNC_INDEX_ROW'
    EvidenceFile    = $db
    EvidenceSHA256  = $dbh
    CloudPath       = $m.path
    CloudSize       = $(if ($m.size -ge 0) { $m.size } else { '' })
    CloudSID        = $m.sid
    CloudStatus     = $m.status
    CloudIndexTime  = $m.t
    LocalCopy       = $(if (@($localHit[$n]).Count -eq 0) { 'NONE' } else { (@($localHit[$n]) -join ' ; ') })
    RetrievedCopy   = $(if ($ret.ContainsKey($n)) { 'YES' } else { 'NO' })
    Conclusion      = $(if ($ret.ContainsKey($n)) { '原件已取回并核验' } else { '云端登记存在且尺寸可追溯；实物待取件，本轮不判定内容' })
  })
}
$src | Export-Csv -LiteralPath "$dlv\SOURCE_EVIDENCE.csv" -NoTypeInformation -Encoding UTF8

# MISSING_ORIGINALS.csv
$mo = New-Object System.Collections.Generic.List[object]
$i = 0
foreach ($n in $order) {
  $i++
  $got = $ret.ContainsKey($n)
  if ($got) { continue }
  $mo.Add([pscustomobject][ordered]@{
    No              = $i
    FileName        = $n
    Blocker         = 'CLOUD_SESSION_UNAVAILABLE'
    Reason          = '天翼云盘网页端未登录；内置浏览器登录接管请求两次被跳过、一次 interaction_timeout'
    Evidence        = 'evidence\E01_cloud_index_rows.txt 行 ' + $n
    Severity        = 'NOT RECOVERED_THIS_ROUND'
    NextAction      = '用户完成云盘登录后执行 G22-448B 增量取件：逐项下载 → 尺寸与索引比对 → SHA256 → ZIP 结构抽检'
    NotSubstituted  = 'YES'
  })
}
if ($mo.Count -eq 0) {
  $mo.Add([pscustomobject][ordered]@{ No=''; FileName='<none>'; Blocker=''; Reason='9 项全部取回'; Evidence=''; Severity=''; NextAction=''; NotSubstituted='' })
}
$mo | Export-Csv -LiteralPath "$dlv\MISSING_ORIGINALS.csv" -NoTypeInformation -Encoding UTF8

"generated:"
Get-ChildItem -LiteralPath $dlv -File | Select-Object Name, Length | Format-Table -AutoSize | Out-String
