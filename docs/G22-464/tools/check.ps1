# G22-464 check.ps1 : 交付物门禁（只读 + 只写日志）
# 用法: & check.ps1            -> 结果写 logs\CHECK.log
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-464'
$log  = Join-Path $root 'logs'
if (-not (Test-Path -LiteralPath $log)) { New-Item -ItemType Directory -Path $log | Out-Null }

$script:pass = 0
$script:fail = 0
$lines = New-Object System.Collections.Generic.List[string]
function Say([string]$s) { $lines.Add($s); Write-Host $s }
function Gate([string]$id, [string]$name, [bool]$ok, [string]$detail) {
  if ($ok) { $script:pass++; Say ("[PASS] {0} {1} :: {2}" -f $id, $name, $detail) }
  else     { $script:fail++; Say ("[FAIL] {0} {1} :: {2}" -f $id, $name, $detail) }
}

Say "# G22-464 CHECK  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# ---------- S1 文档件数 ----------
$docs = @('REPORT.md','P1_TRANSACTION_ATOMICITY.md','P1_CANDIDATE_REVISION_MANIFEST.csv','P1_CANDIDATE_DIFFS.md','EFFECTTOOL_FINAL_REVIEW.md','ITEMDROPTYPE_REVIEW.md','BLOCKED_ITEMS.md','EVIDENCE_MANIFEST.csv','SHA256SUMS.txt')
$missing = @()
foreach ($d in $docs) { if (-not (Test-Path -LiteralPath (Join-Path $root $d))) { $missing += $d } }
Gate 'S1' '交付文档 9 件齐备' ($missing.Count -eq 0) ("缺失=" + ($(if ($missing.Count) { $missing -join ',' } else { '无' })))
$emptyDocs = @()
foreach ($d in $docs) { $p = Join-Path $root $d; if ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -lt 200) { $emptyDocs += $d } }
Gate 'S1b' '文档非空(<200B 判空)' ($emptyDocs.Count -eq 0) ("可疑=" + ($(if ($emptyDocs.Count) { $emptyDocs -join ',' } else { '无' })))

# ---------- S2 候选件哈希/编码 ----------
$expect = @{
  'candidate_r2\ch1\comReward.mint'   = @('A413A33A30E0CFD741993D4E6758025E22EFB4B8CBA1640D91AA2F316698D3CF', 42672)
  'candidate_r2\house\comReward.mint' = @('A413A33A30E0CFD741993D4E6758025E22EFB4B8CBA1640D91AA2F316698D3CF', 42672)
  'candidate_r2\ch1\prop_event.mint'  = @('013217EC1BFC47E4847B4D7DE5D1F1EFCABE75280C7D6D9995EDED5AB60845ED', 341916)
  'candidate_r2\house\prop_event.mint'= @('013217EC1BFC47E4847B4D7DE5D1F1EFCABE75280C7D6D9995EDED5AB60845ED', 341916)
}
foreach ($k in ($expect.Keys | Sort-Object)) {
  $p = Join-Path $root $k
  if (-not (Test-Path -LiteralPath $p)) { Gate 'S2' "候选件 $k" $false '文件缺失'; continue }
  $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash
  $n = (Get-Item -LiteralPath $p).Length
  Gate 'S2' "候选件 $k" (($h -eq $expect[$k][0]) -and ($n -eq $expect[$k][1])) ("bytes=$n sha=$($h.Substring(0,16))…")
}
# 编码/BOM 抽查
function BomOf([string]$p) { $b=[IO.File]::ReadAllBytes($p); if ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {'UTF8-BOM'} elseif ($b[0] -eq 0xFF -and $b[1] -eq 0xFE) {'UTF16LE-BOM'} else {'none'} }
Gate 'S2b' 'R2 编码保真' ((BomOf "$root\candidate_r2\ch1\comReward.mint") -eq 'UTF8-BOM' -and (BomOf "$root\candidate_r2\ch1\prop_event.mint") -eq 'UTF16LE-BOM') ("comReward=" + (BomOf "$root\candidate_r2\ch1\comReward.mint") + " prop_event=" + (BomOf "$root\candidate_r2\ch1\prop_event.mint"))

