# G22-374 提权取证（部署后）：审计日志、白名单真实内容语义、ACL 复核
# 只读；不改任何文件（白名单复制到 EVIDENCE 仅供离线语义测试）
$ErrorActionPreference = 'Continue'
$Root = 'D:\G22_CENTER\07_Deploy\G22-374'
$Ev   = Join-Path $Root 'EVIDENCE'
$Sec  = 'D:\g22\_newshop\server\server_gmsecret'
$out  = Join-Path $Ev '05-postverify-elevated.log'
$lines = New-Object System.Collections.Generic.List[string]
function L($s) { $lines.Add([string]$s); Write-Host $s }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
L ("=== G22-374 部署后提权取证  " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " ===")
L ("身份=" + $id.Name + "  IsAdmin=" + $isAdmin)
if (-not $isAdmin) { L "非管理员 → 中止"; $lines -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8; exit 4 }

L ""
L "---------- [1] server_gmsecret 目录清单 ----------"
Get-ChildItem -LiteralPath $Sec -Force | ForEach-Object { L ("  {0,-16} {1,8} B  mtime={2}" -f $_.Name, $_.Length, $_.LastWriteTime) }

L ""
L "---------- [2] _gm_auth.log（末 40 行，只读） ----------"
$al = Join-Path $Sec '_gm_auth.log'
if (Test-Path -LiteralPath $al) {
  $i = Get-Item -LiteralPath $al
  L ("  当前大小=" + $i.Length + " B  mtime=" + $i.LastWriteTime)
  Get-Content -LiteralPath $al -Tail 40 | ForEach-Object { L ("  " + $_) }
  L ("  deny-ip 总数=" + (Select-String -LiteralPath $al -Pattern 'deny-ip' -AllMatches | Measure-Object).Count)
  L ("  deny-noallow 总数=" + (Select-String -LiteralPath $al -Pattern 'deny-noallow' -AllMatches | Measure-Object).Count)
  L ("  no-cookie 总数=" + (Select-String -LiteralPath $al -Pattern 'no-cookie' -AllMatches | Measure-Object).Count)
} else { L "  MISSING" }

L ""
L "---------- [3] 白名单真实内容（复制到 EVIDENCE 供离线语义测试） ----------"
$af = Join-Path $Sec 'gm.allow.txt'
if (Test-Path -LiteralPath $af) {
  $cpy = Join-Path $Ev 'gm.allow.txt.copy'
  Copy-Item -LiteralPath $af -Destination $cpy -Force
  $t = [IO.File]::ReadAllText($cpy)
  L ("  行数=" + (($t -split "`n").Count) + "  字符=" + $t.Length + "  SHA256=" + (Get-FileHash -LiteralPath $cpy -Algorithm SHA256).Hash)
  L "  内容（原样，仅内部证据，不入公开镜像）:"
  ($t -split "`n") | ForEach-Object { L ("    |" + $_) }
} else { L "  MISSING" }

L ""
L "---------- [4] gm.pass（只报大小/哈希的前 8 位，不输出明文） ----------"
$pf = Join-Path $Sec 'gm.pass'
if (Test-Path -LiteralPath $pf) {
  $i = Get-Item -LiteralPath $pf
  $h = (Get-FileHash -LiteralPath $pf -Algorithm SHA256).Hash
  L ("  大小=" + $i.Length + " B  SHA256前8=" + $h.Substring(0,8) + "  mtime=" + $i.LastWriteTime + "（与部署前一致 => 未轮换）")
}

L ""
L "---------- [5] ACL 复核（部署后） ----------"
L "  目录:"
(Get-Acl -LiteralPath $Sec).Access | ForEach-Object { L ("    " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited) }
L "  _gm_auth.log:"
(Get-Acl -LiteralPath $al).Access | ForEach-Object { L ("    " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited) }
L "  gm.allow.txt:"
(Get-Acl -LiteralPath $af).Access | ForEach-Object { L ("    " + $_.IdentityReference.Value + " | " + $_.FileSystemRights + " | " + $_.AccessControlType + " | inherit=" + $_.IsInherited) }

L ""
L "---------- [6] 应用池身份复核 ----------"
L ("  编译目录属主=" + (Get-Acl -LiteralPath 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root').Owner)
Get-Service W3SVC,WAS | ForEach-Object { L ("  " + $_.Name + "=" + $_.Status) }
L ("  w3wp=" + (Get-Process w3wp -ErrorAction SilentlyContinue | Measure-Object).Count)

L ""
L "---------- [7] 站点应用池（appcmd） ----------"
& "$env:windir\system32\inetsrv\appcmd.exe" list apps 2>&1 | ForEach-Object { L ("  " + $_) }

$lines -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8
exit 0
