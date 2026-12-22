param([string]$LogName = 'LStestC.log', [switch]$ArrayMode)
$root = 'D:\g22\_newshop\server'
$log = 'D:\g22\_logs'
function Start-Svc([string]$name, [string]$dir, [string]$exe, [string[]]$argList) {
    $wd = Join-Path $root $dir
    $out = Join-Path $log ($name + '.log')
    if (Test-Path $out) { Move-Item $out ($out + '.old') -Force -ErrorAction SilentlyContinue }
    if ($argList) {
        if ($ArrayMode) {
            Start-Process -FilePath (Join-Path $wd $exe) -ArgumentList $argList -WorkingDirectory $wd -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError ($log + '\' + $name + '.err.log')
        } else {
            $joined = ($argList -join ' ')
            Start-Process -FilePath (Join-Path $wd $exe) -ArgumentList $joined -WorkingDirectory $wd -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError ($log + '\' + $name + '.err.log')
        }
    }
    Write-Host ("[启动] {0}  ({1})" -f $name, $exe)
}
$feat = 'setting:"file://data/features.xml=Regular, China"'
Start-Svc 'LoginServer' 'LoginServer64' 'LoginServer2.exe' @($feat, 'sublocale:ServerGroup09')
