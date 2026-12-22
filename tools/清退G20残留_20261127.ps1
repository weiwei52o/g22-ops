$web = 'D:\g22\_newshop\server\wwwroot\web'
$launcher = Join-Path $web 'Launcher'

# ---------- 1) 站点侧：删掉旧 G20 时代的四个包 + 遗留 pack1 ----------
$oldPacks = @('data.pack', 'gfxa.pack', 'gfxb.pack', 'material.pack', 'pack20250523.pack1')
$freed = 0
foreach ($n in $oldPacks) {
    $p = Join-Path (Join-Path $web 'updates\package') $n
    if (Test-Path $p) {
        $sz = (Get-Item $p).Length
        Remove-Item $p -Force
        $freed += $sz
        Write-Output ('已删站点旧包: ' + $n + '  ' + [Math]::Round($sz / 1MB, 1) + ' MB')
    }
    else {
        $alt = Get-ChildItem (Join-Path $web 'updates') -Recurse -File -Filter $n -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($alt) {
            $sz = $alt.Length
            Remove-Item $alt.FullName -Force
            $freed += $sz
            Write-Output ('已删站点旧包: ' + $n + '  ' + [Math]::Round($sz / 1MB, 1) + ' MB  (' + $alt.FullName + ')')
        }
    }
}
Write-Output ('本次释放: ' + [Math]::Round($freed / 1GB, 2) + ' GB')

# ---------- 2) 写玩家端清理黑名单 ----------
$cleanup = @'
# G22 客户端清理黑名单（cleanup list）
# 每行一个相对路径；启动器每次同步后会删掉这些文件（先进 _g20_trash，只留最近 2 代，更早的真删）。
# # 开头为注释。本文件必须签名（cleanup.txt.sig），否则启动器按设计拒绝执行删除。
#
# 2026-11-27 清退 G20 魔改时代遗留：第三方启动器、注入器、旧包体

# 旧 G20 / 魔改包体（换成官方 *_SQ 布局后不再需要）
package/data.pack
package/gfxa.pack
package/gfxb.pack
package/material.pack
package/pack20250523.pack1

# 第三方启动器与注入残留
root/G20Launcher.exe
root/koorimio.dll
root/koorimio.ini
root/koorimio.USER.ini
root/Uploader.dat
root/va.dat
root/default.reg
root/server.txt.bak_lanfix

# 旧外壳脚本残留
root/开始游戏.bat
root/开始游戏.bat.orig
root/开始游戏.bat.bak_port
root/开始游戏.bat.bak_lanfix2
'@
[IO.File]::WriteAllText((Join-Path $launcher 'cleanup.txt'), $cleanup, (New-Object Text.UTF8Encoding($false))
)
Write-Output ('cleanup.txt 已写: ' + (Get-Item (Join-Path $launcher 'cleanup.txt')).Length + ' B')
