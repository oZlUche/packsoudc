## MAP03-A：单向路上「这一步之后再也到不了免费撤离点」的判定（雷鸣山径的半山点；任何单向图都适用）。
## 只读，不改图。脚下还到得了一个开着的免费撤离点、走到 [param to_id] 之后却一个都到不了 → 这一步切断了免费撤离。
class_name OneWayExits
extends RefCounted


## 走到 [param to_id] 会不会切断免费撤离。不会 = 空字典；会 =
## {"fee": 之后够得着的付费撤离点里最便宜的费用（没有 = -1）, "short": 钱不够付它, "boss": 之后够得着首领}
static func cut_off(run: RunState, to_id: int) -> Dictionary:
	if run == null or run.map == null or run.travel == null or not run.map.has_node(to_id):
		return {}
	var from := run.travel.current_id
	if from == to_id or not run.map.has_node(from):
		return {}
	if _free_open(run, MapGenerator.reachable_from(run.map, [from] as Array[int])).is_empty():
		return {}
	var after := MapGenerator.reachable_from(run.map, [to_id] as Array[int])
	if not _free_open(run, after).is_empty():
		return {}
	var fee := -1
	var boss := false
	for id in after:
		var n := run.map.get_node(int(id))
		if n.type == &"core" and not n.is_visited():
			boss = true
		if not _usable_extract(run, n):
			continue
		var f := run.events.extract_fee(n) if run.events != null else PaidExtracts.fee_of(n)
		if f > 0 and (fee < 0 or f < fee):
			fee = f
	var balance := run.wallet.balance if run.wallet != null else 0
	return {"fee": fee, "short": fee > 0 and balance < fee and (run.events == null or run.events.hooks.fee_in_goods(fee) == 0), "boss": boss}


static func _free_open(run: RunState, ids: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		var n := run.map.get_node(int(id))
		if _usable_extract(run, n) and PaidExtracts.fee_of(n) <= 0:
			out.append(int(id))
	return out


static func _usable_extract(run: RunState, n: MapNode) -> bool:
	if n == null or n.type != &"extract" or NodeEvents.effective_type(n) != &"extract":
		return false
	var cd := CountdownModule.of(run)
	return cd == null or not cd.extract_closed(n)
