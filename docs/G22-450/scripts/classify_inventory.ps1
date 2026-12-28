<#
  G22-450 classify_inventory.ps1  (只读输入，仅写 07_Deploy\G22-450 下产物)
  输入：work\bat_raw.csv（build_inventory.ps1 产出）、仓库 server_root\*.bat、云盘索引缺失清单
  输出：BAT_INVENTORY.csv（仅 .bat，逐文件用途分类与风险标记）
#>
$ErrorActionPreference = 'Stop'
$D    = 'D:\G22_CENTER\07_Deploy\G22-450'
$raw  = Import-Csv -LiteralPath "$D\work\bat_raw.csv" -Encoding UTF8
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$repoRoot = Join-Path $repo 'server_root'
$miss = @{}
foreach ($r in (Import-Csv -LiteralPath "$D\evidence\E03_cloudindex_vs_disk_missing.csv" -Encoding UTF8)) { $miss[$r.CloudPath] = $true }

function Get-Role([string]$rel) {
  $n = Split-Path $rel -Leaf
  if ($rel -like '04_Repository\g22-ops\*') {
    if ($rel -like '*_deprecated\*') { return @('RETIRED_ENTRY','仓库内显式退役件（G22-330 git mv 至 _deprecated）') }
    return @('MIRROR_COPY','仓库 server_root 受版本管理副本')
  }
  if ($rel -like '07_Deploy\G22-396\*' -or $rel -like '07_Deploy\G22-397\*') { return @('VERIFY_COPY','G22-396/397 的 GitHub 镜像离线校验副本') }
  if ($rel -like '08_Original_Backups\*') { return @('BACKUP_COPY','原版/迁移前备份件') }
  if ($rel -like '03_Project_Memory\_backups\*') { return @('BACKUP_COPY','历史改动前备份件') }
  if ($rel -like '01_Server\Server_Backups\*') { return @('BACKUP_COPY','server_yd 解绑前后备份件') }
  if ($rel -like '02_Client\*') { return @('CLIENT_PACKAGE','客户端侧入口/引导包') }
  if ($rel -like '03_Project_Memory\_salvage_keep\*') { return @('SALVAGE_KEEP','salvage 保留件（非入口）') }
  if ($rel -like '05_Tools\*') { return @('TOOL_SCRIPT','工具脚本（非开服入口）') }
  if ($rel -like '03_Project_Memory\技术知识库\*') { return @('KNOWLEDGE_ATTACH','知识库附件样本（第三方源码）') }

  if ($rel -like '01_Server\Production\*') {
    $sub = $rel.Substring('01_Server\Production\'.Length)
    if ($sub -notmatch '\\') {
      if ($n -match '^00_') { return @('ENTRY_REQUIRED_ALL','正式一键启动入口（调用 _start_all.ps1）') }
      if ($n -match '^0[1-8][b-d]?_') { return @('ENTRY_REQUIRED_COMPONENT','正式分组件启动入口') }
      if ($n -match '^09_') { return @('ENTRY_REQUIRED_STOP','正式停止入口（taskkill 十进程）') }
      if ($n -match '^9[13]_') { return @('ENTRY_DIAG','频道诊断入口（带控制台日志）') }
      if ($n -match '^99_') { return @('MAINT_REQUIRED','绑定 CPU 核心维护入口（调用 _bind_affinity.ps1）') }
      if ($n -eq '清空日志.bat') { return @('MAINT_REQUIRED','日志清理维护入口（del /s 限定日志类扩展名）') }
      if ($n -eq 'Mabinogi_Server_Port_Rules.bat') { return @('MAINT_ONESHOT','防火墙端口规则一次性设置（30 条 add 规则，0 条 delete）') }
      return @('UNKNOWN','根目录未归类 BAT')
    }
    if ($sub -match '^_logs\\') { return @('TEST_PROBE','单频道探针测试件') }
    if ($sub -like '_master\updates\_trash_bat_*') { return @('RETIRED_TRASH','2026-11-30 主动归集到 _trash_bat 的旧入口') }
    if ($sub -eq '工具\删除服务.bat') { return @('OBSOLETE_MAINT','RCS 服务卸载残留脚本（厂商遗留）') }
    if ($sub -eq '网关\moint.bat') { return @('VENDOR_WATCHDOG','网关 monitor.exe 无限循环守护（与"不要看门狗"策略冲突）') }
    if ($n -eq '清空日志.bat') { return @('VENDOR_LOG_CLEAN','组件目录自带日志清理（厂商/历史）') }
    if ($n -match '^(install|uninstall)\.bat$') { return @('VENDOR_SERVICE_INSTALL','.NET 服务安装/卸载（厂商）') }
    if ($sub -like 'NpcClient_*') { return @('VENDOR_DEV','NPC 客端开发/调试入口（引用 Z: 开发盘）') }
    if ($sub -eq 'publish\start.bat') { return @('VENDOR_START','CashShop 旧启动方式（已被 05b 覆盖）') }
    if ($sub -eq 'Redis-x64-3.2.100\start.bat') { return @('VENDOR_START','Redis 裸启动（已被 05b 覆盖）') }
    if ($sub -eq 'wwwroot\web\fix-launcher.bat') { return @('WEB_TOOL_RISKY','Web 根下的启动器自助修复脚本（HTTP 拉取并覆盖 EXE）') }
    return @('UNKNOWN','子目录未归类 BAT')
  }
  return @('UNKNOWN','目录未归类')
}

$out = New-Object System.Collections.Generic.List[object]
$seq = 0
foreach ($b in ($raw | Where-Object { $_.Ext -eq 'bat' } | Sort-Object RelPath)) {
  $seq++
  $r = Get-Role $b.RelPath
  $name = Split-Path $b.RelPath -Leaf
  $sameRepo = ''
  if ($b.RelPath -like '01_Server\Production\*' -and ($b.RelPath -notmatch '\\[^\\]+\\[^\\]+\\')) {
    $rf = Join-Path $repoRoot $name
    if (Test-Path -LiteralPath $rf) {
      $sameRepo = if ((Get-FileHash -LiteralPath $rf -Algorithm SHA256).Hash -eq $b.SHA256) { 'SAME_HASH' } else { 'HASH_DIFF' }
    } else { $sameRepo = 'NOT_IN_REPO' }
  }
  $cloudKey = '/01_Server/Production/' + ($b.RelPath.Substring('01_Server\Production\'.Length) -replace '\\','/')
  $cloud = if ($b.RelPath -like '01_Server\Production\*') {
             if ($miss.ContainsKey($cloudKey)) { 'INDEXED_THEN_MISSING' } else { 'INDEXED_PRESENT_OR_UNINDEXED' }
           } else { 'OUT_OF_CLOUD_SCOPE_CHECK' }
  $out.Add([pscustomobject]@{
    Seq           = $seq
    RelPath       = $b.RelPath
    RoleClass     = $r[0]
    RoleNote      = $r[1]
    Bytes         = $b.Bytes
    SHA256        = $b.SHA256
    LastWriteTime = $b.LastWriteTime
    DangerFlags   = $b.DangerFlags
    InvokedTargets= $b.InvokedTargets
    RepoCompare   = $sameRepo
    CloudIndex    = $cloud
    PresentNow    = 'True'
  })
}
$out | Export-Csv -LiteralPath "$D\BAT_INVENTORY.csv" -NoTypeInformation -Encoding UTF8
"rows=$($out.Count)"
$out | Group-Object RoleClass | Sort-Object Count -Descending | ForEach-Object { "{0,4}  {1}" -f $_.Count,$_.Name }