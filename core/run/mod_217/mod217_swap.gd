## MOD-217 局内换包：包住原 GridInventory.replace_bag_plan / replace_bag / straddlers_of，不改它们。
##
## [method look] 只读：列旧包、旧包里原位留下的、脱落的（包里的与跨包的分开）、随手上那包带来的与它掉的；
## 在棋盘与地面的副本上把原 replace_bag 跑一遍，核原预测与真实脱落集合一致、地上收得下。
## [method confirm]：重查两包身份、摆法、棋盘与地面没变，调原 replace_bag 一次，脱落件落地；
## 落完核每件只在一处、棋盘与预测一样；对不上、落地失败或存档写失败 = 棋盘、手上那包与地面退回原样（原格、原朝向）。
class_name Mod217Swap
extends RefCounted

const PREFIX := "mod217:"
const X_OFF := "replace_off"          # 开关关着 / 非布尔
const X_NO_RID := "no_request"
const X_NO_VICTIM := "no_victim"      # 目标不是棋盘上的包
const X_REFUSED := "refused"          # 原 replace_bag_plan 拒（包钉住 / 基石、压着别的、锁住的留不下 ...）
const X_NO_STASH := "no_stash"        # 有东西要掉，却没有地面
const X_NO_ROOM := "no_room"          # 地面收不下
const X_PLAN := "plan_mismatch"       # 副本上真跑的脱落集合与原预测对不上
const X_STALE := "stale"
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_FAILED := "failed"            # 原入口失败 / 落地失败 / 对账不符 / 存档失败（已退回）

