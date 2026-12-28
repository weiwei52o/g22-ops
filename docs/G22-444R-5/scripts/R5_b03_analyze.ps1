#Requires -Version 7.0
<#
  G22-444R-5 · B-03 读者入口只读深挖（不修改任何文件）
  1) 逐文件指纹（Bytes/SHA256/ReaderLines/是否含 GuardText/Mutex）
  2) 读取行 ±3 行上下文落到 evidence\B03_reader_context.txt
  3) 调用者：在 05_Tools 全树 + 知识库 scripts + 常用 .bat/.cmd/.ps1 中按文件名搜索引用
#>
param([string]$Out = 'D:\G22_CENTER\07_Deploy\G22-444R-5\evidence')
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Path $Out -Force | Out-Null
$targets = @(
  'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_snapshot.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\server_health.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\g22_preflight_check.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\g22_secrets_admin.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\space_maint.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\daily_maintenance.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\g22_db_backup.ps1',
  'D:\G22_CENTER\05_Tools\Scripts\_tools\g22_secrets.ps1'
)
$readerPatterns = @('Get-Content', 'ReadAllText', 'StreamReader', 'File]::Open', 'Import-Csv')
$ctxLines = [System.Collections.Generic.List[string]]::new()
$ctxLines.Add('# B-03 读者行上下文（每条读取行向上 2 行 / 向下 3 行）')
foreach ($t in $targets) {
  if (-not (Test-Path -LiteralPath $t)) { $ctxLines.Add("MISSING: $t"); continue }
  $text = [IO.File]::ReadAllText($t, [Text.Encoding]::UTF8)
  $all = $text -split "`r?`n"
  $ctxLines.Add("")
  $ctxLines.Add("=== $t (lines=$($all.Count)) ===")
  for ($i = 0; $i -lt $all.Count; $i++) {
    $ln = $all[$i]
    if (@($readerPatterns | Where-Object { $ln.Contains($_) }).Count -eq 0) { continue }
    if ($ln.TrimStart().StartsWith('#')) { continue }
    $ctxLines.Add(("--- L{0} ---" -f ($i + 1)))
    for ($j = [Math]::Max(0, $i - 2); $j -le [Math]::Min($all.Count - 1, $i + 3); $j++) {
      $mark = ' '; if ($j -eq $i) { $mark = '>' }
      $ctxLines.Add(("{0} {1,4}: {2}" -f $mark, ($j + 1), $all[$j]))
    }
  }
}
[IO.File]::WriteAllLines((Join-Path $Out 'B03_reader_context.txt'), $ctxLines, (New-Object Text.UTF8Encoding($false)))

# 调用者搜索
$searchRoots = @('D:\G22_CENTER\05_Tools', 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory')
$caller = @()
foreach ($t in $targets) {
  if (-not (Test-Path -LiteralPath $t)) { continue }
  $name = Split-Path -Leaf $t
  foreach ($r in $searchRoots) {
    if (-not (Test-Path -LiteralPath $r)) { continue }
    foreach ($f in @(Get-ChildItem -LiteralPath $r -Recurse -File -Include *.ps1, *.bat, *.cmd, *.psm1 -ErrorAction SilentlyContinue)) {
      if ($f.FullName -eq $t) { continue }
      $s = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
      if ($s.Contains($name)) {
        $caller += [pscustomobject]@{ Target = $name; Caller = $f.FullName; CallerBytes = $f.Length; CallerSha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash }
      }
    }
  }
}
$caller | Export-Csv -LiteralPath (Join-Path $Out 'B03_callers.csv') -NoTypeInformation -Encoding utf8

$fp = @()
foreach ($t in $targets) {
  if (-not (Test-Path -LiteralPath $t)) { continue }
  $s = [IO.File]::ReadAllText($t, [Text.Encoding]::UTF8)
  $i = Get-Item -LiteralPath $t
  $fp += [pscustomobject]@{
    File      = $t
    Bytes     = $i.Length
    Lines     = ($s -split "`r?`n").Count
    Sha256    = (Get-FileHash -LiteralPath $t -Algorithm SHA256).Hash
    GuardText = $s.Contains('Read-GuardText')
    Mutex     = $s.Contains('New-Object Threading.Mutex')
    Atomic    = ($s -match 'guardtmp|AtomicWrite')
  }
}
$fp | Export-Csv -LiteralPath (Join-Path $Out 'B03_files_fingerprint.csv') -NoTypeInformation -Encoding utf8
"CONTEXT_LINES=$($ctxLines.Count) CALLERS=$($caller.Count) FILES=$($fp.Count)"
