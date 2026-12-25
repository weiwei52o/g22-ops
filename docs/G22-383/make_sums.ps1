# G22-383 SHA256SUMS 生成（本地权威，含完整哈希；仓库副本按脱敏规则截断为前 8 位）
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$list = @(
  'REPORT_383.md', 'TEST_REPORT.md', 'ROLLBACK_PLAN.md', 'DIFF.txt', 'CHECK_383.txt',
  'src\guard_block_382.txt', 'src\guard_block_v2.txt', 'make_v2_core.ps1', 'build_383.ps1',
  'payload\gm\default.aspx', 'payload\gm\dl.aspx', 'payload\gm\dlzip.aspx',
  'work\default.aspx.BASE382', 'work\dl.aspx.BASE382', 'work\dlzip.aspx.BASE382',
  'apply_383.ps1', 'rollback_383.ps1', 'check_383.ps1', 'run_d2_acl.ps1', 'compile_tests.ps1',
  'work\_cc\test_main.cs', 'work\_cc\guard_host_v1.cs', 'work\_cc\guard_host_v2.cs',
  'work\bin\guardtest_383_v1.exe', 'work\bin\guardtest_383_v2.exe',
  'EVIDENCE\00-core-v2.txt', 'EVIDENCE\01-build.txt', 'EVIDENCE\02-compile.txt',
  'EVIDENCE\03-guardtest-v1.txt', 'EVIDENCE\03-guardtest-v2.txt', 'EVIDENCE\04-d2-acl.txt',
  'EVIDENCE\05-check383.txt', 'EVIDENCE\06-sandbox-apply-rollback.txt',
  # ---- 部署阶段（2026-12-25 22:44）新增 ----
  'REPORT_383_DEPLOY.md', 'deploy_run_383.ps1', 'postcheck_383.ps1',
  'EVIDENCE\07-apply383-dryrun_20261225_224454.txt', 'EVIDENCE\07-apply383-commit_20261225_224454.txt',
  'EVIDENCE\09-deploy-run-20261225_224454.txt',
  'EVIDENCE\10-post-deploy-readonly_20261225_224516.txt',
  'EVIDENCE\11-post-deploy-regression.txt',
  'backup\20261225_224454\default.aspx.BAK', 'backup\20261225_224454\dl.aspx.BAK', 'backup\20261225_224454\dlzip.aspx.BAK'
)
# 注意：CHECK_SELFCHECK.txt / GIT_STATUS.txt 为每次重写型证据，不纳入清单
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("# G22-383 SHA256 清单  生成 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rows.Add('# 路径相对 <DEPLOY-ROOT>\G22-383\')
$miss = 0
foreach ($rel in $list) {
  $p = Join-Path $Out $rel
  if (-not (Test-Path -LiteralPath $p)) { $rows.Add(('MISSING ' + $rel)); $miss++; continue }
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  $rows.Add(('{0}  {1,10} B  {2}' -f $h, (Get-Item -LiteralPath $p).Length, $rel))
}
$rows.Add('')
$rows.Add("# 条目=$($list.Count)  缺失=$miss")
$txt = $rows -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Out 'SHA256SUMS.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
