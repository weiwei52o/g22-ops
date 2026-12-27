# G22-429A-4R / 第三部分：P1 独立复核材料（T1 原始提交身份钉）

核对对象：`check_429A4.ps1`（19,610 B，SHA256 `0352501F7E6BF2A6311CD3EB625BC3E1B8183B239F13FA9185845CB9DF7E7F5D`）
完整文件副本：`EVIDENCE\scripts\check_429A4.ps1`
改前基线：`G22-429A-4\backup\check_429A3.ps1`（A69242C1C1B4CD0BC17ABC5811EBAE1988CF0BF8D27D8A17F11D6941F8D83688）

## 1. 门禁钉的是什么：提交对象身份，不是文件路径或内容

P1 的核心是**提交对象身份**（commit object identity）。判定链是三件事同时成立：

1. `d9003349adab472dc4bf073514017a229bac7064` 这个**提交对象**必须仍是当前 HEAD 的祖先（`git merge-base --is-ancestor $T1 HEAD`）；
2. 该提交的**父提交**必须是 `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc`（ANCHOR3）——锁位置；
3. 该提交的**主题**与 **tree** 必须逐字/逐字节等于登记值。

文件路径存在、文件名相同、内容相似，**都不能**替代上述三条：删除 T1 后在相同路径重做完全相同的文件内容，会得到一个新的提交对象，其 SHA 与 tree 变了（父可能仍对，但提交对象已换），D1.1 必红。

## 2. 钉值来源（可追溯，不是本轮重新生成）

| 钉值 | 取值 | 来源 |
|---|---|---|
| `$T1` | `d9003349adab472dc4bf073514017a229bac7064` | G22-429A-3 任务报告登记的 T1 提交；本轮用 `git rev-parse` 复核一致 |
| `$T1_TREE` | `93902d4514907a6c00e0810896ea906d8fd10459` | `git rev-parse d900334^{tree}` |
| `$T1_SUBJ` | `docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）` | `git log -1 --format=%s d900334` |
| `$ANCHOR3` | `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc` | 429A-3 轮登记的长期锚点 |
| `$BASE` | `02cc48eb8bc383220195dd1e5260abbfdb3d1d3d` | 429A-2R 轮登记的历史基线 |

原始取证输出见 `EVIDENCE\GIT_IDENTITY_RAW_429A4R.txt` 的「T1 各字段」段。

## 3. 常量定义处（check_429A4.ps1 第 35–52 行）

```
  35: $BASE    = '02cc48eb8bc383220195dd1e5260abbfdb3d1d3d'
  36: $ANCHOR3 = '541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc'
  37: $T1      = 'd9003349adab472dc4bf073514017a229bac7064'          # REQUIRED-T1-ANCHOR
  38: $T1_TREE = '93902d4514907a6c00e0810896ea906d8fd10459'
  39: $T1_SUBJ = 'docs(G22-429A-3): T1 合规文档追加（验证祖先锚点复用）'
  41: $ALLOWED = @('docs/G22-429A-2/', 'docs/G22-429A-3/', 'docs/G22-429A-4/')
```

## 4. D1 段完整断言上下文（第 96–111 行，逐字）

```text
# check_429A4.ps1 第 96–111 行（D1 = P1 段，逐字复制带行号）

  96: Section 'D1 P1：T1 原始提交身份必须仍为 HEAD 祖先（提交身份，不是文件名/内容相似）'
  97: & $git -C $Repo merge-base --is-ancestor $T1 HEAD 2>$null
  98: A ($LASTEXITCODE -eq 0) ("D1.1 T1 原始提交（" + $T1.Substring(0,7) + "）仍是 HEAD 的祖先（锚点之后的末端提交身份未被静默移除/改写）")
  99: $t1Parent = ''
 100: try { $t1Parent = ((& $git -C $Repo rev-parse ($T1 + '^') 2>$null) -join '').Trim() } catch { $t1Parent = '' }
 101: A ($t1Parent -eq $ANCHOR3) ("D1.2 T1 的父提交 == ANCHOR3（位置钉：T1 必须紧贴 ANCHOR3，实际 " + $(if ($t1Parent.Length -ge 7) { $t1Parent.Substring(0,7) } else { $t1Parent }) + "）")
 102: $t1Subj = ''
 103: try { $t1Subj = ((& $git -C $Repo log -1 --format=%s $T1 2>$null) -join ' ').Trim() } catch { $t1Subj = '' }
 104: A ($t1Subj -eq $T1_SUBJ) ("D1.3 T1 提交主题逐字匹配（提交身份钉，实际：" + $t1Subj + "）")
 105: $t1Tree = ''
 106: try { $t1Tree = ((& $git -C $Repo rev-parse ($T1 + '^{tree}') 2>$null) -join '').Trim() } catch { $t1Tree = '' }
 107: A ($t1Tree -eq $T1_TREE) ("D1.4 T1 提交 tree == 93902d45…（内容级身份钉，实际 " + $(if ($t1Tree.Length -ge 8) { $t1Tree.Substring(0,8) } else { $t1Tree }) + "…）")
 108: $t1Use = @([regex]::Matches($selfTxt, '\$T1\b')).Count
 109: A (($t1Use -ge 3) -and ($selfTxt.Contains('merge-base --is-ancestor $T1 HEAD'))) ("D1.5 P1 判定基于 " + '$T1' + " 提交对象（引用 " + $t1Use + " 处），而非文件存在性/同名/内容相似")
 110: $patT1File = 'Test' + '-Path[^\r\n]*T1_'
 111: A (-not ($selfTxt -match $patT1File)) 'D1.6 脚本内不存在「以 T1 文档文件是否存在」替代提交身份判定的写法'
```

