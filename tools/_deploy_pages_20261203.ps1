$ErrorActionPreference='Stop'
$map = @(
  @{ Src='D:\g22\_tools\_new_changep.aspx.txt'; Dst='D:\g22\_newshop\server\wwwroot\web\Register\ChangeP.aspx' },
  @{ Src='D:\g22\_tools\_new_layout.cshtml.txt'; Dst='D:\g22\_newshop\server\wwwroot\web\Register\Views\Shared\_Layout.cshtml' }
)
$enc = New-Object System.Text.UTF8Encoding($true)
foreach($m in $map){
  $t = [IO.File]::ReadAllText($m.Src, [Text.Encoding]::UTF8)
  $t = $t -replace "`r`n", "`n"
  [IO.File]::WriteAllText($m.Dst, $t, $enc)
  $b = [IO.File]::ReadAllBytes($m.Dst)
  $crlf = ([regex]::Matches($t,"`r`n")).Count
  $lf = ([regex]::Matches($t,"`n")).Count
  Write-Output ("写入 {0}  size={1} BOM={2} CRLF={3} LF={4}" -f [IO.Path]::GetFileName($m.Dst), $b.Length, ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF), $crlf, $lf)
}
