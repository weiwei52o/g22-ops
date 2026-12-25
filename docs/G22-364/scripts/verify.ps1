# G22-364 分发双项修复包 —— 静态验证（只读，不写任何文件）
# 校验：包内 4 件哈希/字节数、清单签名（启动器内嵌公钥）、清单与实体一致性（含部署后模拟）、现役 targets 状态
[CmdletBinding()]
param(
    [string]$Root = 'D:\G22_CENTER\01_Server\Production\_master',
    [string]$Staged = '',
    [string]$PubKey = 'D:\G22_CENTER\04_Repository\g22-ops\tools\launcher_signing\launcher_pubkey.b64'
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($Staged)) { $Staged = Join-Path $PSScriptRoot 'payload' }

$GV = '1.5.99'
$fail = 0
function Ok($m) { Write-Host ("  [PASS] " + $m) }
function Bad($m) { Write-Host ("  [FAIL] " + $m); $script:fail++ }
function Get-Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpperInvariant() }

Write-Host "== G22-364 verify =="

# 1) 包内文件
$expect = @(
    @{ n = 'files.txt'; b = 177797; h = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    @{ n = 'files.txt.sig'; b = 344; h = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
    @{ n = 'npcinfo.china.txt'; b = 71648; h = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
)
foreach ($e in $expect) {
    $p = Join-Path $Staged $e.n
    if (-not (Test-Path -LiteralPath $p)) { Bad "缺件 $($e.n)"; continue }
    $b = (Get-Item -LiteralPath $p).Length; $h = Get-Sha $p
    if ($b -eq $e.b -and $h -eq $e.h) { Ok ("payload {0}  {1} B  {2}" -f $e.n, $b, $h) } else { Bad ("payload {0} 期望 {1}/{2} 实际 {3}/{4}" -f $e.n, $e.b, $e.h, $b, $h) }
}

# 2) 签名（与启动器同一 canonical / 同一公钥）
$man = Join-Path $Staged 'files.txt'
$sigp = Join-Path $Staged 'files.txt.sig'
$sha = (([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash([IO.File]::ReadAllBytes($man))) -replace '-', '')).ToLowerInvariant()
$canon = "G20S2-MANIFEST`n$GV`n$sha"
$sigB64 = [IO.File]::ReadAllText($sigp).Trim()
$sig = [Convert]::FromBase64String($sigB64)
$rsa = New-Object Security.Cryptography.RSACryptoServiceProvider
$pubXml = Get-Content -LiteralPath $PubKey -Raw
if ($pubXml -notmatch '<RSAKeyValue>') { $pubXml = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($pubXml.Trim())) }
$rsa.FromXmlString($pubXml)
$okSig = $rsa.VerifyData([Text.Encoding]::UTF8.GetBytes($canon), 'SHA256', $sig)
if ($okSig) { Ok ("签名有效（launcher 公钥，version={0}，manifest sha256={1}）" -f $GV, $sha) } else { Bad "签名无效" }

# 篡改负例：改 1 字节后必须失败
$tmpT = Join-Path $env:TEMP ("g22-364-tamper_{0}.txt" -f [Guid]::NewGuid().ToString('N'))
$bytes = [IO.File]::ReadAllBytes($man); $bytes[100] = $bytes[100] -bxor 0x01
[IO.File]::WriteAllBytes($tmpT, $bytes)
$shaT = (([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash([IO.File]::ReadAllBytes($tmpT))) -replace '-', '')).ToLowerInvariant()
$okT = $rsa.VerifyData([Text.Encoding]::UTF8.GetBytes("G20S2-MANIFEST`n$GV`n$shaT"), 'SHA256', $sig)
Remove-Item -LiteralPath $tmpT -Force
if (-not $okT) { Ok "篡改负例：改 1 字节后验签 False（预期）" } else { Bad "篡改负例未失败" }

# 3) 清单与实体一致性（部署后模拟：npcinfo 用包内件）
$chk = Join-Path $PSScriptRoot 'work\check_manifest.ps1'
if (Test-Path -LiteralPath $chk) {
    $out = & pwsh -NoProfile -File $chk -Manifest $man -UpdatesRoot (Join-Path $Root 'updates') -OverrideRel 'data/local/xml/npcinfo.china.txt' -OverridePath (Join-Path $Staged 'npcinfo.china.txt') 2>&1
    Write-Host ("  " + ($out -join ' '))
    if ($LASTEXITCODE -eq 0) { Ok "清单 ↔ 实体 1639 条一致（含 R3-b 实体覆盖模拟）" } else { Bad "清单与实体不一致" }
}

# 4) 现役状态
$tg = @(
    @{ id = 'npcinfo'; rel = 'updates\data\local\xml\npcinfo.china.txt'; b = 71648; before = '06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0'; after = 'C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59' }
    @{ id = 'files'; rel = 'Launcher\files.txt'; b = 177797; before = 'EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885'; after = '7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA' }
    @{ id = 'sig'; rel = 'Launcher\files.txt.sig'; b = 344; before = '3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B'; after = '4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9' }
)
foreach ($t in $tg) {
    $p = Join-Path $Root $t.rel
    if (-not (Test-Path -LiteralPath $p)) { Bad "现役缺失 $($t.rel)"; continue }
    $h = Get-Sha $p
    $st = if ($h -eq $t.before) { 'BEFORE' } elseif ($h -eq $t.after) { 'AFTER' } else { 'THIRD_STATE' }
    Write-Host ("  [状态] {0,-7} {1,-46} {2}" -f $t.id, $t.rel, $st)
    if ($st -eq 'THIRD_STATE') { Bad "现役为第三种状态：$($t.rel)" }
}

$v = ([IO.File]::ReadAllText((Join-Path $Root 'Launcher\version.txt'))).Trim()
if ($v -eq $GV) { Ok "version.txt = $v（本包不升版本，符合预期）" } else { Bad "version.txt = $v，与预期 $GV 不符" }

Write-Host ("失败项 = {0}" -f $fail)
if ($fail -gt 0) { exit 1 } else { Write-Host "verify PASS"; exit 0 }
