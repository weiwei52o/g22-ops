$ErrorActionPreference='Stop'
$p='D:\g22\_tools\_new_layout.cshtml.txt'
$t=[IO.File]::ReadAllText($p,[Text.Encoding]::UTF8)
$nl=[string][char]10
$block='@{' + $nl + '    Response.ContentEncoding = System.Text.Encoding.UTF8;' + $nl + '    Response.Charset = "utf-8";' + $nl + '}' + $nl
if($t.IndexOf('Response.ContentEncoding') -lt 0){
  $t = $t.Replace('<!DOCTYPE html>', $block + '<!DOCTYPE html>')
  [IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($true)))
  Write-Output 'layout txt 已插入 UTF-8 头'
} else { Write-Output '已存在，跳过' }
Write-Output ('行数: ' + (($t -split [string][char]10).Count))
