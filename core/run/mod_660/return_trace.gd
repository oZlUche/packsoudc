extends RefCounted

## 交易回放追踪：记录角色物品位置、成交事件，并预测单件给出物的退回位置

var events: Array = []
var _s: ShopSession = null
var _roles: Dictionary = {}
var _cb: Callable = Callable()


## 挂接会话；roles 键为角色名，值为 ItemInstance（存浅拷贝）
func attach(s: ShopSession, roles: Dictionary) -> bool:
	if s == null:
		return false
	for k: Variant in roles.keys():
		if not (k is String):
			return false
		var v: Variant = roles[k]
		if not (v is ItemInstance):
			return false
	detach()
	_s = s
	_roles = roles.duplicate()
	events = []
	_cb = Callable(self, "_on_dealt")
	if not _s.dealt.is_connected(_cb):
		_s.dealt.connect(_cb)
	return true


## 断开自己连接的信号
func detach() -> void:
	if _s != null and _cb.is_valid() and _s.dealt.is_connected(_cb):
		_s.dealt.disconnect(_cb)
	_s = null
	_cb = Callable()


## 成交回调：物品数组转为角色名
func _on_dealt(got: Array, gave: Array, paid: int, change: int) -> void:
	events.append({
		"got": _names_of_items(got),
		"gave": _names_of_items(gave),
		"paid": paid,
		"change": change,
	})


func _names_of_items(arr: Array) -> Array:
	var out: Array = []
	for v: Variant in arr:
		var inst: ItemInstance = v as ItemInstance
		if inst != null:
			out.append(_role_of_uid(inst.uid))
	out.sort()
	return out


## uid 反查角色名，未知则用 "#uid"
func _role_of_uid(uid: int) -> String:
	for k: Variant in _roles.keys():
		var inst: ItemInstance = _roles[k] as ItemInstance
		if inst != null and inst.uid == uid:
			return String(k)
	return "#" + str(uid)


func _keys_to_roles(d: Variant) -> Array:
	var out: Array = []
	if d is Dictionary:
		var dict: Dictionary = d
		for k: Variant in dict.keys():
			out.append(_role_of_uid(int(k)))
	out.sort()
	return out


## 快照
func snapshot(stage: String) -> Dictionary:
	var errors: Array = []
	var items: Dictionary = {}
	if _s == null:
		errors.append("not attached")
	for k: Variant in _roles.keys():
		var role: String = String(k)
		var inst: ItemInstance = _roles[k] as ItemInstance
		var e: Dictionary = {"uid": -1, "id": "", "where": "", "pos": [0, 0], "rot": 0, "owner": "player"}
		if inst == null:
			errors.append(role + ": null")
			items[role] = e
			continue
		var uid: int = inst.uid
		e["uid"] = uid
		e["id"] = String(inst.def.id) if inst.def != null else ""
		var o: Variant = inst.get("origin")
		var org: Vector2i = o if o is Vector2i else Vector2i.ZERO
		e["pos"] = [org.x, org.y]
		var r: Variant = inst.get("rotation")
		e["rot"] = int(r) if r != null else 0
		if _s != null:
			e["owner"] = "merchant" if _s.is_merchants(uid) else "player"
			var hits: Array = []
			var holders: Dictionary = {"board": _s.home_board, "ground": _s.home_ground, "shop": _s.board}
			for w: Variant in holders.keys():
				var h := holders[w] as ItemContainer
				if h != null and h.has_item(uid):
					hits.append(String(w))
					if h.get_item(uid) != inst or inst.container_id != h.id:
						errors.append(role + " 实例或容器编号不符")
					if w == "ground":
						var spot := _s.home_ground.spot_of(uid)
						e["spot"] = [spot.x, spot.y]
			if hits.size() == 1:
				e["where"] = hits[0]
			elif hits.is_empty():
				e["where"] = "missing"
				errors.append(role + ": missing")
			else:
				e["where"] = "multi"
				errors.append(role + ": in " + ",".join(PackedStringArray(hits)))
		items[role] = e
	var empty: bool = _s.table_empty() if _s != null else true
	var active_v := _s != null and _s.active
	return {
		"stage": stage,
		"items": items,
		"free": _s.home_board.free_cell_count() if _s != null and _s.home_board != null else -1,
		"merchant_free": _s.board.free_cell_count() if _s != null and _s.board != null else -1,
		"balance": _s.wallet.balance if _s != null and _s.wallet != null else -1,
		"purse": _s.purse if _s != null else -1,
		"events": events.duplicate(true),
		"taken": _keys_to_roles(_s.taken if _s != null else {}),
		"given": _keys_to_roles(_s.given if _s != null else {}),
		"empty": empty,
		"active": bool(active_v),
		"errors": errors,
		"coins": [_s.my_coins if _s != null else 0, _s.his_coins if _s != null else 0],
	}


## 预测单件给出物被退回的位置（在移除商人物品之前；不修改、不随机）
func predict(inst: ItemInstance) -> Dictionary:
	var miss: Dictionary = {"where": "missing", "pos": [0, 0], "rot": 0}
	if inst == null or inst.def == null or _s == null:
		return miss
	var hb: GridInventory = _s.home_board
	if hb != null and hb.accepts(inst.def):
		var rc: int = 1
		if inst.def.shape != null:
			rc = inst.def.shape.distinct_rotation_count()
		for y: int in hb.size.y:
			for x: int in hb.size.x:
				var origin: Vector2i = Vector2i(x, y)
				for rot: int in rc:
					if hb.can_place_def(inst.def, origin, rot, inst.uid):
						return {"where": "board", "pos": [x, y], "rot": rot}
	if _s.home_ground != null and _s.home_ground.can_admit(inst.def):
		var r: Variant = inst.get("rotation")
		return {"where": "ground", "pos": [0, 0], "rot": int(r) if r != null else 0}
	return miss
