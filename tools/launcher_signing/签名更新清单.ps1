# -*- coding: utf-8 -*-
# §43.180 最小修复：为 web\Launcher\files.txt 生成与启动器完全一致的 files.txt.sig
#
# 启动器的验签规则（Launcher.cs LoadSignedManifest + VerifySignedDigest）：
#   canonical = "G20S2-MANIFEST" + "\n" + <version.txt 内容> + "\n" + sha256hex(files.txt 原始字节)
#   签名算法  = RSA PKCS#1 v1.5 / SHA-256（RSACryptoServiceProvider.SignData(canon,"SHA256")）
#   sig 文件  = 256 字节签名的 Base64（无换行）
# 公钥写死在启动器常量 MANIFEST_PUBKEY_B64，私钥在 D:\g22\_tools\launcher_signing\priv.xml。
#
# 用法（默认只验不改，-Write 才落盘）：
#   pwsh -File 签名更新清单.ps1 -Manifest D:\g20s2\web\Launcher\files.txt -Version 1.0.0.257
#   pwsh -File 签名更新清单.ps1 -Manifest <...> -Version <...> -Write
#   pwsh -File 签名更新清单.ps1 -Manifest <...> -Version <...> -Out <某个新的 .sig 路径> -Write
#
# 安全约定：默认不覆盖现有 .sig；-Out 与 -Manifest 同目录且同名时才原地更新（需显式 -Write）。

param(
    [Parameter(Mandatory=$true)][string]$Manifest,
    [Parameter(Mandatory=$true)][string]$Version,
    [string]$PrivKey = 'D:\g22\_tools\launcher_signing\priv.xml',
    [string]$LauncherPubKey = '',
    [string]$Out = '',
    [switch]$Write
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Manifest)) { throw "清单不存在: $Manifest" }
if (-not (Test-Path -LiteralPath $PrivKey))  { throw "私钥不存在: $PrivKey" }
if ($LauncherPubKey -eq '') { $LauncherPubKey = Join-Path $PSScriptRoot 'launcher_pubkey.b64' }
if (-not (Test-Path -LiteralPath $LauncherPubKey)) { throw "启动器公钥文件缺失，拒绝签名: $LauncherPubKey" }

# 1) 读原文 + 计算 sha256
$data = [IO.File]::ReadAllBytes($Manifest)
$sha  = ([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash($data)) -replace '-','').ToLowerInvariant()

# 2) canonical（必须与启动器逐字符一致）
$ver   = $Version.Trim()
$canon = "G20S2-MANIFEST`n$ver`n$sha"

# 3) 用私钥签名
$privXml = Get-Content -LiteralPath $PrivKey -Raw
if ($privXml -notmatch '<RSAKeyValue>') {
    $privXml = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($privXml.Trim()))
}
$rsa = New-Object Security.Cryptography.RSACryptoServiceProvider
$rsa.FromXmlString($privXml)
$sigBytes = $rsa.SignData([Text.Encoding]::UTF8.GetBytes($canon), 'SHA256')
if ($sigBytes.Length -ne 256) { throw "签名长度异常: $($sigBytes.Length)" }
$sigB64 = [Convert]::ToBase64String($sigBytes)

# 4) 自验（两把锁）：
#    4a 用私钥派生出的公钥验一次 —— 抓 canonical / 编码写错
#    4b 用部署版启动器内嵌公钥文件再验一次 —— 保证「玩家端一定接受」
#       任何一把锁缺失/异常都拒绝输出（§43.212 fail-closed）
$pubOnly = $rsa.ToXmlString($false)
$rsaPub  = New-Object Security.Cryptography.RSACryptoServiceProvider
$rsaPub.FromXmlString($pubOnly)
$ok = $rsaPub.VerifyData([Text.Encoding]::UTF8.GetBytes($canon), 'SHA256', $sigBytes)
if (-not $ok) { throw "自验失败（私钥对）拒绝输出" }

$lp = New-Object Security.Cryptography.RSACryptoServiceProvider
$pubXml = Get-Content -LiteralPath $LauncherPubKey -Raw
if ($pubXml -notmatch '<RSAKeyValue>') {
    $pubXml = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($pubXml.Trim()))
}
$lp.FromXmlString($pubXml)
if ($lp.KeySize -ne 2048) { throw "启动器公钥长度异常: $($lp.KeySize)" }
$lpok = $lp.VerifyData([Text.Encoding]::UTF8.GetBytes($canon), 'SHA256', $sigBytes)
if (-not $lpok) { throw "启动器公钥验签失败：私钥与启动器内嵌公钥不配对，拒绝输出" }

"  manifest  : $Manifest"
"  bytes     : $($data.Length)"
"  version   : $ver"
"  sha256    : $sha"
"  pubkey    : $LauncherPubKey"
"  sig bytes : $($sigBytes.Length)   self-verify : $ok   launcher-pubkey : $lpok"

if ($Out -eq '') {
    $Out = [IO.Path]::ChangeExtension($Manifest, '.sig')
    # files.txt -> files.txt.sig（ChangeExtension 会得到 files.sig，这里手工拼）
    $Out = $Manifest + '.sig'
}

if (-not $Write) {
    "  (未写盘) 目标=$Out  预览前 24 字符=$($sigB64.Substring(0,24))..."
    return
}

if ((Test-Path -LiteralPath $Out) -and -not $Out.StartsWith([IO.Path]::GetDirectoryName($Manifest))) {
    throw "拒绝写盘：目标不在清单同目录"
}

# 写盘前备份旧 sig（保留原件）
if (Test-Path -LiteralPath $Out) {
    $bak = $Out + '.bak.' + (Get-Date -Format 'yyyyMMdd_HHmmss')
    Copy-Item -LiteralPath $Out -Destination $bak -Force
    "  旧 sig 已备份: $bak"
}
[IO.File]::WriteAllText($Out, $sigB64, [Text.Encoding]::ASCII)
"  已写出: $Out  ($((Get-Item -LiteralPath $Out).Length) B)"
