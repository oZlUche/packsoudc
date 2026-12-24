# 待核包裹重访与容器错号修复复测

主线基准 5349bad8e。[#1503](https://github.com/oZlUche/packsoudc/pull/1503) 65d63a944e70e37cbd7569064b29dfd190f53cba，代码 b5a9bd650，包含 #1466 的 1caf41a4a。Godot 4.7.1 无头隔离测试档。[上次复现](2026-12-15-qa-held-view.md)两项在修复候选通过。#1466 原头仍有缺陷，[C7、C10 放行](../../collaboration/推进/acceptance.md#parcel-held-gate)由主线核对实际接入版本后决定。

## 双写中断后重新加载

用 test_p06_parcel_trip.gd 流程，种子 1 地面放板甲，强制战败。种子 60 定位到落点，保留开包前局外档。开包，逐组保存局内变体，再写回局外副本。每组独立创建流程续局两次，核对磁盘原包、待核标志和 open_parcel_box。两次结果一致。

| 输入 | 原包数 | 待核 | 重访 |
|---|---|---|---|
| 正常、移除 tx 但原件一致 | 0 | 否 | 两组均可恢复 |
| 等量换法杖、仅改状态、移除 tx 再改状态 | 1 | 是 | 三组均拒绝 |
| 首项 UID 改为 -1、容器号改为 different-container | 1 | 是 | 两组均拒绝 |

## 两个真实存档槽交替加载

以 gilded_ring 替换上述测试物，开包后保存 VIEW 请求。槽 1 分两轮分别注入戒指状态冲突、容器错号并模拟中断。槽 2 正常开包，用 transfer_auto 逐件移到地面，保存空箱。每轮用 SaveSlots 与 load_slot 按 1 → 2 → 1 → 2 加载不同目录下的 run.json。

- 两轮跨槽请求全部拒绝。槽 1 原请求、新建 VIEW 和无参调用都返回 false，未进入 LOOT。箱内 7 件隔离，来源 1，held=true。原先取戒指、托付、再领的第一步已被拦截。
- 错号轮两槽均在同图节点 5。槽 1 的 _reopen_entry 未交出争议箱，_parcel_restore=false，凭据数 0。槽 2 凭据数 1，原请求能看空箱，箱内 0、来源 0，两次均未补发。
- [恢复核对](https://github.com/oZlUche/packsoudc/blob/b5a9bd650/core/run/p06/parcel_trip.gd#L308-L338)与[重访入口](https://github.com/oZlUche/packsoudc/blob/b5a9bd650/core/run/game_flow.gd#L1253-L1262)在同一候选验证。按拒绝结果停止，没有直接搬运被隔离的物品。

异常数据为预期负例，未证明正常界面能制造这些冲突。探针退出时有 ObjectDB 和资源未释放提示，读数取自退出前，无脚本断言失败。未覆盖跨章、真实拆堆、历史版本迁移、完整回归或实机。
