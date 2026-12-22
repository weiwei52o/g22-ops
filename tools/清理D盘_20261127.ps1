$ErrorActionPreference = 'Continue'
$cut = [datetime]'2026-11-20'
$listDir = 'D:\G22_PROJECT_MEMORY\_cleanup'
New-Item -ItemType Directory -Force -Path $listDir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$plan = Join-Path $listDir ("清理清单_$stamp.txt")
$lines = New-Object 'System.Collections.Generic.List[string]'
$lines.Add("# G22 D 盘清理清单  $stamp")
$lines.Add("# 规则：Log 目录下 最后写入 < $($cut.ToString('yyyy-MM-dd')) 的日志文件；以及明确冗余的副本目录")

$freedLogs = 0
$logFiles = Get-ChildItem 'D:\g22' -Recurse -File -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\(Log|logs)\\' -and $_.LastWriteTime -lt $cut }
foreach ($f in $logFiles) {
    $lines.Add(('{0,10:N1} MB  {1:yyyy-MM-dd}  {2}' -f ($f.Length/1MB), $f.LastWriteTime, $f.FullName))
    $freedLogs += $f.Length
}
$lines.Add("# 旧日志合计: " + [Math]::Round($freedLogs/1GB,2) + ' GB / ' + $logFiles.Count + ' 个文件')

# 冗余目录（明确不再使用）
$dirs = @(
    'D:\g22\客户端交付_给22',
    'D:\g22\_extract_g22srv'
)
foreach ($d in $dirs) {
    if (Test-Path $d) {
        $s = (Get-ChildItem $d -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        $lines.Add(('{0,10:N1} GB  目录  {1}' -f ($s/1GB), $d))
    }
}

# 服务端树里那份过期站点的旧包（IIS 实际用的是 _newshop）
$oldPacks = @('data.pack','gfxa.pack','gfxb.pack','material.pack','pack20250523.pack1')
foreach ($n in $oldPacks) {
    $p = Join-Path 'D:\g22\_newshop\server\wwwroot\web\updates\package' $n
    if (Test-Path $p) {
        $lines.Add(('{0,10:N1} MB  旧包  {1}' -f ((Get-Item $p).Length/1MB), $p))
    }
}

[IO.File]::WriteAllLines($plan, $lines, (New-Object Text.UTF8Encoding($false)))
Write-Output ('清单已写: ' + $plan + ' （' + $lines.Count + ' 行）')

# ---- 执行删除 ----
$ok = 0; $fail = 0; $bytes = 0
foreach ($f in $logFiles) {
    try { $sz = $f.Length; Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $bytes += $sz; $ok++ }
    catch { $fail++ }
}
Write-Output ("旧日志：删 $ok 个 / 失败 $fail 个 / 释放 " + [Math]::Round($bytes/1GB,2) + ' GB')

foreach ($d in $dirs) {
    if (Test-Path $d) {
        try { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction Stop; Write-Output ('已删目录: ' + $d) }
        catch { Write-Output ('目录删除失败: ' + $d + ' :: ' + $_.Exception.Message) }
    }
}

foreach ($n in $oldPacks) {
    $p = Join-Path 'D:\g22\_newshop\server\wwwroot\web\updates\package' $n
    if (Test-Path $p) {
        try { Remove-Item -LiteralPath $p -Force -ErrorAction Stop; Write-Output ('已删旧包: ' + $n) }
        catch { Write-Output ('旧包删除失败: ' + $n) }
    }
}

Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='D:'" | ForEach-Object { 'D 可用: ' + [Math]::Round($_.FreeSpace/1GB,2) + ' GB' }
