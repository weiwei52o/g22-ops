<#
  幽幽洛奇 (G22) 服务端一键体检
  用法: powershell -ExecutionPolicy Bypass -File D:\g22\_tools\server_health.ps1
  可选: -Date 20261214  指定日期(默认今天)   -Full 输出全部非白名单行
  只读脚本：不启动、不停止、不修改任何服务端数据。
#>
param(
    [string]$Date = (Get-Date -Format 'yyyyMMdd'),
    [switch]$Full
)

$ErrorActionPreference = 'Stop'
$Root  = 'D:\g22\_newshop\server'
$OutDir = 'D:\g22\_tools\health'
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }
$Report = Join-Path $OutDir ("health_{0}.txt" -f $Date)

# 官方引擎正常噪音（不报）
$WhiteList = @(
    'invalid item added to equip slot',
    'puzzle_20190901_Anniversary\.mint',
    'comDamage\.mint',
    'CHINA_VIP',
    'china membership get : query failed',
    'GetCurrentValueType.*m_pCtx is Null',
    'unknown condition : commerce',
    'mthdAccountLoginStage2',
    'DebugInfo',
    'character id \(',
    'bank (open|close) "(succeeded|failed)"',
    'closed EquipmentCollection : "failed"',
    'Server Ting Error',
    'OnLogout\(\) isInit false',
    'Suspicious Remove Session',
    'orgStr is empty',
    'GetSpawnPoint retrun Wrong point',
    'Read Error\. VT_',
    'IInventory::AddItem',
    '^\s*(CHARACTER NAME|Pocket Id|Item Type|Character Id|Item Id)\s*[:：]',
    'File load failed:',
    'esl::CFileSystem::ShowFileLoadFailMsgBox',
    'ShowFileLoadFailMsgBox'
)

function Read-LogText([string]$path) {
    # 用 FileShare.ReadWrite 打开，服务端运行中也能读（日志被进程独占）
    $fs = $null
    try {
        $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    } catch {
        $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    }
    $ms = New-Object IO.MemoryStream
    $fs.CopyTo($ms)
    $fs.Close()
    $b = $ms.ToArray()
    $ms.Close()
    if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) {
        return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2)
    }
    return [Text.Encoding]::UTF8.GetString($b)
}

$hits = New-Object System.Collections.ArrayList
$scanned = New-Object System.Collections.ArrayList

# 1) 各服务 Log\Common 下的 .error / .cri
$svcDirs = @('GameServer64_ch1','GameServer64_house','LoginServer64','NpcClient_ch1','NpcClient_ch2','NpcClient_ch3','NpcClient_house')
foreach ($svc in $svcDirs) {
    $dir = Join-Path $Root "$svc\Log\Common"
    if (-not (Test-Path $dir)) { continue }
    foreach ($f in Get-ChildItem $dir -File -ErrorAction SilentlyContinue) {
        if ($f.Name -notmatch $Date) { continue }
        if ($f.Extension -notin '.error','.cri') { continue }
        $txt = Read-LogText $f.FullName
        foreach ($line in ($txt -split "`r?`n")) {
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            $isWhite = $false
            foreach ($w in $WhiteList) { if ($line -match $w) { $isWhite = $true; break } }
            if (-not $isWhite) {
                [void]$hits.Add([pscustomobject]@{ 服务 = $svc; 文件 = $f.Name; 内容 = $line.Trim() })
            }
        }
        [void]$scanned.Add("$svc/$($f.Name)")
    }
}

# 2) Coordinator 异常日志
$coordDir = Join-Path $Root 'Coordinator64'
if (Test-Path $coordDir) {
    foreach ($f in Get-ChildItem $coordDir -Filter "exceptionlog_$Date*.txt" -ErrorAction SilentlyContinue) {
        [void]$hits.Add([pscustomobject]@{ 服务 = 'Coordinator64'; 文件 = $f.Name; 内容 = '捕获到引擎异常(多为关服时产生，需看是否发生在运行中)' })
        [void]$scanned.Add("Coordinator64/$($f.Name)")
    }
}

# 3) XMLDB 角色数据 hash 不匹配
$mailDir = Join-Path $Root 'DB_XMLServer\_mail'
if (Test-Path $mailDir) {
    foreach ($f in Get-ChildItem $mailDir -Filter "$Date*" -ErrorAction SilentlyContinue) {
        [void]$hits.Add([pscustomobject]@{ 服务 = 'DB_XMLServer'; 文件 = $f.Name; 内容 = '角色/宠物存档 hash 不匹配(通常是强杀进程后出现)' })
        [void]$scanned.Add("DB_XMLServer/$($f.Name)")
    }
}

# 4) Windows 事件日志 MabiEventLog 错误关键字
try {
    $start = [datetime]::ParseExact($Date, 'yyyyMMdd', $null)
    $ev = Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='MabiEventLog'; StartTime=$start; EndTime=$start.AddDays(1)} -ErrorAction SilentlyContinue
    foreach ($e in $ev) {
        if ($e.Message -match 'Error|failed|Failed|Cannot|Exception') {
            $first = (($e.Message -split "`r?`n")[0]).Trim()
            if ($first -notmatch 'bank (open|close)|EquipmentCollection|DebugInfo' -and $first.Trim() -ne '') {
                [void]$hits.Add([pscustomobject]@{ 服务 = 'EventLog'; 文件 = ('{0:HH:mm:ss}' -f $e.TimeCreated); 内容 = $first })
            }
        }
    }
} catch { }

# 输出
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("幽幽洛奇 服务端体检  日期=$Date  生成时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$sb.AppendLine("扫描文件数: $($scanned.Count)")
[void]$sb.AppendLine("可疑条目  : $($hits.Count)")
[void]$sb.AppendLine('')
if ($hits.Count -eq 0) {
    [void]$sb.AppendLine('结论: 未发现需要处理的问题。')
} else {
    foreach ($g in ($hits | Group-Object 服务)) {
        [void]$sb.AppendLine("=== $($g.Name) ($($g.Count) 条) ===")
        $g.Group | Select-Object -First $(if ($Full) { 9999 } else { 20 }) | ForEach-Object {
            [void]$sb.AppendLine("  [$($_.文件)] $($_.内容)")
        }
        if (-not $Full -and $g.Count -gt 20) { [void]$sb.AppendLine("  ... 其余 $($g.Count - 20) 条省略（加 -Full 看全部）") }
        [void]$sb.AppendLine('')
    }
}
if ($Full) { [void]$sb.AppendLine('扫描清单: ' + ($scanned -join ', ')) }

$sb.ToString() | Set-Content -LiteralPath $Report -Encoding UTF8
Write-Host $sb.ToString()
Write-Host "报告已保存: $Report"