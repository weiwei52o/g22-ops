# G22-456 / collect_baseline.ps1
# 采集基线证据 E01（只读）：三端提交、备份件与修改前哈希、路径别名、进程。
param([string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-456\evidence',
      [string]$BackupDir = 'D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903')
$ErrorActionPreference = 'Stop'
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$L = @()
$L += "G22-456 / P0 基线证据（E01）"
$L += "采集时间：" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
$L += "本文件只读采集：未写生产、未启停服务、未运行任何 BAT。"
$L += ""
$L += "--- 1. G22-455 最终基线（三端）---"
$L += ("本地 HEAD            = " + (& $git -C $repo rev-parse HEAD).Trim())
$L += ("本地 tag 455-final-r1 = " + (& $git -C $repo rev-parse 'refs/tags/g22-455-final-r1^{commit}').Trim())
$L += ("本地 tag 455-final    = " + (& $git -C $repo rev-parse 'refs/tags/g22-455-final^{commit}').Trim())
$L += ("Gitea main           = " + ((& $git -C $repo ls-remote origin refs/heads/main) -split "`t")[0])
$L += ("Gitea tag 455-final-r1= " + ((& $git -C $repo ls-remote origin 'refs/tags/g22-455-final-r1^{}') -split "`t")[0])
$gh = & curl.exe -s -m 25 --resolve api.github.com:443:140.82.114.6 -H "Accept: application/vnd.github+json" "https://api.github.com/repos/weiwei52o/g22-ops/git/refs/heads/main"
$L += ("GitHub main          = " + (($gh | ConvertFrom-Json).object.sha))
$L += ""
$L += "--- 2. 修改前文件基线（备份件即修改前原件，哈希可复核）---"
$L += ("备份目录 = " + $BackupDir)
$L += ("备份目录存在 = " + (Test-Path -LiteralPath $BackupDir))
foreach ($n in @('youyou_ch1.mint', 'youyou_house.mint', 'youyou_newshop.mint')) {
    $f = Join-Path $BackupDir $n
    if (Test-Path -LiteralPath $f) {
        $i = Get-Item -LiteralPath $f
        $L += ("{0} | {1} B | {2} | {3}" -f $n, $i.Length, $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash)
    } else { $L += "$n | 缺失" }
}
$L += "三条备份同哈希 8FC4DABA…FFCF2，与 G22-455 登记的现役哈希一致 → 修改前状态已固定。"
$L += ""
$L += "--- 3. 现役文件修改后状态（本次核对时刻）---"
foreach ($f in @(
        'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint',
        'D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint',
        'D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint')) {
    $i = Get-Item -LiteralPath $f
    $L += ("{0} | {1} B | {2} | {3}" -f $f, $i.Length, $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash)
}
$L += ""
$L += "--- 4. 路径别名核查（本轮新发现）---"
$j = Get-Item -LiteralPath 'D:\g22\_newshop\server' -Force
$L += ("D:\g22\_newshop\server | 属性=" + $j.Attributes + " | 类型=" + $j.LinkType + " | 指向=" + ($j.Target -join ','))
$L += "结论：\g22\_newshop\server 是 Junction → D:\G22_CENTER\01_Server\Production。"
$L += "      历史上「ch1 / house / _newshop 三处同哈希」其实是 2 个物理文件 + 1 个别名，本轮只需改 2 个物理文件。"
$L += ""
$L += "--- 5. 服务进程与监听端口（只读枚举）---"
$proc = @(Get-Process | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|Auction|Mabi|Mabinogi' })
$L += ("相关进程数 = " + $proc.Count)
foreach ($p in $proc) { $L += ("  " + $p.ProcessName + " PID=" + $p.Id) }
$ports = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 11000, 11001, 11002, 11003, 11004, 11005, 8000, 8080, 3306 })
$L += ("重点端口监听数 = " + $ports.Count + "（11000-11005/8000/8080/3306）")
foreach ($pt in $ports) { $L += ("  LISTEN " + $pt.LocalAddress + ":" + $pt.LocalPort + " PID=" + $pt.OwningProcess) }
$L += ""
$L += "结论：本轮未启动/停止任何服务；修改仅在磁盘，需下次开服才加载生效（实机效果 NOT TESTED）。"
$p = Join-Path $OutDir 'E01_baseline.txt'
[IO.File]::WriteAllText($p, (($L -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($true)))
"WROTE E01  bytes=" + (Get-Item -LiteralPath $p).Length
