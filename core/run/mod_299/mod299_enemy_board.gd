## MOD-299：敌人持物记录与开战棋盘还原的核对（只读）。对照 [EnemyKit] 的 entries_of、board_of、unplaced_items、spec_of：
##   [method rebuild] 按 board_of 同样的顺序（包先、写了位置的先）和同样的摆法，用预览编号重摆一遍，
##   但每件都记回它在 entries_of 里的原条目序号 —— 缺定义、照写位置落下、另找空位落下、没放下，逐条分列；
##   重摆的结果和 board_of 的预览棋盘逐件比（编号、道具、位置、朝向），对不上就报 drift。
##   [method check] 一份敌人内容：照写位置（不找空位）和允许另找空位两种都重摆；原 unplaced_items 和本服务的「没放下」按道具 id 对数；
##   预览的编译输入（spec_of 预览）和实战的编译输入在隔离里各编一份（实战那份编完把正式物品编号退回原值），
##   把编号按条目对上之后再比：只差编号的算编号差异，别的算真实数值差异。
## 只重建已有内容，不重抽配装、不改内容；预览棋盘和预览单位只拿来读数，不交给实战或掉落。
class_name Mod299EnemyBoard
extends RefCounted

const MISSING := "missing_def"     # 道具库里没有这个 id
const PLACED := "placed"           # 照写的位置落下
const FOUND := "found"             # 没写位置（预设组），自己找空位落下
const MOVED := "moved"             # 写的位置摆不下，另找空位落下
const UNPLACED := "unplaced"       # 没放下

## 编译输入里跟编号有关的字段（编号对上之后才比）
const UID_FIELDS: Array[String] = ["uid", "linked", "loaded"]


## 按原条目序号重摆一遍（预览编号）。返回
## [code]{board, rows: [{n, id, src, at, rot, state, cell, rot_now, uid}], lists: {missing, placed, found, moved, unplaced}（条目序号）, drift}[/code]
## [param find_room] 同 [method EnemyKit.board_of]；drift 空 = 和 board_of 的预览棋盘逐件一样
static func rebuild(content: Dictionary, items: ItemDatabase, find_room: bool = true) -> Dictionary:
	var size_raw: Array = content.get("board", [4, 3])
	var size := Vector2i(int(size_raw[0]), int(size_raw[1]))
	var all := EnemyKit.entries_of(content)
	var n_items := 0
	for raw in content.get("items", []):
		n_items += 1 if raw is Dictionary else 0
	var rows: Array = []
	var pairs: Array = []
	var has_bag := false
	for n in all.size():
		var e: Dictionary = all[n]
		var id := StringName(String(e.get("id", "")))
		var row := {"n": n, "id": String(id), "src": "items" if n < n_items else "group", "at": e.get("at", null), "rot": int(e.get("rot", 0)),
			"state": "", "cell": null, "rot_now": null, "uid": 0}
		rows.append(row)
		var def := items.get_def(id) if items != null else null
		if def == null:
			row["state"] = MISSING
			continue
		pairs.append([def, e, n])
		has_bag = has_bag or def.is_bag
	var order: Array = []
	for r in 4:
		for pair in pairs:
			if _rank(pair) == r:
				order.append(pair)
	var board := GridInventory.new(size, 0, has_bag)
	var seq := 0
	for pair in order:
		var def: ItemDef = pair[0]
		var e: Dictionary = pair[1]
		var row: Dictionary = rows[int(pair[2])]
		seq += 1
		var inst := ItemInstance.create_preview(def, int(e.get("rot", 0)), seq)
		row["uid"] = inst.uid
		var ok := false
		if not e.has("at"):
			ok = board.try_add(inst)
			row["state"] = FOUND if ok else UNPLACED
		else:
			var at: Array = e["at"]
			if board.place(inst, Vector2i(int(at[0]), int(at[1])), int(e.get("rot", 0))):
				ok = true
				row["state"] = PLACED
			elif find_room and board.try_add(inst):
				ok = true
				row["state"] = MOVED
			else:
				row["state"] = UNPLACED
		if ok:
			row["cell"] = [inst.origin.x, inst.origin.y]
			row["rot_now"] = inst.rotation
	var lists := {MISSING: [], PLACED: [], FOUND: [], MOVED: [], UNPLACED: []}
	for row in rows:
		(lists[row["state"]] as Array).append(row["n"])
	var kit := EnemyKit.board_of(content, items, find_room, true)
	return {"board": board, "rows": rows, "lists": lists, "drift": _drift(board, kit)}


static func _rank(pair: Array) -> int:
	return (0 if (pair[0] as ItemDef).is_bag else 2) + (0 if (pair[1] as Dictionary).has("at") else 1)


## 两块棋盘逐件比：[编号, 道具, 位置, 朝向]。一样返回空，不一样返回第一处 {uid, want, got}
static func _drift(mine: GridInventory, kit: GridInventory) -> Dictionary:
	var a := _layout(mine)
	var b := _layout(kit)
	for i in maxi(a.size(), b.size()):
		var x: Variant = a[i] if i < a.size() else null
		var y: Variant = b[i] if i < b.size() else null
		if x != y:
			return {"at": i, "want": y, "got": x}
	return {}


static func _layout(board: GridInventory) -> Array:
	var out: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		out.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	out.sort()
	return out


