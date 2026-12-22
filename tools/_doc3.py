import io
p=r"D:\g20s2\docs\G20魔改知识档案.md"
t="""\n## 2026-12-06 18:40 桌面启动图标换成双人Q版图（只动快捷方式，不动 exe）\n\n**做法**：用提供的 1418×1104 双人图，Pillow 裁掉底部 7% 去掉“知乎 @普通人”水印，再取 1026×1026 方形居中裁剪（两人脸都在），生成 7 种尺寸 ico（256/128/64/48/32/24/16）落在 `D:\\MabinogiPotato\\system\\icon_luoqi.ico`，预览图 `icon_luoqi_preview.png`。桌面 `洛奇.lnk` 的 IconLocation 由 `G22Launcher.exe,0` 改为该 ico，ie4uinit 刷新缓存。\n\n**为什么不改 exe**：`G22Launcher.exe` 在三通道 files.txt 里（Launcher 4490000/df634899，dev+pub 4448768/e9dea737），本地改图标会让启动器 SHA 与清单不符，触发更新下载甚至“1 个文件更新失败”死循环（CHG-20261130-019 踩过）。要让 exe 本体也变，必须换服务器分发源的 G22Launcher.exe 并重算清单+重签，属于发版动作，且启动器替换自身要重启一次才生效。\n\n**台账**：CHG-20261206-026。\n"""
s=io.open(p,encoding="utf-8-sig").read()
io.open(p,"w",encoding="utf-8-sig",newline="").write(s+t)
print("doc ok")
