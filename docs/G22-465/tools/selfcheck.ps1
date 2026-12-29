# G22-465 selfcheck.ps1 : Git 与三端一致性自检（G0..G5）
param(
  [string]$ExpectParent = '',
  [switch]$SkipGit
)
$ErrorActionPreference = 'Stop'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$out = 'D:\G22_CENTER\07_Deploy\G22-465'
$logDir = Join-Path $out 'logs'
$git = 'C:\Program Files\Git\cmd\git.exe'
if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

$L = New-Object System.Collections.Generic.List[string]
$fail = 0
function Add-Line([string]$s) { $script:L.Add($s); Write-Host $s }
function Gate([string]$id, [bool]$ok, [string]$detail) {
  if ($ok) { Add-Line ("[{0}] PASS  {1}" -f $id, $detail) } else { $script:fail++; Add-Line ("[{0}] FAIL  {1}" -f $id, $detail) }
}
Add-Line ('=== G22-465 SELFCHECK ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ===')

Push-Location $repo
try {
  $v = & $git --version
  Gate 'G0' ($LASTEXITCODE -eq 0) ('git 可用：' + $v)

  $head = (& $git rev-parse HEAD).Trim()
  $parent = (& $git rev-parse "$head^").Trim()
  Add-Line ('    HEAD   = ' + $head)
  Add-Line ('    parent = ' + $parent)

  $others = & $git status --porcelain
  $known = 'watch_ch01'
  $bad = @($others | Where-Object { $_ -notmatch [regex]::Escape('watch_ch01') })
  Gate 'G0b' ($bad.Count -eq 0) ('除已知脏文件外工作区干净；意外 ' + $bad.Count)
  $bad | ForEach-Object { Add-Line ('     ' + $_) }

  $tagN = (& $git tag | Measure-Object).Count
  Gate 'G1' (($tagN -eq 30)) ('tag 总数 = ' + $tagN + '（基线 30，未新建/未移动）')

  $msg = (& $git log -1 --pretty=%B)
  $danger = @('force', '--hard', 'rebase', 'amend', 'reset')
  $hit = @($danger | Where-Object { $msg.ToLower().Contains($_) })
  Gate 'G2' ($hit.Count -eq 0) ('最近提交信息无危险动词；命中 ' + ($hit -join ','))

  if ($ExpectParent -ne '') {
    Gate 'G3' ($parent -eq $ExpectParent) ('HEAD parent 与预期一致：' + $ExpectParent)
  } else {
    Add-Line '[G3] SKIP  未指定 -ExpectParent'
  }

  if (-not $SkipGit) {
    & $git fetch --all --quiet 2>&1 | Out-Null
    $local = (& $git rev-parse main).Trim()
    $orig = (& $git rev-parse origin/main).Trim()
    $gh = (& $git rev-parse github/main).Trim()
    Gate 'G5' (($local -eq $orig) -and ($local -eq $gh)) ('三端 main：local ' + $local.Substring(0, 7) + ' / gitea ' + $orig.Substring(0, 7) + ' / github ' + $gh.Substring(0, 7))
    $three = @(
      'local  main = ' + $local,
      'gitea origin/main = ' + $orig,
      'github github/main = ' + $gh,
      '一致 = ' + (($local -eq $orig) -and ($local -eq $gh))
    )
    [IO.File]::WriteAllLines((Join-Path $logDir 'THREE_END.txt'), $three, (New-Object Text.UTF8Encoding($false)))
  } else {
    Add-Line '[G5] SKIP  -SkipGit'
  }
}
finally { Pop-Location }

Add-Line ('=== 结论：' + $(if ($fail -eq 0) { '全部 PASS' } else { "$fail 项 FAIL" }) + ' ===')
[IO.File]::WriteAllLines((Join-Path $logDir 'SELFCHECK.log'), $L, (New-Object Text.UTF8Encoding($false)))
if ($fail -ne 0) { exit 1 }
