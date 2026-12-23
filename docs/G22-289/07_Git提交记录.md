# G22-289 · Git 提交记录

## 提交

| 项 | 值 |
|---|---|
| 仓库 | `D:\G22_CENTER\04_Repository\g22-ops` |
| 远程 | `http://192.168.1.2:3000/wenwen/g22-ops.git`（main） |
| 提交 | `a8f7514a3ab47eb658444e9f44e2d450ae2a9572`（short `a8f7514`） |
| 父提交 | `6d0eb0c`（G22-288） |
| 提交信息 | `[G22-289] 14个原创副本玩家呈现层P0修复：28处caption、14项desc、2个入口NPC台词（仅暂存区，正式环境零写入）` |
| 推送结果 | `6d0eb0c..a8f7514 main -> main` |
| 一致性 | HEAD == origin/main == `a8f7514`，工作区干净 |

## 入库内容

```
deploy/G22-289/
  rules.json                 24 条替换规则（14 caption + 14 desc + 10 npc 条目）
  apply2.ps1                 规则执行器（UTF-16LE+BOM+CRLF，逐条校验命中数==1）
  apply.log                  执行日志（38 项全部 OK，FAIL COUNT = 0）
  verify2.ps1 / verify5.ps1  校验器（编码/结构/行级差异 / NPC 精确比对）
  verify.log                 校验日志
  00_原始清单.csv             30 行原始哈希与字节数
  stage/                     30 个改后文件（待部署本体）
docs/G22-289/
  README.md 与 01–06b、08 共 10 份交付文档
```

## 未入库（有意排除）

- 正式环境 `D:\G22_CENTER\01_Server\Production` 下的任何文件（生产目录永不 git init）
- 旧版中间脚本 `apply.ps1`、`verify.ps1`、`verify3.ps1`、`verify4.ps1`（已被 apply2/verify2/verify5 取代，提交前删除，避免误导后续接手）
