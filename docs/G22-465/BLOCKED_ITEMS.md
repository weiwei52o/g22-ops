# BLOCKED / NOTE 清单（G22-465）

口径：只记录**静态不可证**或**现有 API 无法保证**的项。凡标 BLOCKED 者，不写 PASS、不给「可靠方案」；凡标 NOTE 者，为可接受但需记录的行为差异。

## 一、BLOCKED

| 编号 | 对象 | 内容 | 为何 BLOCKED | 现有能力缺口 |
|---|---|---|---|---|
| BLOCKED-1 | comReward / prop_event | 补偿性恢复失败无兜底：删掉旧钥匙后补回失败、回收钥匙后补矿失败 | 补回本身也是一次「放入」，同样可能失败；失败后无第二级手段 | 无「放入指定空位」API；无事务回滚 |
| BLOCKED-2 | comReward / 回收钥匙 | `RemoveItemCls(_keyid, 1)` 回收本次新建钥匙失败时，玩家净得 1 把锁钥匙（已扣矿不退） | 该分支为保守选择（宁可不退矿也不双发），但仍非原子 | 同上 |
| BLOCKED-3 | prop_event 四档 | 失败补签 `me.AddItemEx("id:"+_itemClassId+" count:N", false)` 返回值未接收、未判空 | 补签失败即静默丢失 N 张签 | 无实例级删除/计数/回滚 API（全库 `RemoveItem(`/`DeleteItem`/`SetItemCount`/`GetItemCount` 合计 0） |
| BLOCKED-4 | comReward 钥匙展示 | 原件 `AddItemWithEffect(...)` → R2 `AddItemEx(..., false)`，展示是否一致 | `AddItemWithEffect` 全库 446 处、0 处带赋值，拿不到返回值无法判空；二者不可同时满足 | 无可判空且保展示的等价接口 |
| BLOCKED-5 | prop_event 1-3 档展示 | 原件 `me.DoStript("additemex(... rewardview:true)")` → R2 `me.AddItemEx(..., true)` | `DoStript` 返回 `bool` 但官方四处均未接收，返回值含义（语句成功 ≠ 物品创建成功）不可证；`AddItemEx` 尾参语义不可证 | 同 BLOCKED-7 |
| BLOCKED-6 | prop_event 第 4 档展示 | 原件 `me.RcvItemWithRewardView(me, giftId)` → R2 `AddItemEx("id:"+giftId+" count:1 rewardview:true", true)` | `RcvItemWithRewardView` 无导出符号，仅以 UTF-16 内建名注册在 `GameSystemD64.dll`，参数语义只能由调用点反推 | 同上 |
| BLOCKED-7 | `AddItemEx` 参数语义 | 两个 `bool` 形参的确切语义（是否「奖励界面」） | 二进制仅有 mangled 签名 `unsigned __int64 (ICharacter*, const wstring&, bool, bool)`；只能证明「官方 22 处 `rewardview` + 尾参 `true` 同型写法存在」 | 无符号级语义证据 |

## 二、NOTE

| 编号 | 对象 | 内容 |
|---|---|---|
| NOTE-1 | comReward | `RemoveItemCls(_keyid, 1)` 删「哪一把」不可控；玩家持 2 把时锁标记可能随之迁移/丢失 |
| NOTE-2 | comReward | 原件单参 `RemoveItemCls(_keyid)` = 删除该类全部；R2 只删 1 把，玩家持 2 把时净结果不同（R2 多留 1 把无锁钥匙）。是否等价需玩法口径拍板（DEF-2） |
| NOTE-3 | comReward | `_oldremoved = 0` 时不中止，继续落入铸造路径，会再建 1 把锁钥匙 |
| EF-NOTE-1 | effecttool | 玩家异常持有 ≥2 本手册时，重新取句柄可能挑到另一本已更新的手册；该道具 `not_given`/`not_dropable`，正常不可交易，属异常态 |
| EF-NOTE-2 | effecttool | 新建成功后写属性（`SetExtraDesc`/`SetString`）失败无回滚，脚本层无 API |
| EF-NOTE-3 | effecttool | 「重建成功」提示沿用玩家可见中文文案，未加 GM 侧日志（如需审计另议） |
| C-NOTE-1 | ItemDropType.xml | `CItemDropMgr` 定义在 `StandardD64.dll`（34 处）与 `GameSystemD64.dll`（9 处），`Coordinator.exe` 对该字符串命中 0，但 `StandardD64.dll` 含 `StartUp@CItemDropMgr` —— Coordinator 是否加载维持 **UNKNOWN**（沿用 G22-464，未改写） |

## 三、维持关闭项

`ItemDropType.xml`：不同步、不覆盖、不再扩查。本轮未读取、未修改、未比对该表。

## 四、不扩大到的事项

正式服 2026-12-27 18:44:29 停止事件：触发者 **UNKNOWN**，结论沿用 `G22-463\SERVER_STOP_TIMELINE.md`，本轮未开进程审计、未改安全策略、未改写结论。