## 一份敌人内容的整体核对。返回
## [code]{rows（允许另找空位）, strict（照写位置）, lists, strict_lists, drift, strict_drift, kit_unplaced, unplaced_ok,
##   preview: {items, hp, rows: 条目序号 → {uid, loaded, rules}}, uid_kept, uid_diff, real_diff}[/code]
## 敌人定义找不到时 preview 为空、不编实战
static func check(content: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> Dictionary:
	var src := content.duplicate(true)     # 只读：下面都对这份副本
	var room := rebuild(src, items, true)
	var strict := rebuild(src, items, false)
	var kit_unplaced := EnemyKit.unplaced_items(src, items)
	var mine_unplaced: Array = []
	for n in strict["lists"][UNPLACED]:
		mine_unplaced.append(StringName(String(strict["rows"][n]["id"])))
	var out := {"rows": room["rows"], "strict": strict["rows"], "lists": room["lists"], "strict_lists": strict["lists"],
		"drift": room["drift"], "strict_drift": strict["drift"], "kit_unplaced": kit_unplaced,
		"unplaced_ok": _same_bag(kit_unplaced, mine_unplaced), "preview": {}, "uid_kept": true, "uid_diff": [], "real_diff": {}}
	var before := ItemInstance._next_uid
	var pv := EnemyKit.spec_of(src, enemies, pool, items, true)
	out["uid_kept"] = ItemInstance._next_uid == before
	if pv == null:
		return out
	var per := {}
	for row in room["rows"]:
		var it := pv.item_of(int(row["uid"])) if int(row["uid"]) != 0 else null
		if it != null:
			per[int(row["n"])] = {"uid": it.source_uid, "loaded": it.loaded.size(), "rules": it.rules.size()}
	out["preview"] = {"items": pv.items.size(), "hp": pv.max_hp, "rows": per}
	var formal := _formal(src, enemies, pool, items)
	var cmp := compare_inputs(pv, formal)
	out["uid_diff"] = cmp["uid_diff"]
	out["real_diff"] = cmp["real_diff"]
	return out


## 实战那份编译输入：隔离副本、编完把正式物品编号退回原值（不占正式编号）
static func _formal(content: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> CombatantSpec:
	var keep := ItemInstance._next_uid
	var spec := EnemyKit.spec_of(content.duplicate(true), enemies, pool, items, false)
	ItemInstance._next_uid = keep
	return spec


## 预览和实战的编译输入比：按件的顺序把编号对上（预览编号 → 实战编号），
## 只差编号的字段记进 uid_diff（[件, 字段]），编号对上之后还不一样的记第一处进 real_diff {item?, field, want, got}
static func compare_inputs(pv: CombatantSpec, formal: CombatantSpec) -> Dictionary:
	var out := {"uid_diff": [], "real_diff": {}}
	if pv == null or formal == null:
		out["real_diff"] = {"field": "spec", "want": formal != null, "got": pv != null}
		return out
	if pv.items.size() != formal.items.size():
		out["real_diff"] = {"field": "items", "want": formal.items.size(), "got": pv.items.size()}
		return out
	var map := {}
	for i in pv.items.size():
		map[pv.items[i].source_uid] = formal.items[i].source_uid
	var rules: Array[AbilityRule] = []
	var index := {}
	var a := BattleInputCodec.encode(pv, rules, index)
	var b := BattleInputCodec.encode(formal, rules, {})
	for key in ["fed_uids", "loads"]:
		if JSON.stringify(a.get(key)) != JSON.stringify(b.get(key)):
			(out["uid_diff"] as Array).append([-1, key])
		if JSON.stringify(_remap(a.get(key), map)) != JSON.stringify(b.get(key)):
			out["real_diff"] = {"field": key, "want": b.get(key), "got": a.get(key)}
			return out
	for key in a:
		if key in ["items", "fed_uids", "loads"]:
			continue
		if JSON.stringify(a.get(key)) != JSON.stringify(b.get(key)):
			out["real_diff"] = {"field": key, "want": b.get(key), "got": a.get(key)}
			return out
	for i in pv.items.size():
		var ra: Dictionary = (a["items"] as Array)[i]
		var rb: Dictionary = (b["items"] as Array)[i]
		for key in ra:
			if key == "rules":     # 规则同出一份道具定义：按条数比（下标随表不同）
				if (ra[key] as Array).size() != (rb[key] as Array).size():
					out["real_diff"] = {"item": i, "field": "rules", "want": (rb[key] as Array).size(), "got": (ra[key] as Array).size()}
					return out
				continue
			var same := JSON.stringify(ra[key]) == JSON.stringify(rb[key])
			if key in UID_FIELDS:
				if not same:
					(out["uid_diff"] as Array).append([i, key])
				if JSON.stringify(_remap(ra[key], map)) != JSON.stringify(rb[key]):
					out["real_diff"] = {"item": i, "field": key, "want": rb[key], "got": ra[key]}
					return out
			elif not same:
				out["real_diff"] = {"item": i, "field": key, "want": rb[key], "got": ra[key]}
				return out
	return out


## 把值里出现的预览编号换成实战编号（整数、字典的键和 "uid" 值、数组元素都换）
static func _remap(v: Variant, map: Dictionary) -> Variant:
	if v is int:
		return map.get(v, v)
	if v is Array:
		var arr: Array = []
		for e in v:
			arr.append(_remap(e, map))
		return arr
	if v is Dictionary:
		var d := {}
		for k in v:
			var nk: Variant = map.get(k, k) if k is int else k
			if k is String and String(k).is_valid_int() and map.has(int(k)):
				nk = str(map[int(k)])
			d[nk] = _remap(v[k], map)
		return d
	return v


static func _same_bag(a: Array, b: Array) -> bool:
	var x := a.map(func(e): return String(e))
	var y := b.map(func(e): return String(e))
	x.sort()
	y.sort()
	return x == y
