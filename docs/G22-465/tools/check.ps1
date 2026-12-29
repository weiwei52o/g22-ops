# G22-465 check.ps1 : 交付自检（S1..S6）。只读校验，不改任何交付件。
param([switch]$Quiet)
$ErrorActionPreference = 'Stop'
$out = 'D:\G22_CENTER\07_Deploy\G22-465'
$prod = 'D:\G22_CENTER\01_Server\Production'
$logDir = Join-Path $out 'logs'
if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

$L = New-Object System.Collections.Generic.List[string]
$fail = 0
function Add-Line([string]$s) { $script:L.Add($s); if (-not $Quiet) { Write-Host $s } }
function Gate([string]$id, [bool]$ok, [string]$detail) {
  if ($ok) { Add-Line ("[{0}] PASS  {1}" -f $id, $detail) } else { $script:fail++; Add-Line ("[{0}] FAIL  {1}" -f $id, $detail) }
}
function Get-Sha([string]$p) { return (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash }

$rel = 'data\script\Zhengzong\itemnpc\effecttool.mint'

Add-Line ('=== G22-465 CHECK ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ===')

# S1 文档齐备
$docs = @('REPORT.md', 'R2_TRANSACTION_REVIEW.md', 'EFFECTTOOL_CANDIDATE.md', 'BLOCKED_ITEMS.md', 'CANDIDATE_MANIFEST.csv', 'EVIDENCE_MANIFEST.csv', 'SHA256SUMS.txt')
$missing = @($docs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $out $_)) })
Gate 'S1' ($missing.Count -eq 0) ('文档 ' + $docs.Count + ' 件，缺 ' + $missing.Count)

# S1b 非空
$empty = @($docs | Where-Object { (Get-Item -LiteralPath (Join-Path $out $_)).Length -lt 100 })
Gate 'S1b' ($empty.Count -eq 0) ('空文件 ' + $empty.Count)

# S2 候选/回滚件哈希与编码
$expectCand = '21EA82705704DCC83B2E7200E0BEA968DA51B644D57FC877CA5FC62001FA787C'
$expectBase = '0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084'
$bad = @()
foreach ($sys in @('ch1', 'house')) {
  $c = Join-Path $out "candidate\$sys\effecttool.mint"
  $r = Join-Path $out "rollback\$sys\effecttool.mint"
  if ((Get-Sha $c) -ne $expectCand) { $bad += "candidate/$sys sha" }
  if ((Get-Sha $r) -ne $expectBase) { $bad += "rollback/$sys sha" }
  $bytes = [IO.File]::ReadAllBytes($c)
  if (-not ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)) { $bad += "candidate/$sys bom" }
  $txt = [Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
  if (([regex]::Matches($txt, "(?<!`r)`n")).Count -ne 0) { $bad += "candidate/$sys bareLF" }
  if (([regex]::Matches($txt, "`r`n")).Count -lt 1000) { $bad += "candidate/$sys crlf" }
  if ((Get-Sha $c) -ne (Get-Sha (Join-Path $out "candidate\house\effecttool.mint"))) { $bad += 'ch1!=house' }
}
Gate 'S2' ($bad.Count -eq 0) ('候选/回滚 4 件哈希与编码；异常 ' + ($bad -join ','))
Gate 'S2b' ((Get-Sha (Join-Path $out 'candidate\ch1\effecttool.mint')) -eq (Get-Sha (Join-Path $out 'candidate\house\effecttool.mint'))) 'ch1 与 house 候选件逐字节相同'

# S3 463/464 历史候选未被覆盖
$hist = @(
  @{ p = 'D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\comReward.mint'; h = 'B587E702220DFDB4073ADF7BD6E20ECBBA115EEDEB61313988B8A159A6E11B45' },
  @{ p = 'D:\G22_CENTER\07_Deploy\G22-464\candidate_r2\ch1\comReward.mint'; h = 'A413A33A30E0CFD741993D4E6758025E22EFB4B8CBA1640D91AA2F316698D3CF' },
  @{ p = 'D:\G22_CENTER\07_Deploy\G22-464\candidate_r2\ch1\prop_event.mint'; h = '013217EC1BFC47E4847B4D7DE5D1F1EFCABE75280C7D6D9995EDED5AB60845ED' }
)
$badH = @()
foreach ($x in $hist) {
  if (-not (Test-Path -LiteralPath $x.p)) { $badH += ('missing ' + $x.p); continue }
  if ((Get-Sha $x.p) -ne $x.h) { $badH += ('changed ' + $x.p) }
}
Gate 'S3' ($badH.Count -eq 0) ('历史候选 3 件未覆盖；异常 ' + ($badH -join ' | '))

