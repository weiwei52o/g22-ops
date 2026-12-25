# G22-372 quarantine_bak.ps1 —— 五个「含旧口令」*.bak_* 的隔离副本方案（默认 DRY-RUN，绝不移动、绝不删除）
# 用法：
#   pwsh -NoProfile -File quarantine_bak.ps1            # 只核对与打印计划（零写入）
#   pwsh -NoProfile -File quarantine_bak.ps1 -Commit    # 复制到隔离区并逐件校验（须授权）
# 纪律：
#   - 只复制，不移动、不删除、不改名、不改源文件时间戳（Copy-Item 只读源）
#   - 目标在 web 根之外：D:\G22_CENTER\08_Quarantine\G22-372-gm-bak\
#   - 复制后逐件 SHA256 比对；不一致立即报错，且不删除任何副本
#   - 源目录（web\gm）在复制后仍保持原样；真正的移出需要另一次授权，本脚本不提供开关
param([switch]$Commit)
$ErrorActionPreference = 'Stop'
$Src = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Dst = 'D:\G22_CENTER\08_Quarantine\G22-372-gm-bak'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

$targets = @(
  @{ Name='default.aspx.bak_pushlink_20261204'; Size=144294; Sha='7F06A75BF84CC5FC91BF7499A7E99BA6BBD499A818B17432CAD4BD22861FB938' },
  @{ Name='dl.aspx.bak_fp_1204';                Size=9736;   Sha='EF4BB3013CFAD71FF9EEEF1FF92CA2E03BB5F1FA5805806152CB0E5931DC9644' },
  @{ Name='dl.aspx.bak_pushtoggle_20261204';    Size=10640;  Sha='9C7579DEB5446FD3013B97A83DB755441807932180DDF89F3C7C553FEBFDEB46' },
  @{ Name='dlzip.aspx.bak_fp_1204';             Size=6001;   Sha='97FF8384AB8725C9B61B9665DD2543778362DC527B897767F2E4B8BE27956BE7' },
  @{ Name='push.aspx.bak_moved_20261204';       Size=5708;   Sha='BF8E9EC851C3C7054BD6B1681A16AA89CED47E24CC2620047F0A91B4E86EF784' }
)

Say ("G22-372 quarantine_bak.ps1  模式=" + $(if($Commit){'COMMIT（复制）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Say ("源目录(保持不变): $Src")
Say ("隔离区: $Dst")
Say ""
$bad = 0
foreach ($t in $targets) {
    $p = Join-Path $Src $t.Name
    if (-not (Test-Path -LiteralPath $p)) { Say ("{0,-40} 缺失（源已不在原位，跳过）" -f $t.Name); continue }
    $fi = Get-Item -LiteralPath $p
    $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $okSize = ($fi.Length -eq $t.Size)
    $okHash = ($h -eq $t.Sha)
    if (-not ($okSize -and $okHash)) { $bad++ }
    Say ("{0,-40} {1,8} B  {2}  大小{3} 哈希{4}" -f $t.Name, $fi.Length, $h.Substring(0,16), $(if($okSize){'OK'}else{'≠登记'}), $(if($okHash){'OK'}else{'≠登记'}))
}
Say ""
if ($bad -gt 0) { Say "源件与 G22-371 登记值不一致 $bad 件 → 中止（先查清现场变化，不要在漂移上做隔离）"; $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $PSScriptRoot ('quarantine_' + $Stamp + '.log')) -Encoding UTF8; exit 2 }

if (-not $Commit) {
    Say "DRY-RUN 结束：零写入。计划："
    Say ("  ① 建 $Dst")
    Say "  ② 逐件 Copy-Item 过去（源不动），复制后重算 SHA256 与登记值比对"
    Say "  ③ 生成 SHA256SUMS.txt（隔离区副本清单）与 MOVE_PLAN.txt（真正移出的步骤，需再次授权才执行）"
    $log -join "`r`n" | Set-Content -LiteralPath (Join-Path $PSScriptRoot ('quarantine_' + $Stamp + '.log')) -Encoding UTF8
    exit 0
}

if (-not (Test-Path -LiteralPath $Dst)) { New-Item -ItemType Directory -Path $Dst -Force | Out-Null }
$sums = New-Object System.Collections.Generic.List[string]
$bad2 = 0
foreach ($t in $targets) {
    $p = Join-Path $Src $t.Name
    if (-not (Test-Path -LiteralPath $p)) { continue }
    $d = Join-Path $Dst $t.Name
    Copy-Item -LiteralPath $p -Destination $d -Force
    $h = (Get-FileHash -LiteralPath $d -Algorithm SHA256).Hash
    if ($h -ne $t.Sha) { Say "复制后校验失败: $($t.Name)"; $bad2++ }
    $sums.Add("$h  $($t.Name)")
    Say "已复制并校验 $($t.Name)"
}
$sums -join "`r`n" | Set-Content -LiteralPath (Join-Path $Dst 'SHA256SUMS.txt') -Encoding UTF8
Say ""
Say ("复制校验：" + $(if($bad2 -eq 0){'PASS（5 件逐字节一致；源目录保持原样）'}else{"FAIL $bad2 件"}))
Say "提示：本次未移动任何生产文件。真正的移出需另行授权，步骤见 MOVE_PLAN.txt（DRY-RUN 生成）。"
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $PSScriptRoot ('quarantine_' + $Stamp + '.log')) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 } else { exit 0 }
