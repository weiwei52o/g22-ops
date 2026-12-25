# G22-379 PASS_ROTATE \ rotate_random.ps1 —— GM 口令高强度随机轮换（默认 DRY-RUN；-Commit 才写）
# 纪律：
#   * 新口令只在进程内存中生成，绝不打印、绝不落报告/日志/Git
#   * 只写 <JUNCTION-SERVER>\server_gmsecret\gm.pass 一个文件，原子替换（临时文件 + File.Replace）
#   * 旧口令备份到 07_Deploy\G22-379\PASS_ROTATE\backup\，并把 ACL 收紧到 SYSTEM/Administrators
#   * 不改任何页面、不启停服务、不回收应用池（gm.pass 是每次请求现读，改完立即生效）
param([switch]$Commit, [int]$Length = 24)
$ErrorActionPreference = 'Stop'
$Root = '<DEPLOY-ROOT>\G22-379\PASS_ROTATE'
$Ev   = Join-Path $Root 'EVIDENCE'
$Bk   = Join-Path $Root 'backup'
$Sec  = '<JUNCTION-SERVER>\server_gmsecret'
$pf   = Join-Path $Sec 'gm.pass'
foreach ($d in @($Ev, $Bk)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }

$lines = New-Object System.Collections.Generic.List[string]
function L($s) { $lines.Add([string]$s); Write-Host $s }
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
L ('=== G22-379 GM 口令随机轮换  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  模式=' + $(if($Commit){'COMMIT'}else{'DRY-RUN'}) + ' ===')
L ('身份=' + $id.Name + '  IsAdmin=' + $isAdmin + '  目标长度=' + $Length)
if (-not (Test-Path -LiteralPath $pf)) { L 'gm.pass 不存在 → 中止'; $lines -join "`r`n" | Set-Content -LiteralPath (Join-Path $Ev 'rotate.log') -Encoding utf8; exit 6 }

# ---- 现状（不读明文，只取指纹/大小/时间/ACL）----
$curHash = (Get-FileHash -LiteralPath $pf -Algorithm SHA256).Hash
$curSize = (Get-Item -LiteralPath $pf).Length
L ('当前 gm.pass: size=' + $curSize + ' B  SHA256 前8=' + $curHash.Substring(0,8) + '  mtime=' + (Get-Item -LiteralPath $pf).LastWriteTime)
$curAcl = @((Get-Acl -LiteralPath $pf).Access | ForEach-Object { $_.IdentityReference.Value + '|' + $_.FileSystemRights + '|' + $_.AccessControlType })
L ('当前 ACL 条数=' + $curAcl.Count); $curAcl | ForEach-Object { L ('  ' + $_) }

if (-not $isAdmin) { L '非管理员 → 中止（密钥目录不可写）'; $lines -join "`r`n" | Set-Content -LiteralPath (Join-Path $Ev 'rotate.log') -Encoding utf8; exit 4 }

