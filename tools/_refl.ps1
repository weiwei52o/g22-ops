$dll="D:\g22\_newshop\server\MabiPacker\MabinogiResource.net.dll"
$asm=[System.Reflection.Assembly]::LoadFrom($dll)
$asm.GetTypes() | % { $_.FullName } | Sort-Object
