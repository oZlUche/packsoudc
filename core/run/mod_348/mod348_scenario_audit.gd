## MOD-348：参考配装的合法性和预算超限。对照 [method ScenarioCheck.budget_of] / [method ScenarioCheck.problems] /
## [method ScenarioCheck.blocking] / [method ScenarioCheck.check_all]：
## 原 problems 有认不得的件就不再摆；摆的时候碰到第一件放不下就停，只报一条 illegal_layout，看不出是哪一件、为什么。
## 这里按给的物品库在一块新棋盘上逐件重摆（不停在第一件），记每件放没放上、为什么；核心件逐种记缺几件；
## 预算另记包的格、内容物落在包上的格、没摆上的件；问题列全，再标出原 problems 有没有、在 allow_dropped 下挡不挡、放过原因。
## 不调整预算，不改原木桩（全在副本上算）。正式宿主、界面、双语归一线。
class_name Mod348ScenarioAudit
extends RefCounted

## 逐件摆放结果
const PUT_OK := "ok"
const PUT_UNKNOWN := "unknown"          # 认不得
const PUT_BAD_ENTRY := "bad_entry"      # 条目不是字典 / 落点缺
const PUT_OUT := "out_of_board"         # 有格出了棋盘
const PUT_OVERLAP := "overlap"          # 压在已摆的件（包压包、件压件）上
const PUT_NO_BAG := "no_bag"            # 要包的棋盘：有格不在包上
const PUT_REFUSED := "refused"          # 其他（包不收这类、地形等）

## 放过原因
const WAIVE_DROPPED := "dropped"            # 生成器丢的件本身
const WAIVE_DROPPED_CORE := "dropped_core"  # 丢的那件连带的「核心件没放」


## 按 [param items] 逐件重摆。返回 [code]{shape_ok, rows: [{i, raw, id, put, cells, bag, on_bag}], board}[/code]；
## [code]board[/code] = 摆好的 GridInventory（只摆上了的件），[code]shape_ok[/code] = 有 layout 和 board_size
static func rebuild(dummy: Dictionary, items: ItemDatabase) -> Dictionary:
	var keep_uid := ItemInstance._next_uid
	var out := {"shape_ok": false, "rows": [], "board": null}
	var layout: Variant = dummy.get("layout")
	var size_raw: Variant = dummy.get("board_size")
	if not (layout is Array) or not (size_raw is Array) or (size_raw as Array).size() < 2:
		return out
	out["shape_ok"] = true
	var board := GridInventory.new(Vector2i(int(size_raw[0]), int(size_raw[1])), RunState.BOARD_ID, bool(dummy.get("requires_bag", true)))
	out["board"] = board
	var rows: Array = []
	var placed: Array = []
	board.begin_batch()
	var i := 0
	for e in layout:
		var row := {"i": i, "raw": "", "id": "", "put": PUT_BAD_ENTRY, "cells": 0, "bag": false, "on_bag": 0}
		i += 1
		rows.append(row)
		if not (e is Dictionary):
			continue
		var ent := e as Dictionary
		row["raw"] = String(ent.get("id", ""))
		var d := items.get_def(IdAliases.item(StringName(String(row["raw"]))))
		if d == null:
			row["put"] = PUT_UNKNOWN
			continue
		row["id"] = String(d.id)
		row["cells"] = d.cell_count()
		row["bag"] = d.is_bag
		var at: Variant = ent.get("origin", [0, 0])
		if not (at is Array) or (at as Array).size() < 2:
			continue
		var origin := Vector2i(int(at[0]), int(at[1]))
		var rot := int(ent.get("rot", 0))
		var inst := ItemInstance.create(d, 0)
		if ent.get("state", null) is Dictionary:
			inst.state = (ent["state"] as Dictionary).duplicate(true)
		if board.place(inst, origin, rot):
			row["put"] = PUT_OK
			placed.append([row, inst])
		else:
			row["put"] = _why(board, d, origin, rot)
	board.end_batch()
	# 内容物落在包上的格（包上的件按格数算；随身之物自带底板，不算在包上）
	for pair in placed:
		var row: Dictionary = pair[0]
		var inst: ItemInstance = pair[1]
		if bool(row["bag"]):
			continue
		var n := 0
		for c in inst.def.cells_rotated(inst.rotation):
			if board.bag_at(inst.origin + c) != GridInventory.EMPTY_UID:
				n += 1
		row["on_bag"] = n
	out["rows"] = rows
	ItemInstance._next_uid = keep_uid
	return out


