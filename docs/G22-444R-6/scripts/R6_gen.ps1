#Requires -Version 7.0
<#
G22-444R-6 生成器：SHA256.csv + GIT_RECEIPT.txt
- 只读源目录 D:\G22_CENTER\07_Deploy\G22-444R-5 与仓库副本
- 仅在 D:\G22_CENTER\07_Deploy\G22-444R-6 落盘
用法: pwsh -NoProfile -File R6_gen.ps1
#>
param(
  [string]$R5 = 'D:\G22_CENTER\07_Deploy\G22-444R-5',
  [string]$Out = 'D:\G22_CENTER\07_Deploy\G22-444R-6',
  [string]$Repo = 'D:\G22_CENTER\04_Repository\g22-ops',
  [string]$Git = 'C:\Program Files\Git\cmd\git.exe',
  [string]$MaterialsCommit = '2653cb10492f5e0adec545372d67f62cd62128d9'
)
$ErrorActionPreference = 'Stop'
$Utf8 = New-Object Text.UTF8Encoding($false)
if (-not (Test-Path -LiteralPath $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }
$dst = Join-Path $Repo 'docs\G22-444R-5'

# ---------- 1) SHA256 清单（源 vs 仓库副本逐件对照） ----------
$items = @()
foreach ($f in @(Get-ChildItem -LiteralPath $R5 -File | Sort-Object Name)) {
  if ($f.Name -like '*.ps1') {
    $items += [pscustomobject]@{ Kind = 'script'; Name = $f.Name; SrcPath = $f.FullName; Rel = ('scripts\' + $f.Name); RepoPath = (Join-Path $dst ('scripts\' + $f.Name)) }
  } else {
    $items += [pscustomobject]@{ Kind = 'deliverable'; Name = $f.Name; SrcPath = $f.FullName; Rel = $f.Name; RepoPath = (Join-Path $dst $f.Name) }
  }
}
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $R5 'evidence') -File | Sort-Object Name)) {
  $items += [pscustomobject]@{ Kind = 'evidence'; Name = $f.Name; SrcPath = $f.FullName; Rel = ('evidence\' + $f.Name); RepoPath = (Join-Path $dst ('evidence\' + $f.Name)) }
}
$rows = foreach ($it in $items) {
  $s = Get-Item -LiteralPath $it.SrcPath
  $h = (Get-FileHash -LiteralPath $it.SrcPath -Algorithm SHA256).Hash
  $rh = ''; $rb = ''; $match = 'REPO-MISSING'
  if (Test-Path -LiteralPath $it.RepoPath) {
    $r = Get-Item -LiteralPath $it.RepoPath; $rh = (Get-FileHash -LiteralPath $it.RepoPath -Algorithm SHA256).Hash; $rb = $r.Length
    $match = $(if ($rh -eq $h -and $rb -eq $s.Length) { 'MATCH' } else { 'MISMATCH' })
  }
  [pscustomobject]@{
    Kind = $it.Kind; Name = $it.Name; RelPath = ('docs/G22-444R-5/' + ($it.Rel -replace '\\', '/'))
    SrcBytes = $s.Length; SrcSha256 = $h; RepoBytes = $rb; RepoSha256 = $rh; Match = $match
  }
}
$csv = Join-Path $Out 'G22-444R-6_SHA256.csv'
$rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8
$cnt = @($rows).Count
$mm = @($rows | Where-Object Match -ne 'MATCH').Count

# ---------- 2) Git 回执 ----------
$head = ((& $Git -C $Repo rev-parse HEAD 2>&1) -join '').Trim()
$parent = ((& $Git -C $Repo rev-parse "$MaterialsCommit^1" 2>&1) -join '').Trim()
$subj = ((& $Git -C $Repo log -1 --pretty='%s' $MaterialsCommit 2>&1) -join ' ').Trim()
$when = ((& $Git -C $Repo log -1 --pretty='%cI' $MaterialsCommit 2>&1) -join ' ').Trim()
$origin = ((& $Git -C $Repo ls-remote --heads origin 2>&1) -join ' ').Trim()
$ghls = ''; $ghIp = ''; $fetchLog = ''
foreach ($ip in @('140.82.114.3', '140.82.112.3', '140.82.113.3', '20.205.243.166')) {
  $r = ((& $Git -c "http.curloptResolve=github.com:443:$ip" -c 'http.version=HTTP/1.1' -C $Repo ls-remote --heads github 2>&1) -join ' ').Trim()
  if ($r -match 'refs/heads/main') { $ghls = "$r   [via $ip]"; $ghIp = $ip; break }
}
if (-not $ghIp) {
  foreach ($ip in @('140.82.112.3', '140.82.114.3', '140.82.113.3', '20.205.243.166')) {
    $r = ((& $Git -c "http.curloptResolve=github.com:443:$ip" -c 'http.version=HTTP/1.1' -C $Repo fetch github main 2>&1) -join "`n").Trim()
    if ($r -match 'main') { $ghIp = $ip; $fetchLog = "[fetch via $ip]`n$r"; break }
  }
} else {
  $fetchLog = ((& $Git -c "http.curloptResolve=github.com:443:$ghIp" -c 'http.version=HTTP/1.1' -C $Repo fetch github main 2>&1) -join "`n").Trim()
  if (-not ($fetchLog -match 'main')) {
    foreach ($ip in @('140.82.112.3', '140.82.114.3', '140.82.113.3', '20.205.243.166')) {
      $r = ((& $Git -c "http.curloptResolve=github.com:443:$ip" -c 'http.version=HTTP/1.1' -C $Repo fetch github main 2>&1) -join "`n").Trim()
      if ($r -match 'main') { $ghIp = $ip; $fetchLog = "[fetch via $ip]`n$r"; break }
    }
  }
}
if (-not $fetchLog) { $fetchLog = '[WARN] 本轮 github fetch 各 IP 均失败，GitHub 侧状态未核实' }
$ghHead = ((& $Git -C $Repo rev-parse FETCH_HEAD 2>&1) -join '').Trim()
if ($ghHead -notmatch '^[0-9a-f]{40}$') { $ghHead = 'NOT-VERIFIED' }
$a = @(& $Git -C $Repo ls-tree -r $MaterialsCommit -- docs/G22-444R-5 2>&1)
$b = @(& $Git -C $Repo ls-tree -r $ghHead -- docs/G22-444R-5 2>&1)
$diffRows = @(Compare-Object @($a) @($b)).Count

$lines = @()
$lines += 'G22-444R-6 GIT RECEIPT（材料归档与双端同步回执）'
$lines += '=' * 62
$lines += ("生成时间: " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'))
$lines += ''
$lines += '[1] 仓库与远端'
$lines += "  REPO            = $Repo"
$lines += "  remote origin   = http://192.168.1.2:3000/wenwen/g22-ops.git  (Gitea, Private)"
$lines += "  remote github   = https://github.com/weiwei52o/g22-ops.git   (Public 只读镜像)"
$lines += ''
$lines += '[2] 归档提交'
$lines += "  MATERIALS_COMMIT = $MaterialsCommit"
$lines += ("  PARENT           = " + $parent + "  (G22-444R-4 最终交付点)")
$lines += "  COMMIT_TIME      = $when"
$lines += "  SUBJECT          = $subj"
$lines += ("  FILES            = " + $cnt + "（5 交付件 + 26 快照 + 6 只读脚本）")
$lines += ("  源↔仓库副本哈希  = " + $(if ($mm -eq 0) { "ALL MATCH ($cnt/$cnt)" } else { "MISMATCH=$mm" }))
$lines += ''
$lines += '[3] 远端状态（ls-remote）'
$lines += "  GITEA  origin/main = $origin"
$lines += "  GITHUB github/main = $ghls"
$lines += ''
$lines += '[4] GitHub 镜像校验（fetch + tree 对比）'
$lines += $fetchLog
$lines += "  GITHUB_HEAD(after fetch) = $ghHead"
$lines += "  TREE_ENTRIES local=$(@($a).Count)  github=$(@($b).Count)  DIFF_ROWS=$diffRows"
$lines += ''
$lines += '[5] 三点一致性'
$lines += ("  LOCAL_MAIN = " + $MaterialsCommit)
$lines += ("  GITEA_MAIN = " + ($origin -split "`t")[0])
$lines += ("  GITHUB_MAIN= " + $ghHead)
$lines += ("  THREE_POINT_EQUAL = " + ((($origin -split "`t")[0]) -eq $MaterialsCommit -and $ghHead -eq $MaterialsCommit))
$lines += ''
$lines += '[6] 边界声明'
$lines += '  本轮未部署、未改生产文件/ACL/台账/_registry、未删移 .guardtmp、未启停服务、未执行 -FsUnlock、'
$lines += '  未触碰 1111/123123、未 force push、未覆盖其他提交、未安排 G22-447。'
$lines += '  本次证据归档不等于部署授权。'
$lines += ''
$lines += '[7] 自指说明'
$lines += '  GIT_RECEIPT 与 G22-444R-6_SHA256.csv 无法写入"自身所在提交"的哈希；'
$lines += '  其所在索引提交的哈希与推送后三点校验结果记录于 docs/G22-444R-6/R6_VERIFY.txt。'
$lines += '=' * 62
[IO.File]::WriteAllText((Join-Path $Out 'G22-444R-6_GIT_RECEIPT.txt'), ($lines -join "`r`n") + "`r`n", $Utf8)
Write-Host ("SHA_ROWS=$cnt MISMATCH=$mm THREE_POINT=" + ((($origin -split "`t")[0]) -eq $MaterialsCommit -and $ghHead -eq $MaterialsCommit) + " DIFF=$diffRows")
Write-Host ("RECEIPT -> " + (Join-Path $Out 'G22-444R-6_GIT_RECEIPT.txt'))
