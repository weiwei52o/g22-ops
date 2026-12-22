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
$log  = 'D:\g22\_tools\migrate_log.txt'
"== migrate start $(Get-Date -Format 'HH:mm:ss') ==" | Out-File $log -Encoding UTF8

function Sql([string]$q){ return ((& sqlcmd @conn -b -Q $q 2>&1) -join "`n") }
function Xp([string]$cmd){ return ((& sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; EXEC xp_cmdshell '$cmd'" 2>&1) -join "`n") }
function State([string]$db){ return (((& sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; SELECT state_desc FROM sys.databases WHERE name='$db'" 2>&1) -join '')).Trim() }

# web 库收尾：把旧日志换过去
if(Test-Path 'D:\g20s2\_db\web_log2.ldf'){
  Sql "ALTER DATABASE [web] SET OFFLINE WITH ROLLBACK IMMEDIATE;" | Out-Null
  Start-Sleep -Seconds 1
  if(Test-Path "$dest\web_1_log.ldf"){ Remove-Item "$dest\web_1_log.ldf" -Force -ErrorAction SilentlyContinue }
  Xp "move /Y D:\g20s2\_db\web_log2.ldf $dest\web_log2.ldf" | Out-Null
  if(Test-Path "$dest\web_log2.ldf"){
    Sql "ALTER DATABASE [web] MODIFY FILE (NAME = [web_log], FILENAME = '$dest\web_log2.ldf');" | Out-Null
    Sql "ALTER DATABASE [web] SET ONLINE;" | Out-Null
    "web 收尾 → $(State 'web')" | Out-File $log -Append -Encoding UTF8
  } else {
    Sql "ALTER DATABASE [web] SET ONLINE;" | Out-Null
    "web 收尾失败，保持新日志" | Out-File $log -Append -Encoding UTF8
  }
}

$q = "SET NOCOUNT ON; SELECT d.name + '|' + mf.name + '|' + mf.physical_name FROM sys.databases d JOIN sys.master_files mf ON d.database_id=mf.database_id WHERE mf.physical_name LIKE 'D:\g20s2%' ORDER BY d.name, mf.file_id"
$rows = & sqlcmd @conn -h-1 -W -Q $q 2>&1
$map = @()
foreach($r in $rows){ if($r -match '\|'){ $p = $r -split '\|'; $map += [pscustomobject]@{ db=$p[0]; logical=$p[1]; phys=$p[2] } } }
"待迁库: " + (($map.db | Sort-Object -Unique) -join ', ') | Out-File $log -Append -Encoding UTF8

foreach($db in ($map.db | Sort-Object -Unique)){
  $files = $map | Where-Object { $_.db -eq $db }
  $line = "--- $db ($($files.Count)) : "
  Sql "ALTER DATABASE [$db] SET OFFLINE WITH ROLLBACK IMMEDIATE;" | Out-Null
  Start-Sleep -Seconds 1
  $st0 = State $db
  $moved = @(); $fail = @()
  foreach($f in $files){
    $leaf = Split-Path $f.phys -Leaf
    $new  = Join-Path $dest $leaf
    Xp ("move /Y $($f.phys) $new") | Out-Null
    if(Test-Path -LiteralPath $new){ $moved += [pscustomobject]@{ logical=$f.logical; new=$new; old=$f.phys } }
    else { $fail += $leaf }
  }
  if($fail.Count -eq 0){
    $mods = ($moved | ForEach-Object { "ALTER DATABASE [$db] MODIFY FILE (NAME = [$($_.logical)], FILENAME = '$($_.new)');" }) -join "`n"
    Sql $mods | Out-Null
    Sql "ALTER DATABASE [$db] SET ONLINE;" | Out-Null
    $line += "offline=$st0 → " + (State $db)
  } else {
    foreach($m in $moved){ Xp ("move /Y $($m.new) $($m.old)") | Out-Null }
    $mods = ($files | ForEach-Object { "ALTER DATABASE [$db] MODIFY FILE (NAME = [$($_.logical)], FILENAME = '$($_.phys)');" }) -join "`n"
    Sql $mods | Out-Null
    Sql "ALTER DATABASE [$db] SET ONLINE;" | Out-Null
    $line += "回退（失败文件: " + ($fail -join ',') + "） → " + (State $db)
  }
  $line | Out-File $log -Append -Encoding UTF8
}

"== 剩余在 g20s2 的文件 ==" | Out-File $log -Append -Encoding UTF8
$left = & sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; SELECT physical_name FROM sys.master_files WHERE physical_name LIKE 'D:\g20s2%'" 2>&1
if($left){ $left | Where-Object { $_ -match '\S' } | Out-File $log -Append -Encoding UTF8 } else { "  无" | Out-File $log -Append -Encoding UTF8 }
Get-Content $log | ForEach-Object { Write-Output $_ }
