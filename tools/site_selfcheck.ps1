# G22 站点一键自检（每次改 web.config / 发版 / 加模块后跑一遍）
# 用法：pwsh -File D:\g22\_tools\site_selfcheck.ps1
$ErrorActionPreference = 'SilentlyContinue'
# 注意：必须用域名（hosts 已把 rd.343499.xyz 指到 127.0.0.1）。
# 用 127.0.0.1 会命中 IIS 另一个绑定 127.0.0.1 的站点，那个站点不加载 UpdateGuard，测出来是假 200。
$base = 'http://rd.343499.xyz:18085'
$launcherUA = 'G20Launcher/1.0'
$browserUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
$fail = 0
$rows = @()

function T($name, $url, $expect, $ua, $headers) {
    $p = @{ Uri = $url; UseBasicParsing = $true; SkipHttpErrorCheck = $true; TimeoutSec = 20; UserAgent = $ua }
    if ($headers) { $p.Headers = $headers }
    try { $r = Invoke-WebRequest @p; $code = [int]$r.StatusCode; $len = $r.Content.Length }
    catch { $code = -1; $len = 0 }
    $ok = $expect -contains $code
    if (-not $ok) { $script:fail++ }
    $script:rows += [pscustomobject]@{
        Result = if ($ok) { 'PASS' } else { 'FAIL' }
        Item   = $name
        Code   = $code
        Expect = ($expect -join '/')
        Len    = $len
    }
}

# 1 注册页（子应用，独立 bin）
T '注册页 /Register/'              "$base/Register/"               @(200) $browserUA
T '注册页 Register.aspx'           "$base/Register/Register.aspx"  @(200) $browserUA
# 2 其它页面
T '排行榜 /Rank/'                  "$base/Rank/"                   @(200) $browserUA
T '商城登录 webshop/Login.aspx'    "$base/webshop/Login.aspx"      @(200,302) $browserUA
# 3 守卫（更新通道：浏览器UA必须403，启动器UA必须200）
T '守卫拦浏览器拉 version'         "$base/Launcher/version.txt?cb=$(Get-Random)" @(403) $browserUA
T '启动器拉 version'               "$base/Launcher/version.txt?cb=$(Get-Random)" @(200) $launcherUA
T '启动器拉 files.txt'             "$base/Launcher/files.txt"      @(200) $launcherUA
T '启动器拉 files.txt.sig'         "$base/Launcher/files.txt.sig"  @(200) $launcherUA
# 4 大包分块（Range）
T '分块 470_SQ.pack.chunks'        "$base/updates/package/470_SQ.pack.chunks" @(200,206) $launcherUA @{ Range = 'bytes=0-2047' }
# 5 授权码网关
T 'status 查询(真实码)'            "$base/dl.ashx/status/c4f87d61822c" @(200) $launcherUA
T '网关内拉 version'               "$base/dl.ashx/c4f87d61822c/Launcher/version.txt" @(200) $launcherUA
# 6 玩家下载入口
T '启动器裸包 G22Launcher.exe'     "$base/G22Launcher.exe"         @(200) $browserUA
T '一键更新 fix-launcher.bat'      "$base/fix-launcher.bat"        @(200) $browserUA

$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
if ($fail -eq 0) {
    Write-Host "SELFCHECK PASS  ($($rows.Count) 项全部正常)" -ForegroundColor Green
    exit 0
} else {
    Write-Host "SELFCHECK FAIL  ($fail 项异常，见上表 FAIL)" -ForegroundColor Red
    exit 1
}
