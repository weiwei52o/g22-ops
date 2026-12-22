# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Continue'
$conn = @('-S','127.0.0.1,1433','-U','sa','-P',"$g22SqlPwd",'-C')
$dest = 'D:\g22\_db\g22'

function Sql([string]$q){ return ((& sqlcmd @conn -b -Q $q 2>&1) -join "`n") }
function Xp([string]$cmd){
  $q = "SET NOCOUNT ON; EXEC xp_cmdshell '$cmd'"
  return ((& sqlcmd @conn -h-1 -W -Q $q 2>&1) -join "`n")
}

# 清理探测残留
Xp "del /Q D:\g22\_db\_wtest.txt D:\g22\_db\_probe.mdf" | Out-Null

$q = "SET NOCOUNT ON; SELECT d.name + '|' + mf.name + '|' + mf.physical_name FROM sys.databases d JOIN sys.master_files mf ON d.database_id=mf.database_id WHERE mf.physical_name LIKE 'D:\g20s2%' ORDER BY d.name, mf.file_id"
$rows = & sqlcmd @conn -h-1 -W -Q $q 2>&1
$map = @()
foreach($r in $rows){ if($r -match '\|'){ $p = $r -split '\|'; $map += [pscustomobject]@{ db=$p[0]; logical=$p[1]; phys=$p[2] } } }
Write-Output ("待迁移库: " + (($map.db | Sort-Object -Unique) -join ', ') + " / 文件 " + $map.Count)

foreach($db in ($map.db | Sort-Object -Unique)){
  $files = $map | Where-Object { $_.db -eq $db }
  Write-Output ("=== " + $db + " (" + $files.Count + " 文件) ===")
  Sql "ALTER DATABASE [$db] SET OFFLINE WITH ROLLBACK IMMEDIATE;" | Out-Null

  $okAll = $true
  $moved = @()
  foreach($f in $files){
    $leaf = Split-Path $f.phys -Leaf
    $new  = Join-Path $dest $leaf
    $out  = Xp ("move /Y `"$($f.phys)`" `"$new`"")
    if($out -match 'MOVE_OK|1 file\(s\) moved|已移动'){ }
    $chk = Xp ("if exist `"$new`" (echo OK_$leaf) else (echo MISS_$leaf)")
    if($chk -match "OK_$([regex]::Escape($leaf))"){ $moved += [pscustomobject]@{ logical=$f.logical; new=$new } }
    else { $okAll = $false; Write-Output ("  失败: " + $leaf + " → " + ($out -replace "`r?`n",' ')) }
  }

  if($okAll -and $moved.Count -eq $files.Count){
    $mods = ($moved | ForEach-Object { "ALTER DATABASE [$db] MODIFY FILE (NAME = [$($_.logical)], FILENAME = '$($_.new)');" }) -join "`n"
    $r = Sql $mods
    if($r -match 'error|错误|消息'){ Write-Output ("  MODIFY 报错: " + $r) }
    $r2 = Sql "ALTER DATABASE [$db] SET ONLINE;"
    if($r2 -match 'error|错误|消息'){ Write-Output ("  ONLINE 报错: " + $r2) }
  } else {
    Write-Output "  有文件未移动成功，回滚该库"
    foreach($m in $moved){
      $orig = ($files | Where-Object { $_.logical -eq $m.logical }).phys
      Xp ("move /Y `"$($m.new)`" `"$orig`"") | Out-Null
    }
    # 保持原路径
    $mods = ($files | ForEach-Object { "ALTER DATABASE [$db] MODIFY FILE (NAME = [$($_.logical)], FILENAME = '$($_.phys)');" }) -join "`n"
    Sql $mods | Out-Null
    Sql "ALTER DATABASE [$db] SET ONLINE;" | Out-Null
  }
  $st = ((& sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; SELECT state_desc FROM sys.databases WHERE name='$db'" 2>&1) -join '').Trim()
  Write-Output ("  " + $db + " → " + $st)
}

Write-Output "=== 最终：仍有文件在 g20s2 的库 ==="
$left = & sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; SELECT name + '|' + physical_name FROM sys.master_files WHERE physical_name LIKE 'D:\g20s2%'" 2>&1
if($left){ $left | ForEach-Object { Write-Output ("  " + $_) } } else { Write-Output "  无（全部已迁出）" }
