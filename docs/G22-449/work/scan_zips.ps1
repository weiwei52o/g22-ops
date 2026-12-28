# G22-449 只读：全盘 *.zip 清单（含隐藏），输出 CSV
param([string]$Root, [string]$Out)
$ErrorActionPreference = 'SilentlyContinue'
$list = New-Object System.Collections.Generic.List[object]
Get-ChildItem -LiteralPath $Root -Filter *.zip -Recurse -File -Force -ErrorAction SilentlyContinue |
  ForEach-Object {
    $list.Add([pscustomobject][ordered]@{
      Root          = $Root
      FullPath      = $_.FullName
      Name          = $_.Name
      Bytes         = $_.Length
      LastWriteTime = $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    })
  }
$list | Export-Csv -LiteralPath $Out -NoTypeInformation -Encoding UTF8
"ROOT=$Root COUNT=" + $list.Count
