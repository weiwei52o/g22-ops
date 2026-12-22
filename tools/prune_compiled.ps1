$web = 'D:\g22\_newshop\server\wwwroot\web'
$files = Join-Path $web 'Launcher\files.txt'

# 1) 清理探测文件
Get-ChildItem -Path $web -File | Where-Object { $_.Name -like 'zz_probe*' } | ForEach-Object {
    Remove-Item $_.FullName -Force
    Write-Output ('已删除探测文件: ' + $_.Name)
}

# 2) 从清单里剔除 IIS 无法下发的 features.xml.compiled（客户端会自行编译，老客户端已有该文件）
Copy-Item $files ($files + '.bak_drop_compiled_20261127') -Force
$lines = [IO.File]::ReadAllLines($files)
$kept = New-Object 'System.Collections.Generic.List[string]'
$dropped = 0
foreach ($l in $lines) {
    if ($l -like 'features.xml.compiled*') { $dropped++; continue }
    $kept.Add($l)
}
[IO.File]::WriteAllLines($files, $kept, (New-Object Text.UTF8Encoding($false)))
Write-Output ('剔除条目数: ' + $dropped + '；清单剩余: ' + $kept.Count + ' 行, ' + (Get-Item $files).Length + ' B')
