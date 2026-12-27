# G22-429A-4 / P1 反向验证执行器
# 五例：P1N1 删除 T1 提交、P1N2 等价 amend 重写 T1、P1N3 删除后原位重做同内容、P1N4 折叠提交、P1P1 正常追加（控制组）
# 全部在隔离克隆内执行；正式仓库只读（clone --local 只读复制对象），不做任何写入。
$ErrorActionPreference = 'Stop'
$d4  = 'D:\G22_CENTER\07_Deploy\G22-429A-4'
$lg  = Join-Path $d4 'logs'
$sb  = Join-Path $d4 '_sandbox'
$git = 'C:\Program Files\Git\cmd\git.exe'
$src = 'D:\G22_CENTER\04_Repository\g22-ops'
$ck  = Join-Path $d4 'check_429A4.ps1'
$T1  = 'd9003349adab472dc4bf073514017a229bac7064'
$TRE = '93902d4514907a6c00e0810896ea906d8fd10459'
$AN3 = '541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc'
$CAB = 'cab1abdf5ca32b6fa305731a448e4b31ca1601e2'
$T1FILE = 'docs/G22-429A-3/T1_锚点复用证明.md'

if (Test-Path -LiteralPath $sb) { Remove-Item -LiteralPath $sb -Recurse -Force }
New-Item -ItemType Directory -Path $sb -Force | Out-Null
$rows = @()

function Clone-Repo([string]$name) {
  $p = Join-Path $sb $name
  & $git clone --no-hardlinks --local --quiet $src $p 2>&1 | Out-Null
  & $git -C $p -c user.name='g22-probe' -c user.email='probe@local' config core.quotepath false | Out-Null
  return $p
}
function Run-Case([string]$name, [string]$desc, [scriptblock]$mutate, [string]$expect) {
  $p = Join-Path $sb $name
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
  & $git clone --no-hardlinks --local --quiet $src $p 2>&1 | Out-Null
  & $mutate $p
  $headNew = ((& $git -C $p rev-parse HEAD) -join '').Trim()
  $out = & $ck -Repo $p -Sandbox 2>&1
  $code = $LASTEXITCODE
  $txt = ($out | Out-String)
  [IO.File]::WriteAllText((Join-Path $lg ($name + '.log')), ($desc + "`r`nCASE=" + $name + "  HEAD=" + $headNew + "  期望=" + $expect + "`r`n`r`n" + $txt + "`r`nEXIT=" + $code + "`r`n"), (New-Object Text.UTF8Encoding($false)))
  $hit = @($txt -split "`r?`n" | Where-Object { $_ -like 'FAIL  *' } | ForEach-Object { ($_ -replace '^FAIL\s+', '').Split(' ')[0] })
  $script:rows += [pscustomobject]@{ Case=$name; Expect=$expect; Exit=$code; Result=$(if ($code -eq 0) { 'PASS' } else { 'FAIL' }); FailedAssertions=($hit -join ','); Head=$headNew }
  Write-Output ("[" + $name + "] 期望=" + $expect + " 实际EXIT=" + $code + " 命中FAIL=" + ($hit -join ','))
}

# P1N1 删除 T1 提交
Run-Case 'P1N1' '回退到 ANCHOR3，丢弃 T1 提交 d900334（历史移除）' {
  param($p)
  & $git -C $p reset --hard $AN3 2>&1 | Out-Null
} 'FAIL D1.1'

# P1N2 等价 amend：以 T1 的 tree + 相同父提交重建一个新提交（改写提交身份）
Run-Case 'P1N2' '用 T1 的 tree/父提交重建新提交（等价 complain/amend 重写）后 reset --hard' {
  param($p)
  $env:GIT_AUTHOR_DATE = '2026-12-27T10:30:00+08:00'
  $env:GIT_COMMITTER_DATE = '2026-12-27T10:30:00+08:00'
  $new = (& $git -C $p -c user.name='g22-probe' -c user.email='probe@local' commit-tree $TRE -p $AN3 -m 'docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）' 2>&1) -join ''
  $new = $new.Trim()
  & $git -C $p reset --hard $new 2>&1 | Out-Null
} 'FAIL D1.1'

# P1N3 删除 T1 后在相同路径重做完全相同内容
Run-Case 'P1N3' '回退到 ANCHOR3，同路径重做内容完全相同的提交（新建提交对象）' {
  param($p)
  $env:GIT_AUTHOR_DATE = '2026-12-27T10:31:00+08:00'
  $env:GIT_COMMITTER_DATE = '2026-12-27T10:31:00+08:00'
  & $git -C $p reset --hard $AN3 2>&1 | Out-Null
  & $git -C $p checkout $T1 -- $T1FILE 2>&1 | Out-Null
  & $git -C $p -c user.name='g22-probe' -c user.email='probe@local' commit -m 'docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）' 2>&1 | Out-Null
} 'FAIL D1.1'

# P1N4 折叠 2R + ANCHOR3 + T1 为一个提交
Run-Case 'P1N4' 'reset --soft cab1abd 后把 2R 修订/锚点/T1 折叠为一个提交' {
  param($p)
  & $git -C $p reset --soft $CAB 2>&1 | Out-Null
  & $git -C $p -c user.name='g22-probe' -c user.email='probe@local' commit -m 'docs(G22-429A-3): 折叠提交（2R 修订 + 锚点 + T1 合并）' 2>&1 | Out-Null
} 'FAIL D1.1'

# P1P1 控制组：允许目录内正常追加一份文档提交
Run-Case 'P1P1' '正常在 docs/G22-429A-4/ 追加一份文档提交（控制组，必须 PASS）' {
  param($p)
  $f = Join-Path $p 'docs\G22-429A-4\APPEND_PROBE.md'
  [IO.File]::WriteAllText($f, "# P1 控制组追加`r`n`r`n本文件仅用于验证祖先锚点不会把正常追加判红。`r`n", (New-Object Text.UTF8Encoding($false)))
  & $git -C $p add 'docs/G22-429A-4/APPEND_PROBE.md' 2>&1 | Out-Null
  & $git -C $p -c user.name='g22-probe' -c user.email='probe@local' commit -m 'docs(G22-429A-4): P1 控制组追加' 2>&1 | Out-Null
} 'PASS EXIT=0'

$rows | Export-Csv -LiteralPath (Join-Path $lg 'P1_SUMMARY.csv') -NoTypeInformation -Encoding utf8
$rows | Format-Table -AutoSize | Out-String -Width 220
Write-Output ('P1 反向验证完成：' + $rows.Count + ' 例；见 logs\P1_SUMMARY.csv')