## 5. 五例反向验证（原始日志在 `EVIDENCE\logs\`）

执行器：`EVIDENCE\scripts\run_p1_negative.ps1`（4,941 B，`8F432B209E950FEB3CAF99EA971CB9BCE40574A2A859CB6DBA3B1330B1532D3F`）

| 用例 | 变异动作 | 期望 | 实际 EXIT | 命中断言 | 变异后 HEAD |
|---|---|---|---|---|---|
| P1N1 | `reset --hard 541cf2c`（丢弃 T1 提交） | FAIL D1.1 | 1 | D1.1 | `541cf2ca9d76d37b9f63c2ac8dea7ee9ed1241fc` |
| P1N2 | 用 T1 的 tree + 相同父提交 `commit-tree` 重建（等价 amend） | FAIL D1.1 | 1 | D1.1 | `c7e1502fd20361a2538be3914ea88c4f8390198d` |
| P1N3 | 回退后同路径重做内容完全相同的提交（新建提交对象） | FAIL D1.1 | 1 | D1.1 | `d455376f39ceee1a6e938d112974f336805280a0` |
| P1N4 | `reset --soft cab1abd` 把 2R 修订/锚点/T1 折叠为一提交 | FAIL D1.1 | 1 | C1.2、D1.1 | `9a25dd71ef3a434b889500b746d0acf115dee088` |
| P1P1 | 允许目录 `docs/G22-429A-4/` 正常追加一份文档（控制组） | PASS EXIT=0 | 0 | 无 | `067519403226b1dc179a923313437e178eef5e48` |

要点：
- 四个反例全部命中 **D1.1**（T1 不再是 HEAD 祖先）。P1N2 的 HEAD 与 T1 有相同的 tree、相同的父、相同的主题，**只换了提交对象**，仍然被拦——这正是「钉提交身份而非内容」的证据。
- P1N4 除 D1.1 外连带 C1.2（ANCHOR3 不再是祖先），属预期内的连带命中，不是放宽或误伤。
- P1P1 证明该钉不会把「合规的正常追加」判红。
- 每例只命中目标断言，未连带其它业务断言（见 `EVIDENCE\logs\P1_SUMMARY.csv`）。

## 6. 隔离克隆的创建、测试与销毁记录

详见独立文件 `CLONE_SANDBOX_429A4R.md`（含创建/变异/销毁的完整命令序列与零写入证明）。

## 7. 修改前后 SHA256

| 文件 | 改前（429A-3） | 改后（429A-4） |
|---|---|---|
| check 门禁 | `A69242C1C1B4CD0BC17ABC5811EBAE1988CF0BF8D27D8A17F11D6941F8D83688` | `0352501F7E6BF2A6311CD3EB625BC3E1B8183B239F13FA9185845CB9DF7E7F5D` |
| selfcheck | `342FD997…`（完整值见 `G22-429A-4\HASHES_429A4.txt`） | `69F79ADC7B81E4A168170B6A4CDE735726A8DDC4C059A9B34BCE1542BC2DB57E` |

改动性质（详见 `EVIDENCE\DIFF_429A3_to_429A4.patch` 与 `G22-429A-4_任务报告.md` §4）：**只在 429A-3 基础上做加法**——新增 D1 段（P1）与 D2 段（P2），`$ALLOWED` 由两条精确前缀扩为三条精确前缀；429A-3 的断言标签与哈希钉一条未删（报告 §4 的只增不减比对）。删除行仅为注释、`param` 默认路径、包名与段号等非判定内容。

## 8. 边界

未改 `tools\watch_ch01.ps1`（仍 `1874736B…`），未改 `test_429A1R.ps1`（仍 `66A05E29…`），未改 429A-2/2R/3 的任何门禁原件；未部署、未启停服务、未操作数据库、未触碰 1111/123123。