## 放不下的原因：出界 → 压着别的 → 没在包上 → 其他
static func _why(board: GridInventory, d: ItemDef, origin: Vector2i, rot: int) -> String:
	var cells := d.cells_rotated(rot)
	for c in cells:
		if not board.in_bounds(origin + c):
			return PUT_OUT
	for c in cells:
		var p := origin + c
		if d.is_bag and board.bag_at(p) != GridInventory.EMPTY_UID:
			return PUT_OVERLAP
		if not d.is_bag and board.cell_uid(p) != GridInventory.EMPTY_UID:
			return PUT_OVERLAP
	if not d.is_bag and board.requires_bag:
		for c in cells:
			if not board.is_covered(origin + c):
				return PUT_NO_BAG
	return PUT_REFUSED


## 核心件：写了 core 按 core，没写按 picked；逐种 {id, want, placed, listed, short}，按声明里第一次出现的顺序（同原）。[param rows] = [method rebuild] 的行
static func core_gap(dummy: Dictionary, rows: Array) -> Array:
	var want := {}
	for raw in dummy.get("core", dummy.get("picked", [])):
		var id := String(IdAliases.item(StringName(String(raw))))
		want[id] = int(want.get(id, 0)) + 1
	var have := {}
	for r in rows:
		if String((r as Dictionary)["put"]) == PUT_OK:
			have[r["id"]] = int(have.get(r["id"], 0)) + 1
	var have_listed := {}
	for r in rows:
		if String((r as Dictionary)["id"]) != "":
			have_listed[r["id"]] = int(have_listed.get(r["id"], 0)) + 1
	var out: Array = []
	for id in want:
		var w := int(want[id])
		var p := int(have.get(id, 0))
		out.append({"id": id, "want": w, "placed": p, "listed": int(have_listed.get(id, 0)), "short": maxi(0, w - p)})
	return out


## 预算：原 budget_of 的七项（照原口径：认得的件就算，不看摆没摆上）+ 拆开的读数：
## bag_cells（包的格）、on_bag（内容物落在包上的格）、unknown（认不得的条目）、unplaced（认得但没摆上的条目）、
## placed_cells / placed_weight / placed_value（只算摆上了的非包件）、[code]same[/code] = 七项与原 budget_of 一致
static func budget(dummy: Dictionary, items: ItemDatabase, built: Dictionary = {}) -> Dictionary:
	if built.is_empty():
		built = rebuild(dummy, items)
	var out := {"items": 0, "bags": 0, "cells": 0, "board_cells": 0, "weight": 0, "value": 0,
		"dropped": (dummy.get("left", []) as Array).size() if dummy.get("left", []) is Array else 0,
		"bag_cells": 0, "on_bag": 0, "unknown": 0, "unplaced": 0, "placed_cells": 0, "placed_weight": 0, "placed_value": 0}
	var size: Variant = dummy.get("board_size")
	if size is Array and (size as Array).size() >= 2:
		out["board_cells"] = int(size[0]) * int(size[1])
	for r in built["rows"]:
		var row: Dictionary = r
		if String(row["put"]) == PUT_UNKNOWN:
			out["unknown"] = int(out["unknown"]) + 1
			continue
		if String(row["id"]) == "":
			continue
		var d := items.get_def(StringName(String(row["id"])))
		var ok := String(row["put"]) == PUT_OK
		if not ok:
			out["unplaced"] = int(out["unplaced"]) + 1
		if d.is_bag:
			out["bags"] = int(out["bags"]) + 1
			if ok:
				out["bag_cells"] = int(out["bag_cells"]) + d.cell_count()
			continue
		out["items"] = int(out["items"]) + 1
		out["cells"] = int(out["cells"]) + d.cell_count()
		out["weight"] = int(out["weight"]) + d.weight
		out["value"] = int(out["value"]) + d.value
		if ok:
			out["placed_cells"] = int(out["placed_cells"]) + d.cell_count()
			out["placed_weight"] = int(out["placed_weight"]) + d.weight
			out["placed_value"] = int(out["placed_value"]) + d.value
			out["on_bag"] = int(out["on_bag"]) + int(row["on_bag"])
	var orig := ScenarioCheck.budget_of(dummy, items)
	var same := true
	for k in orig:
		if int(orig[k]) != int(out[k]):
			same = false
	out["same"] = same
	return out


