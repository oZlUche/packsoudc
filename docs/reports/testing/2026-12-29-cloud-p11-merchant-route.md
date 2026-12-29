# P11 · 废墟零本金运货与谈判撤离

云端开发前置补测，沿 [ROLE-MERCHANT-01 #3083](https://github.com/oZlUche/packsoudc/pull/3083) 的正式入口和原归属。参考 [P11 最小交付](../../plans/2026-12-13-delivery-plan.md) 与[角色依赖](../../plans/2026-12-15-character-values.md)。

- Godot 4.7.1 断网。两套件 102 项通过，退出 0，0 跳过、0 未覆盖，其中走路用例 22 项。隔离快照 `fa2c83d7c88c542d6af18e3ede09059420abe807` 叠加现有云端候选的本地测试环境。行商运输、角色、商路、行进、节点事件、废墟章节和原专项文件与主线 `b5e5bf9f01c3481b189f43700310261d4d90c115` 对应内容一致。另核对主线 `b5e5bf9f01c3481b189f43700310261d4d90c115` 的出征选点、行进、绕行、谈判和撤离调用与实测副本相同。未在主线完整执行。
- 首次废墟撤离使用既有夹具预置，零金币、种子 7，从正式废墟出征。从地上按普通拾取规则装货，用实际相邻边移动，货单和目的地由游戏生成。路线 3 → [4, 16, 25]；25 → [34, 33, 32, 39, 38]；38 → [39, 44, 0]。战前屏走行商绕行入口，按节点公开出口离开，无传送和钱包补款。
- 两单每单 35 金。到首领战前时用本趟收入支付 50 金谈判撤离，结算余 20 金并解锁机关沙漏；本局战斗数、首领击杀、击败券均为 0。原 80 项套件另保留千金无利润拒绝、读档不重复付和猎手处理的受控证据。
- 首跑在第二单到达时打开了特殊搜索点界面，探针缺少关闭操作。补上正式关闭操作后复测。最终退出仍提示有对象和资源未释放，归属未定位。未发现阻断本样本的玩法缺陷。
- 结论限废墟的首条无战商路。多区供需、后续图、连续新档手玩、动画和 P11 整项验收未覆盖。P11 复评沿原设计线，未开放信使或学者。无模型调用，无玩法改动。

## 复现探针

在隔离副本保存为 `tests/run/test_cloud_p11_route.gd`：

```sh
godot --headless --path . -s res://tests/run_tests.gd -- /test_cloud_p11_route.gd /test_merchant_route.gd
```

```gdscript
extends RefCounted

const MerchantTests := preload("res://tests/run/test_merchant_route.gd")
const Route := preload("res://core/run/roles/merchant_route.gd")
const Support := preload("res://tests/run/flow_support.gd")

static func run_natural_route(t: TestCase) -> void:
	t.begin("P11 废墟 · 零本金沿路交单并谈判")
	Support.cleanup(MerchantTests.PREFIX)
	var flow := MerchantTests._depart(t, 0)
	if flow == null:
		return
	_trade(t, flow)
	flow.run.dispose()
	Support.cleanup(MerchantTests.PREFIX)


static func _trade(t: TestCase, flow: GameFlow) -> void:
	var run := flow.run
	t.eq(run.wallet.balance, 0, "出生点零本金")
	for n in [1, 2]:
		var order := Route.current_order(run)
		t.eq(int(order.get("n", 0)), n, "正常发放第 %d 单" % n)
		if order.is_empty():
			return
		var uid := int(order["uid"])
		if not InventoryService.transfer_auto(run.storage, uid, run.board):
			t.check(false, "按拾取规则装入第 %d 单货物" % n)
			return
		var before := run.travel.clock.total
		if not _walk(t, flow, int(order["to"])):
			return
		t.check(run.travel.clock.total > before, "第 %d 单支付正常行进时钟" % n)
		t.eq(Route.done_count(run), n, "沿路到站触发交货")
		t.eq(run.wallet.balance, 35 * n, "货款来自实际交单")
	var core := MerchantTests._core_id(run)
	if not _walk(t, flow, core):
		return
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "实际走到首领的战前界面")
	t.eq(Route.pass_reason(run), "", "所得净收益和现金满足谈判")
	t.eq(flow.merchant_pass(), "", "走正式谈判结算")
	if flow.result == null:
		t.check(false, "有撤离结算")
		return
	t.eq(flow.result.reason, &"negotiated", "结算原因是谈判")
	t.eq(flow.result.battles_won + flow.result.battles_lost, 0, "没有战斗")
	t.eq(flow.result.balance, 20, "结算保留两单货款扣掉谈判费")
	t.check(flow.meta.pending_maps.has(&"clockwork_hourglass") or flow.meta.has_unlock(&"main:clockwork_hourglass"), "沙漏入口解锁")
	t.eq(flow.meta.boss_kills, 0, "不记首领击杀")
	t.check(flow.result.tickets.is_empty(), "不发击败券")


static func _walk(t: TestCase, flow: GameFlow, dest: int) -> bool:
	var run := flow.run
	var path := _path(run.map, run.travel.current_id, dest)
	t.check(not path.is_empty(), "能到达 %d" % dest)
	print("P11 PATH ", run.travel.current_id, " -> ", path)
	if path.is_empty():
		return false
	for id in path:
		if not flow.step_to(id):
			t.check(false, "正常移动抵达 %d" % id)
			return false
		if id == dest and NodeEvents.effective_type(run.current_node()) == &"core":
			return true
		if not _leave(flow):
			var event := run.events.pending_event()
			t.check(false, "在 %d 未能无战离开（屏 %d，事件 %s）" % [id, flow.screen, event.id if event != null else &""])
			return false
	return true


static func _path(map: MapGraph, start: int, dest: int) -> Array[int]:
	var prev := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty() and not prev.has(dest):
		var at := queue.pop_front() as int
		for next in map.neighbors(at):
			if prev.has(next) or (next != dest and NodeEvents.effective_type(map.get_node(next)) == &"core"):
				continue
			prev[next] = at
			queue.append(next)
	var out: Array[int] = []
	if prev.has(dest):
		var at := dest
		while at != start:
			out.push_front(at)
			at = int(prev[at])
	return out


static func _leave(flow: GameFlow) -> bool:
	var run := flow.run
	for _i in 5:
		match flow.screen:
			GameFlow.Screen.MAP:
				return true
			GameFlow.Screen.PREBATTLE:
				if not flow.merchant_detour().is_empty():
					return false
			GameFlow.Screen.SHOP:
				run.events.current_shop.leave()
			GameFlow.Screen.SPOT, GameFlow.Screen.WELL:
				if not flow.hide_overlay():
					return false
			GameFlow.Screen.CHEST:
				if not flow.leave_chest():
					return false
			GameFlow.Screen.EVENT:
				var event := run.events.pending_event()
				if event == null:
					return false
				if event.id == &"extract_default":
					if not flow.choose_event(1):
						return false
					continue
				var left := false
				for i in range(event.options.size() - 1, -1, -1):
					var option := event.options[i] as EventOption
					if option.outcomes.is_empty() and flow.choose_event(i):
						left = true
						break
				if not left:
					return false
			_:
				return false
	return false
```
