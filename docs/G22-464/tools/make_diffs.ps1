# G22-464 make_diffs : 生成可读 unified diff（解码为 UTF-8/LF 后比对，不改动原文件）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out  = 'D:\G22_CENTER\07_Deploy\G22-464'
$v1   = 'D:\G22_CENTER\07_Deploy\G22-463\candidate\ch1'
$tmp  = "$out\tools\_tmp"
$git  = 'C:\Program Files\Git\cmd\git.exe'
if (-not (Test-Path $tmp)) { New-Item -ItemType Directory -Path $tmp -Force | Out-Null }

function DecodeToUtf8File([string]$src, [string]$dst) {
  $b = [IO.File]::ReadAllBytes($src)
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $t = [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
  elseif ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $t = [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
  else { $t = [Text.Encoding]::UTF8.GetString($b) }
  $t = ($t -replace "`r`n","`n")
  [IO.File]::WriteAllText($dst, $t, (New-Object Text.UTF8Encoding($false)))
}

$sets = @(
  @{ name='comReward';  prodFile="$prod\GameServer64_ch1\data\script\dungeon2\comReward.mint"; v1File="$v1\comReward.mint";  r2File="$out\candidate_r2\ch1\comReward.mint";  label='data\script\dungeon2\comReward.mint' },
  @{ name='prop_event'; prodFile="$prod\GameServer64_ch1\data\script\Event\prop_event.mint";      v1File="$v1\prop_event.mint"; r2File="$out\candidate_r2\ch1\prop_event.mint"; label='data\script\Event\prop_event.mint' }
)

foreach ($s in $sets) {
  DecodeToUtf8File $s.prodFile "$tmp\prod.txt"
  DecodeToUtf8File $s.v1File   "$tmp\v1.txt"
  DecodeToUtf8File $s.r2File   "$tmp\r2.txt"

  $d1 = & $git diff --no-index --text -U3 -- "$tmp\prod.txt" "$tmp\r2.txt" 2>&1
  $d1 | Out-File -FilePath "$out\diffs\$($s.name).prod_to_r2.diff" -Encoding utf8
  $d2 = & $git diff --no-index --text -U3 -- "$tmp\v1.txt" "$tmp\r2.txt" 2>&1
  $d2 | Out-File -FilePath "$out\diffs\$($s.name).v1_to_r2.diff" -Encoding utf8

  Write-Host ("== $($s.name) : prod->r2 行数=" + ($d1 | Measure-Object -Line).Lines)
  $d1 | Select-Object -First 12 | ForEach-Object { Write-Host $_ }
}
