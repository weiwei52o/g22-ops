import os
p = r'D:\g20s2\docs\G20魔改知识档案.md'
add = """
- 补记（2026-12-04 01:35）：D 盘回收站已清空，可用空间 **0.33GB → 84.57GB**（已用从 202GB 降到 117.73GB）。此前「删了不回升」的原因：当前账户 `youyou` 在 Administrators 组是 **deny only（未提权）**，普通删除只能进回收站，而回收站里的 `$R*` 项归 SYSTEM / TrustedInstaller，非管理员删除一律 Access denied。解法：`Start-Process powershell -Verb RunAs` 提权（UAC 点「是」）后跑 `Clear-RecycleBin -DriveLetter D -Force`，32 万个小文件删了约 10 分钟，期间可用空间是逐步回升的，别以为卡住。以后清理大目录前先提权，否则只是把垃圾搬进回收站。
"""
with open(p, 'ab') as f:
    f.write(add.encode('utf-8'))
print(os.path.getsize(p))
