param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$Stamp = '20261224_G22-317'
)
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-317"
$srv = "$Root\01_Server\Production"
$bkRoot = "$Root\03_Project_Memory\_backups\$Stamp"
$rel = @('Zhengzong\questnpc.mint', 'Zhengzong\itemnpc\invitation.mint', 'Zhengzong\itemnpc\effecttool.mint')
$srvMap = @{ CH1 = 'GameServer64_ch1'; HOUSE = 'GameServer64_house' }
$patchTag = @{
  'Zhengzong\questnpc.mint'              = 'V-01'
  'Zhengzong\itemnpc\invitation.mint'    = 'V-02'
  'Zhengzong\itemnpc\effecttool.mint'    = 'V-03'
}

$rows = New-Object System.Collections.Generic.List[object]
foreach ($s in @('CH1', 'HOUSE')) {
  foreach ($r in $rel) {
    $prod = Join-Path $srv "$($srvMap[$s])\data\script\$r"
    $stg = Join-Path $dep "staged\$s\$r"
    if (-not (Test-Path -LiteralPath $prod)) { throw "生产文件缺失: $prod" }
    if (-not (Test-Path -LiteralPath $stg)) { throw "staged 缺失: $stg" }
    $bkp = Join-Path $bkRoot "$s\$r"
    $bd = Split-Path -Parent $bkp
    if (-not (Test-Path -LiteralPath $bd)) { New-Item -ItemType Directory -Path $bd -Force | Out-Null }
    Copy-Item -LiteralPath $prod -Destination $bkp -Force
    $hp = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
    $hb = (Get-FileHash -LiteralPath $bkp -Algorithm SHA256).Hash
    if ($hp -ne $hb) { throw "备份哈希不符: $bkp" }
    $rows.Add([pscustomobject]@{
        补丁       = $patchTag[$r]
        服         = $s
        文件       = $r
        改前字节   = (Get-Item -LiteralPath $prod).Length
        改后字节   = (Get-Item -LiteralPath $stg).Length
        改前SHA256 = $hp
        改后SHA256 = (Get-FileHash -LiteralPath $stg -Algorithm SHA256).Hash
        备份路径   = $bkp
        部署目标   = $prod
      })
  }
}
$rows | Export-Csv -LiteralPath "$dep\MANIFEST.csv" -NoTypeInformation -Encoding utf8
$rows | Format-Table 补丁, 服, 文件, 改前字节, 改后字节 -AutoSize
Write-Host "备份根: $bkRoot"
Write-Host ("MANIFEST 行数: {0}" -f $rows.Count)
