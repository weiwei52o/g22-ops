$ErrorActionPreference='Stop'
$exe='D:\g22\_launcher_src6\bin\Release\net40\G20Launcher.exe'
$cur=(Get-Item -LiteralPath $exe).Length
$target=4180000
$pad=$target-$cur
Write-Output ("当前=$cur 目标=$target 追加=$pad")
$fs=[IO.File]::Open($exe,'Append')
$bytes=New-Object byte[] $pad
# 用可读的填充标记，便于以后识别这是刻意补齐的体积
$marker=[Text.Encoding]::ASCII.GetBytes("[G22Launcher-pad]")
for($i=0;$i -lt $pad;$i++){ $bytes[$i]=$marker[$i % $marker.Length] }
$fs.Write($bytes,0,$pad)
$fs.Close()
$new=(Get-Item -LiteralPath $exe).Length
$sha=(Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLower()
$vi=[Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
Write-Output ("新大小=$new 版本="+$vi.FileVersion)
Write-Output ("sha=$sha")
