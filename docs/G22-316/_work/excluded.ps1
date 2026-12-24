$ErrorActionPreference='Stop'
$enc=New-Object System.Text.UTF8Encoding($false)
$s=@'

## H. G22-316 审计大件（体积超限，按 §51.4 不入库）

- `06_Documentation\G22-316\_work\ops.csv`：20.4 MB（133,700 行道具/货币操作抽取）。入库版本已改存生成脚本 `_work\scan_ops.ps1`，可原样重跑复现；同目录 `rule_hits2/3.csv`、`removeitem_singlearg.csv`、`deepcheck\*.csv` 已入库。
'@
[IO.File]::AppendAllText('D:\G22_CENTER\04_Repository\g22-ops\docs\EXCLUDED.md',$s,$enc)
'已登记 EXCLUDED.md'
$git='C:\Program Files\Git\cmd\git.exe'
& $git -C 'D:\G22_CENTER\04_Repository\g22-ops' status --short