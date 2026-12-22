# 清理残留的房屋服 GameServer 实例：保留最新启动的那一个
$h = @(Get-CimInstance Win32_Process -Filter "Name='GameServer(x64).exe'" |
        Where-Object { $_.ExecutablePath -like '*GameServer64_house*' } |
        Sort-Object CreationDate)
if ($h.Count -le 1) { Write-Host '只有一个房屋服实例，无需清理'; exit 0 }
$keep = $h[$h.Count-1]
Write-Host ("保留最新: PID " + $keep.ProcessId + " 起于 " + $keep.CreationDate)
for ($i=0; $i -lt $h.Count-1; $i++) {
    $p = $h[$i]
    Write-Host ("结束 PID " + $p.ProcessId + " 起于 " + $p.CreationDate)
    try { Stop-Process -Id $p.ProcessId -Force -ErrorAction Stop }
    catch { Write-Host ("  失败: " + $_.Exception.Message) }
}
$os = Get-CimInstance Win32_OperatingSystem
Write-Host ("当前可用内存: " + [math]::Round($os.FreePhysicalMemory/1MB,2) + " GB")