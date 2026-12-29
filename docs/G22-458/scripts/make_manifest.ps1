# G22-458 清单与哈希生成（只读采集 + 仅写交付目录内清单文件）
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-458'

function SH([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

$docs = @('REPORT.md','ITEM_CANDIDATES.csv','NAME_MAPPING.csv','ITEM_FUNCTION_AUDIT.md','PRIVATE_SHOP_REFERENCES.md','YOUYOU_SHOP_PROPOSAL.md','ROLLBACK.md')
$ev = @(Get-ChildItem -LiteralPath (Join-Path $root 'evidence') -File | Sort-Object Name)
$sc = @(Get-ChildItem -LiteralPath (Join-Path $root 'scripts') -File | Sort-Object Name)

# ---- EVIDENCE_MANIFEST.csv ----
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('编号,类别,文件名,用途,大小字节,行数,SHA256,采集方式')
$i = 0
foreach ($f in $ev) {
    $i++
    $lines = ([IO.File]::ReadAllLines($f.FullName)).Count
    $no = 'E' + ('{0:D2}' -f $i)
    $rows.Add(($no + ',证据,' + $f.Name + ',见 REPORT 引用,' + $f.Length + ',' + $lines + ',' + (SH $f.FullName) + ',collect_evidence.ps1 / gen_e13.ps1'))
}
$d = 0
foreach ($n in $docs) {
    $d++
    $p = Join-Path $root $n
    $lines = ([IO.File]::ReadAllLines($p)).Count
    $rows.Add(('D' + ('{0:D2}' -f $d) + ',交付文档,' + $n + ',交付物,' + (Get-Item -LiteralPath $p).Length + ',' + $lines + ',' + (SH $p) + ',手工成稿（数据来自对应证据）'))
}
foreach ($s in $sc) {
    $lines = ([IO.File]::ReadAllLines($s.FullName)).Count
    $rows.Add(('S-' + $s.BaseName + ',脚本,' + $s.Name + ',门禁/采集脚本,' + $s.Length + ',' + $lines + ',' + (SH $s.FullName) + ',本轮编写'))
}
$ck = Join-Path $root 'CHECK.log'
if (Test-Path -LiteralPath $ck) {
    $rows.Add('LOG-CHECK,日志,CHECK.log,check+selfcheck 实测输出,（见文件）,（见文件）,自哈希见 CHECK.log 末行,run_check.ps1 生成')
}
$rows.Add('D08,交付文档,EVIDENCE_MANIFEST.csv,本清单自身,（见文件）,（见文件）,自哈希见 SHA256SUMS.txt 内对应行,make_manifest.ps1 生成')
[IO.File]::WriteAllLines((Join-Path $root 'EVIDENCE_MANIFEST.csv'), $rows, (New-Object Text.UTF8Encoding($true)))

# ---- SHA256SUMS.txt（覆盖 8 份文档 + 全部证据 + 全部脚本；不含自身与 CHECK.log）----
$sums = New-Object System.Collections.Generic.List[string]
foreach ($n in $docs) { $p = Join-Path $root $n; $sums.Add((SH $p) + '  ' + $n) }
foreach ($f in $ev) { $sums.Add((SH $f.FullName) + '  evidence/' + $f.Name) }
foreach ($s in $sc) { $sums.Add((SH $s.FullName) + '  scripts/' + $s.Name) }
$sums.Add((SH (Join-Path $root 'EVIDENCE_MANIFEST.csv')) + '  EVIDENCE_MANIFEST.csv')
[IO.File]::WriteAllLines((Join-Path $root 'SHA256SUMS.txt'), $sums, (New-Object Text.UTF8Encoding($false)))

'WROTE manifest rows=' + $rows.Count + ' sums=' + $sums.Count
