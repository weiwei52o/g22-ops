param([switch]$DryRun)
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$work = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-291'
$log  = Join-Path $work ("rollback.log." + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$csv  = Import-Csv (Join-Path $work 'SHA256-改前改后.csv')
$ok = 0; $skip = 0; $fail = 0
$out = New-Object System.Collections.Generic.List[string]
$out.Add("G22-291 rollback  DryRun=$DryRun  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")

foreach ($r in $csv) {
    $src = Join-Path $prod "$($r.端)\$($r.相对路径)"
    $bk  = Join-Path $work "backup\$($r.端)\$($r.文件)"
    try {
        if (-not (Test-Path -LiteralPath $bk)) { throw "backup 缺失 $bk" }
        if ((Get-FileHash -LiteralPath $bk -Algorithm SHA256).Hash -ne $r.改前SHA256) { throw "backup 哈希不符" }
        $cur = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
        if ($cur -eq $r.改前SHA256) { $skip++; $out.Add("跳过(已是改前态) $($r.端)/$($r.文件)"); continue }
        if ($cur -ne $r.改后SHA256) { throw "当前非改后态，拒绝回滚: $cur" }
        if ($DryRun) { $ok++; $out.Add("干跑通过 $($r.端)/$($r.文件)"); continue }
        Copy-Item -LiteralPath $bk -Destination $src -Force
        if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -ne $r.改前SHA256) { throw "回填后哈希不符" }
        $ok++; $out.Add("已回滚 $($r.端)/$($r.文件)")
    } catch { $fail++; $out.Add("失败 $($r.端)/$($r.文件): $($_.Exception.Message)") }
}
$out.Add("汇总: 成功/干跑通过=$ok 跳过=$skip 失败=$fail")
$out | ForEach-Object { $_ }
[IO.File]::WriteAllLines($log, $out, (New-Object System.Text.UTF8Encoding($true)))
if ($fail -gt 0) { exit 1 } else { exit 0 }
