# G22-374 提权执行器：v3 热修复部署前记录 → apply_v3 -Commit → 部署后记录
# 只调用 373\apply_v3.ps1；不启停服务、不碰密钥/ACL/web.config/数据库
$ErrorActionPreference = 'Continue'
$Root = 'D:\G22_CENTER\07_Deploy\G22-374'
$Ev   = Join-Path $Root 'EVIDENCE'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Sec  = 'D:\g22\_newshop\server\server_gmsecret'
$out  = Join-Path $Ev '01-elevated-run.log'
$lines = New-Object System.Collections.Generic.List[string]
function L($s) { $lines.Add([string]$s); Write-Host $s }

L ("=== G22-374 提权执行  " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " ===")
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
L ("身份: " + $id.Name)
$isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
L ("IsAdmin: " + $isAdmin)
if (-not $isAdmin) { L "非管理员 → 中止，不执行任何写入"; $lines -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8; exit 4 }

# ---------- 部署前 ----------
L ""
L "---------- [A] 部署前现场 ----------"
L "服务:"
Get-Service W3SVC,WAS | ForEach-Object { L ("  " + $_.Name + "=" + $_.Status) }
L ("  w3wp 进程数=" + (Get-Process w3wp -ErrorAction SilentlyContinue | Measure-Object).Count)
L "生产三页:"
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $f = Join-Path $Prod $n
  $i = Get-Item -LiteralPath $f
  L ("  {0,-14} {1,7} {2}  mtime={3}" -f $n, $i.Length, (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash, $i.LastWriteTime)
}
L "ACL 快照（目录 server_gmsecret）:"
(Get-Acl -LiteralPath $Sec).Access | ForEach-Object {
  L ("  " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited)
}
L "ACL 快照（_gm_auth.log）:"
(Get-Acl -LiteralPath (Join-Path $Sec '_gm_auth.log')).Access | ForEach-Object {
  L ("  " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited)
}
L "密钥/白名单文件状态（只列大小与 mtime，不读内容）:"
foreach ($n in @('gm.pass','gm.allow.txt','_gm_auth.log')) {
  $f = Join-Path $Sec $n
  if (Test-Path -LiteralPath $f) { $i = Get-Item -LiteralPath $f; L ("  {0,-14} {1,7} B  mtime={2}" -f $n, $i.Length, $i.LastWriteTime) } else { L ("  " + $n + " MISSING") }
}
$authBefore = (Get-Item -LiteralPath (Join-Path $Sec '_gm_auth.log')).Length
L ("审计日志部署前字节数: " + $authBefore)

# ---------- apply_v3 -Commit ----------
L ""
L "---------- [B] apply_v3.ps1 -Commit ----------"
$apply = 'D:\G22_CENTER\07_Deploy\G22-373\apply_v3.ps1'
& pwsh -NoProfile -ExecutionPolicy Bypass -File $apply -Commit 2>&1 | ForEach-Object { L ("  " + $_) }
$applyExit = $LASTEXITCODE
L ("APPLY_V3_EXIT=" + $applyExit)

# ---------- 部署后 ----------
L ""
L "---------- [C] 部署后现场 ----------"
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $f = Join-Path $Prod $n
  $i = Get-Item -LiteralPath $f
  L ("  {0,-14} {1,7} {2}  mtime={3}" -f $n, $i.Length, (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash, $i.LastWriteTime)
}
L "ACL 快照（目录 server_gmsecret，应与部署前一致）:"
(Get-Acl -LiteralPath $Sec).Access | ForEach-Object {
  L ("  " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited)
}
L "密钥/白名单文件状态:"
foreach ($n in @('gm.pass','gm.allow.txt','_gm_auth.log')) {
  $f = Join-Path $Sec $n
  if (Test-Path -LiteralPath $f) { $i = Get-Item -LiteralPath $f; L ("  {0,-14} {1,7} B  mtime={2}" -f $n, $i.Length, $i.LastWriteTime) } else { L ("  " + $n + " MISSING") }
}
L "服务:"
Get-Service W3SVC,WAS | ForEach-Object { L ("  " + $_.Name + "=" + $_.Status) }
L ("  w3wp 进程数=" + (Get-Process w3wp -ErrorAction SilentlyContinue | Measure-Object).Count)
L "备份目录:"
$bks = Get-ChildItem -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-373\rollback' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'v2_*' }
if ($bks) { $bks | ForEach-Object { L ("  " + $_.FullName); Get-ChildItem -LiteralPath (Join-Path $_.FullName 'gm') -File | ForEach-Object { L ("    " + $_.Name + " " + $_.Length + " " + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash) } } }
else { L "  （无 v2_* 备份目录）" }

L ""
L ("RESULT: APPLY_V3_EXIT=" + $applyExit + "  IsAdmin=" + $isAdmin)
$lines -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8
exit $applyExit