## 完整问题表：每条 {code, detail, text, entry, in_original}；[code]text[/code] 用原「原因:细节」写法（摆放类逐件另起一条，
## detail = 「第 i 件 id:原因」）；[code]in_original[/code] = 原 problems 里有同一行。返回 {rows, original, extra, missing}：
## extra = 本表有、原表没有的 text；missing = 原表有、本表没有的 text（应为空）
static func problems(dummy: Dictionary, items: ItemDatabase, weight_capacity: int = 0, built: Dictionary = {}) -> Dictionary:
	var keep_uid := ItemInstance._next_uid
	if built.is_empty():
		built = rebuild(dummy, items)
	var rows: Array = []
	if not bool(built["shape_ok"]):
		rows.append({"code": ScenarioCheck.ILLEGAL, "detail": "no_layout", "text": ScenarioCheck.ILLEGAL, "entry": -1})
	var count := {}
	for r in built["rows"]:
		var row: Dictionary = r
		var put := String(row["put"])
		if put == PUT_UNKNOWN:
			rows.append({"code": ScenarioCheck.UNKNOWN, "detail": row["raw"], "text": "%s:%s" % [ScenarioCheck.UNKNOWN, row["raw"]], "entry": row["i"]})
			continue
		if put == PUT_BAD_ENTRY:
			rows.append({"code": ScenarioCheck.ILLEGAL, "detail": "%d %s:%s" % [int(row["i"]), row["raw"], put], "text": ScenarioCheck.ILLEGAL, "entry": row["i"]})
			continue
		var id := String(row["id"])
		count[id] = int(count.get(id, 0)) + 1
		var d := items.get_def(StringName(id))
		if d.is_unique() and int(count[id]) == 2:
			rows.append({"code": ScenarioCheck.UNIQUE_REPEAT, "detail": id, "text": "%s:%s" % [ScenarioCheck.UNIQUE_REPEAT, id], "entry": row["i"]})
		if put != PUT_OK:
			rows.append({"code": ScenarioCheck.ILLEGAL, "detail": "%d %s:%s" % [int(row["i"]), id, put], "text": ScenarioCheck.ILLEGAL, "entry": row["i"]})
	for g in core_gap(dummy, built["rows"]):
		if int(g["short"]) > 0:
			rows.append({"code": ScenarioCheck.CORE_MISSING, "detail": "%s %d/%d" % [g["id"], int(g["placed"]), int(g["want"])],
				"text": "%s:%s" % [ScenarioCheck.CORE_MISSING, g["id"]], "entry": -1})
	for raw in dummy.get("left", []):
		rows.append({"code": ScenarioCheck.DROPPED, "detail": String(raw), "text": "%s:%s" % [ScenarioCheck.DROPPED, raw], "entry": -1})
	var b := budget(dummy, items, built)
	var cap: Dictionary = dummy.get("budget", {}) if dummy.get("budget") is Dictionary else {}
	for key in cap:
		if b.has(key) and int(b[key]) > int(cap[key]):
			rows.append({"code": ScenarioCheck.OVER_BUDGET, "detail": "%s %d/%d" % [key, int(b[key]), int(cap[key])], "text": "%s:%s" % [ScenarioCheck.OVER_BUDGET, key], "entry": -1})
	if weight_capacity > 0 and int(b["weight"]) > weight_capacity:
		var t := "%s:%d/%d" % [ScenarioCheck.OVERWEIGHT, int(b["weight"]), weight_capacity]
		rows.append({"code": ScenarioCheck.OVERWEIGHT, "detail": t.substr(ScenarioCheck.OVERWEIGHT.length() + 1), "text": t, "entry": -1})
	var orig := ScenarioCheck.problems(dummy, items, weight_capacity)
	var mine := {}
	for r in rows:
		mine[r["text"]] = true
		r["in_original"] = orig.has(String(r["text"]))
	var extra: Array = []
	for r in rows:
		if not r["in_original"] and not extra.has(r["text"]):
			extra.append(r["text"])
	var missing: Array = []
	for p in orig:
		if not mine.has(p):
			missing.append(p)
	ItemInstance._next_uid = keep_uid     # 原 problems 摆放时会领编号
	return {"rows": rows, "original": orig, "extra": extra, "missing": missing}


