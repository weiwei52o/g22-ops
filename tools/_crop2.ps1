$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$src='C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\600c5e5b-8ef7-4c18-8db0-3eb3b9cf0cb2.png'
$img=[System.Drawing.Image]::FromFile($src)
"原图: $($img.Width)x$($img.Height)"
$rect=New-Object System.Drawing.Rectangle 280,190,160,180
$crop=New-Object System.Drawing.Bitmap 640,720
$g=[System.Drawing.Graphics]::FromImage($crop)
$g.InterpolationMode='NearestNeighbor'
$g.DrawImage($img,(New-Object System.Drawing.Rectangle 0,0,640,720),$rect,[System.Drawing.GraphicsUnit]::Pixel)
$crop.Save('D:\g22\_tools\_crop_193.png',[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$crop.Dispose();$img.Dispose()
'ok'
