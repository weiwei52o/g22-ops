$out='D:\g22\_logs\dism_feat.txt'
& dism /online /get-featureinfo /featurename:IIS-ASPNET45 *> $out
& dism /online /get-featureinfo /featurename:IIS-ASP.NET45 *>> $out
Get-Content $out -Encoding UTF8 -TotalCount 40 | Out-String
