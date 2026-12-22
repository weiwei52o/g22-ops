$ErrorActionPreference='Stop'
$stamp=(Get-Date).ToString('yyyyMMdd_HHmmss')
$bk="D:\G22_PROJECT_MEMORY\_backups\$stamp"
New-Item -ItemType Directory -Path $bk -Force | Out-Null

$changeP='D:\g22\_newshop\server\wwwroot\web\Register\ChangeP.aspx'
$layout='D:\g22\_newshop\server\wwwroot\web\Register\Views\Shared\_Layout.cshtml'

foreach($p in @($changeP,$layout)){ Copy-Item -LiteralPath $p -Destination (Join-Path $bk ([IO.Path]::GetFileName($p))) -Force }

function Patch([string]$path,[string[]]$old,[string[]]$new){
  $enc=New-Object System.Text.UTF8Encoding($true)
  $t=[IO.File]::ReadAllText($path,[Text.Encoding]::UTF8)
  for($i=0;$i -lt $old.Count;$i++){
    if($t.IndexOf($old[$i]) -lt 0){ throw ("anchor not found: " + $old[$i]) }
    $t=$t.Replace($old[$i],$new[$i])
  }
  [IO.File]::WriteAllText($path,$t,$enc)
  Write-Output ("OK  " + [IO.Path]::GetFileName($path) + "  " + (Get-Item $path).Length + "B")
}

# ---------- ChangeP.aspx ----------
$cpOld=@(
 '<meta charset="utf-8" />',
 'html, body { margin: 0; padding: 0; }',
 'body { min-height: 100vh; background: radial-gradient(',
 '.g22-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 40px 16px 70px; box-sizing: border-box; }',
 '.g22-card { width: 440px; max-width: 100%; background: linear-gradient(180deg, #17140f 0%, #100e0a 100%);',
 '.g22-btn { width: 100%; margin-top: 22px; border: 1px solid #c9a463; border-radius: 10px; background: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%);',
 '<body>',
 "        if (!string.Equals(Request.HttpMethod, ""POST"", StringComparison.OrdinalIgnoreCase)) return;"
)
$cpNew=@(
 '<meta charset="utf-8" />' + "`n" + '    <meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />',
 'html, body { margin: 0; padding: 0; height: 100%; background-color: #0b0a08; }',
 'body { min-height: 100vh; background-color: #0b0a08; background-image: radial-gradient(',
 '.g22-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 40px 16px 70px; box-sizing: border-box; text-align: center; }',
 '.g22-card { width: 440px; max-width: 100%; background-color: #12100b; background-image: linear-gradient(180deg, #17140f 0%, #100e0a 100%); display: inline-block; text-align: left;',
 '.g22-btn { width: 100%; margin-top: 22px; border: 1px solid #c9a463; border-radius: 10px; background-color: #c9a463; background-image: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%);',
 '<body bgcolor="#0b0a08">',
 "        Response.ContentEncoding = Encoding.UTF8;`n        Response.Charset = ""utf-8"";`n        Response.Cache.SetCacheability(HttpCacheability.NoCache);`n        if (!string.Equals(Request.HttpMethod, ""POST"", StringComparison.OrdinalIgnoreCase)) return;"
)
Patch $changeP $cpOld $cpNew

# ---------- _Layout.cshtml ----------
$lyOld=@(
 'html, body { margin: 0; padding: 0; }',
 'background: radial-gradient(1200px 600px at 50% -10%, #1b1710 0%, #0b0a08 55%, #080706 100%);',
 '.g22-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 40px 16px 70px; box-sizing: border-box; }',
 '.g22-card { width: 440px; max-width: 100%; background: linear-gradient(180deg, #17140f 0%, #100e0a 100%);',
 '.btn-primary { border: 1px solid #c9a463 !important; background: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%) !important;',
 '<body>'
)
$lyNew=@(
 'html, body { margin: 0; padding: 0; height: 100%; background-color: #0b0a08; }',
 'background-color: #0b0a08;' + "`n" + '            background-image: radial-gradient(1200px 600px at 50% -10%, #1b1710 0%, #0b0a08 55%, #080706 100%);',
 '.g22-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 40px 16px 70px; box-sizing: border-box; text-align: center; }',
 '.g22-card { width: 440px; max-width: 100%; background-color: #12100b; background-image: linear-gradient(180deg, #17140f 0%, #100e0a 100%); display: inline-block; text-align: left;',
 '.btn-primary { border: 1px solid #c9a463 !important; background-color: #c9a463 !important; background-image: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%) !important;',
 '<body bgcolor="#0b0a08">'
)
Patch $layout $lyOld $lyNew

Write-Output ("备份目录: " + $bk)
