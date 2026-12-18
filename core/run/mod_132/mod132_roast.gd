## MOD-132：局内篝火烤肉的预览与确认（候选，不改宿主）。
##
## 原 [Roast]：站在休息点（篝火）上、本趟 run.roast 开着，棋盘上的生肉可【烤】一件或【全部烤】：
## 拿掉生肉 → 新建一件烤肉（只看稀有度）→ 先放原位，放不下找空位，再放不下落到地上。产物定义缺了 = 这件不烤、生肉留着。
## 这里在外面加两样：
## - 只读预览 [method look]：列明当前篝火、每件原物（UID、定义、位置）、可烤与跳过（及原因）、产物与预计落点。
##   落点在棋盘副本上按原顺序预演，产物用预览实例（[method ItemInstance.create_preview]），不分配真实 UID。附凭据。
## - 确认 [method roast]：按实际背包复核凭据（篝火、目标 UID 与定义、整盘摆放、地面），变了 = stale 交回新预览；
##   地面收不下（会吞掉产物）= 拒绝，一件不烤。复核通过才调原 roast_on_board / roast_all_on_board 一次，
##   然后对照前后棋盘与地面，逐件核原物与产物的唯一去向。
## 只处理局内篝火：不碰营地食材仓（[method Roast.roast_pantry]），也不碰进食。
class_name Mod132Roast
extends RefCounted

const MODE_ONE := "one"
const MODE_ALL := "all"

const WHY_OFF := "off"                 # 本趟 run.roast 关
const WHY_NOT_AT_FIRE := "not_at_fire"
const WHY_OVER := "over"
const WHY_NO_BOARD := "no_board"
const WHY_NOT_RAW := "not_raw"
const WHY_NOT_ON_BOARD := "not_on_board"
const WHY_NO_PRODUCT := "no_product"   # 产物定义缺了：原规则不烤、生肉留着
const WHY_NOTHING := "nothing"
const WHY_GROUND_FULL := "ground_full" # 地面收不下：原规则会吞产物，这里整单拒绝
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

const LAND_ORIGIN := "origin"
const LAND_ELSEWHERE := "elsewhere"
const LAND_GROUND := "ground"
const LAND_LOST := "lost"


## 能不能烤：空串 = 能，否则原因
static func status(run: RunState) -> String:
	if run == null or run.board == null:
		return WHY_NO_BOARD
	if run.is_over():
		return WHY_OVER
	if not Roast.enabled(run):
		return WHY_OFF
	if not Roast.at_fire(run):
		return WHY_NOT_AT_FIRE
	return ""


## 当前篝火（点号）；不在篝火边 = -1
static func fire_of(run: RunState) -> int:
	if run == null or run.is_over():
		return -1
	var node := run.current_node()
	if node == null or NodeEvents.effective_type(node) != &"rest":
		return -1
	return int(run.travel.current_id)


## 只读预览。[param uids] 空 = 全部烤（原 roast_all_on_board 的顺序）；一个 = 单件烤。
static func look(run: RunState, uids: Array = []) -> Dictionary:
	var mode := MODE_ALL if uids.is_empty() else MODE_ONE
	var out := {"mode": mode, "why": status(run), "fire": fire_of(run), "rows": [], "skipped": [], "roast": 0}
	if run == null or run.board == null:
		out["ticket"] = {}
		return out
	if mode == MODE_ONE and uids.size() != 1:
		out["why"] = WHY_BAD
		out["ticket"] = {}
		return out
	var want: Array = []
	for u in uids:
		want.append(int(u))
	# 目标：按真实棋盘 items() 的顺序（原规则就按这个顺序烤）
	var targets: Array = []
	for it in run.board.items():
		var inst := it as ItemInstance
		if mode == MODE_ONE and not want.has(inst.uid):
			continue
		if not Roast.is_raw_meat(inst.def):
			if mode == MODE_ONE:
				(out["skipped"] as Array).append(_raw_row(inst, WHY_NOT_RAW))
			continue
		targets.append(inst)
	if mode == MODE_ONE and targets.is_empty() and (out["skipped"] as Array).is_empty():
		(out["skipped"] as Array).append({"uid": int(want[0]), "why": WHY_NOT_ON_BOARD})
	# 棋盘副本 + 地面余量上预演落点
	var copy := GridInventory.from_dict(run.board.to_dict(), run.items)
	var ground_left := -1 if run.storage == null or run.storage.capacity <= 0 else maxi(0, run.storage.capacity - run.storage.item_count())
	var n := 0
	var lost := false
	for inst in targets:
		var out_id := Roast.roast_id(inst.def)
		var out_def := run.items.get_def(out_id) if run.items != null else null
		if out_def == null:
			(out["skipped"] as Array).append(_raw_row(inst, WHY_NO_PRODUCT, out_id))
			continue
		n += 1
		copy.remove(inst.uid)
		var p := ItemInstance.create_preview(out_def, 0, n)
		var row := _raw_row(inst, "", out_id)
		if copy.place(p, inst.origin):
			row["land"] = LAND_ORIGIN
			row["at"] = [p.origin.x, p.origin.y]
			row["at_rot"] = p.rotation
		elif copy.try_add(p, true):
			row["land"] = LAND_ELSEWHERE
			row["at"] = [p.origin.x, p.origin.y]
			row["at_rot"] = p.rotation
		elif ground_left != 0:
			row["land"] = LAND_GROUND
			if ground_left > 0:
				ground_left -= 1
		else:
			row["land"] = LAND_LOST
			lost = true
		(out["rows"] as Array).append(row)
	out["roast"] = (out["rows"] as Array).size()
	if String(out["why"]) == "":
		if lost:
			out["why"] = WHY_GROUND_FULL
		elif (out["rows"] as Array).is_empty():
			out["why"] = WHY_NOTHING
	out["ticket"] = _ticket(run, out)
	return out


