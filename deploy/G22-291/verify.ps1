$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$work = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-291'
$csv  = Import-Csv (Join-Path $work 'SHA256-改前改后.csv')

function Get-Buttons([string]$path) {
    $t = [IO.File]::ReadAllText($path)
    $res = @()
    foreach ($l in ($t -split "`r`n")) {
        if ($l.TrimStart().StartsWith('//')) { continue }
        foreach ($m in [regex]::Matches($l, "<button title='([^']*)' keyword='(@[a-zA-Z0-9_]+)'")) {
            $res += ($m.Groups[1].Value + '->' + $m.Groups[2].Value)
        }
    }
    return $res
}

"==== G22-291 verify（只读）  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===="
$before = 0; $after = 0; $other = 0
foreach ($r in $csv) {
    $src = Join-Path $prod "$($r.端)\$($r.相对路径)"
    if (-not (Test-Path -LiteralPath $src)) { "缺失 $src"; $other++; continue }
    $h = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
    if ($h -eq $r.改前SHA256) { $before++; $state = '改前(未部署)' }
    elseif ($h -eq $r.改后SHA256) { $after++; $state = '改后(已部署)' }
    else { $other++; $state = '其他状态★' }
    "$($r.端)/$($r.文件): $state"
}

"---- 干跑副本预设态（stage，未落正式）的按钮清单 ----"
foreach ($r in $csv) {
    $stg = Join-Path $work "stage\$($r.端)\$($r.文件)"
    $bs = Get-Buttons $stg
    "$($r.端)/$($r.文件) 可见按钮 $($bs.Count) 个: " + ($bs -join ' , ')
}
"==== 汇总: 改前=$before 改后=$after 其他=$other ; 目标总数=$($csv.Count) ===="
