# G22-357A 归档索引（部署前专项复核）

本目录是 **G22-357 三项 staged 修改的部署前专项复核材料**，供独立审查使用。

- 复核对象：`07_Deploy\G22-357\staged\{ch1|house}\Zhengzong\{castlenpc\tailormgr.mint, itemnpc\effecttool.mint, xinshou.mint}`（3 文件 × 2 服 = 6 份，双服同哈希）
- 本轮性质：**只读复核 + 材料归档 + 普通 Git 提交**。未执行 `apply.ps1`，未改生产、未改 staged、未启停服务、未改库。
- 总判定：**无 BLOCK；A/B/C 三项均 PASS，附 5 条 WARNING 与 1 条脚本 WARNING（见风险清单）。**
- **在线复核直达索引：[REVIEW-INDEX.md](REVIEW-INDEX.md)**（12 类关键材料逐项 GitHub 直达链接，配 `code\` 三份改前改后完整代码摘录）。
- 静态 PASS ≠ 实机 PASS：四条游戏内路径（材料不足 / 满背包置换 / 多本旧手册 / 圣杯补发失败）均未实机验证。

## 文件索引

| 文件 | 内容 |
| --- | --- |
| `G22-357A_部署前专项复核报告.md` | 主报告：三项逐项复核、失败路径、脚本复核、风险清单、`apply.ps1` 全文附录 |
| `G22-357A_FAILURE-PATHS.md` | 三项修改的失败路径逐条分析（A-1…A-6 / B-1…B-8 / C-1…C-5），含行号与控制流 |
| `diff\A_tailormgr.unified.diff` | tailormgr 完整 unified diff（全文，未截取） |
| `diff\B_effecttool.unified.diff` | effecttool 完整 unified diff（4 处 hunk） |
| `diff\C_xinshou.unified.diff` | xinshou 完整 unified diff |
| `scripts\apply.ps1.txt` | `apply.ps1` 完整副本（逐字节同部署包） |
| `scripts\verify.ps1.txt` | `verify.ps1` 完整副本（只读校验） |
| `scripts\rollback.ps1.txt` | `rollback.ps1` 完整副本（只回滚「当前=改后哈希」） |
| `APPLY-SCOPE.csv` | 6 个目标文件 / 源文件 / 备份落点 / 覆盖行为 / 改前改后哈希与字节 |
| `SHA256-MAP.csv` | 生产现值 / 原件备份 / staged 三段哈希与三项一致性判定 |
| `STATIC-CHECK.txt` | 本轮现场执行 `verify.ps1` 的完整输出（哈希、锚点、括号、编码、生产未改动） |
| `SENSITIVE-CHECK.txt` | 六类敏感模式扫描记录（IP / 保护账号 / 凭据 / 连接串 / 邮箱 / 内网地址） |
| `SYNC.md` | Gitea 提交号、GitHub 同步提交号、HEAD 一致性证据 |
| `REVIEW-INDEX.md` | G22-357C 新增：全部复核材料的 GitHub 在线直达链接（逐项） |
| `code\A_tailormgr_code.md` | `OnExchange` 改前 L284-357 / 改后 L284-357 完整函数体（只读摘录） |
| `code\B_effecttool_code.md` | `OnTalk` + `UpdateTool` 改前改后完整函数体与调用点（只读摘录） |
| `code\C_xinshou_code.md` | `xinshou` `OnTalk` 改前 L25-178 / 改后 L25-185 完整函数体（只读摘录） |

## 复核入口建议（按顺序看）

1. `G22-357A_部署前专项复核报告.md` §0 结论摘要 → §2 三项逐项复核。
2. `G22-357A_FAILURE-PATHS.md`：看 A-6、B-5 两条 WARNING 是否接受。
3. `diff\*.unified.diff`：逐份核对 diff 是否就是这三处。
4. `APPLY-SCOPE.csv` + 报告 §5：确认 `apply.ps1` 只覆盖 6 个文件、不删不清不启停。
5. `STATIC-CHECK.txt`：确认生产 6 文件仍是改前哈希（未部署）。

## 关键哈希（改前 → 改后）

| 文件（双服同值） | 改前 SHA256 | 改后 SHA256 | 字节 |
| --- | --- | --- | --- |
| `Zhengzong\castlenpc\tailormgr.mint` | `90EA7F39D9AD6ED2816087DFFDC99CAE213EFD9C09BC9219C1905E1C1A38327F` | `2F83F52322231B3CC21A8BA83BCFDC68A7494820C6C7CCE839D4D570087DE729` | 16,462 → 16,462 |
| `Zhengzong\itemnpc\effecttool.mint` | `0B19F77CF467F0F001EF974C5E281229AF51DDACD2117C4F5ADED97A1FF75084` | `64D11E96A99D1D73322F60CF5691FD4DF5800FC8D0E107FA8D89F898022F256F` | 43,816 → 44,859 |
| `Zhengzong\xinshou.mint` | `1827BA03A72252479C1FBE5F054EC833430B6139E9AECBE6B48BBED0711EAF37` | `99B823BB318DE1AC0B54C25A6B3043D93A1467D517EA482B0B55899DB08DE274` | 151,298 → 151,697 |

## 边界声明

- 本目录不含任何口令、令牌、账号、IP、数据库连接信息；六类扫描 0 命中（见 `SENSITIVE-CHECK.txt`）。
- 部署需用户另行批准；本任务不含部署授权。