## 挡不挡：在 [method problems] 的行上标 [code]blocks[/code] 与 [code]waived[/code]（"" / dropped / dropped_core），
## 规则照原 blocking；返回 {rows, blocking: [text…]（去重，顺序同原 blocking）, original: 原 blocking, same}
static func blocking(probs: Dictionary, allow_dropped: bool) -> Dictionary:
	var dropped := {}
	if allow_dropped:
		for r in probs["rows"]:
			if String(r["code"]) == ScenarioCheck.DROPPED:
				dropped[String(IdAliases.item(StringName(String(r["detail"]))))] = true
	var rows: Array = []
	var hard: Array[String] = []
	for r in probs["rows"]:
		var row: Dictionary = (r as Dictionary).duplicate()
		row["waived"] = ""
		if allow_dropped and String(row["code"]) == ScenarioCheck.DROPPED:
			row["waived"] = WAIVE_DROPPED
		elif allow_dropped and String(row["code"]) == ScenarioCheck.CORE_MISSING and dropped.has(String(row["text"]).substr(ScenarioCheck.CORE_MISSING.length() + 1)):
			row["waived"] = WAIVE_DROPPED_CORE
		row["blocks"] = String(row["waived"]) == ""
		rows.append(row)
		if bool(row["blocks"]) and (String(row["code"]) != ScenarioCheck.ILLEGAL or not hard.has(ScenarioCheck.ILLEGAL)):
			hard.append(String(row["text"]))
	var orig_in: Array[String] = []
	orig_in.assign(probs["original"])
	var orig := ScenarioCheck.blocking(orig_in, allow_dropped)
	return {"rows": rows, "blocking": hard, "original": orig, "same": orig.is_empty() == hard.is_empty()}


## 一整份木桩表：{rows: {key → {problems, blocking, budget, core}}, legal（原口径：没有任何问题）, blocked（挡住的份数）,
## passed（allow_dropped 下不挡的份数）, waived（有问题但全被放过的份数）, original: 原 check_all 的 legal/illegal, unchanged}
## [code]unchanged[/code] = 算完后木桩表与传入时逐字一致
static func batch(dummies: Dictionary, items: ItemDatabase, weight_capacity: int = 0, allow_dropped: bool = false) -> Dictionary:
	var before := JSON.stringify(dummies, "", true)
	var keep_uid := ItemInstance._next_uid
	var rows := {}
	var legal := 0
	var blocked := 0
	var waived := 0
	var keys: Array = dummies.keys()
	keys.sort()
	for k in keys:
		var d: Dictionary = (dummies[k] as Dictionary).duplicate(true)
		var built := rebuild(d, items)
		var p := problems(d, items, weight_capacity, built)
		var bl := blocking(p, allow_dropped)
		if (p["rows"] as Array).is_empty():
			legal += 1
		elif (bl["blocking"] as Array).is_empty():
			waived += 1
		else:
			blocked += 1
		rows[k] = {"problems": p, "blocking": bl, "budget": budget(d, items, built), "core": core_gap(d, built["rows"])}
	var orig := ScenarioCheck.check_all(dummies, items, weight_capacity)
	ItemInstance._next_uid = keep_uid
	return {"rows": rows, "legal": legal, "blocked": blocked, "passed": keys.size() - blocked, "waived": waived,
		"original": {"legal": orig["legal"], "illegal": orig["illegal"]}, "unchanged": JSON.stringify(dummies, "", true) == before}
