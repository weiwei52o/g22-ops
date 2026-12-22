<#
  刷新 `D:\G22_PROJECT_MEMORY\技术知识库\00_技术知识库索引.md` 里的「目录地图」区块。
  手写的「专题」表不动，只替换 <!-- LIBMAP:BEGIN --> ... <!-- LIBMAP:END --> 之间。
  用法： & 'D:\g22\_tools\刷新技术知识库地图.ps1'
#>
param(
  [string]$IndexPath = 'D:\G22_PROJECT_MEMORY\技术知识库\00_技术知识库索引.md',
  [string]$Root      = 'D:\G22_PROJECT_MEMORY\技术知识库'
)
$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<!-- LIBMAP:BEGIN -->')
[void]$sb.AppendLine("## 目录地图（自动统计 · $(Get-Date -Format 'yyyy-MM-dd HH:mm')）")
[void]$sb.AppendLine('')
[void]$sb.AppendLine('> 由 `D:\g22\_tools\刷新技术知识库地图.ps1` 生成，不要手改；新增目录或大批文件后重跑一次。')
[void]$sb.AppendLine('')
$dirs = Get-ChildItem $Root -Directory | Sort-Object Name
[void]$sb.AppendLine('| 目录 | 文件数 | 体积 | 内容 |')
[void]$sb.AppendLine('| --- | ---: | ---: | --- |')
$desc = @{
  '客户端'              = '客户端逆向：REV 系列报告、类图、函数地图、pack/ani 格式、反编译文本'
  '服务端共享库导出符号' = 'StandardD64 / SkillD64 / GameSystemD64 导出符号与字段偏移候选'
  '通信层'              = '消息 ID 映射、报文模式、字段序列、线网编码规范'
  '托管层'              = 'Aura / Messenger 线网与加密规范、字段手册、参考实现'
  '服务端业务链路'      = 'CBankComponent 等组件链路索引'
  '服务端'              = '服务端配置与启动相关专题'
  '_模板'               = '条目模板（成功修复 / 回归测试 / 不变量 / 研究方向 …）'
  '_历史版本'           = '被替代的旧说明，保留不删'
}
foreach ($d in $dirs) {
  $files = @(Get-ChildItem $d.FullName -Recurse -File)
  $mb = if ($files.Count) { ($files | Measure-Object Length -Sum).Sum / 1MB } else { 0 }
  $k = if ($desc.ContainsKey($d.Name)) { $desc[$d.Name] } else { '—' }
  [void]$sb.AppendLine("| ``$($d.Name)\`` | $($files.Count) | $([math]::Round($mb,1)) MB | $k |")
}
[void]$sb.AppendLine('')
[void]$sb.AppendLine('### 顶层文件')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('| 文件 | 体积 |')
[void]$sb.AppendLine('| --- | ---: |')
foreach ($f in (Get-ChildItem $Root -File | Sort-Object Name)) {
  [void]$sb.AppendLine("| ``$($f.Name)`` | $([math]::Round($f.Length/1KB,0)) KB |")
}
[void]$sb.AppendLine('')
$all = @(Get-ChildItem $Root -Recurse -File)
[void]$sb.AppendLine("**合计：$($all.Count) 个文件 / $([math]::Round(($all | Measure-Object Length -Sum).Sum/1MB,1)) MB**")
[void]$sb.AppendLine('')
[void]$sb.AppendLine('<!-- LIBMAP:END -->')

$txt = [IO.File]::ReadAllText($IndexPath, [Text.Encoding]::UTF8)
$block = ($sb.ToString() -replace "`r`n", "`n").TrimEnd()
if ($txt -match '(?s)<!-- LIBMAP:BEGIN -->.*?<!-- LIBMAP:END -->') {
  $txt = [regex]::Replace($txt, '(?s)<!-- LIBMAP:BEGIN -->.*?<!-- LIBMAP:END -->', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $block })
} else {
  $txt = $txt.TrimEnd() + "`n`n" + $block + "`n"
}
[IO.File]::WriteAllText($IndexPath, $txt, $enc)
"已刷新: $IndexPath  ($($all.Count) 个文件)"