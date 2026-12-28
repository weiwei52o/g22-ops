# G22-452R-3 勘误：tag `g22-452-final-r3`（0eff7e6）内两处脚本变量缺陷

## 1. 缺陷

把 `selfcheck.ps1` / `verify_posttag.ps1` 的 tag 名参数化时，改用外层生成脚本做字符串替换，导致 PowerShell 在**生成阶段**就展开了 `$TagName`：

- `verify_posttag.ps1:14` 变成 `rev-parse "^{commit}"`（应为 `rev-parse "$TagName^{commit}"`）
- `verify_posttag.ps1:20/21` 与 `selfcheck.ps1:83/84` 变成 `ls-remote … "refs/tags/"`（应为 `"refs/tags/$TagName"`）

后果：`-TagName` 参数被忽略，POST-TAG 门禁恒判 tag 不存在/远端 tag 为空，`verify_posttag.ps1` 在 `0eff7e6` 上必然 FAIL（FAIL 段已保留在 CHECK.log，未删）。

## 2. 修正

两处脚本按字面修好（`$TagName` 保留为运行期变量），修正后的脚本随本勘误一并提交，并以**新版本 tag `g22-452-final-r3-1`** 收口。

## 3. 为什么不改 tag r3

- `g22-452-final-r3` 已推送且不可变，按本任务纪律（禁止 force / 禁止移动或覆盖既有 tag）**保持原指向 `0eff7e6` 不动**。
- 缺陷只影响门禁脚本自身的 tag 参数展开，不影响 R-2 三处文档修正成果、不影响生产、不影响 `docs/G22-452R-2` 的证据内容。

## 4. 四端口径

| 引用 | 提交 | 说明 |
|---|---|---|
| `g22-452-final` | `ed2b067` | 原始 final（历史曾 force 前移一次，已登记） |
| `g22-452-final-r1` | `99264b7` | R-1 补正 |
| `g22-452-final-r2` | `c283373` | R-2 三处文档口径修正 |
| `g22-452-final-r3` | `0eff7e6` | R-2 POST-TAG 证据入仓（脚本参数化含缺陷，保留不变） |
| `g22-452-final-r3-1` | 本轮修正提交 | 脚本缺陷修正 + POST 证据回填，最终收口 |
