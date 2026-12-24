# 自动化脚本（V2.0）

| 文件 | 作用 |
| --- | --- |
| `run_action.cmd` | 通用入口：找 pwsh（先 Program Files，后沙箱运行时），调 `mem.ps1 <动作>`，找不到 pwsh 时写 ASCII 失败行到日志 |
| `run_daily.cmd` | → `run_action.cmd daily` |
| `run_weekly.cmd` | → `run_action.cmd weekly` |
| `run_selfcheck.cmd` | → `run_action.cmd selfcheck` |

## 计划任务

- `G22_V2_每日整理` 每天 22:00
- `G22_V2_完整性检查` 每天 22:10
- `G22_V2_每周复盘` 每周日 22:00

均为"当前登录用户交互式运行"（无需密码），`MultipleInstances=IgnoreNew` 防重复执行。

## 日志

`D:\G22_PROJECT_MEMORY\_logs\scheduler.log`（UTF-8，格式：时间 | 动作 | 结果 | 主机）。
只由 `mem.ps1` 的 `Write-SchedLog` 写入，避免 cmd 重定向造成编码混杂与文件占用冲突（2026-12-04 首次实测踩过，已修）。