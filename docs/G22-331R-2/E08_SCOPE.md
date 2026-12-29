# G22-331R-2 E08 证据时点与覆盖范围说明

- 对象：`D:\G22_CENTER\07_Deploy\G22-331R-1\evidence\E08_THREE_END_VERIFY.txt`（R-1 交付件，本轮只读取证；
  同一文件也在 git 提交 C 中：`f0934c4:docs/G22-331R-1/evidence/E08_THREE_END_VERIFY.txt`，见 E03 §[3]）
- 全文副本 + 文件元信息：`evidence\E04_E08_RECEIPT.txt`
- 结论：**E08 只证明“提交 B 推送后（= 当时的三端 main）三端一致”，不覆盖提交 C；且 E08 的“tag 三端一致”是结论文字，文件内没有附原始命令输出。** C 之后的三端状态要另核（本轮 E05 已补）。

---

## 1. E08 是什么/何时产生

| 项 | 值 | 依据 |
| --- | --- | --- |
| 文件大小 | 1336 B | E04 头 |
| SHA256 | `BD09B8B944541DE2D732BF9FCB6AD4B67011A620976A8E6A1A4E62A8528D85F8` | 头 + 331R-1 SHA256SUMS 复核一致（E06） |
| 文件 mtime | 2026-12-29 13:44:54 +08 | E04 头（`Get-Item.LastWriteTime`） |
| 正文自述核验时刻 | `2026-12-29 13:44:54 +08:00` | E04 原文 L3 |
| 归属提交 | 提交 C 的 `A` 项（新增文件），提交 C 时间 13:45:06 | E03 §[3] |

### 时间轴（严格先后，供判定“它看见的是哪一个提交”）

```
13:37:30  提交 A  2c945b6
13:43:59  提交 B  f68325d   ← 双检（26/0/0 + 11/0/0）与 C-24 加固都在这一版
13:44:24  tag g22-331r1-final 对象 60d897b 打在 B 上
13:44:54  E08 生成（此时 main = B）  → E08 表里三行全是 f68325d
13:45:06  提交 C  f0934c4  （把 E08 自己入库 + §8 + 刷新三张清单）
```

## 2. E08 说了什么（逐项）

| E08 断言 | 值 | 覆盖的提交 | 有没有原始输出附件 |
| --- | --- | --- | --- |
| 本地 HEAD | `f68325d2329e6eeb42683fa555c20992c0a64a61` | **B** | 无（表内手填值） |
| Gitea origin main | `f68325d2329e6eeb42683fa555c20992c0a64a61` | **B** | 无 |
| GitHub main | `f68325d2329e6eeb42683fa555c20992c0a64a61` | **B** | 无 |
| 三端一致 | 是 | B | — |
| tag 对象 | `60d897b6af15c3127c7b00a39b1993edda015c33` → commit `f68325d2…` | tag→B | 无 |
| 三端 tag 对象一致 | 是（local / origin / github 均返回 `60d897b…`） | B | **无（只有结论文字）** |
| 既有 tag 总数 | 29（含本轮） | — | — |
| 可复跑命令 | 3 条（本地 / origin / github `-c http.curloptResolve=…`） | — | — |

## 3. 覆盖范围结论（一句话一条）

1. **能证**：提交 B 完成并推送的那一刻，本地 / Gitea / GitHub 的 `refs/heads/main` 都指向 `f68325d`。
2. **能证**：当时 tag 对象 `60d897b` 指向 B（本地 `rev-parse` 可复核；E03 §[4]）。
3. **不能证**：提交 C（`f0934c4`）之后的三端一致性——**E08 生成于 C 之前 12 秒**，C 是它之后才产生的提交。
4. **不能证（证据弱点）**：E08 里“三端 tag 对象一致：是”这一行没有附当时任何 `ls-remote` / API 的原始输出；表内的三个 main 也是手填而不是命令原始输出。属“结论无原始回显”，本说明如实登记。
5. **不能证**：任何脚本逻辑/监视行为——E08 只是 Git 指针核验，与运行无关。

## 4. 本轮补证（填掉上述缺口）

`evidence\E05_THREE_END_VERIFY.txt`（本轮 14:03–14:04 采集，只读）：

| 核验项 | 结果 | 原始来源 |
| --- | --- | --- |
| 本地 main（开工时） | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git rev-parse HEAD` |
| Gitea origin main | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | `git ls-remote origin refs/heads/main` |
| GitHub main | `f0934c47df17ac8fbc0bbcf64c4b1f82441df24c` | GitHub REST API `commits/main`（含 commit date 2026-12-29 05:45:06 UTC = 13:45:06 +08 与 message 回显） |
| Gitea origin tag | `60d897b6af15c3127c7b00a39b1993edda015c33` → `f68325d2…` | `git ls-remote origin refs/tags/g22-331r1-final 'refs/tags/g22-331r1-final^{}'` |
| GitHub tag | `object.type=tag`、`object.sha=60d897b6…` → commit `f68325d2…`、tagger 2026-12-29T05:44:24Z | GitHub REST API `git/ref/tags/…` + `git/tags/60d897b6…` |

→ 结论：**C 之后三端 main 一致 = `f0934c4`；三端 tag 一个对象（`60d897b` → `f68325d`），无差异。**

## 5. 遗留（诚实登记，未补造）

| 缺口 | 性质 | 现状 |
| --- | --- | --- |
| E08 文件内无当时 ls-remote / API 原始回显 | 证据链弱点（结论性文字） | 无法追补当时回显（不补造）；由 E05 的**现时**实测补强；E08 原件保持不动 |
| 提交 C 之后那次三端核验只在 R-1 会话终端输出、未入库文件 | 记录完整性缺口 | 同上，由 E05 替代（本轮落盘） |
| 本轮开工时主分支上、tag 的所有断言 | — | 已由 E05 + 本轮 check C-04/C-19/C-20 覆核 |