## 确认：凭据复核后调原规则一次，核每件去向。返回 {ok, why, mode, fire, done: [{uid, def, product_uid, product, land}], ...}
static func roast(run: RunState, ticket: Dictionary) -> Dictionary:
	if run == null or not (ticket.get("mode", null) is String) or not (ticket.get("uids", null) is Array):
		return {"ok": false, "why": WHY_BAD}
	var mode := String(ticket["mode"])
	if mode != MODE_ONE and mode != MODE_ALL:
		return {"ok": false, "why": WHY_BAD}
	var ask: Array = [] if mode == MODE_ALL else [int(ticket.get("ask", -1))]
	var now := look(run, ask)
	var now_ticket: Dictionary = now["ticket"]
	if String(now_ticket.get("stamp", "")) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": WHY_STALE, "look": now}
	if String(now["why"]) != "":
		return {"ok": false, "why": String(now["why"]), "look": now}
	# 前状态
	var board_before := {}
	for it in run.board.items():
		board_before[(it as ItemInstance).uid] = true
	var ground_before := {}
	for it in run.storage.items():
		ground_before[(it as ItemInstance).uid] = true
	# 原规则，一次
	var got := 0
	if mode == MODE_ONE:
		var inst := run.board.get_item(int(ask[0]))
		got = 1 if Roast.roast_on_board(run, inst) != null else 0
	else:
		got = Roast.roast_all_on_board(run)
	# 后状态：新出现的 UID（棋盘 / 地面），按 UID 升序 = 创建顺序
	var fresh: Array = []
	for it in run.board.items():
		var inst := it as ItemInstance
		if not board_before.has(inst.uid):
			fresh.append({"uid": inst.uid, "def": String(inst.def.id), "where": "board", "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	for it in run.storage.items():
		var inst := it as ItemInstance
		if not ground_before.has(inst.uid) and not board_before.has(inst.uid):
			fresh.append({"uid": inst.uid, "def": String(inst.def.id), "where": "ground"})
	fresh.sort_custom(func(a, b): return int(a["uid"]) < int(b["uid"]))
	var rows: Array = now["rows"]
	var done: Array = []
	var bad: Array = []
	if got != rows.size() or fresh.size() != rows.size():
		bad.append("count %d/%d/%d" % [got, fresh.size(), rows.size()])
	for i in mini(rows.size(), fresh.size()):
		var r: Dictionary = rows[i]
		var f: Dictionary = fresh[i]
		var land := LAND_GROUND
		if String(f["where"]) == "board":
			land = LAND_ORIGIN if (f["at"] as Array) == (r["origin"] as Array) and int(f["rot"]) == 0 else LAND_ELSEWHERE
		var rec := {"uid": int(r["uid"]), "def": String(r["def"]), "product_uid": int(f["uid"]), "product": String(f["def"]), "land": land}
		if f.has("at"):
			rec["at"] = f["at"]
		done.append(rec)
		if String(f["def"]) != String(r["product"]):
			bad.append("product %d" % int(r["uid"]))
		if land != String(r["land"]) or (land != LAND_GROUND and (f["at"] as Array) != (r["at"] as Array)):
			bad.append("land %d" % int(r["uid"]))
		if run.board.get_item(int(r["uid"])) != null or run.storage.get_item(int(r["uid"])) != null:
			bad.append("raw left %d" % int(r["uid"]))
	# 跳过的（缺产物）必须原样还在
	for s in now["skipped"]:
		var sd: Dictionary = s
		if String(sd.get("why", "")) == WHY_NO_PRODUCT and run.board.get_item(int(sd["uid"])) == null:
			bad.append("skipped gone %d" % int(sd["uid"]))
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "mode": mode, "fire": int(now["fire"]),
		"done": done, "skipped": (now["skipped"] as Array).duplicate(true)}
	if not bad.is_empty():
		res["check"] = bad
	return res


static func _raw_row(inst: ItemInstance, why: String, product: StringName = &"") -> Dictionary:
	var r := {"uid": inst.uid, "def": String(inst.def.id), "origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation}
	if why != "":
		r["why"] = why
	if product != &"":
		r["product"] = String(product)
	return r


## 凭据：模式、单件目标、篝火、本趟开关、整盘摆放（UID / 定义 / 位置 / 朝向）、地面件数与容量
static func _ticket(run: RunState, look_out: Dictionary) -> Dictionary:
	var lay: Array = []
	for it in run.board.items():
		var inst := it as ItemInstance
		lay.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	lay.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var ground := [run.storage.item_count(), run.storage.capacity] if run.storage != null else [-1, -1]
	var uids: Array = []
	for r in look_out["rows"]:
		uids.append(int((r as Dictionary)["uid"]))
	var ask := -1
	if String(look_out["mode"]) == MODE_ONE:
		if not uids.is_empty():
			ask = int(uids[0])
		elif not (look_out["skipped"] as Array).is_empty():
			ask = int(((look_out["skipped"] as Array)[0] as Dictionary)["uid"])
	var key := [look_out["mode"], ask, look_out["fire"], Roast.enabled(run), run.is_over(), lay, ground, uids]
	return {"mode": look_out["mode"], "ask": ask, "uids": uids, "fire": look_out["fire"], "stamp": str(hash(JSON.stringify(key)))}
