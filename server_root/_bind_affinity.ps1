param(
    [int]$WaitSeconds = 180,
    [int]$Port = 11022
)

# G22 服务端 CPU 核心绑定（6 核：0-5）
# 用法：服务端全部启动完成后，双击 99_绑定CPU核心.bat，或直接运行本脚本
# 2026-12-07 CHG-20261207-009：
#   1) 先等 NPC 连上 11022 再绑，避免 _start_all 启动 8 秒后 NPC 还没连上就全部跳过；
#   2) NPC 按所在目录（NpcClient_ch1/ch2/ch3）分核，不再按 PID 顺序，重启后也稳定。
# 2026-12-07 CHG-20261207-010：
#   改为“边连边绑”：每个 NPC 一旦连上 11022 就立即绑核，不再等三个全齐才一起绑；
#   某个 NPC 起不来时，已连上的不会被拖到 180 秒后才绑。默认超时仍为 180 秒。
$ErrorActionPreference = 'SilentlyContinue'
$out = @()
$bound = @{}
$fallbackIndex = 0

# 核0 (0x1)：5 个轻量辅助服
foreach ($n in 'XMLDB','Authenticator_Console','MabiMessengerServer','Coordinator','LoginServer2') {
    foreach ($p in Get-Process -Name $n) {
        try { $p.ProcessorAffinity = [IntPtr]1; $out += "$n [$($p.Id)] -> 核0 (0x1)" } catch { $out += "$n [$($p.Id)] 失败" }
    }
}

# GameServer：按监听端口区分，主线监听 21020/11022，房服监听 11031/11033
foreach ($p in Get-Process -Name 'GameServer(x64)') {
    $ports = (Get-NetTCPConnection -OwningProcess $p.Id -State Listen | Select-Object -ExpandProperty LocalPort) -join ','
    if ($ports -match '21020|11022') {
        try { $p.ProcessorAffinity = [IntPtr]::new([int64]0x18); $out += "GameServer主线 [$($p.Id)] 端口($ports) -> 核3,4 (0x18)" } catch { $out += "主线绑定失败" }
    } elseif ($ports -match '11031|11033') {
        try { $p.ProcessorAffinity = [IntPtr]::new([int64]0x20); $out += "GameServer房服 [$($p.Id)] 端口($ports) -> 核5 (0x20)" } catch { $out += "房服绑定失败" }
    } else {
        $out += "GameServer [$($p.Id)] 端口($ports) 无法判定，跳过"
    }
}

# 按可执行文件所在目录映射，避免按 PID 排序导致 ch1/ch2/ch3 每次跑到不同核
function Get-NpcTarget($proc) {
    $exe = $null
    try { $exe = $proc.Path } catch {}
    if (-not $exe) {
        try { $exe = (Get-CimInstance Win32_Process -Filter "ProcessId=$($proc.Id)" -ErrorAction SilentlyContinue).ExecutablePath } catch {}
    }
    if ($exe -match 'NpcClient_ch1') { return @{ Mask = 2; Label = '核1 (0x2)' } }
    if ($exe -match 'NpcClient_ch2') { return @{ Mask = 4; Label = '核2 (0x4)' } }
    if ($exe -match 'NpcClient_ch3') { return @{ Mask = 1; Label = '核0 (0x1)' } }
    if ($exe -match 'NpcClient_house') { return @{ Mask = 4; Label = '核2 (0x4)' } }
    return $null
}

function Get-NpcSnapshot([int]$ListenPort) {
    $main = @(); $house = @()
    foreach ($p in @(Get-Process -Name 'ClientD' -ErrorAction SilentlyContinue)) {
        $rports = @(Get-NetTCPConnection -OwningProcess $p.Id -State Established -ErrorAction SilentlyContinue | Select-Object -ExpandProperty RemotePort)
        if ($rports -contains $ListenPort) { $main += $p }
        elseif ($rports -contains 11033) { $house += $p }
    }
    [pscustomobject]@{ Main = @($main); House = @($house) }
}

