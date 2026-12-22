$ErrorActionPreference='Stop'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt = @'

---

## 第 57 条：建角「发色」面板被画两遍——缩框必须先把客户端 data 里那份原版弄走

- 现象：`package\470_SQ.pack` 内 `appearancechangeframe.xml` 已把外框缩到 214、网格 6 行、试穿四行放到框外，但玩家实机上仍是「10 排色块铺满 + 试穿压在色块上」。
- 根因：同一份布局被加载两处。包内新版在上层，客户端 `data\db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml`（原版 12504B）在下层；我们的外框比原版矮，原版下半截色块就从矮框底下漏出来，看起来像「没改」。
- 一条重要旁证：1.2.88 把试穿控件挪到屏幕外时，它们确实消失，说明包内版是生效的——所以问题不是「包没更新」，而是「还有一份原版在下面画」。
- 启动器机制：它按 `Launcher\files.txt` 做镜像同步，并且有一个 MirrorSweep——**客户端目录里存在、但清单里没有的文件会被移进 trash**（`Log("MIRROR DEL <相对路径>")`）。反过来，清单里有的文件不一定被逐条比对（日志里 `sync:` 行数远少于清单条数）。
- 因此改散文件内容这条路不可靠；可靠的开关是「清单里要不要这一行」。1.2.92 就是**删掉**清单里那行 `data/db/layout2/.../appearancechangeframe.xml`，让启动器下次启动时把这文件移进 trash，客户端只剩包内版。
- 若哪天要恢复：把该行按 `13800|de759e2e168e104eba097fde09524c84431462d6e921dd6cce28dfe8b07dea0a` 加回 `files.txt` 并重签即可，启动器会重新下发。
- 教训：以后改任何 `data\db\**` 布局，先问一句「客户端 data 目录里是不是也有一份同名原版在下面画」。包内改动只能盖住同尺寸内容，比原版**小**的改动一定会漏底。
'@
Add-Content -LiteralPath $doc -Value $txt -Encoding UTF8
"档案大小: " + (Get-Item -LiteralPath $doc).Length

$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig'
& $mem hash -Path 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
& $mem hash -Path 'D:\g22\_tools\补丁看板.txt'
& $mem hash -Path $doc
& $mem check
