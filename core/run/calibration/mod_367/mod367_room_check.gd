## MOD-367：留白词条与孤王行囊的空格条件 —— 不调 [BuildLayers]，只从占格（每件的 origin + 旋转后的格）重建：
## 每个包的格、谁整件在里面、谁跨在上面、还空几格、谁是有效参战件，算出留白该不该生效、孤王该给谁加多少；
## 再拆正式编译（[BattleCompiler.compile]）的实际加成对照：留白那份 = 全量 − 去掉留白词条再编一次，孤王那份 = 全量 − 把这个包换成不带孤王的副本再编一次。
## 两次「去掉」都在原物上临时改、编完立刻还原，棋盘和实例不留痕。另给移走再放回前后各拍一份快照，分「条件休眠 / 每格累加 / 原词条丢失」。
class_name Mod367RoomCheck
extends RefCounted

## 快照对比的结论
const SAME := "same"
const DORMANT := "dormant"        # 词条还在，条件不满足了（留白 / 孤王不生效）
const WOKE := "woke"              # 词条还在，条件又满足了
const PER_CELL := "per_cell"      # 孤王还生效，空格数变了，加成按格跟着变
const LOST := "lost"              # 原词条不在了（rolls 不同）
const GONE := "gone"              # 这件不在棋盘上


## 留白要几格空（词条规则 candidates.room.min_free）
static func min_free(r: Dictionary = ItemAffixes.rules()) -> int:
	return int(((r.get("candidates", {}) as Dictionary).get(String(ItemAffixes.ROOM), {}) as Dictionary).get("min_free", 2))


