## MOD-169：返营一键入库与食材分流（候选层）。原入口 = GameFlow.store_all（内调 MetaState.store_all，搬到了才记「入库」教学动作，然后存局外档）。
##
## - [method look]：只读 —— 在局外档副本上照原顺序（货先、包最后，按行列）走一遍原 store_all，得每个 UID 的去向
##   （warehouse / canteen 食材仓 / rack 包架 / board 留板）与卡住原因（full 放不下、carrying 包上的货没走完）；附凭据
## - [method confirm]：凭据复核后调原入口一次（食堂分流关 = 这一次按食堂没开走原规则：食材也进主仓），逐 UID 核去向 = 预演，
##   核包没在货之前被收走、只在真搬进去时记一次教学动作、没卖东西（钱不变）、没扩页；局外档写失败如实报 write_failed
class_name Mod169Store
extends RefCounted

const TO_WAREHOUSE := "warehouse"
const TO_CANTEEN := "canteen"
const TO_RACK := "rack"
const TO_BOARD := "board"

const WHY_FULL := "full"
const WHY_CARRYING := "carrying"
const WHY_NO_BOARD := "no_board"
const WHY_STALE := "stale"
const WHY_BAD := "bad_request"
const WHY_CHECK := "check"
const WRITE_FAILED := "write_failed"

const CANTEEN_GRANT := "canteen"


static func _copy(flow: GameFlow) -> MetaState:
	var counter := ItemInstance._next_uid
	var m := MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta.rules, flow.tech_defs)
	ItemInstance._next_uid = counter
	return m


## 关分流：这一次按食堂没开走原规则（暂时摘下 canteen 授予，跑完原样放回同一位置）
static func with_split(meta: MetaState, on: bool, fn: Callable) -> Variant:
	if on or meta.commissions == null or not meta.canteen_open():
		return fn.call()
	var grants: Dictionary = meta.commissions.grants
	var keys := grants.keys()
	var keep: Variant = grants[CANTEEN_GRANT]
	grants.erase(CANTEEN_GRANT)
	var out: Variant = fn.call()
	var back := {}
	for k in keys:     # 原样放回（键序不变）
		back[k] = keep if String(k) == CANTEEN_GRANT else grants.get(k)
	for k in grants:
		if not back.has(k):
			back[k] = grants[k]
	grants.clear()
	grants.merge(back)
	return out


static func where(meta: MetaState, uid: int) -> String:
	if meta.board != null and meta.board.has_item(uid):
		return TO_BOARD
	if meta.canteen != null and meta.canteen.store != null and meta.canteen.store.has_item(uid):
		return TO_CANTEEN
	if meta.rack != null and meta.rack.has_item(uid):
		return TO_RACK
	if meta.warehouse != null and meta.warehouse.has_item(uid):
		return TO_WAREHOUSE
	return ""


static func _rows(meta: MetaState) -> Array:
	var rows: Array = []
	if meta.board == null:
		return rows
	for raw in meta.board.items():
		var inst := raw as ItemInstance
		var row := {"uid": inst.uid, "def": String(inst.def.id), "name": Names.of_item(inst), "at": [inst.origin.x, inst.origin.y],
			"bag": BagRack.holds(inst.def), "ingredient": Canteen.is_ingredient(inst.def)}
		if meta.board.acts_as_bag(inst.def):
			var carried: Array = []
			for u in meta.board.contents_of(inst.uid):
				carried.append(u)
			for u in meta.board.straddlers_of(inst.uid):
				if not carried.has(u):
					carried.append(u)
			carried.sort()
			row["carried"] = carried
		rows.append(row)
	rows.sort_custom(func(a, b): return int(a["uid"]) < int(b["uid"]))
	return rows


static func _layout(g) -> Array:
	var out: Array = []
	if g == null:
		return out
	for raw in g.items():
		var inst := raw as ItemInstance
		out.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	out.sort()
	return out


