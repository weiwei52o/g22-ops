# G22-448 check：交付件结构、状态口径、生产零变动硬校验
# 用法：pwsh -File check.ps1   （全 PASS 才 exit 0）
$ErrorActionPreference = 'Stop'
$dlv = 'D:\G22_CENTER\07_Deploy\G22-448'
$stg = 'D:\G22_ARCHIVE_STAGING\G22-448'
$prod = 'D:\G22_CENTER\01_Server\Production'
$fail = 0
function Say([string]$tag, [string]$msg) { "{0} {1}" -f $tag, $msg }
function Check([bool]$ok, [string]$msg) {
  if ($ok) { Say '[PASS]' $msg } else { Say '[FAIL]' $msg; $script:fail++ }
}

Say '=== G22-448 check ===' ''
Say 'RUN_AT' ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))

# 1 交付件
foreach ($f in @('REPORT.md','ZIP_INVENTORY.csv','SHA256_MANIFEST.csv','SOURCE_EVIDENCE.csv','MISSING_ORIGINALS.csv','ROLLBACK.md')) {
  $p = Join-Path $dlv $f
  Check (Test-Path -LiteralPath $p) ("deliverable $f ({0} B)" -f (Get-Item -LiteralPath $p).Length)
}
foreach ($f in @('evidence\E01_cloud_index_rows.txt','evidence\E02_local_absence.txt','evidence\E03_env_protection_baseline.txt')) {
  Check (Test-Path -LiteralPath (Join-Path $dlv $f)) "evidence $f"
}

# 2 CSV 行数与状态口径
$inv = Import-Csv -LiteralPath "$dlv\ZIP_INVENTORY.csv" -Encoding UTF8
Check ($inv.Count -eq 9) ("ZIP_INVENTORY rows = " + $inv.Count + " (expect 9)")
Check (@($inv | Where-Object { $_.Retrieved -eq 'NO' }).Count -eq 9) 'ZIP_INVENTORY Retrieved=NO 9/9'
Check (@($inv | Where-Object { $_.Status -eq 'BLOCKED' }).Count -eq 9) 'ZIP_INVENTORY Status=BLOCKED 9/9'
Check (@($inv | Where-Object { $_.SHA256 -eq 'N/A' }).Count -eq 9) 'ZIP_INVENTORY SHA256=N/A 9/9（不以空或假哈希充数）'
Check (@($inv | Where-Object { $_.ZipOpenable -eq 'NOT TESTED' }).Count -eq 9) 'ZIP_INVENTORY ZipOpenable=NOT TESTED 9/9'
Check (@($inv | Where-Object { $_.Blocker -eq 'CLOUD_SESSION_UNAVAILABLE' }).Count -eq 9) 'ZIP_INVENTORY Blocker 统一 CLOUD_SESSION_UNAVAILABLE'

$sha = Import-Csv -LiteralPath "$dlv\SHA256_MANIFEST.csv" -Encoding UTF8
Check ($sha.Count -eq 10) ("SHA256_MANIFEST rows = " + $sha.Count + " (1 DB + 9 ZIP)")
Check (@($sha | Where-Object { $_.Kind -eq 'CLOUD_INDEX_DB' -and $_.SHA256 -eq '90EE2FCAC19592A141BED80DCE35A98797142C9F116CE897BBA6106E1CC1FE2A' }).Count -eq 1) 'SHA256_MANIFEST 索引库哈希与实测一致'
Check (@($sha | Where-Object { $_.Kind -eq 'ZIP_ORIGINAL' }).Count -eq 9) 'SHA256_MANIFEST ZIP 行 9'

$src = Import-Csv -LiteralPath "$dlv\SOURCE_EVIDENCE.csv" -Encoding UTF8
Check ($src.Count -eq 9) ("SOURCE_EVIDENCE rows = " + $src.Count + " (expect 9)")
Check (@($src | Where-Object { $_.CloudPath -like '/01_Server/Production/*' }).Count -eq 9) 'SOURCE_EVIDENCE 云端路径 9/9 落在 /01_Server/Production/'
Check (@($src | Where-Object { $_.CloudStatus -eq '4' }).Count -eq 9) 'SOURCE_EVIDENCE CloudStatus=4 9/9'
Check (@($src | Where-Object { $_.LocalCopy -eq 'NONE' }).Count -eq 9) 'SOURCE_EVIDENCE 本地副本全为 NONE'

$mo = Import-Csv -LiteralPath "$dlv\MISSING_ORIGINALS.csv" -Encoding UTF8
Check ($mo.Count -eq 9) ("MISSING_ORIGINALS rows = " + $mo.Count + " (expect 9)")
Check (@($mo | Where-Object { $_.Blocker -eq 'CLOUD_SESSION_UNAVAILABLE' }).Count -eq 9) 'MISSING_ORIGINALS BLOCKED 原因一致'

# 3 报告边界词
$rpt = Get-Content -LiteralPath "$dlv\REPORT.md" -Raw -Encoding utf8
Check ($rpt -match 'BLOCKED') 'REPORT 含 BLOCKED'
Check ($rpt -match 'NOT TESTED') 'REPORT 含 NOT TESTED'
Check ($rpt -match '不使用其他版本冒充') 'REPORT 声明不使用替代件'
Check ($rpt -match '等待幽幽复核|待授权') 'REPORT 收尾口径正确'

# 4 暂存目录为空（未落任何 ZIP）
if (Test-Path -LiteralPath $stg) {
  Check (@(Get-ChildItem -LiteralPath "$stg\download" -File -ErrorAction SilentlyContinue).Count -eq 0) 'staging\download 为空（0 文件）'
  Check (@(Get-ChildItem -LiteralPath $stg -Recurse -File -Filter *.zip -ErrorAction SilentlyContinue).Count -eq 0) 'staging 下无任何 .zip'
} else {
  Check $false 'staging 目录缺失'
}

# 5 生产零变动
$pairs = @(
  @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md','8E1433EA23B65209AC722341B36ADADDCBFF166969BBAFF987743841CAB547A0'),
  @('D:\g20s2\docs\G20魔改知识档案.md','00179421130585552EBAC4FB97903D865B6256F95F58083EC0499716BAB789EF'),
  @('D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl','75C0E7DC1F2C3ABEEE991018BA603E8D2F8FB45C80885360171B586E5ADF80FE'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1','38AA6F43C65744B2962E3F8A5854DFEB8FBA20298F20AAF456AF2E7FAC57B39D'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1','2C1990F8F3CE3753B80E0DD64E963376E06537162DE43D933F42DF8031C98D86'),
  @('D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_write.ps1','F0683B94596997B2E35711536CF89D7B8CF7A68718EAF63F9CC0B669F2D74717')
)
foreach ($p in $pairs) {
  $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $p[0]).Hash.ToUpper()
  Check ($h -eq $p[1]) ("protected " + (Split-Path $p[0] -Leaf))
}
$pm = (Get-Item -LiteralPath $prod).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
Check ($pm -eq '2026-12-26 17:10:43') ("Production 根 mtime 未变 = " + $pm)
Check ((Get-ChildItem -LiteralPath $prod -Directory).Count -eq 37) 'Production 一级子目录 37'
Check (@(Get-Process | Where-Object { $_.ProcessName -match 'Mabinogi|Auction|Coordinator|CashShop|GameServer|LoginServer' }).Count -eq 0) 'G22 进程 0（未启停服务）'

Say ''
if ($fail -eq 0) { Say 'RESULT' 'ALL PASS'; exit 0 } else { Say 'RESULT' ("FAIL count = " + $fail); exit 1 }
