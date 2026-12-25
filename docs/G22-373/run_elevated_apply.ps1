# G22-373 提权执行器 —— 必须在管理员会话中运行（由 MainAgent 通过 Start-Process -Verb RunAs 拉起）
# 作用：按 G22-373 任务书顺序执行 ①apply -Commit ②ACL 核验 ③quarantine -Commit ④verify（默认零 POST）
# 纪律：apply 非 0 立即停止（不再执行 quarantine/verify）；全程只记录，不启停服务、不连数据库
$ErrorActionPreference = 'Continue'
$Out   = 'D:\G22_CENTER\07_Deploy\G22-373'
$Ev    = Join-Path $Out 'EVIDENCE'
$Pkg   = 'D:\G22_CENTER\07_Deploy\G22-372'
$Prod  = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Sec   = 'D:\g22\_newshop\server\server_gmsecret'
$Log   = Join-Path $Ev '02-elevated-run.log'
$Sum   = Join-Path $Ev '02-elevated-summary.txt'
New-Item -ItemType Directory -Path $Ev -Force | Out-Null

$lines = New-Object System.Collections.Generic.List[string]
function Both($s) { $lines.Add($s); Write-Host $s }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Both ("G22-373 提权执行  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Both ("用户=" + [Security.Principal.WindowsIdentity]::GetCurrent().Name + "  IsAdmin=" + $isAdmin)
if (-not $isAdmin) { Both "!! 不是管理员会话，终止（exit 90）"; $lines -join "`r`n" | Set-Content -LiteralPath $Log -Encoding UTF8; exit 90 }
Both ""

# ---------- 部署前服务基线 ----------
Both "[A] 部署前服务状态"
Get-Service W3SVC,WAS -ErrorAction SilentlyContinue | ForEach-Object { Both ("  {0,-8} {1,-8} {2}" -f $_.Name,$_.Status,$_.StartType) }
Both ("  w3wp 进程数: " + (@(Get-Process w3wp -ErrorAction SilentlyContinue).Count))
Both ("  18085 监听: " + (try{ ((Get-NetTCPConnection -LocalPort 18085 -State Listen -ErrorAction Stop) | ForEach-Object { $_.LocalAddress + ' pid=' + $_.OwningProcess }) -join '; ' }catch{ '无' }))
Both ""

# ---------- ① apply -Commit ----------
Both "[B] 执行 apply.ps1 -Commit"
$applyOut = & pwsh -NoProfile -File (Join-Path $Pkg 'apply.ps1') -Commit 2>&1 | Out-String
$applyExit = $LASTEXITCODE
$applyOut.TrimEnd() -split "`r?`n" | ForEach-Object { Both ("  " + $_) }
Both ("  >> apply 退出码 = $applyExit")
Both ""

# apply 失败即停：不执行 quarantine / verify 的写动作，只保留证据
if ($applyExit -ne 0) {
    Both "[STOP] apply 退出码 $applyExit ≠ 0 → 按任务书停止后续操作，保留现场，不改动其他任何文件"
    Both "        对照 APPLY 退出码：2 前置失败 / 3 写后校验失败 / 4 非管理员 / 5 ACL 核对失败 / 6 身份不符"
    $lines -join "`r`n" | Set-Content -LiteralPath $Log -Encoding UTF8
    ("RESULT=FAIL`r`nAPPLY_EXIT=$applyExit`r`nSTOPPED_AT=apply") | Set-Content -LiteralPath $Sum -Encoding UTF8
    exit $applyExit
}

# ---------- ② ACL 与密钥目录核验（独立于 apply 自检，重新取证） ----------
Both "[C] 密钥目录与 ACL 实际状态（重新取证，按 SID）"
$poolSid = ''
try { $poolSid = (New-Object System.Security.Principal.NTAccount('IIS APPPOOL\DefaultAppPool')).Translate([System.Security.Principal.SecurityIdentifier]).Value } catch {}
Both ("  DefaultAppPool SID = $poolSid")
if (Test-Path -LiteralPath $Sec) {
    Both ("  密钥目录存在: $Sec")
    (& icacls $Sec 2>&1) | ForEach-Object { Both ("    " + $_) }
    foreach ($a in (Get-Acl -LiteralPath $Sec).Access) {
        $sid = try { $a.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { "?$($a.IdentityReference)" }
        Both ("    [dir-ACE] {0,-62} {1}{2}" -f $sid, $a.FileSystemRights, $(if($a.AccessControlType -eq 'Allow'){''}else{' (DENY)'}))
    }
    $lg = Join-Path $Sec '_gm_auth.log'
    if (Test-Path -LiteralPath $lg) {
        Both "  _gm_auth.log 存在：" + (Get-Item -LiteralPath $lg).Length + " B"
        (& icacls $lg 2>&1) | ForEach-Object { Both ("    " + $_) }
        foreach ($a in (Get-Acl -LiteralPath $lg).Access) {
            $sid = try { $a.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { "?$($a.IdentityReference)" }
            Both ("    [file-ACE] {0,-62} {1}{2}" -f $sid, $a.FileSystemRights, $(if($a.AccessControlType -eq 'Allow'){''}else{' (DENY)'}))
        }
    } else { Both "  !! _gm_auth.log 不存在" }
    Both "  文件清单:"
    Get-ChildItem -LiteralPath $Sec -File | ForEach-Object { Both ("    {0,-18} {1,6} B" -f $_.Name, $_.Length) }
} else { Both ("  !! 密钥目录不存在: $Sec") }
Both ""

# ---------- ③ quarantine_bak -Commit ----------
Both "[D] 执行 quarantine_bak.ps1 -Commit（只复制，不动源）"
$qOut = & pwsh -NoProfile -File (Join-Path $Pkg 'quarantine_bak.ps1') -Commit 2>&1 | Out-String
$qExit = $LASTEXITCODE
$qOut.TrimEnd() -split "`r?`n" | ForEach-Object { Both ("  " + $_) }
Both ("  >> quarantine 退出码 = $qExit")
Both ""

# ---------- ④ verify（默认零 POST） ----------
Both "[E] 执行 verify.ps1（默认零 POST / 零动作探测）"
$vOut = & pwsh -NoProfile -File (Join-Path $Pkg 'verify.ps1') -NoPost 2>&1 | Out-String
$vExit = $LASTEXITCODE
$vOut.TrimEnd() -split "`r?`n" | ForEach-Object { Both ("  " + $_) }
Both ("  >> verify 退出码 = $vExit")
$vOut | Set-Content -LiteralPath (Join-Path $Ev '05-verify-output.txt') -Encoding UTF8
Both ""

# ---------- 部署后服务状态 ----------
Both "[F] 部署后服务状态（必须与部署前一致）"
Get-Service W3SVC,WAS -ErrorAction SilentlyContinue | ForEach-Object { Both ("  {0,-8} {1,-8} {2}" -f $_.Name,$_.Status,$_.StartType) }
Both ("  w3wp 进程数: " + (@(Get-Process w3wp -ErrorAction SilentlyContinue).Count))
Both ("  18085 监听: " + (try{ ((Get-NetTCPConnection -LocalPort 18085 -State Listen -ErrorAction Stop) | ForEach-Object { $_.LocalAddress + ' pid=' + $_.OwningProcess }) -join '; ' }catch{ '无' }))
Both ""

# ---------- 生产四件哈希（部署后） ----------
Both "[G] 部署后生产四件 SHA256 与 payload 对照"
foreach ($f in 'dl.aspx','dlzip.aspx','default.aspx','RechargeAdmin.aspx.cs') {
    $hp = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
    $hy = (Get-FileHash -LiteralPath (Join-Path $Pkg ("payload\gm\" + $f)) -Algorithm SHA256).Hash
    Both ("  {0,-24} {1}  {2}" -f $f, $hp, $(if($hp -eq $hy){'= payload'}else{'≠ payload'}))
}
Both ""

$lines -join "`r`n" | Set-Content -LiteralPath $Log -Encoding UTF8
@(
  "RESULT=" + $(if($applyExit -eq 0 -and $qExit -eq 0 -and $vExit -eq 0){'PASS'}else{'CHECK_REQUIRED'})
  "APPLY_EXIT=$applyExit"
  "QUARANTINE_EXIT=$qExit"
  "VERIFY_EXIT=$vExit"
  "TIME=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
) | Set-Content -LiteralPath $Sum -Encoding UTF8
exit $(if($vExit -ne 0){$vExit}elseif($qExit -ne 0){$qExit}else{0})
