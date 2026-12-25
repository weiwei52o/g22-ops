# G22-368 · Launcher_pub 只读盘点（计数 / 字节 / SHA256 / 引用）
$ErrorActionPreference = 'Stop'
$pub = 'D:\G22_CENTER\01_Server\Production\_master\Launcher_pub'
$out = 'D:\G22_CENTER\07_Deploy\G22-368\EVIDENCE'

"===== 1 目录概况 ====="
$files = Get-ChildItem $pub -Recurse -File -ErrorAction Stop
"路径: $pub"
"文件数: " + $files.Count
"总字节: " + ($files | Measure-Object Length -Sum).Sum
"总 MiB : " + [math]::Round((($files | Measure-Object Length -Sum).Sum / 1MB), 2)
"最早 mtime: " + ($files | Sort-Object LastWriteTime | Select-Object -First 1).LastWriteTime
"最晚 mtime: " + ($files | Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime
""

"===== 2 逐文件 SHA256（另存 CSV） ====="
$rows = $files | Sort-Object FullName | ForEach-Object {
    [pscustomobject]@{
        rel    = $_.FullName.Substring($pub.Length + 1)
        bytes  = $_.Length
        mtime  = $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
        sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
    }
}
$rows | Export-Csv -LiteralPath (Join-Path $out 'launcher_pub-SHA256.csv') -NoTypeInformation -Encoding utf8
"已写: EVIDENCE\launcher_pub-SHA256.csv（" + $rows.Count + " 行）"
""

"===== 3 顶层文件（非 package 子目录） ====="
$rows | Where-Object { $_.rel -notlike 'package\*' } | ForEach-Object { "{0,-24} {1,12} {2}" -f $_.rel, $_.bytes, $_.sha256 }
""

"===== 4 package 目录汇总 ====="
$pkg = $rows | Where-Object { $_.rel -like 'package\*' }
"package 文件数: " + $pkg.Count + "  合计字节: " + (($pkg | Measure-Object bytes -Sum).Sum)
$pkg | ForEach-Object { "{0,-40} {1,12}" -f $_.rel, $_.bytes }
""

"===== 5 与 Launcher / Launcher_dev 的三件套对照 ====="
foreach ($d in 'Launcher', 'Launcher_dev', 'Launcher_pub') {
    $p = "D:\G22_CENTER\01_Server\Production\_master\$d"
    $v = Join-Path $p 'version.txt'
    $ver = if (Test-Path $v) { (Get-Content -LiteralPath $v -Raw).Trim() } else { '—' }
    $f = Join-Path $p 'files.txt'
    $h = if (Test-Path $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToUpperInvariant() } else { '—' }
    $b = if (Test-Path $f) { (Get-Item $f).Length } else { 0 }
    "{0,-14} version={1,-8} files.txt={2} {3}B" -f $d, $ver, $h.Substring(0, [Math]::Min(16, $h.Length)), $b
}
""

"===== 6 Launcher_pub 的签名与自洽 ====="
$sig = Join-Path $pub 'files.txt.sig'
if (Test-Path $sig) { "files.txt.sig 存在: " + (Get-Item $sig).Length + "B " + (Get-FileHash -LiteralPath $sig -Algorithm SHA256).Hash.ToUpperInvariant() } else { 'files.txt.sig 缺失' }
foreach ($n in 'cleanup.txt', 'removed.txt', 'files.boot.txt') {
    $p = Join-Path $pub $n
    "{0,-16} {1}" -f $n, $(if (Test-Path $p) { '存在 ' + (Get-Item $p).Length + 'B' } else { '缺失' })
}
""
"===== END ====="