# ---------- S3 G22-463 原件未被动 ----------
$r463 = @{
  'candidate\ch1\comReward.mint'    = @('B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45', 41487)
  'candidate\ch1\prop_event.mint'   = @('FE7F81EFA5921F105AEE47FEDE2F214060501FFBA8FCB2B2CEA025241A72C539', 339304)
  'rollback\ch1\comReward.mint'     = @('9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE', 40581)
  'rollback\ch1\prop_event.mint'    = @('AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526', 338270)
}
foreach ($k in ($r463.Keys | Sort-Object)) {
  $p = 'D:\G22_CENTER\07_Deploy\G22-463\' + $k
  if (-not (Test-Path -LiteralPath $p)) { Gate 'S3' "463 原件 $k" $false '文件缺失'; continue }
  $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash
  Gate 'S3' "463 原件未改 $k" ($h -eq $r463[$k][0]) ("sha=$($h.Substring(0,16))…")
}

# ---------- S4 生产未改动 ----------
$prod = 'D:\G22_CENTER\01_Server\Production'
$prodExpect = @{
  'data\script\dungeon2\comReward.mint'           = @('9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE', 40581)
  'data\script\Event\prop_event.mint'             = @('AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526', 338270)
  'data\script\Zhengzong\itemnpc\effecttool.mint' = @('0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084', 43816)
}
foreach ($s in @('ch1','house')) {
  foreach ($k in ($prodExpect.Keys | Sort-Object)) {
    $p = Join-Path $prod "GameServer64_$s\$k"
    $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash
    Gate 'S4' "生产未改 $s $k" ($h -eq $prodExpect[$k][0]) ("sha=$($h.Substring(0,16))…")
  }
}

# ---------- S5 口径门禁（禁止性表述） ----------
$forbidden = @(
  '已完全解决原子性',
  '已证 Coordinator 不加载',
  '已查明触发者',
  '保证成功',
  '已部署到正式服'
)
$hits = @()
foreach ($d in $docs) {
  $p = Join-Path $root $d
  if (Test-Path -LiteralPath $p) {
    foreach ($ln in (Get-Content -LiteralPath $p -Encoding UTF8)) {
      foreach ($f in $forbidden) {
        if ($ln.Contains($f)) {
          # 否定语境豁免（不/未/无/禁止/不能 出现在同一行）
          if ($ln -match '不|未|无|禁止|无法') { continue }
          $hits += ($d + ' :: ' + $f + ' :: ' + $ln.Trim())
        }
      }
    }
  }
}
Gate 'S5' '口径门禁（否定语境豁免后无夸大/越权表述）' ($hits.Count -eq 0) ("命中=" + ($(if ($hits.Count) { $hits -join ' | ' } else { '无' })))
# BLOCKED / UNKNOWN 必须显式存在
$blk = Get-Content -LiteralPath "$root\BLOCKED_ITEMS.md" -Encoding UTF8 -Raw
Gate 'S5b' 'BLOCKED/UNKNOWN 显式登记' ($blk.Contains('BLOCKED-1') -and $blk.Contains('BLOCKED-2') -and $blk.Contains('BLOCKED-3') -and $blk.Contains('UNKNOWN-1')) 'BLOCKED-1..3 + UNKNOWN-1 均在'

# ---------- S6 校验和自洽 ----------
$sumsPath = "$root\SHA256SUMS.txt"
$sumFail = @()
foreach ($line in (Get-Content -LiteralPath $sumsPath -Encoding UTF8)) {
  if ([string]::IsNullOrWhiteSpace($line)) { continue }
  $parts = $line -split '  '
  if ($parts.Count -lt 3) { $sumFail += ('格式异常: ' + $line); continue }
  $h = $parts[0]; $rel = ($parts[2..($parts.Count-1)] -join '  ')
  $p = Join-Path $root $rel
  if (-not (Test-Path -LiteralPath $p)) { $sumFail += ('缺失: ' + $rel); continue }
  $a = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash
  if ($a -ne $h) { $sumFail += ('哈希不符: ' + $rel) }
}
Gate 'S6' 'SHA256SUMS 全量自洽' ($sumFail.Count -eq 0) ("条数=" + ((Get-Content -LiteralPath $sumsPath).Count) + " 异常=" + ($(if ($sumFail.Count) { $sumFail -join ';' } else { '无' })))

Say ''
Say ("RESULT: PASS=$script:pass FAIL=$script:fail")
$lines | Set-Content -LiteralPath (Join-Path $log 'CHECK.log') -Encoding UTF8
if ($script:fail -gt 0) { exit 1 }
