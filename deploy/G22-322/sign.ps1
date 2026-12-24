# G22-322 sign：重签启动器更新清单（files.txt.sig）
# canonical = "G20S2-MANIFEST\n" + version + "\n" + sha256hex(files.txt 原始字节)，RSA PKCS#1 v1.5 / SHA-256
# 私钥：D:\G22_CENTER\03_Project_Memory\_archive_g20s2\_secrets\launcher_signing_v1\priv.xml
#       （已实测：用它可复现现役 files.txt.sig，且与 launcher_pubkey.b64 双锁通过）
# -BumpVersion：把 version.txt 末段 +1 后重写两处并重签（玩家端才会按新指纹拉取增量块）
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$BumpVersion,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$signer = "$Root\04_Repository\g22-ops\tools\launcher_signing\签名更新清单.ps1"
$priv   = "$Root\03_Project_Memory\_archive_g20s2\_secrets\launcher_signing_v1\priv.xml"
$manifests = @(
  "$Root\01_Server\Production\_master\Launcher\files.txt",
  "$Root\01_Server\Production\wwwroot\web\Launcher\files.txt"
)
$versionFiles = @(
  "$Root\01_Server\Production\_master\Launcher\version.txt",
  "$Root\01_Server\Production\wwwroot\web\Launcher\version.txt"
)

if (-not (Test-Path $signer)) { throw "签名脚本缺失: $signer" }
if (-not (Test-Path $priv))   { throw "私钥缺失: $priv" }

$ver = (Get-Content $versionFiles[0] -Raw).Trim()
Write-Host "当前版本号: $ver"

if ($BumpVersion -and -not $DryRun) {
  $parts = $ver.Split('.')
  $parts[-1] = [string]([int]$parts[-1] + 1)
  $newVer = ($parts -join '.')
  foreach ($vf in $versionFiles) {
    [IO.File]::WriteAllText($vf, $newVer, (New-Object Text.UTF8Encoding($false)))
    Write-Host "  版本号已抬到 $newVer -> $vf"
  }
  $ver = $newVer
}

foreach ($m in $manifests) {
  if (-not (Test-Path $m)) { throw "清单缺失: $m" }
  Write-Host "== 重签 $m =="
  if ($DryRun) {
    $out = & $signer -Manifest $m -Version $ver -PrivKey $priv 2>&1
  } else {
    $out = & $signer -Manifest $m -Version $ver -PrivKey $priv -Write 2>&1
  }
  $out | ForEach-Object { Write-Host $_ }
  $text = ($out | Out-String)
  if ($text -notmatch 'self-verify\s*:\s*True' -or $text -notmatch 'launcher-pubkey\s*:\s*True') {
    throw "签名未通过双锁校验: $m"
  }
}
Write-Host ("SIGN {0}（版本 {1}）" -f ($(if ($DryRun) { 'DRYRUN-OK' } else { 'DONE' })), $ver)