const BLOCKED := [
	"core/inventory/grid_inventory.gd replace_bag: no ticket, no identity recheck",
	"ui/inventory/drag_layer.gd _drop_replacing_bag: ground admit failure only push_error, items lost",
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


#region 只读
static func _row(board: GridInventory, inst: ItemInstance, fate: String, straddle: bool) -> Dictionary:
	return {"uid": inst.uid, "def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation,
		"fate": fate, "straddle": straddle, "player_lock": inst.is_locked_by_player(), "pinned": inst.is_pinned(),
		"stone": inst.is_stone(), "keeps": board != null and board.keeps(inst.uid)}


## 棋盘摆法：uid → [def, x, y, rot]
static func layout_of(board: GridInventory) -> Dictionary:
	var out := {}
	for inst: ItemInstance in board.items():
		out[inst.uid] = [String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation]
	return out


static func _payload_digest(payload: Dictionary) -> String:
	if payload.is_empty():
		return ""
	var parts: Array = []
	for i in (payload.get("contents", []) as Array).size():
		var inst: ItemInstance = payload["contents"][i]
		var l: Dictionary = payload["locals"][i]
		parts.append([inst.uid, inst.get_instance_id(), String(inst.def.id), l["origin"], int(l["rot"]), inst.state])
	for s in payload.get("straddlers", []):
		var inst: ItemInstance = s["inst"]
		parts.append(["s", inst.uid, inst.get_instance_id(), String(inst.def.id), s["origin"], int(s["rot"]), inst.state])
	return var_to_str(parts)


static func _stash_ids(stash: ItemStash) -> Array:
	if stash == null:
		return []
	return stash.items().map(func(it: ItemInstance) -> int: return it.uid)


## 两包身份、摆法、棋盘、手上那包的东西与地面的指纹
static func stamp_of(board: GridInventory, victim_uid: int, bag: ItemInstance, payload: Dictionary, origin: Vector2i, rot: int, stash: ItemStash) -> String:
	var victim: ItemInstance = board.get_item(victim_uid) if board != null else null
	var parts := [
		board.id if board != null else -1,
		board.to_dict() if board != null else {},
		victim_uid, victim.get_instance_id() if victim != null else 0,
		bag.uid if bag != null else 0, bag.get_instance_id() if bag != null else 0, bag.state if bag != null else {},
		_payload_digest(payload), [origin.x, origin.y, rot],
		stash.id if stash != null else -1, stash.capacity if stash != null else -1, _stash_ids(stash),
	]
	return var_to_str(parts).sha256_text()


static func _copy_payload(payload: Dictionary) -> Dictionary:
	if payload.is_empty():
		return {}
	var out := payload.duplicate()
	out["bag"] = (payload["bag"] as ItemInstance).layout_copy()
	out["contents"] = (payload.get("contents", []) as Array).map(func(it: ItemInstance) -> ItemInstance: return it.layout_copy())
	out["locals"] = (payload.get("locals", []) as Array).duplicate(true)
	out["straddlers"] = (payload.get("straddlers", []) as Array).map(
		func(s: Dictionary) -> Dictionary: return {"inst": (s["inst"] as ItemInstance).layout_copy(), "origin": s["origin"], "rot": s["rot"]})
	return out


static func _uids(list: Array) -> Array:
	var out: Array = list.map(func(it: ItemInstance) -> int: return it.uid)
	out.sort()
	return out


## 只读报价。返回单子 {ok, why, victim, bag, origin, rot, rows, carried, kept, fallen, carried_fallen, falling, receiver, after, stamp}
static func look(board: GridInventory, victim_uid: int, bag: ItemInstance, payload: Dictionary, origin: Vector2i, rot: int, stash: ItemStash, cfg: Mod217Config) -> Dictionary:
	var out := {"ok": false, "why": "", "victim": victim_uid, "origin": [origin.x, origin.y], "rot": rot}
	if cfg.why() != "":
		out["why"] = PREFIX + X_OFF
		return out
	var victim: ItemInstance = board.get_item(victim_uid) if board != null else null
	if victim == null or bag == null or not board.acts_as_bag(victim.def):
		out["why"] = PREFIX + X_NO_VICTIM
		return out
	out["stamp"] = stamp_of(board, victim_uid, bag, payload, origin, rot, stash)
	out["victim_obj"] = victim.get_instance_id()
	out["victim_def"] = String(victim.def.id)
	out["victim_at"] = [victim.origin.x, victim.origin.y, victim.rotation]
	out["bag"] = bag.uid
	out["bag_obj"] = bag.get_instance_id()
	out["bag_def"] = String(bag.def.id)
	var plan := board.replace_bag_plan(victim_uid, bag, payload, origin, rot)     # 原预测（不改状态）
	if not bool(plan["ok"]):
		out["why"] = PREFIX + X_REFUSED
		return out
	var straddle := {}
	for u in board.straddlers_of(victim_uid):
		straddle[u] = true
	var rows: Array = []
	for it: ItemInstance in plan["kept"]:
		rows.append(_row(board, it, "keep", straddle.has(it.uid)))
	for it: ItemInstance in plan["fallen"]:
		rows.append(_row(board, it, "fall", straddle.has(it.uid)))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	out["rows"] = rows
	var carried: Array = []
	var cf := {}
	for it: ItemInstance in plan["carried_fallen"]:
		cf[it.uid] = true
	for it: ItemInstance in payload.get("contents", []):
		carried.append({"uid": it.uid, "def": String(it.def.id), "fate": "come", "straddle": false})
	for s in payload.get("straddlers", []):
		var it: ItemInstance = s["inst"]
		carried.append({"uid": it.uid, "def": String(it.def.id), "fate": "fall" if cf.has(it.uid) else "come", "straddle": true})
	out["carried"] = carried
	out["kept"] = _uids(plan["kept"])
	out["fallen"] = _uids(plan["fallen"])
	out["carried_fallen"] = _uids(plan["carried_fallen"])
	var falling: Array = (out["fallen"] as Array) + (out["carried_fallen"] as Array)
	falling.sort()
	out["falling"] = falling
	if not falling.is_empty() and stash == null:
		out["why"] = PREFIX + X_NO_STASH
		return out
	# 副本：棋盘、手上那包与地面都复制一份，原 replace_bag 真跑一遍，脱落件在地面副本上真收
	var b2 := board.layout_copy()
	var bag2 := bag.layout_copy()
	var p2 := _copy_payload(payload)
	if not p2.is_empty():
		p2["bag"] = bag2
	var res := b2.replace_bag(victim_uid, bag2, p2, origin, rot)
	var shed: Array = _uids(res.get("shed", []))
	if not bool(res["ok"]) or shed != falling or res["old"] == null or (res["old"] as ItemInstance).uid != victim_uid:
		out["why"] = PREFIX + X_PLAN
		out["shed_real"] = shed
		return out
	if stash != null:
		var s2 := ItemStash.new(stash.id, stash.capacity)
		for it: ItemInstance in stash.items():
			s2.insert(it.layout_copy())
		for it: ItemInstance in res["shed"]:
			if not s2.insert(it):
				out["why"] = PREFIX + X_NO_ROOM
				return out
		out["receiver"] = {"id": stash.id, "before": stash.item_count(), "after": s2.item_count(), "capacity": stash.capacity}
	else:
		out["receiver"] = {"id": 0, "before": 0, "after": 0, "capacity": 0}
	out["after"] = layout_of(b2)
	out["ok"] = true
	return out
#endregion


#region 确认
static func _key(t: Dictionary) -> String:
	return "%d@%s@%d@%s" % [int(t.get("victim", 0)), String(t.get("bag_def", "")), int(t.get("bag", 0)), String(t.get("stamp", ""))]


## 退回用的快照：每个实例对象的格、朝向、归属、置入序号
static func _snap(board: GridInventory, bag: ItemInstance, payload: Dictionary, stash: ItemStash) -> Dictionary:
	var ents: Array = []
	var seen := {}
	var add := func(it: ItemInstance, on_board: bool) -> void:
		if it == null or seen.has(it.get_instance_id()):
			return
		seen[it.get_instance_id()] = true
		ents.append({"inst": it, "origin": it.origin, "rot": it.rotation, "cid": it.container_id, "seq": it.placed_seq,
			"board": on_board, "is_bag": board.acts_as_bag(it.def)})
	for it: ItemInstance in board.items():
		add.call(it, true)
	add.call(bag, false)
	for it: ItemInstance in payload.get("contents", []):
		add.call(it, false)
	for s in payload.get("straddlers", []):
		add.call(s["inst"] as ItemInstance, false)
	return {"ents": ents, "seq": board.place_seq, "layout": layout_of(board), "stash": _stash_ids(stash)}


static func _rollback(board: GridInventory, stash: ItemStash, snap: Dictionary) -> bool:
	board.begin_batch()
	for it: ItemInstance in board.items():
		if not board.acts_as_bag(it.def):
			board.remove(it.uid)
	for it: ItemInstance in board.items():
		board.remove(it.uid)
	if stash != null:
		var before: Array = snap["stash"]
		for it: ItemInstance in stash.items():
			if not before.has(it.uid):
				stash.remove(it.uid)
	for want_bag in [true, false]:
		for e in snap["ents"]:
			if not bool(e["board"]) or bool(e["is_bag"]) != want_bag:
				continue
			var it: ItemInstance = e["inst"]
			it.container_id = board.id     # 原样放回：不算重新置入
			board.place(it, e["origin"], int(e["rot"]))
	for e in snap["ents"]:
		var it: ItemInstance = e["inst"]
		it.origin = e["origin"]
		it.rotation = int(e["rot"])
		it.container_id = int(e["cid"])
		it.placed_seq = int(e["seq"])
	board.place_seq = int(snap["seq"])
	board.end_batch()
	return layout_of(board) == snap["layout"]


## 每件只在一处：旧包不在棋盘也不在地上；旧东西与手上那包的东西各在棋盘或地上之一
static func _one_place(board: GridInventory, stash: ItemStash, victim: ItemInstance, uids: Array) -> bool:
	if board.has_item(victim.uid) or (stash != null and stash.has_item(victim.uid)):
		return false
	for u in uids:
		var on_board := board.has_item(int(u))
		var on_ground := stash != null and stash.has_item(int(u))
		if on_board == on_ground:
			return false
	return true


## 确认换包。[param opts]：save（Callable → bool，存档；假 = 退回）、fail_after（测试：调完原入口后当作失败）。
## 返回 {why, receipt, old（旧包实例，交还手上）}
static func confirm(board: GridInventory, bag: ItemInstance, payload: Dictionary, stash: ItemStash, cfg: Mod217Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		if String(done[rid]["key"]) != _key(ticket):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + X_DONE, "receipt": (done[rid] as Dictionary).duplicate(true)}
	if not bool(ticket.get("ok", false)):
		return {"why": String(ticket.get("why", PREFIX + X_STALE))}
	if cfg.why() != "":
		return {"why": PREFIX + X_OFF}
	var victim_uid := int(ticket["victim"])
	var origin := Vector2i(int(ticket["origin"][0]), int(ticket["origin"][1]))
	var rot := int(ticket["rot"])
	var victim: ItemInstance = board.get_item(victim_uid) if board != null else null
	if victim == null or victim.get_instance_id() != int(ticket["victim_obj"]):
		return {"why": PREFIX + X_STALE + ":victim"}
	if bag == null or bag.get_instance_id() != int(ticket["bag_obj"]) or bag.uid != int(ticket["bag"]):
		return {"why": PREFIX + X_STALE + ":bag"}
	if stamp_of(board, victim_uid, bag, payload, origin, rot, stash) != String(ticket["stamp"]):
		return {"why": PREFIX + X_STALE}
	var snap := _snap(board, bag, payload, stash)
	var old_uids: Array = []
	for r in ticket["rows"]:
		old_uids.append(int(r["uid"]))
	for r in ticket["carried"]:
		old_uids.append(int(r["uid"]))
	var res := board.replace_bag(victim_uid, bag, payload, origin, rot)     # 原入口，一次
	var bad: bool = not bool(res["ok"]) or res["old"] != victim
	var shed: Array = res.get("shed", [])
	if not bad and _uids(shed) != (ticket["falling"] as Array):
		bad = true
	if not bad and stash != null:
		stash.begin_batch()
		for it: ItemInstance in shed:
			if not stash.insert(it):
				bad = true
				break
		stash.end_batch()
	elif not bad and not shed.is_empty():
		bad = true
	if not bad:
		bad = layout_of(board) != ticket["after"] or not _one_place(board, stash, victim, old_uids) \
				or board.get_item(bag.uid) != bag or bag.origin != origin or bag.rotation != rot
	if not bad and bool(opts.get("fail_after", false)):
		bad = true
	if not bad and (opts.get("save") is Callable) and not bool((opts["save"] as Callable).call()):
		bad = true
	if bad:
		var back := _rollback(board, stash, snap)
		return {"why": PREFIX + X_FAILED, "restored": back}
	var rec := {"key": _key(ticket), "old": victim_uid, "bag": bag.uid, "kept": ticket["kept"].duplicate(),
		"fallen": ticket["fallen"].duplicate(), "carried_fallen": ticket["carried_fallen"].duplicate(),
		"receiver": stash.id if stash != null else 0}
	done[rid] = rec
	return {"why": "", "receipt": rec.duplicate(true), "old": victim}
#endregion