function Bind-NpcSnapshot($snap) {
    $masks  = @(2,4,1)
    $labels = @('核1 (0x2)','核2 (0x4)','核0 (0x1)')
    $boundNow = 0
    foreach ($p in @($snap.Main)) {
        $key = [string]$p.Id
        if ($script:bound.ContainsKey($key)) { continue }
        $target = Get-NpcTarget $p
        if (-not $target) {
            $idx = [Math]::Min($script:fallbackIndex,2)
            $target = @{ Mask = $masks[$idx]; Label = $labels[$idx] }
            $script:fallbackIndex++
        }
        try {
            $p.ProcessorAffinity = [IntPtr]$target.Mask
            $script:out += "NPC-CH[$($p.Id)] ($($p.Path)) -> $($target.Label)"
            $script:bound[$key] = $true
            $boundNow++
        } catch {
            $script:out += "NPC-CH[$($p.Id)] 绑定失败"
        }
    }
    foreach ($p in @($snap.House)) {
        $key = 'house:' + [string]$p.Id
        if ($script:bound.ContainsKey($key)) { continue }
        try {
            $p.ProcessorAffinity = [IntPtr]4
            $script:out += "NPC-HOUSE [$($p.Id)] -> 核2 (0x4)"
            $script:bound[$key] = $true
            $boundNow++
        } catch {
            $script:out += "NPC-HOUSE [$($p.Id)] 绑定失败"
        }
    }
    return $boundNow
}

$deadline = (Get-Date).AddSeconds([Math]::Max(0, $WaitSeconds))
$snap = Get-NpcSnapshot -ListenPort $Port
$boundNow = Bind-NpcSnapshot $snap
$count = @($snap.Main).Count
$lastCount = $count

if ($count -gt 0) {
    Write-Host ("[绑核] 启动时已连接 {0}/3，已绑定 {1} 个" -f $count, $boundNow)
}
if ($count -lt 3 -and $WaitSeconds -gt 0) {
    Write-Host ("[等待] NPC 连接 $Port：当前 {0}/3，已连上的先绑，最多等 {1} 秒 ..." -f $count, $WaitSeconds)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 5
        $snap = Get-NpcSnapshot -ListenPort $Port
        $boundNow = Bind-NpcSnapshot $snap
        $count = @($snap.Main).Count
        if ($count -ne $lastCount) {
            Write-Host ("[绑核] NPC 连接 {0}/3，本轮新绑定 {1} 个" -f $count, $boundNow)
            $lastCount = $count
        }
        if ($count -ge 3) { break }
    }
    $snap = Get-NpcSnapshot -ListenPort $Port
    $boundNow = Bind-NpcSnapshot $snap
    $count = @($snap.Main).Count
    if ($count -lt 3) {
        Write-Host ("[超时] 只连上 {0}/3 个 NPC，已连上的均已绑定；未连上的保持未绑定" -f $count)
    }
}

Write-Host '===== 绑定结果 ====='
$out | ForEach-Object { Write-Host $_ }

Write-Host ''
Write-Host '===== 当前实际亲和性 ====='
Get-Process -Name 'GameServer(x64)','ClientD','Coordinator','LoginServer2','XMLDB','MabiMessengerServer','Authenticator_Console' |
    Where-Object { $_.WorkingSet64 -gt 10MB } |
    ForEach-Object {
        $m = [int64]$_.ProcessorAffinity
        $cs = @(); for ($i = 0; $i -lt 8; $i++) { if ($m -band ([int64]1 -shl $i)) { $cs += $i } }
        [pscustomobject]@{ PID = $_.Id; 进程 = $_.ProcessName; 掩码 = ('0x{0:X}' -f $m); 核心 = ($cs -join ','); MB = [math]::Round($_.WorkingSet64/1MB) }
    } | Sort-Object 核心 | Format-Table -AutoSize
Write-Host '对照：核0=0x1 核1=0x2 核2=0x4 核3,4=0x18 核5=0x20'