# S4 生产 6 文件未改
$prodExpect = @{
  'GameServer64_ch1\data\script\dungeon2\comReward.mint'                  = '9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE'
  'GameServer64_house\data\script\dungeon2\comReward.mint'                = '9DF69DEFCAC9051CC4E682EC63330679B91C82CB1639E37B7A62A935CEBD03AE'
  'GameServer64_ch1\data\script\Event\prop_event.mint'                    = 'AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526'
  'GameServer64_house\data\script\Event\prop_event.mint'                  = 'AEB15E7EDE528C21761146CA224F4F02CAD1862F05F94973DF23BE7CB611C526'
  'GameServer64_ch1\data\script\Zhengzong\itemnpc\effecttool.mint'        = '0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084'
  'GameServer64_house\data\script\Zhengzong\itemnpc\effecttool.mint'      = '0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084'
}
$badP = @()
foreach ($k in $prodExpect.Keys) {
  $p = Join-Path $prod $k
  if (-not (Test-Path -LiteralPath $p)) { $badP += ('missing ' + $k); continue }
  if ((Get-Sha $p) -ne $prodExpect[$k]) { $badP += ('changed ' + $k) }
}
Gate 'S4' ($badP.Count -eq 0) ('生产 6 文件未改；异常 ' + ($badP -join ' | '))

# S5 口径门禁：禁止把未做的事写成已做
$forbidden = @('已部署', '部署完成', '已回滚', '实机验收通过', '实机验证通过')
$whitelist = '|未|不|禁止|不得|必须等|待授权|BLOCKED|TODO|口径'
$hits = @()
foreach ($d in @('REPORT.md', 'R2_TRANSACTION_REVIEW.md', 'EFFECTTOOL_CANDIDATE.md', 'BLOCKED_ITEMS.md')) {
  foreach ($line in (Get-Content -LiteralPath (Join-Path $out $d))) {
    foreach ($f in $forbidden) {
      if ($line.Contains($f) -and -not ($line -match $whitelist)) { $hits += ($d + ' :: ' + $line.Trim()) }
    }
  }
}
Gate 'S5' ($hits.Count -eq 0) ('口径门禁（否定语境豁免）；命中 ' + $hits.Count)
if ($hits.Count -gt 0) { $hits | ForEach-Object { Add-Line ('     ' + $_) } }

# S5b BLOCKED/UNKNOWN 显式
$blk = Get-Content -LiteralPath (Join-Path $out 'BLOCKED_ITEMS.md') -Raw
$missBlk = @(1..7 | Where-Object { -not $blk.Contains("BLOCKED-$_") })
Gate 'S5b' (($missBlk.Count -eq 0) -and $blk.Contains('UNKNOWN')) ('BLOCKED-1..7 与 UNKNOWN 显式；缺 ' + ($missBlk -join ','))

# S6 SHA256SUMS 自洽
$sumFile = Join-Path $out 'SHA256SUMS.txt'
$badS = @()
$cnt = 0
foreach ($line in (Get-Content -LiteralPath $sumFile)) {
  if ($line -notmatch '^([0-9A-F]{64})\s\s(.+)$') { continue }
  $cnt++
  $h = $Matches[1]; $relPath = $Matches[2] -replace '/', '\'
  $p = Join-Path $out $relPath
  if (-not (Test-Path -LiteralPath $p)) { $badS += ('missing ' + $relPath); continue }
  if ((Get-Sha $p) -ne $h) { $badS += ('mismatch ' + $relPath) }
}
Gate 'S6' (($badS.Count -eq 0) -and ($cnt -ge 15)) ('SUMS ' + $cnt + ' 条自洽；异常 ' + ($badS -join ' | '))

Add-Line ('=== 结论：' + $(if ($fail -eq 0) { '全部 PASS' } else { "$fail 项 FAIL" }) + ' ===')
[IO.File]::WriteAllLines((Join-Path $logDir 'CHECK.log'), $L, (New-Object Text.UTF8Encoding($false)))
if ($fail -ne 0) { exit 1 }
