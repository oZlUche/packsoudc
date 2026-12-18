## MOD-169：返营一键入库与食材分流（候选层）。原入口 = GameFlow.store_all（内调 MetaState.store_all，搬到了才记「入库」教学动作，然后存局外档）。
##
## - [method store_on]：带分流参数的同一套搬法（原 MetaState.store_all 的顺序与判断原样照抄，只把「食堂开着」换成「食堂开着且分流开」）——
##   正式接入时给原 store_all 加这个参数即可；本层不临时摘食堂授予
## - [method look]：只读 —— 在局外档副本上走 [method store_on]，得每个 UID 的去向（warehouse / canteen / rack / board）与卡住原因；附凭据。
##   只读档位（更新版本的存档）在这里就预拒（read_only），不进提交
## - [method confirm]：凭据复核 → 副本上暂存搬动与教学事实 → 先把副本写盘，写成了才在真局外档上照同一顺序搬、记教学动作并通知；
##   写不成 = write_failed，真局外档一格不动（板上位置、朝向、仓库照旧）；零搬入不写盘、不记动作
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
const WHY_READ_ONLY := "read_only"     # 只读档位：看的时候就预拒，不进提交

const CANTEEN_GRANT := "canteen"


static func _copy(flow: GameFlow) -> MetaState:
	var counter := ItemInstance._next_uid
	var m := MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta.rules, flow.tech_defs)
	ItemInstance._next_uid = counter
	return m


## 原 MetaState.store_all 的同一套搬法，多一个分流参数（split = false 或坏值：食材按主仓规则；包上的货没卸完包留板）
static func store_on(meta: MetaState, split: bool) -> Dictionary:
	var out := {"moved": 0, "left": 0, "stuck": "", "stuck_names": [] as Array[String]}
	if meta.board == null:
		return out
	var board := meta.board
	var order: Array = board.items()
	order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.def.is_bag != b.def.is_bag:
			return b.def.is_bag
		return a.origin.y < b.origin.y if a.origin.y != b.origin.y else a.origin.x < b.origin.x)
	var to_canteen := split and meta.canteen_open()
	for inst in order:
		var item := inst as ItemInstance
		if BagRack.holds(item.def):
			if board.is_bag_with_contents(item.uid):
				continue
			board.remove(item.uid)
			meta.rack.insert(item)
			out["moved"] = int(out["moved"]) + 1
		elif to_canteen and Canteen.is_ingredient(item.def) and InventoryService.transfer_auto(board, item.uid, meta.canteen.store):
			out["moved"] = int(out["moved"]) + 1
		elif InventoryService.transfer_auto(board, item.uid, meta.warehouse):
			out["moved"] = int(out["moved"]) + 1
		else:
			var name := Names.of_item(item)
			if String(out["stuck"]) == "":
				out["stuck"] = name
			if not (out["stuck_names"] as Array).has(name):
				(out["stuck_names"] as Array).append(name)
	out["left"] = board.item_count()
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
		m.rack.counts() if m.rack != null else {}, m.canteen_open(), cfg.split, m.funds, flow.meta_path, flow.writable(), m.get_instance_id()])))}


static func look(flow: GameFlow, cfg: Mod169Config) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"why": WHY_BAD, "rows": []}
	if flow.meta.board == null or flow.meta.board.item_count() == 0:
		return {"why": WHY_NO_BOARD, "rows": [], "ticket": _stamp(flow, cfg)}
	var copy := _copy(flow)
	var rows := _rows(copy)
	var got := store_on(copy, cfg.split)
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
		"invalid": cfg.invalid.duplicate(), "ticket": _stamp(flow, cfg), "read_only": not flow.writable()}


static func _snapshot(m: MetaState) -> String:
	var wh: Array = []
	if m.warehouse != null:
		for p in m.warehouse.pages:
			wh.append(_layout(p))
	return JSON.stringify([_layout(m.board), wh, _layout(m.canteen.store if m.canteen != null else null), m.rack.counts() if m.rack != null else {},
		m.funds, m.coach_done])


static func confirm(flow: GameFlow, cfg: Mod169Config, ticket: Dictionary) -> Dictionary:
	if flow == null or flow.meta == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var p := look(flow, cfg)
	if String((p.get("ticket", {}) as Dictionary).get("stamp", "")) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": p}
	if String(p["why"]) != "":
		return {"ok": false, "why": p["why"]}
	if bool(p["read_only"]):
		return {"ok": false, "why": WHY_READ_ONLY, "saved": false, "moved": 0, "action": false}     # 只读预拒：不暂存、不写、不搬
	var m := flow.meta
	var before := _snapshot(m)
	# 1 暂存：副本上照同一顺序搬，教学事实也记在副本上
	var staged := _copy(flow)
	var sgot := store_on(staged, cfg.split)
	var moved := int(sgot["moved"])
	if moved == 0:
		return {"ok": true, "why": "", "rows": p["rows"], "moved": 0, "left": sgot["left"], "stuck_names": sgot["stuck_names"], "action": false,
			"saved": false, "wrote": false, "split": cfg.split}     # 零搬入：不写盘、不记动作
	if not staged.coach_done.has(String(GameFlow.ACTION_STORE)):
		staged.coach_done.append(String(GameFlow.ACTION_STORE))
	# 2 先写：写的是暂存副本（= 搬完、记了教学之后的局外档）
	var err := MetaSave.write(staged, flow.meta_path)
	if err != OK:
		return {"ok": false, "why": WRITE_FAILED, "saved": false, "moved": 0, "action": false, "error": err, "untouched": _snapshot(m) == before,
			"split": cfg.split}
	# 3 写成了才在真局外档上照办、记教学动作并通知
	var funds := m.funds
	var pages := m.warehouse.page_count() if m.warehouse != null else 0
	var box := {"actions": 0}
	var on_action := func(id: StringName) -> void:
		if id == GameFlow.ACTION_STORE:
			box["actions"] = int(box["actions"]) + 1
	flow.tutorial_action.connect(on_action)
	var got := store_on(m, cfg.split)
	flow.note_action(GameFlow.ACTION_STORE)
	flow.tutorial_action.disconnect(on_action)
	m.changed.emit()
	var bad: Array = []
	var rows: Array = []
	for r in p["rows"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		var to := where(m, int(r["uid"]))
		row["got"] = to
		if to != String(r["to"]):
			bad.append({"field": "to", "uid": r["uid"], "want": r["to"], "got": to})
		rows.append(row)
	for row in rows:
		if String(row["got"]) == TO_RACK and row.has("carried"):
			for u in row["carried"]:
				if where(m, int(u)) == TO_BOARD:
					bad.append({"field": "bag_left_cargo", "bag": row["uid"], "cargo": u})
	if int(got["moved"]) != moved:
		bad.append({"field": "moved", "want": moved, "got": got["moved"]})
	if _snapshot(m) != _snapshot(staged):
		bad.append({"field": "staged_vs_live"})
	if int(box["actions"]) != 1:
		bad.append({"field": "action", "got": box["actions"]})
	if m.funds != funds:
		bad.append({"field": "funds"})
	if m.warehouse != null and m.warehouse.page_count() != pages:
		bad.append({"field": "pages"})
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "rows": rows, "moved": moved, "left": got.get("left", 0),
		"stuck_names": got.get("stuck_names", []), "action": int(box["actions"]) > 0, "saved": true, "wrote": true, "split": cfg.split}
	if not bad.is_empty():
		res["check"] = bad
	return res
