# G22-310 部署包

本轮唯一可部署项：只读检查工具 g22_deepcheck.ps1。

- 目标：05_Tools\Scripts\_tools\g22_deepcheck.ps1
- SHA256：32A0CCEA60291A7BE16C54E834CD7BDC987581C76546DED902F18E103ECB472E
- 大小：5851 B
- 需停服：否（不被服务端加载，不碰 data\ 任何资源）
- 用法：apply.ps1 → verify.ps1；异常时 rollback.ps1（备份在 _backups\20261224_G22-310\）

数据面（script/db/DLL）本轮 0 改动，因此**本轮不需要维护窗口**。
