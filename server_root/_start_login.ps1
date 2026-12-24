# G22 登录服专用启动器
# [CHG-20261208-002] WMI Win32_Process.Create 会打坏 setting:"file://..." 参数，改用 Start-Process 单串传参。
# [CHG-20261208-006] 冷启动实测：XMLDB 刚起 6 秒时登录服首访数据库会被拖住，120s 内不监听，
#                   而每次重试又会 Stop-Process 掉还活着的实例，形成"自杀式重试"。
#                   修正：先等 XMLDB 工作集稳定 20s；已有实例先给 60s 自行监听再决定是否回收；
#                   监听窗口由 120s 放宽到 300s。
# 注意：本文件必须保存为 UTF-8 with BOM，否则 Windows PowerShell 5.1 按 GBK 解码会把中文注释后的语句吞掉。
$root = 'D:\G22_CENTER\01_Server\Production'
$wd   = Join-Path $root 'LoginServer64'
$log  = 'D:\G22_CENTER\01_Server\Production\_logs'
New-Item -ItemType Directory -Force -Path $log | Out-Null

if (Get-NetTCPConnection -LocalPort 21000 -State Listen -ErrorAction SilentlyContinue) {
    Write-Host '[跳过] 21000 已在监听'
    exit 0
}

# 1) 等 XMLDB 工作集稳定（说明它已把初始表加载完）
$stable = 0
$last   = -1
for ($t = 0; $t -lt 300; $t += 5) {
    $xp = Get-Process XMLDB -ErrorAction SilentlyContinue
    if (-not $xp) { Start-Sleep -Seconds 5; continue }
    $mb = [int]($xp.WorkingSet64 / 1MB)
    if (($mb -eq $last) -and ($mb -gt 20)) { $stable += 5 } else { $stable = 0 }
    $last = $mb
    if ($stable -ge 20) { break }
    Start-Sleep -Seconds 5
}
Write-Host ("[就绪] XMLDB 工作集 {0}MB" -f $last)

# 2) 已有实例但尚未监听：先给 60 秒，不要立刻杀
if (Get-Process LoginServer2 -ErrorAction SilentlyContinue) {
    Write-Host '[等待] 已有 LoginServer2 进程，给 60s 自行监听'
    for ($t = 0; $t -lt 60; $t += 3) {
        Start-Sleep -Seconds 3
        if (Get-NetTCPConnection -LocalPort 21000 -State Listen -ErrorAction SilentlyContinue) {
            Write-Host '[OK]   已有实例已监听 21000'
            exit 0
        }
    }
    Write-Host '[回收] 60s 仍未监听，结束旧进程'
    Get-Process LoginServer2 -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 5
}

$argstr = 'setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09'
# [CHG-20261210-005] 冷启动僵死定位：-WindowStyle Hidden + 两个 -RedirectStandard* 会让进程卡在 ntdll
#   syscall 桩（内存10MB / CPU 0s / 21000 不监听 / 日志0字节 / 线程1~2）。改为独立可见控制台、不做重定向后
#   7 秒即监听 21000（412MB / CPU 6.8s）。控制台内容用附加控制台方式取证，见 D:\G22_CENTER\05_Tools\Utilities\RE_Tools\_out\login_console_dump.txt。
$p = Start-Process -FilePath (Join-Path $wd 'LoginServer2.exe') -ArgumentList $argstr -WorkingDirectory $wd -PassThru
Write-Host ("[启动] 登录服 PID={0}" -f $p.Id)

for ($t = 0; $t -lt 300; $t += 3) {
    Start-Sleep -Seconds 3
    if (Get-NetTCPConnection -LocalPort 21000 -State Listen -ErrorAction SilentlyContinue) {
        Write-Host ("[OK]   登录服 21000 已监听 (用时 {0}s)" -f $t)
        exit 0
    }
    if ($p.HasExited) {
        Write-Host ("[失败] 登录服进程已退出 ExitCode={0}" -f $p.ExitCode)
        exit 1
    }
}
Write-Host '[警告] 登录服 300s 内未监听 21000'
exit 1
