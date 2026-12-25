## STEWARD-01【照上回再来】：出发那一刻记下这一趟怎么出的门（[member MetaState.last_trip]），下次照它在仓库、包架里找东西、
## 摆回原位，并算出少了哪几件、因为它们哪几处联动会断。只挑和摆，不买、不花钱、不碰锁着的
class_name RepeatTrip
extends RefCounted

## 少的原因
const GONE := &"gone"
const LOCKED := &"locked"
const CHANGED := &"changed"
const NO_ROOM := &"room"
const LIMIT := &"limit"

## 每趟都会变、认不出「是不是同一件」的状态
const PASSING: Array[String] = [ItemStory.KEY, ItemInstance.LOCKED_KEY, ItemInstance.BENCHED_KEY, ItemInstance.STACK_KEY, ItemInstance.RUNS_KEY,
	ItemInstance.RUN_IN_KEY, ItemInstance.BASIS_KEY, ItemInstance.RESERVED_KEY, WearProfile.CHARGES_KEY, GrowthProfile.TICKS_KEY,
	GrowthProfile.STAGE_KEY, GrowthProfile.BONUS_KEY, GrowthProfile.HONOR_KEY, Stagger.KEY, WeaponFold.KEY]
## 一件最多列几个替代
const SUBS := 4


## 这一件的记号：词条、附魔、品质这些自己独有的状态；普通的是空串
static func mark_of(inst: ItemInstance) -> String:
	var kept := inst.state.duplicate(true)
	for key in PASSING:
		kept.erase(key)
	kept.erase(BoardStack.KEY)
	for key in BoardVow.KEYS:
		kept.erase(key)     # RULE-RUN-01
	if kept.is_empty():
		return ""
	return JSON.stringify(JSON.parse_string(JSON.stringify(kept))).md5_text()     # 过一遍 JSON：存读前后的整数、小数写法一致


