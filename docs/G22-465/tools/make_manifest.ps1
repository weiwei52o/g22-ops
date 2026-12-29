# G22-465 make_manifest.ps1 : 生成 CANDIDATE_MANIFEST.csv / EVIDENCE_MANIFEST.csv / SHA256SUMS.txt
$ErrorActionPreference = 'Stop'
$out = 'D:\G22_CENTER\07_Deploy\G22-465'
$prod = 'D:\G22_CENTER\01_Server\Production'
$rel = 'data\script\Zhengzong\itemnpc\effecttool.mint'
$d464 = 'D:\G22_CENTER\07_Deploy\G22-464'

function Get-Sha([string]$p) { return (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash }
function Get-Len([string]$p) { return (Get-Item -LiteralPath $p).Length }

$rows = @()
# 生产基线
foreach ($sys in @('ch1', 'house')) {
  $p = Join-Path $prod "GameServer64_$sys\$rel"
  $rows += [pscustomobject]@{
    id = "BASELINE-$sys"; role = '生产基线'; system = $sys; path = $p; bytes = (Get-Len $p); sha256 = (Get-Sha $p);
    encoding = 'UTF-8+BOM'; crlf = 'CRLF'; status = '未修改（只读）'; note = '本轮部署前基线'
  }
}
# 候选件
foreach ($sys in @('ch1', 'house')) {
  $p = Join-Path $out "candidate\$sys\effecttool.mint"
  $rows += [pscustomobject]@{
    id = "CAND-$sys"; role = '候选件'; system = $sys; path = $p; bytes = (Get-Len $p); sha256 = (Get-Sha $p);
    encoding = 'UTF-8+BOM'; crlf = 'CRLF'; status = '已制作（未部署）'; note = 'UpdateTool + 调用点两处改动；函数外字节一致'
  }
  $p = Join-Path $out "rollback\$sys\effecttool.mint"
  $rows += [pscustomobject]@{
    id = "ROLLBACK-$sys"; role = '回滚件'; system = $sys; path = $p; bytes = (Get-Len $p); sha256 = (Get-Sha $p);
    encoding = 'UTF-8+BOM'; crlf = 'CRLF'; status = '已备好'; note = '与生产基线逐字节相同'
  }
}
# 463 / 464 历史候选（只读引用，证明未被覆盖）
$hist = @(
  @{ id = 'REF-463-comReward'; p = 'D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1\comReward.mint'; note = 'G22-463 v1 候选（只读，未改动）' },
  @{ id = 'REF-464-R2-comReward'; p = (Join-Path $d464 'candidate_r2\ch1\comReward.mint'); note = 'G22-464 R2 候选（只读，未改动；DEF-1 缺陷所在）' },
  @{ id = 'REF-464-R2-prop_event'; p = (Join-Path $d464 'candidate_r2\ch1\prop_event.mint'); note = 'G22-464 R2 候选（只读，未改动）' }
)
foreach ($h in $hist) {
  if (Test-Path -LiteralPath $h.p) {
    $rows += [pscustomobject]@{
      id = $h.id; role = '历史候选（只读）'; system = 'ch1'; path = $h.p; bytes = (Get-Len $h.p); sha256 = (Get-Sha $h.p);
      encoding = '按文件自带 BOM'; crlf = 'CRLF'; status = '未覆盖、未修改'; note = $h.note
    }
  }
}
$rows | Export-Csv -Path (Join-Path $out 'CANDIDATE_MANIFEST.csv') -NoTypeInformation -Encoding UTF8

# 证据清单
$purposes = @{
  'EFFECTTOOL_BUILD_STATS.csv'       = '两份系统构建统计：字节/哈希/编码/CRLF/裸LF/区域外三段一致性/花括号净配平'
  'EFFECTTOOL_OLD_UpdateTool.txt'    = '生产 UpdateTool 原文（28 行），用于逐行对照'
  'EFFECTTOOL_NEW_UpdateTool.txt'    = '候选 UpdateTool 原文（51 行）'
  'EFFECTTOOL_CALLSITE.txt'          = '调用点 before/after 对照与返回类型变更说明'
  'EFFECTTOOL_SYNTAX_PRECEDENT.csv'  = '候选件所用语法构造在全库的先例计数（含 null 字面量 0 处口径）'
}
$ev = @()
foreach ($f in (Get-ChildItem -LiteralPath (Join-Path $out 'evidence') -File | Sort-Object Name)) {
  $key = $f.Name
  $ev += [pscustomobject]@{
    file = $key; bytes = $f.Length; sha256 = (Get-Sha $f.FullName); purpose = $(if ($purposes.ContainsKey($key)) { $purposes[$key] } else { '' })
  }
}
$ev | Export-Csv -Path (Join-Path $out 'EVIDENCE_MANIFEST.csv') -NoTypeInformation -Encoding UTF8

# SHA256SUMS：除自身与 logs 外全部文件
$sums = @()
$excludeDirs = @('logs')
foreach ($f in (Get-ChildItem -LiteralPath $out -Recurse -File | Sort-Object FullName)) {
  $relPath = $f.FullName.Substring($out.Length + 1)
  if ($relPath -eq 'SHA256SUMS.txt') { continue }
  if ($relPath -like 'logs\*') { continue }
  if ($relPath -like 'diffs\_tmp\*') { continue }
  $sums += ('{0}  {1}' -f (Get-Sha $f.FullName), ($relPath -replace '\\', '/'))
}
[IO.File]::WriteAllLines((Join-Path $out 'SHA256SUMS.txt'), $sums, (New-Object Text.UTF8Encoding($false)))
Write-Host ('SUMS 条数 = ' + $sums.Count)
Write-Host ('CANDIDATE_MANIFEST 行数 = ' + $rows.Count + ' ; EVIDENCE_MANIFEST 行数 = ' + $ev.Count)