static func _stamp(flow: GameFlow, cfg: Mod169Config) -> Dictionary:
	var m := flow.meta
	var wh: Array = []
	if m.warehouse != null:
		for p in m.warehouse.pages:
			wh.append(_layout(p))
	return {"stamp": str(hash(JSON.stringify([_layout(m.board), wh, _layout(m.canteen.store if m.canteen != null else null),
		m.rack.counts() if m.rack != null else {}, m.canteen_open(), cfg.split, m.funds])))}


static func look(flow: GameFlow, cfg: Mod169Config) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"why": WHY_BAD, "rows": []}
	if flow.meta.board == null or flow.meta.board.item_count() == 0:
		return {"why": WHY_NO_BOARD, "rows": [], "ticket": _stamp(flow, cfg)}
	var copy := _copy(flow)
	var rows := _rows(copy)
	var got: Dictionary = with_split(copy, cfg.split, func() -> Dictionary: return copy.store_all())
	var moved := 0
	for row in rows:
		var to := where(copy, int(row["uid"]))
		row["to"] = to
		if to == TO_BOARD:
			row["why"] = WHY_CARRYING if bool(row["bag"]) and copy.board.is_bag_with_contents(int(row["uid"])) else WHY_FULL
		else:
			row["why"] = ""
			moved += 1
	return {"why": "", "rows": rows, "moved": moved, "left": copy.board.item_count() if copy.board != null else 0,
		"stuck_names": got.get("stuck_names", []), "split": cfg.split, "canteen_open": flow.meta.canteen_open(),
		"invalid": cfg.invalid.duplicate(), "ticket": _stamp(flow, cfg)}


static func confirm(flow: GameFlow, cfg: Mod169Config, ticket: Dictionary) -> Dictionary:
	if flow == null or flow.meta == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var p := look(flow, cfg)
	if String((p.get("ticket", {}) as Dictionary).get("stamp", "")) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": p}
	if String(p["why"]) != "":
		return {"ok": false, "why": p["why"]}
	var m := flow.meta
	var funds := m.funds
	var pages := m.warehouse.page_count() if m.warehouse != null else 0
	var box := {"actions": 0}
	var on_action := func(id: StringName) -> void:
		if id == GameFlow.ACTION_STORE:
			box["actions"] = int(box["actions"]) + 1
	flow.tutorial_action.connect(on_action)
	var file_before := FileAccess.get_file_as_bytes(flow.meta_path) if FileAccess.file_exists(flow.meta_path) else PackedByteArray()
	var got: Dictionary = with_split(m, cfg.split, func() -> Dictionary: return flow.store_all())
	flow.tutorial_action.disconnect(on_action)
	var bad: Array = []
	var rows: Array = []
	var moved := 0
	for r in p["rows"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		var to := where(m, int(r["uid"]))
		row["got"] = to
		if to != String(r["to"]):
			bad.append({"field": "to", "uid": r["uid"], "want": r["to"], "got": to})
		if to != TO_BOARD and to != "":
			moved += 1
		rows.append(row)
	for row in rows:
		if String(row["got"]) == TO_RACK and row.has("carried"):
			for u in row["carried"]:
				if where(m, int(u)) == TO_BOARD:
					bad.append({"field": "bag_left_cargo", "bag": row["uid"], "cargo": u})
	if moved != int(got.get("moved", -1)):
		bad.append({"field": "moved", "want": moved, "got": got.get("moved", -1)})
	if int(box["actions"]) != (1 if moved > 0 else 0):
		bad.append({"field": "action", "got": box["actions"]})
	if m.funds != funds:
		bad.append({"field": "funds"})
	if m.warehouse != null and m.warehouse.page_count() != pages:
		bad.append({"field": "pages"})
	var file_after := FileAccess.get_file_as_bytes(flow.meta_path) if FileAccess.file_exists(flow.meta_path) else PackedByteArray()
	var saved := flow.writable() and FileAccess.file_exists(flow.meta_path) and (moved == 0 or file_after != file_before)
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "rows": rows, "moved": moved, "left": got.get("left", 0),
		"stuck_names": got.get("stuck_names", []), "action": int(box["actions"]) > 0, "saved": saved, "split": cfg.split}
	if not saved and bad.is_empty():
		res["why"] = WRITE_FAILED
	if not bad.is_empty():
		res["check"] = bad
	return res
