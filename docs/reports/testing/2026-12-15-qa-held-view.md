# 4B 合流后待核包裹重访与托付

main 415ef5dc9。Godot 4.7.1 无头隔离档，[#1466](https://github.com/oZlUche/packsoudc/pull/1466) 1caf41a4a，代码 1cb79155c，含 #1485 的 7ff68a294。按[验收分工](../../collaboration/推进/acceptance.md#parcel-joined)复测，沿用主线正常开启证据。

## 待核容器仍能取物并重复领取

1. 使用 test_p06_parcel_trip.gd 的流程。种子 1 地面放一件 gilded_ring，强制失败。种子 60 穿信使背囊，定位至同图落点，保留局外档副本。开包并保存 parcel_request(VIEW)。
2. 故障注入只给箱内戒指的 state 增加 qa_changed=1，保存局内档，写回开包前局外档，模拟两侧不一致。新流程 continue_run。地图入口已隐藏，直接把原请求传给 open_parcel_box，返回 true 并进入 LOOT。
3. 用 InventoryService.transfer_auto 把戒指移至地面，保存、续局。地面仍有该 UID，局外原包仍为 1。用 remote_entrust_plan 和 remote_entrust 确认托付，强制撤离，读取磁盘局外档。
4. 仓库戒指增量 1，原包仍为 1。再次读档，种子 61 到同图落点成功开包，又有一件戒指。[补证](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7749426557)。

[重访入口](https://github.com/oZlUche/packsoudc/blob/1cb79155c/core/run/game_flow.gd#L1253-L1262)未拦 held，[判定](https://github.com/oZlUche/packsoudc/blob/1cb79155c/core/run/p06/parcel_trip.gd#L370-L399)仍提供凭据和容器。必须在交出容器前拒绝待核项，原请求和新请求都不能进入 LOOT，保留局外来源。地图隐藏入口有效，未证实正常界面能重放请求。

## 两次独立续局的对照

沿用[原步骤](2026-12-15-qa-parcel-identity.md)，板甲样本，恢复开启前局外档。每组读两次，结果相同。

| 局内变体 | 磁盘原包 | held | 直接 VIEW |
|---|---|---|---|
| 正常或移除 tx 且原件匹配 | 0 | 否 | restore |
| 换法杖、仅改状态、移除 tx 后改状态、首项 UID 改为 -1 | 1 | 是 | 均错误 restore |
| 仅将 trip.box 改为 different-container | 0 | 否 | 错误 restore |

错件保源已修复。错号仍删源，见[独立记录](../../collaboration/qa/未解决区/QA-Parcel-Box-ID.md)。移除 tx 仅模拟凭据缺失，未迁移历史版本。

## 无故障托付对照

同样取出戒指 UID 15 并读盘，原包为 0。生成托付计划后不提交，保存续局再败，仓库增量 0，新包有本局该键。确认后重复提交返回预期拒绝 no_uses，保存续局再败，仓库增量 1，新包无该键。未发现重复托付。取消以放弃计划模拟，未点界面。

退出时有 ObjectDB 和资源未释放日志，取数先于退出。未覆盖真实拆堆、跨章、真人实机或自然断电概率。