static func row_of(inst: ItemInstance) -> Dictionary:
	var row := {"id": String(inst.def.id), "origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation}
	var mark := mark_of(inst)
	if mark != "":
		row["mark"] = mark
	if inst.state.has(BoardStack.KEY):
		row["top"] = true     # STACK-01：叠在别人上面
	if WeaponFold.is_folded(inst.def):
		row[WeaponFold.KEY] = true
	return row


## 上一趟的全部。老存档没记过的，用对局记录第一行、[member MetaState.last_carry] 拼一份（没有 `bags` = 包照角色默认摆）
static func of(meta: MetaState) -> Dictionary:
	if not meta.last_trip.is_empty():
		return meta.last_trip.duplicate(true)
	var row: Dictionary = meta.history[0] if not meta.history.is_empty() else {}
	return {"character": String(meta.last_character), "chapter": String(row.get("chapter", "")), "scale": String(row.get("scale", "")),
		"difficulty": String(row.get("difficulty", "")), "carry": meta.last_carry.duplicate(true)}


## 存档读回来：读不懂的行拿掉
static func from_save(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var out := {}
	for key in ["character", "chapter", "scale", "difficulty", "faith", "preset", "trial"]:
		if (raw as Dictionary).get(key) is String:
			out[key] = raw[key]
	for key in ["star", "second"]:
		if (raw as Dictionary).get(key) == true:
			out[key] = true
	for key in ["carry", "bags"]:
		if not ((raw as Dictionary).get(key) is Array):
			continue
		var rows: Array = []
		for e: Variant in raw[key]:
			var row := clean_row(e)
			if not row.is_empty():
				rows.append(row)
		out[key] = rows
	return out


static func clean_row(e: Variant) -> Dictionary:
	if not (e is Dictionary) or not (e.get("id") is String) or String(e["id"]) == "":
		return {}
	var o: Variant = e.get("origin")
	if not (o is Array) or (o as Array).size() != 2 or not _number(o[0]) or not _number(o[1]) or not _number(e.get("rot")):
		return {}
	var row := {"id": e["id"], "origin": [int(o[0]), int(o[1])], "rot": posmod(int(e["rot"]), 4)}
	if e.get("mark") is String:
		row["mark"] = e["mark"]
	if e.get("top") == true:
		row["top"] = true
	if e.get(WeaponFold.KEY) == true:
		row[WeaponFold.KEY] = true
	return row


static func _number(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v))


## 能动的：没锁、没押、不是借的
static func movable(inst: ItemInstance) -> bool:
	return not inst.is_locked_by_player() and not inst.is_loan() and not inst.is_pinned()


## 棋盘上从包架拿的包（随身的、借的都不是）
static func own_bag(inst: ItemInstance) -> bool:
	return BagRack.holds(inst.def) and not inst.is_pinned() and not inst.is_loan() and not inst.state.has("role_loan") and not LoanCase.is_loan(inst)


## 从 [param pool] 里找上回那一件：{"item": 找到的或 null, "why": 没有的原因}。先认记号，再认同名的普通件；
## 上回是普通的、只剩带词条的同名件，不悄悄顶上（[constant CHANGED]，替代里排第一）
static func pick(pool: Array, row: Dictionary) -> Dictionary:
	var same := pool.filter(func(i: ItemInstance) -> bool: return String(i.def.id) == row["id"])
	if same.is_empty():
		return {"item": null, "why": GONE}
	var open := same.filter(movable)
	if open.is_empty():
		return {"item": null, "why": LOCKED}
	var want := String(row.get("mark", ""))
	for inst: ItemInstance in open:
		if mark_of(inst) == want:
			return {"item": inst, "why": &""}
	if want != "" and open.size() == 1 and same.size() == 1:
		return {"item": open[0], "why": &""}     # 就这一件，回营后又加工过
	return {"item": null, "why": CHANGED}


## 摆一件：先原位原朝向，再自动找位。摆不下返回 false（不动 [param inst]）
static func put(board: GridInventory, inst: ItemInstance, row: Dictionary) -> bool:
	return BoardStack.put(board, inst, Vector2i(int(row["origin"][0]), int(row["origin"][1])), int(row["rot"]), row.get("top") == true) or board.try_add(inst, true)


## 照上回把包从包架摆上来（棋盘上没有别的东西时用）。返回少了的几行
static func lay_bags(meta: MetaState, board: GridInventory, rows: Array) -> Array[Dictionary]:
	var missing: Array[Dictionary] = []
	for inst: ItemInstance in board.items():
		if own_bag(inst):
			board.remove(inst.uid)
			meta.put_bag(inst)
	for row: Dictionary in rows:
		var got := pick(meta.rack.items(), row)
		var inst: ItemInstance = got["item"]
		if inst == null:
			missing.append({"row": row, "why": got["why"], "bag": true})
			continue
		meta.rack.remove(inst.uid)
		if not put(board, inst, row):
			meta.put_bag(inst)
			missing.append({"row": row, "why": NO_ROOM, "bag": true})
	return missing


## 照上回把道具从仓库摆上来。返回少了的几行
static func lay_carry(meta: MetaState, board: GridInventory, rows: Array, ch: CharacterDef) -> Array[Dictionary]:
	var missing: Array[Dictionary] = []
	var defs: Array = []
	var order := rows.filter(func(r: Dictionary) -> bool: return r.get("top") != true)     # STACK-01：叠在上面的最后摆
	order.append_array(rows.filter(func(r: Dictionary) -> bool: return r.get("top") == true))
	for row: Dictionary in order:
		var got := pick(meta.warehouse.items(), row)
		var inst: ItemInstance = got["item"]
		if inst == null:
			missing.append({"row": row, "why": got["why"]})
		elif ch.carry_problem(defs + [inst.def]) != "":
			missing.append({"row": row, "why": LIMIT})
		elif move_in(meta, board, inst, row):
			defs.append(inst.def)
		else:
			missing.append({"row": row, "why": NO_ROOM})
	return missing


## 仓库里的一件搬上棋盘；摆不下原样放回那一页那一格
static func move_in(meta: MetaState, board: GridInventory, inst: ItemInstance, row: Dictionary) -> bool:
	var page := meta.warehouse.page_of(inst.uid)
	var origin := inst.origin
	var rot := inst.rotation
	var folded := WeaponFold.is_folded(inst.def)
	if meta.warehouse.remove(inst.uid) == null:
		return false
	WeaponFold.turn(inst, row.get(WeaponFold.KEY) == true)     # 上回折着就折着摆
	if put(board, inst, row):
		return true
	WeaponFold.turn(inst, folded)
	if not meta.warehouse.place(inst, origin, rot, maxi(0, page)) and not meta.take_back(inst):
		push_error("RepeatTrip: %s 放不回仓库" % inst.def.id)
	return false


## 少了 [param missing] 里这一件，棋盘上的谁和它断开：把少的全摆回副本里编译一遍，看它连着谁。[param input] 每次现造一份
static func broken_links(board: GridInventory, missing: Array[Dictionary], items: ItemDatabase, input: Callable) -> void:
	var full := board.layout_copy()
	var ghosts := {}
	for i in missing.size():
		var row: Dictionary = missing[i]["row"]
		var def := items.get_def(StringName(String(row["id"])))
		missing[i]["links"] = [] as Array[String]
		if def == null:
			continue
		var ghost := ItemInstance.create_preview(def, int(row["rot"]), i + 1)
		WeaponFold.turn(ghost, row.get(WeaponFold.KEY) == true)
		if full.place(ghost, Vector2i(int(row["origin"][0]), int(row["origin"][1])), int(row["rot"])):
			ghosts[ghost.uid] = i
	if ghosts.is_empty():
		return
	for item: CompiledItem in BattleCompiler.compile(full, input.call()).items:
		for other in item.linked_uids:
			if ghosts.has(other) and not ghosts.has(item.source_uid):
				var names: Array = missing[ghosts[other]]["links"]
				var inst := board.get_item(item.source_uid)
				if inst != null and not names.has(Names.of(inst.def)):
					names.append(Names.of(inst.def))


## 仓库里能顶这一件的，最像的在前：同名的，再按共有的标签、价钱差得近。要摆得下、带得了
static func subs_for(meta: MetaState, board: GridInventory, row: Dictionary, items: ItemDatabase, ch: CharacterDef, on_board: Array) -> Array[ItemInstance]:
	var want := items.get_def(StringName(String(row["id"])))
	var out: Array[ItemInstance] = []
	if want == null:
		return out
	var scores := {}
	var seen := {}
	for inst: ItemInstance in meta.warehouse.items():
		if not movable(inst) or seen.has([inst.def.id, mark_of(inst)]):
			continue
		var shared := 0
		for tag in inst.def.tags:
			if want.tags.has(tag) and TagRegistry.category_of(tag) == "kind":
				shared += 1
		if inst.def.id != want.id and shared == 0:
			continue
		if ch.carry_problem(on_board + [inst.def]) != "" or not _fits(board, inst.def, row):
			continue
		seen[[inst.def.id, mark_of(inst)]] = true
		scores[inst.uid] = [0 if inst.def.id == want.id else 1, -shared, absi(ItemValue.of(inst.def) - ItemValue.of(want)), inst.uid]
		out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return scores[a.uid] < scores[b.uid])
	return out.slice(0, SUBS)


static func _fits(board: GridInventory, def: ItemDef, row: Dictionary) -> bool:
	return board.can_place_def(def, Vector2i(int(row["origin"][0]), int(row["origin"][1])), int(row["rot"])) or board.find_first_fit(def, true)["found"]
