extends RefCounted

var enabled: bool = true

func route(cell: Vector2i, grid: Vector2i, requires_bag: bool, covered: bool, members: Array, free_slots: int, service: bool, allow: bool, from_ground: bool, cancel: bool, blocked: bool = false) -> Dictionary:
	# 禁用、空成员或无效网格直接返回空
	if not enabled or members.is_empty() or grid.x <= 0 or grid.y <= 0:
		return {}
	var seen: Dictionary = {}
	var ordinary: bool = true
	var admitted: bool = true
	var locked: bool = false
	var bag_count: int = 0
	for m in members:
		if not (m is Dictionary):
			return {}
		var d: Dictionary = m
		var uid: Variant = d.get("uid")
		# uid 必须为唯一正整数
		if typeof(uid) != TYPE_INT or int(uid) <= 0 or seen.has(uid):
			return {}
		seen[uid] = true
		var bag: bool = bool(d.get("bag", false))
		if bag:
			bag_count += 1
		# 背包、载荷、固定件不进入地面模型
		if bag or bool(d.get("payload", false)) or bool(d.get("pinned", false)):
			ordinary = false
		if not bool(d.get("accepted", true)):
			admitted = false
		if bool(d.get("locked", false)):
			locked = true
	var count: int = members.size()
	var inside: bool = cell.x >= 0 and cell.y >= 0 and cell.x < grid.x and cell.y < grid.y
	var raw: String = "board" if inside else "outside"
	# 地面资格：普通成员、全部接受、容量足够、服务可用且允许、锁定需来自地面
	var capacity_ok: bool = free_slots < 0 or free_slots >= count
	var eligible: bool = ordinary and admitted and capacity_ok and service and allow and (not locked or from_ground)
	var bagless: bool = inside and requires_bag and not covered and eligible
	var effective: String = "outside" if bagless else raw
	var destination: String = "restore"
	if cancel:
		destination = "restore"
	elif (not inside and eligible) or bagless:
		destination = "ground"
	elif inside and (covered or not requires_bag or bag_count > 0):
		# 混合背包组或目标被固定件占用则还原，不拆分组
		var mixed: bool = bag_count > 0 and bag_count < count
		destination = "restore" if mixed or blocked else "board"
	return {"raw": raw, "bagless": bagless, "effective": effective, "destination": destination}
