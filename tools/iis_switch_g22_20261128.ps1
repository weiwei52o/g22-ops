$ErrorActionPreference = 'Continue'
$log = 'D:\g22\_logs\iis_switch_20261128.log'
function L($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding utf8 }
Set-Content -LiteralPath $log -Value ("==== IIS 站点切换 {0} ====" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -Encoding utf8

Import-Module WebAdministration

function DumpSites($tag) {
    L "$tag"
    foreach ($s in (Get-WebSite)) {
        $b = ($s.Bindings.Collection | ForEach-Object { $_.bindingInformation }) -join ','
        L ("  {0} | {1} | {2} | {3}" -f $s.Name, $s.State, $b, $s.PhysicalPath)
    }
}

DumpSites '--- 切换前 ---'

try {
    Stop-WebSite 'mabinogi-web' -ErrorAction Stop
    L '已停止 mabinogi-web（G20，仅停止不改配置）'
} catch { L ('停止 mabinogi-web 失败: ' + $_.Exception.Message) }

try {
    Start-WebSite 'web' -ErrorAction Stop
    L '已启动 web（G22）'
} catch { L ('启动 web 失败: ' + $_.Exception.Message) }

Start-Sleep -Seconds 3
DumpSites '--- 切换后 ---'

foreach ($u in 'http://127.0.0.1:8080/', 'http://127.0.0.1:8080/Launcher/version.txt', 'http://rd.343499.xyz:18085/Launcher/version.txt', 'http://rd.343499.xyz:18085/Launcher/files.txt', 'http://rd.343499.xyz:18085/webshop/Login.aspx', 'http://rd.343499.xyz:18085/Guild/') {
    try {
        $r = Invoke-WebRequest $u -UseBasicParsing -TimeoutSec 10
        L ("  {0} -> {1} ({2} 字节)" -f $u, $r.StatusCode, $r.RawContentLength)
    } catch {
        L ("  {0} -> FAIL {1}" -f $u, $_.Exception.Message)
    }
}
L '==== 结束 ===='