## 有效参战件：和编译第 1 步同口径（非包、没标不参战）；本卡不碰信仰休眠和食物，样例里不放
static func fighters(board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def != null and not board.acts_as_bag(inst.def) and not inst.is_benched():
			out.append(inst.uid)
	out.sort()
	return out


## 从占格重建：{bags: {bag_uid: {cells, inside: [uid], straddle: [uid], free}}, owner: {uid: bag_uid 或 -1}, occ: {格: uid}}
static func rebuild(board: GridInventory) -> Dictionary:
	var bag_cells := {}     # 格 -> bag uid
	var bags := {}
	var occ := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def == null:
			continue
		if board.acts_as_bag(inst.def):
			var cs: Array = []
			for local in inst.cells():
				cs.append(inst.origin + local)
				bag_cells[inst.origin + local] = inst.uid
			bags[inst.uid] = {"cells": cs, "inside": [], "straddle": [], "free": 0}
		else:
			for local in inst.cells():
				occ[inst.origin + local] = inst.uid
	var owner := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def == null or board.acts_as_bag(inst.def):
			continue
		var touched := {}
		var outside := false
		for local in inst.cells():
			var b: int = bag_cells.get(inst.origin + local, GridInventory.EMPTY_UID)
			if b == GridInventory.EMPTY_UID:
				outside = true
			else:
				touched[b] = true
		var whole := touched.size() == 1 and not outside
		owner[inst.uid] = int(touched.keys()[0]) if whole else GridInventory.EMPTY_UID
		for b in touched:
			if whole:
				(bags[b]["inside"] as Array).append(inst.uid)
			elif touched.size() > 1:
				(bags[b]["straddle"] as Array).append(inst.uid)
	for b in bags:
		var n := 0
		for c in bags[b]["cells"]:
			if not board.is_blocked(c) and not occ.has(c):
				n += 1
		bags[b]["free"] = n
		(bags[b]["inside"] as Array).sort()
		(bags[b]["straddle"] as Array).sort()
	return {"bags": bags, "owner": owner, "occ": occ}


## 这件身上留白词条的值合计（只算 value > 0 的）
static func room_value(inst: ItemInstance) -> int:
	var n := 0
	for raw in ItemAffixes.of(inst).get("rolls", []):
		if StringName(String((raw as Dictionary).get("id", ""))) == ItemAffixes.ROOM and int(raw.get("value", 0)) > 0:
			n += int(raw["value"])
	return n


## 有没有比例词条（比例按乘算叠在加算之上，这时留白那份不是正好 value，单独标出来不比）
static func has_pct(inst: ItemInstance) -> bool:
	for raw in ItemAffixes.of(inst).get("rolls", []):
		if StringName(String((raw as Dictionary).get("id", ""))) == ItemAffixes.PCT:
			return true
	return false


## 逐件预期（从重建算）：{uid: {stat, bag, free, room: {value, ok, expect}, solo: {bag, expect, why}}}
static func expected(board: GridInventory, rb: Dictionary, fight: Array[int], need: int = min_free()) -> Dictionary:
	var out := {}
	for uid in fight:
		var inst := board.get_item(uid)
		var stat := ItemAffixes.stat_of(inst.def)
		var b := int(rb["owner"].get(uid, GridInventory.EMPTY_UID))
		var free := int(rb["bags"][b]["free"]) if b != GridInventory.EMPTY_UID else 0
		var v := room_value(inst)
		var ok := ItemAffixes.STATS.has(stat) and v > 0 and b != GridInventory.EMPTY_UID and free >= need
		out[uid] = {"stat": stat, "bag": b, "free": free, "room": {"value": v, "ok": ok, "expect": v * StatMath.ONE if ok else 0},
			"solo": {"bag": GridInventory.EMPTY_UID, "expect": 0, "why": ""}}
	for b in rb["bags"]:
		var bag := board.get_item(int(b))
		if bag.def.bag_solo.is_empty():
			continue
		var row: Dictionary = rb["bags"][b]
		var touching: Array = (row["inside"] as Array) + (row["straddle"] as Array)
		var why := ""
		var who := -1
		if touching.size() != 1:
			why = "empty" if touching.is_empty() else "crowded"
		else:
			who = int(touching[0])
			var per := int(bag.def.bag_solo.get(String(ItemAffixes.stat_of(board.get_item(who).def)), 0))
			if not (row["inside"] as Array).has(who):
				why = "straddle"
			elif not fight.has(who):
				why = "benched"
			elif per <= 0:
				why = "no_stat"
			elif int(row["free"]) <= 0:
				why = "no_room"
			elif out.has(who):
				out[who]["solo"] = {"bag": int(b), "expect": per * int(row["free"]) * StatMath.ONE, "why": ""}
				continue
		for u in touching:     # 没生效：碰到这个包的每件都记原因（crowded 时不止一件）
			if out.has(int(u)) and int(out[int(u)]["solo"]["expect"]) == 0:
				out[int(u)]["solo"] = {"bag": int(b), "expect": 0, "why": why}
	return out


## 正式编译里这一件的这一项
static func _stat_of(board: GridInventory, uid: int, stat: StringName) -> int:
	var key: StringName = ItemAffixes.STATS.get(stat, &"")
	if key == &"":
		return 0
	var it := BattleCompiler.compile(board, CompileInput.new()).item_of(uid)
	return it.stats.total_of(key) if it != null else 0


## 拆出正式编译的实际加成：{uid: {total, room, solo}}（定点）
static func actual(board: GridInventory, fight: Array[int]) -> Dictionary:
	var out := {}
	for uid in fight:
		var inst := board.get_item(uid)
		var stat := ItemAffixes.stat_of(inst.def)
		var total := _stat_of(board, uid, stat)
		var room := 0
		if room_value(inst) > 0:
			var keep: Variant = inst.state.get(ItemAffixes.KEY)
			var stripped := (keep as Dictionary).duplicate(true)
			stripped["rolls"] = (stripped.get("rolls", []) as Array).filter(func(x): return StringName(String(x.get("id", ""))) != ItemAffixes.ROOM)
			inst.state[ItemAffixes.KEY] = stripped
			room = total - _stat_of(board, uid, stat)
			inst.state[ItemAffixes.KEY] = keep
		var solo := 0
		var b := board.bag_of(uid)
		var bag := board.get_item(b) if b != GridInventory.EMPTY_UID else null
		var straddled := _solo_straddled(board, uid)
		for bi in ([bag] if bag != null else []) + straddled:
			var bb := bi as ItemInstance
			if bb == null or bb.def.bag_solo.is_empty():
				continue
			var keep_def := bb.def
			var plain := keep_def.duplicate(false) as ItemDef
			plain.bag_solo = {}
			bb.def = plain
			solo += total - _stat_of(board, uid, stat)
			bb.def = keep_def
		out[uid] = {"stat": stat, "total": total, "room": room, "solo": solo}
	return out


static func _solo_straddled(board: GridInventory, uid: int) -> Array:
	var out: Array = []
	for b in board.bags_touching(uid):
		if b != board.bag_of(uid):
			out.append(board.get_item(b))
	return out


## 一次核对：重建和棋盘自己的包归属 / 空格对不对得上，预期和实际逐件对不对得上
## 返回 {rebuild, expected, actual, board_agree: [不一致描述], rows: [{uid, stat, room_expect, room_actual, solo_expect, solo_actual, ok, pct}]}
static func check(board: GridInventory) -> Dictionary:
	var fight := fighters(board)
	var rb := rebuild(board)
	var bad: Array = []
	for b in rb["bags"]:
		if int(rb["bags"][b]["free"]) != BuildLayers.free_cells(board, int(b)):
			bad.append("包 %d 空格 重建 %d / 棋盘 %d" % [b, rb["bags"][b]["free"], BuildLayers.free_cells(board, int(b))])
		if rb["bags"][b]["inside"] != Array(board.contents_of(int(b))):
			bad.append("包 %d 整件在里面的不同" % b)
		if rb["bags"][b]["straddle"] != Array(board.straddlers_of(int(b))):
			bad.append("包 %d 跨包件不同" % b)
	for uid in rb["owner"]:
		if int(rb["owner"][uid]) != board.bag_of(int(uid)):
			bad.append("件 %d 归属不同" % uid)
	var ex := expected(board, rb, fight)
	var ac := actual(board, fight)
	var rows: Array = []
	for uid in fight:
		var e: Dictionary = ex[uid]
		var a: Dictionary = ac[uid]
		var pct := has_pct(board.get_item(uid))
		var ok := int(e["solo"]["expect"]) == int(a["solo"]) and (pct or int(e["room"]["expect"]) == int(a["room"]))
		rows.append({"uid": uid, "id": String(board.get_item(uid).def.id), "stat": String(e["stat"]), "bag": e["bag"], "free": e["free"],
			"room_value": e["room"]["value"], "room_ok": e["room"]["ok"], "room_expect": e["room"]["expect"], "room_actual": a["room"],
			"solo_expect": e["solo"]["expect"], "solo_actual": a["solo"], "solo_why": e["solo"]["why"], "total": a["total"], "pct": pct, "ok": ok})
	return {"rebuild": rb, "board_bad": bad, "rows": rows, "ok": bad.is_empty() and rows.all(func(r): return bool(r["ok"]))}


## 快照：{items: {uid: {rolls, room_ok, room, free}}, bags: {bag_uid: {holder, free, amount}}}（只记带孤王的包），给移走再放回前后对比
static func snap(board: GridInventory) -> Dictionary:
	var c := check(board)
	var items := {}
	var bags := {}
	for r in c["rows"]:
		var inst := board.get_item(int(r["uid"]))
		items[r["uid"]] = {"rolls": JSON.stringify(ItemAffixes.of(inst).get("rolls", []), "", true), "room_ok": r["room_ok"],
			"room": r["room_actual"], "free": r["free"]}
		if int(r["solo_actual"]) > 0:
			var b := board.bag_of(int(r["uid"]))
			bags[b] = {"holder": r["uid"], "free": r["free"], "amount": r["solo_actual"]}
	for b in c["rebuild"]["bags"]:
		if not bags.has(b) and not board.get_item(int(b)).def.bag_solo.is_empty():
			bags[b] = {"holder": -1, "free": c["rebuild"]["bags"][b]["free"], "amount": 0}
	return {"items": items, "bags": bags}


## 两份快照逐项比：{items: {uid: 结论}, bags: {bag_uid: 结论}}。
## 件（留白）：词条不同 → [constant LOST]；还在、条件开 → 关 [constant DORMANT]、关 → 开 [constant WOKE]；不在棋盘 [constant GONE]。
## 包（孤王）：开 → 关 DORMANT、关 → 开 WOKE、两边都开但加成变了 [constant PER_CELL]（加成 = 每格 × 空格）
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var items := {}
	for uid in a["items"]:
		if not b["items"].has(uid):
			items[uid] = GONE
			continue
		var x: Dictionary = a["items"][uid]
		var y: Dictionary = b["items"][uid]
		if x["rolls"] != y["rolls"]:
			items[uid] = LOST
		elif bool(x["room_ok"]) and not bool(y["room_ok"]):
			items[uid] = DORMANT
		elif bool(y["room_ok"]) and not bool(x["room_ok"]):
			items[uid] = WOKE
		else:
			items[uid] = SAME
	var bags := {}
	for bag in a["bags"]:
		if not b["bags"].has(bag):
			bags[bag] = GONE
			continue
		var x: Dictionary = a["bags"][bag]
		var y: Dictionary = b["bags"][bag]
		var on_a := int(x["amount"]) > 0
		var on_b := int(y["amount"]) > 0
		if on_a and not on_b:
			bags[bag] = DORMANT
		elif on_b and not on_a:
			bags[bag] = WOKE
		elif on_a and int(x["amount"]) != int(y["amount"]):
			bags[bag] = PER_CELL
		else:
			bags[bag] = SAME
	return {"items": items, "bags": bags}
