#requires -Version 7.0
<#
  G22-294  stage 生成器
  ---------------------------------------------------------------
  作用：从「正式环境」只读基线生成 backup\（改前态）与 stage\（改后态），
        并输出 SHA256-改前改后.csv。
  本脚本只读 ProdRoot、只写 OutRoot（部署包目录），绝不写正式环境。

  用法：
    pwsh -File g294_stage.ps1
    pwsh -File g294_stage.ps1 -ProdRoot 'D:\G22_CENTER\01_Server\Production' -OutRoot $PSScriptRoot

  改动内容（仅 4 个文件）：
    1) 双端 data\db\NPC.xml            _xinshou 的 pos: region="22" -> region="1"
    2) 双端 data\script\Zhengzong\xinshou.mint
                                      OnTalk 菜单前插入 2 行福利开关（_g22welfare=0 关闭福利菜单）
#>
param(
  [string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production',
  [string]$OutRoot  = $PSScriptRoot
)
$ErrorActionPreference = 'Stop'

$targets = @(
  [pscustomobject]@{ End='GameServer64_ch1';   Rel='data\db\NPC.xml';                    Kind='npc'  },
  [pscustomobject]@{ End='GameServer64_house'; Rel='data\db\NPC.xml';                    Kind='npc'  },
  [pscustomobject]@{ End='GameServer64_ch1';   Rel='data\script\Zhengzong\xinshou.mint'; Kind='mint' },
  [pscustomobject]@{ End='GameServer64_house'; Rel='data\script\Zhengzong\xinshou.mint'; Kind='mint' }
)

$npcOld = 'region="22" x="13240" y="38398"'
$npcNew = 'region="1" x="13240" y="38398"'

$mintAnchor = "`tplayer.ShowTalkMessage(me, _msg);"
$mintGate   = "`tint _g22welfare = 0;`t// G22-294 福利总开关：0=仅保留新手引导与传送石/圣杯发放；改回 1 即恢复私服福利菜单`r`n" +
              "`tif (_g22welfare != 1){player.EndTalk(me, `"骑士团委托的事我已经交代完了，去使用传送石吧。`");return;}`r`n"
$mintNew    = $mintGate + $mintAnchor

function Read-As([string]$path) {
  $b = [IO.File]::ReadAllBytes($path)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) {
    return @{ Text = [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2); Enc = 'utf16le' }
  }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
    return @{ Text = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3); Enc = 'utf8bom' }
  }
  throw "未知编码（无 BOM）: $path"
}

function Write-As([string]$path, [string]$text, [string]$enc) {
  $dir = [IO.Path]::GetDirectoryName($path)
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  if ($enc -eq 'utf16le') {
    [IO.File]::WriteAllText($path, $text, (New-Object System.Text.UnicodeEncoding($false, $true)))
  } else {
    [IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($true)))
  }
}

$rows = @()
foreach ($t in $targets) {
  $src = Join-Path $ProdRoot ($t.End + '\' + $t.Rel)
  if (-not (Test-Path -LiteralPath $src)) { throw "源文件不存在: $src" }
  $raw = [IO.File]::ReadAllBytes($src)
  $hBefore = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
  $lenBefore = $raw.Length

  $r = Read-As $src
  $text = $r.Text
  $enc  = $r.Enc

  if ($t.Kind -eq 'npc') {
    $c = ([regex]::Matches($text, [regex]::Escape($npcOld))).Count
    if ($c -ne 1) { throw "$($t.End) NPC.xml 目标 pos 命中 $c 处（应为 1）" }
    $text2 = $text.Replace($npcOld, $npcNew)
    if (([regex]::Matches($text2, [regex]::Escape($npcNew))).Count -ne 1) { throw "替换后 region=1 计数异常" }
    if (([regex]::Matches($text2, [regex]::Escape($npcOld))).Count -ne 0) { throw "替换后仍残留 region=22 目标" }
  }
  else {
    if ($text.Contains('_g22welfare')) { throw "$($t.End) xinshou.mint 已含 _g22welfare，疑似重复打补丁" }
    $c = ([regex]::Matches($text, [regex]::Escape($mintAnchor))).Count
    if ($c -ne 1) { throw "$($t.End) xinshou.mint 锚点命中 $c 处（应为 1）" }
    $text2 = $text.Replace($mintAnchor, $mintNew)
    if (([regex]::Matches($text2, [regex]::Escape($mintAnchor))).Count -ne 1) { throw "替换后锚点计数异常" }
    if (([regex]::Matches($text2, 'int _g22welfare = 0;')).Count -ne 1) { throw "替换后开关声明计数异常" }
  }

  $bakPath   = Join-Path $OutRoot ("backup\$($t.End)\" + [IO.Path]::GetFileName($t.Rel))
  $stagePath = Join-Path $OutRoot ("stage\$($t.End)\"  + [IO.Path]::GetFileName($t.Rel))

  Write-As $bakPath   $text  $enc
  Write-As $stagePath $text2 $enc

  $rows += [pscustomobject]@{
    端        = $t.End
    相对路径   = $t.Rel
    编码       = $enc
    改前字节   = $lenBefore
    改前SHA256 = $hBefore
    改后字节   = (Get-Item -LiteralPath $stagePath).Length
    改后SHA256 = (Get-FileHash -LiteralPath $stagePath -Algorithm SHA256).Hash
    备份SHA256 = (Get-FileHash -LiteralPath $bakPath   -Algorithm SHA256).Hash
  }
  Write-Host ("OK  {0,-20} {1,-42} {2} B -> {3} B" -f $t.End, $t.Rel, $lenBefore, (Get-Item -LiteralPath $stagePath).Length)
}

$csv = Join-Path $OutRoot 'SHA256-改前改后.csv'
$rows | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding utf8BOM
Write-Host "`nCSV 已写出: $csv"
Write-Host ("合计 {0} 个文件。" -f $rows.Count)
