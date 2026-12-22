$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

---

## 启动器注册弹窗 DPI 重叠修复（1.2.82，2026-12-03 18:49）

**现象**：注册弹窗在高缩放（125%/150%/200%）机器上字体变大、控件框不变，账号/密码/确认密码标签压住上一个输入框，提示文字右侧被裁掉。

**根因**：`OpenRegisterDialog()` 的弹窗是纯代码布局，`ClientSize=380x474`、所有 `SetBounds` 全是固定像素。WinForms 字体按点数渲染会随 DPI 放大，但写死的坐标不会，于是必然重叠。主窗口另有 `num` 自适应缩放，弹窗没有。

**修法**（`MainForm.cs` `OpenRegisterDialog` 开头）：
1. `dlg.AutoScaleMode = AutoScaleMode.None`（关掉 WinForms 字体自动缩放，避免二次缩放）。
2. 用 `dlg.CreateGraphics().DpiX / 96f` 取缩放比 `dpiScale`（下限 1、上限 2.2）。
3. 加两个委托：`Sc(int)` 与 `SB(Control,int,int,int,int)`，把弹窗内**全部** `SetBounds` 换成 `SB(...)`，`ClientSize` 用 `Sc(380) / Sc(474)`。

**注意**：以后给注册弹窗加控件，必须用 `SB(...)`，别再直接写 `SetBounds`，否则又会在高 DPI 下错位。

**发布**：版本 1.2.82；编译 4,163,584 → 填充 4,190,004；`updates\G22Launcher.exe` 与 `updates\root\G22Launcher.exe` 同步；`version.txt`=1.2.82；`files.txt` 两条已改并重签（sig 344B，self-verify/launcher-pubkey 双 True）；线上复核 version 1.2.82、下载 exe 4,190,004 sha `d61d25ee…4a5a02`。

**回滚**：`D:\G22_PROJECT_MEMORY\_backups\20261203_184857\MainForm.cs`；清单/版本备份在 `web\Launcher\files.txt.bak_regdlg_*`、`version.txt.bak_regdlg_*`。

**未验证**：本机无桌面会话，弹窗实际渲染待用户实机确认（TODO-20261203-011）。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
$b=[System.IO.File]::ReadAllBytes($p); Write-Output ("doc: " + $b.Length + " BOM:" + ($b[0] -eq 0xEF))
