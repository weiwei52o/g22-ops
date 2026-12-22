# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference = 'Continue'
$dest = 'D:\g22\_db\g22'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$conn = @('-S','127.0.0.1,1433','-U','sa','-P',"$g22SqlPwd",'-C')

function RunSql([string]$q){
  $out = & sqlcmd @conn -b -Q $q 2>&1
  return ($out -join "`n")
}

$q = "SET NOCOUNT ON; SELECT d.name + '|' + mf.name + '|' + mf.physical_name FROM sys.databases d JOIN sys.master_files mf ON d.database_id=mf.database_id WHERE mf.physical_name LIKE 'D:\g20s2%' ORDER BY d.name, mf.file_id"
$rows = & sqlcmd @conn -h-1 -W -Q $q 2>&1
$map = @()
foreach($r in $rows){
  if($r -match '\|'){ $p = $r -split '\|'; $map += [pscustomobject]@{ db=$p[0]; logical=$p[1]; phys=$p[2] } }
}
Write-Output ("待迁移文件: " + $map.Count)

$dbs = $map.db | Sort-Object -Unique
foreach($db in $dbs){
  $files = $map | Where-Object { $_.db -eq $db }
  Write-Output ("--- " + $db + " (" + $files.Count + " 文件) ---")
  RunSql "ALTER DATABASE [$db] SET OFFLINE WITH ROLLBACK IMMEDIATE;" | Out-Null
  $mods = @()
  foreach($f in $files){
    $leaf = Split-Path $f.phys -Leaf
    $newName = Join-Path $dest $leaf
    $moved = $false
    if(Test-Path -LiteralPath $f.phys){
      try { Move-Item -LiteralPath $f.phys -Destination $newName -Force -ErrorAction Stop; $moved = $true }
      catch { Write-Output ("  移动失败 " + $leaf + " : " + $_.Exception.Message) }
    } else { Write-Output ("  源文件不存在 " + $f.phys) }
    $mods += "ALTER DATABASE [$db] MODIFY FILE (NAME = [$($f.logical)], FILENAME = '$newName');"
  }
  RunSql ($mods -join "`n") | Out-Null
  $r = RunSql "ALTER DATABASE [$db] SET ONLINE;"
  if($r -match 'error|错误'){ Write-Output ("  ONLINE 报错: " + $r) }
  $st = (& sqlcmd @conn -h-1 -W -Q "SET NOCOUNT ON; SELECT state_desc FROM sys.databases WHERE name='$db'" 2>&1) -join ''
  Write-Output ("  状态: " + $st.Trim())
}

Write-Output "=== 迁移后校验 ==="
$v = & sqlcmd @conn -h-1 -W -s'|' -Q "SET NOCOUNT ON; SELECT d.name, d.state_desc, COUNT(mf.file_id), MAX(CASE WHEN mf.physical_name LIKE 'D:\g20s2%' THEN 1 ELSE 0 END) FROM sys.databases d JOIN sys.master_files mf ON d.database_id=mf.database_id GROUP BY d.name, d.state_desc ORDER BY d.name" 2>&1
$v | ForEach-Object { Write-Output ("  " + $_) }
