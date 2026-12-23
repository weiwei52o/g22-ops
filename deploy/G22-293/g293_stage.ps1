# G22-293 g293_stage.ps1 —— 从正式环境生成"木桩 2 本面板隐藏"补充包（stage + backup + SHA256 清单）
# 只读正式环境；只写 deploy\G22-293\ 下的 stage/backup/CSV。不启停服务端。
# 目标：2309141Stake1 / 2309142Stake2 双端共 4 个 ShadowMission 模板，把 header 的 activeness="true" 改为 "false"。
# 幂等：可重复运行，每次都会重算并覆盖 stage/backup/CSV。

$ErrorActionPreference = 'Stop'
$dep  = $PSScriptRoot
$prod = 'D:\G22_CENTER\01_Server\Production'
$ends = @('GameServer64_ch1','GameServer64_house')
$names = @('2309141Stake1','2309142Stake2')
$rel  = 'data\db\GameQuest\ShadowMission'

$stage = Join-Path $dep 'stage'
$bak   = Join-Path $dep 'backup'
foreach($d in @($stage,$bak)){ if(-not (Test-Path -LiteralPath $d)){ New-Item -ItemType Directory -Path $d -Force | Out-Null } }

$enc = New-Object System.Text.UnicodeEncoding($false,$true)   # UTF-16LE + BOM，与原文件一致
$rows = @()
foreach($e in $ends){
  foreach($n in $names){
    $src = Join-Path $prod "$e\$rel\$n.xml"
    if(-not (Test-Path -LiteralPath $src)){ throw "源文件缺失: $src" }
    $txt = [IO.File]::ReadAllText($src)
    $hit = ([regex]::Matches($txt,'activeness="true"')).Count
    if($hit -ne 1){ throw "activeness=`"true`" 出现 $hit 次（期望 1 次），拒绝生成: $src" }
    $new = $txt.Replace('activeness="true"','activeness="false"')

    $stageDir = Join-Path $stage $e
    $bakDir   = Join-Path $bak   $e
    foreach($d in @($stageDir,$bakDir)){ if(-not (Test-Path -LiteralPath $d)){ New-Item -ItemType Directory -Path $d -Force | Out-Null } }

    Copy-Item -LiteralPath $src -Destination (Join-Path $bakDir "$n.xml") -Force
    [IO.File]::WriteAllText((Join-Path $stageDir "$n.xml"), $new, $enc)

    $rows += [pscustomobject]@{
      端          = $e
      文件        = "$n.xml"
      副本ID      = $n.Substring(0,7)
      改前字节    = (Get-Item -LiteralPath $src).Length
      改前SHA256  = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
      改后字节    = (Get-Item -LiteralPath (Join-Path $stageDir "$n.xml")).Length
      改后SHA256  = (Get-FileHash -LiteralPath (Join-Path $stageDir "$n.xml") -Algorithm SHA256).Hash
      改动点      = 'header activeness="true"→"false"（1 处）'
    }
  }
}
$csv = Join-Path $dep 'SHA256-改前改后.csv'
$rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
"生成完成：$($rows.Count) 个文件"
$rows | ForEach-Object { "  $($_.端)/$($_.文件)  $($_.改前字节)B → $($_.改后字节)B" }