# ---- 生成新口令（内存内，绝不输出）----
# 字符集刻意排除易混淆字符（0/O/o、1/l/I、|、空格、引号、反斜杠），避免抄写错误
$upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ'
$lower = 'abcdefghijkmnpqrstuvwxyz'
$digit = '23456789'
$sym   = '@#%+=?_-'
$all   = $upper + $lower + $digit + $sym
$rng   = [Security.Cryptography.RandomNumberGenerator]::Create()
function PickOne([string]$set) {
    $b = New-Object byte[] 4
    $rng.GetBytes($b)
    $v = [BitConverter]::ToUInt32($b, 0)
    return $set[[int]($v % [uint32]$set.Length)].ToString()
}
$chars = New-Object System.Collections.Generic.List[string]
$chars.Add((PickOne $upper)); $chars.Add((PickOne $lower)); $chars.Add((PickOne $digit)); $chars.Add((PickOne $sym))
while ($chars.Count -lt $Length) { $chars.Add((PickOne $all)) }
# Fisher-Yates 洗牌
for ($i = $chars.Count - 1; $i -gt 0; $i--) {
    $b = New-Object byte[] 4; $rng.GetBytes($b)
    $j = [int]([BitConverter]::ToUInt32($b,0) % [uint32]($i + 1))
    $t = $chars[$i]; $chars[$i] = $chars[$j]; $chars[$j] = $t
}
$newPass = -join $chars
$newBytes = [Text.Encoding]::UTF8.GetBytes($newPass)
$newHash = ([Security.Cryptography.SHA256]::Create().ComputeHash($newBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
L ('新口令：已在内存生成，长度=' + $newPass.Length + '  字节=' + $newBytes.Length + '  SHA256 前8=' + $newHash.Substring(0,8) + '（明文不打印、不落盘）')

if (-not $Commit) {
    L ''
    L 'DRY-RUN：未写入任何文件。'
    L 'COMMIT 将执行：备份旧 gm.pass → 临时文件写入新值 → File.Replace 原子替换 → 回读校验 → ACL 复核'
    $lines -join "`r`n" | Set-Content -LiteralPath (Join-Path $Ev 'rotate-dryrun.log') -Encoding utf8
    exit 0
}

# ---- 备份旧文件（含明文，收紧 ACL）----
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$bak = Join-Path $Bk ('gm.pass.bak_' + $stamp)
Copy-Item -LiteralPath $pf -Destination $bak -Force
& icacls $bak /inheritance:r /grant:r 'SYSTEM:(F)' 'Administrators:(F)' 2>&1 | Out-Null
$bakHash = (Get-FileHash -LiteralPath $bak -Algorithm SHA256).Hash
L ('旧值已备份: ' + $bak + '  SHA256 前8=' + $bakHash.Substring(0,8) + '（ACL 已收紧到 SYSTEM/Administrators；用户确认新口令可用后建议删除此备份）')

# ---- 原子写入 ----
$tmp = Join-Path $Sec ('gm.pass.tmp_' + $stamp)
[IO.File]::WriteAllBytes($tmp, $newBytes)
# 继承原文件的 ACL，再原子替换
$acl = Get-Acl -LiteralPath $pf
Set-Acl -LiteralPath $tmp -AclObject $acl
if (Test-Path -LiteralPath ($pf + '.replaced_' + $stamp)) { Remove-Item -LiteralPath ($pf + '.replaced_' + $stamp) -Force }
[IO.File]::Replace($tmp, $pf, ($pf + '.replaced_' + $stamp))
Remove-Item -LiteralPath ($pf + '.replaced_' + $stamp) -Force -ErrorAction SilentlyContinue

# ---- 回读校验（只比对哈希，不打印内容）----
$afterBytes = [IO.File]::ReadAllBytes($pf)
$afterHash = ([Security.Cryptography.SHA256]::Create().ComputeHash($afterBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
$ok = ($afterHash -eq $newHash) -and ($afterBytes.Length -eq $newBytes.Length)
L ('写入回读校验: size=' + $afterBytes.Length + ' B  SHA256 前8=' + $afterHash.Substring(0,8) + '  ' + $(if($ok){'PASS'}else{'FAIL'}))
$aclAfter = @((Get-Acl -LiteralPath $pf).Access | ForEach-Object { $_.IdentityReference.Value + '|' + $_.FileSystemRights + '|' + $_.AccessControlType })
L ('写后 ACL 条数=' + $aclAfter.Count); $aclAfter | ForEach-Object { L ('  ' + $_) }
L ''
L '生效说明：GM 页面每次请求都现读 gm.pass，无需重启/回收；旧 Cookie（gm_auth / g22dl）在 12 小时内仍然有效，如需强制失效需另行处理。'
L '交付说明：新口令明文只在 gm.pass 内，请用户自行用记事本打开该文件抄录，助手不读取、不输出。'
$lines -join "`r`n" | Set-Content -LiteralPath (Join-Path $Ev ('rotate_' + $stamp + '.log')) -Encoding utf8
exit $(if($ok){0}else{1})
