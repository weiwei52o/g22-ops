# G22-379 附加任务 —— GM 口令高强度随机轮换方案（未执行，等授权）

## 一、为什么要换

`gm.pass` 的现值是在对话里被人工指定过的，属于"已经出现在聊天记录里"的口令。哪怕聊天渠道本身是私密的，也应按"已泄漏"处理：**换成一个从没在任何地方出现过、只存在于密钥文件里的随机值。**

## 二、纪律（本方案已内置）

| 要求 | 落实方式 |
|---|---|
| 不在报告/聊天/Git/日志里出现明文 | 脚本只在进程内存中生成，落盘只写 `gm.pass`；日志只记长度与 SHA256 前 8 位 |
| 不擅自生成后直接替换 | 脚本默认 **DRY-RUN**（只生成、只打印指纹、不写任何文件）；必须显式 `-Commit` 才写 |
| 不影响当前登录 | 只替换 `gm.pass` 内容；不改页面、不启停服务、不回收应用池（GM 页面每次请求现读该文件） |
| 可回退 | 写前把旧文件备份到 `PASS_ROTATE\backup\gm.pass.bak_<时间戳>`，ACL 收紧到 `SYSTEM` / `Administrators` |
| 原子性 | 临时文件 + `File.Replace` 原子替换，避免"写一半"被读到空口令 |

## 三、已就绪的东西

- `rotate_random.ps1`：生成 24 位随机口令（大写/小写/数字/符号各至少 1 个，字符集刻意排除 `0Oo1lI|` 与引号、反斜杠、空格等易错字符），Fisher-Yates 洗牌，`RandomNumberGenerator` 取随机数。
- 已实跑 DRY-RUN（`EVIDENCE\rotate-dryrun.log`）：确认
  - 能读到 `gm.pass`（8 B、SHA256 前 8 `1BC10EEC`、mtime 20:10:50），ACL 四条：`IIS_IUSRS` 读、`DefaultAppPool` 读、`Administrators` 完全控制、`SYSTEM` 完全控制；
  - 生成成功（长度 24、字节 24），只输出指纹 `f7efb0b5`，**未写入任何文件**；
  - 事后核对 `gm.pass` 指纹仍为 `1BC10EEC`（零写入）。
- 顺带取证：**普通令牌连该目录都列不出、读不到**（`Cannot find path`），说明密钥目录的 ACL 收紧是有效的。

## 四、获批后的执行步骤（用户确认后才做）

1. **停在这里先确认**：新口令长度（默认 24）、是否需要保留"仅本机/局域网"白名单不变（本方案不动白名单）。
2. 管理员会话执行：
   ```powershell
   pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-379\PASS_ROTATE\rotate_random.ps1 -Commit
   ```
3. 脚本打印：旧值备份路径、新值长度与 SHA256 前 8、回读校验 `PASS/FAIL`、写后 ACL 四条。
4. **用户自己打开** `<JUNCTION-SERVER>\server_gmsecret\gm.pass`（记事本）抄录新口令 —— 助手不读、不显示、不转述。
5. 用户用新口令登录 `http://<HOST>:<PORT>/gm/default.aspx` 验证一次（这是唯一需要人工确认的环节）。
6. 确认可用后：
   - 删除 `PASS_ROTATE\backup\gm.pass.bak_<时间戳>`（含旧明文）；
   - 旧口令涉及的历史材料（若有）按"已泄漏"处理，不再复用；
   - 已下发的 `gm_auth` / `g22dl` Cookie 默认 12 小时自然过期；如需立刻失效，需另行授权改 Cookie 校验（本轮不做）。

## 五、风险与边界

| 风险 | 说明 / 处理 |
|---|---|
| 旧值备份含明文 | 只放 `PASS_ROTATE\backup`，ACL 仅 `SYSTEM`/`Administrators`；用户确认后删除 |
| 抄录出错 | 字符集已排除易混淆字符；若登录失败，用备用备份文件回滚（`Copy-Item` 覆盖回 `gm.pass`，ACL 会随文件走） |
| Cookie 未失效 | 12 小时窗口内旧会话仍可用；要立即踢人需另外改代码，属独立决策 |
| 忘记新口令 | 只能靠备份文件恢复；因此**删除备份前必须先确认登录成功** |

## 六、明确没做

- 未生成并写入任何新口令（`gm.pass` 仍是 8 B / `1BC10EEC`）。
- 未改 `gm.allow.txt`、未改页面、未启停服务。
- 未把任何明文写进报告、日志、Git 或聊天。
