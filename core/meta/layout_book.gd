## BOOK-01 摆法册（docs/plans/2026-12-24-layout-book.md）：记住背包怎么摆的，备战时照着摆回来，局内只给看影子。
##
## 一页 {name, rows}，一行 {id, origin, rot, top?, fold?, strap?}：包在前、东西在后，不记词条和附魔。
## `fold` = 折角（[member BagFold.KEY] 那份），`strap` = 系给第几行的包。「上次赢的」（[member won]）另放，不占页数
extends RefCounted

const PAGES := 12
const NAME_MAX := 12
const TECH := &"warehouse"
const MAX_ROWS := 200
const TOP := "top"
const FOLD := "fold"
const STRAP := "strap"
## 少的原因（[RepeatTrip] 已有的沿用）：不许带东西的去处
const BARRED := &"barred"

var pages: Array[Dictionary] = []
var won: Dictionary = {}


static func unlocked(meta: MetaState) -> bool:
	return TechService.level(meta, TECH) >= 1


#region 记
## 这件记不记：钉着的、借来的、租来的不记
static func keeps(inst: ItemInstance) -> bool:
	return not inst.is_pinned() and not inst.is_loan() and not inst.state.has("role_loan") and not LoanCase.is_loan(inst) \
		and not RackRental.is_rack(inst) and not Regulars.is_loan(inst)


static func rows_of(board: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	var at := {}
	for bags: bool in [true, false]:
		for inst: ItemInstance in board.items():
			if board.acts_as_bag(inst.def) != bags or not keeps(inst):
				continue
			var row := RepeatTrip.row_of(inst)
			row.erase("mark")
			if bags:
				at[inst.uid] = out.size()
				if inst.state.has(BagFold.KEY):
					row[FOLD] = (inst.state[BagFold.KEY] as Array).duplicate(true)
			elif inst.state.has(BagStrap.KEY) and at.has(BagStrap.home_of(board, inst)):
				row[STRAP] = at[BagStrap.home_of(board, inst)]
			out.append(row)
	return out


## 记一页，返回第几页；满了、棋盘是空的 = -1。[param who] 是默认名字用的角色名
func add(board: GridInventory, who: String) -> int:
	var rows := rows_of(board)
	if pages.size() >= PAGES or rows.is_empty():
		return -1
	pages.append({"name": _free_name(who), "rows": rows})
	return pages.size() - 1


func _free_name(who: String) -> String:
	for i in range(1, PAGES + 2):
		var text := "%s %d" % [who.left(NAME_MAX - 3), i]
		if not pages.any(func(p: Dictionary) -> bool: return p["name"] == text):
			return text
	return who


func rename(i: int, text: String) -> bool:
	var clean := text.strip_edges().left(NAME_MAX)
	if i < 0 or i >= pages.size() or clean == "" or clean == pages[i]["name"]:
		return false
	pages[i]["name"] = clean
	return true


func remove(i: int) -> bool:
	if i < 0 or i >= pages.size():
		return false
	pages.remove_at(i)
	return true


## 打赢首领那一刻的摆法
func note_won(rows: Array[Dictionary]) -> void:
	if not rows.is_empty():
		won = {"name": "", "rows": rows.duplicate(true)}
#endregion


#region 照着看
## 棋盘上还差哪几行（同一种东西在那个位置、那个朝向就算有了），返回行号
static func gaps(board: GridInventory, rows: Array) -> Array[int]:
	var out: Array[int] = []
	var used := {}
	for i in rows.size():
		var hit := _at(board, rows[i], used)
		if hit == null:
			out.append(i)
		else:
			used[hit.uid] = true
	return out


static func _at(board: GridInventory, row: Dictionary, used: Dictionary) -> ItemInstance:
	for inst: ItemInstance in board.items():
		if not used.has(inst.uid) and String(inst.def.id) == row["id"] and inst.origin == _spot(row) and inst.rotation == int(row["rot"]) \
				and same_fold(inst, row) and inst.state.has(BoardStack.KEY) == bool(row.get(TOP, false)):
			return inst
	return null


static func _spot(row: Dictionary) -> Vector2i:
	return Vector2i(int(row["origin"][0]), int(row["origin"][1]))


static func same_fold(inst: ItemInstance, row: Dictionary) -> bool:
	return inst.state.get(BagFold.KEY, []) == row.get(FOLD, [])


## 画影子用的那一件（不进任何容器）；这种东西已经没有了 = null
static func ghost(row: Dictionary, db: ItemDatabase) -> ItemInstance:
	var def := db.get_def(StringName(row["id"]))
	if def == null:
		return null
	var inst := ItemInstance.create_preview(def, int(row["rot"]), 1)
	if row.has(FOLD):
		BagFold.set_moves(inst, row[FOLD])
	inst.origin = _spot(row)
	inst.rotation = int(row["rot"])
	return inst
#endregion


#region 备战时照着摆
## 照 [param rows] 摆。[param mine] = 棋盘上许动的 uid（自己带的东西和自己的包）；[param who] 管能带几件；[param items_ok] 假 = 这一趟不许带东西；
## [param levels] 同 [BagFoldBox] 的那份。返回 {placed: 照着摆上的件数, missing: [{row, why}], stuck: 该拿下来却放不回去的几件}。
## 摆不成的一件都不会丢：东西要么在棋盘上，要么在仓库、包架里
static func lay(meta: MetaState, board: GridInventory, rows: Array, mine: Dictionary, who: CharacterDef, items_ok: bool, levels: Dictionary) -> Dictionary:
	var movable := mine.duplicate()
	var stuck: Array[ItemInstance] = []
	for inst: ItemInstance in board.items():
		if movable.has(inst.uid) and inst.is_locked_by_player():
			movable.erase(inst.uid)
	while true:
		var plan := _plan(meta, board, rows, movable, who, items_ok, levels)
		var blocked := _carry_out(meta, board, plan)
		if blocked == null:
			for inst: ItemInstance in board.items():     # 锁着的、放不回的：不在这一页上才说
				if mine.has(inst.uid) and not movable.has(inst.uid) and not (plan["kept"] as Dictionary).has(inst.uid):
					stuck.append(inst)
			_tie(board, rows, plan["got"], int(levels.get(BagTune.STRAP, 0)))
			board.restore_order({"order": range(rows.size()).filter(func(i: int) -> bool: return plan["got"].has(i)).map(func(i: int) -> int: return plan["got"][i].uid)})     # 先后也照旧
			return {"placed": (plan["got"] as Dictionary).size(), "missing": plan["missing"], "stuck": stuck}
		movable.erase(blocked.uid)     # 这一件没处放：留在原地，重新排一遍
	return {}


## 在副本上走一遍：哪一行用哪一件、哪几件要收起来。
## {got: 行号 → 件, kept: 原地不动的 uid, lifts: 要从棋盘拿下来的, away: 拿下来以后不再上去的, order: 摆的先后, missing}
static func _plan(meta: MetaState, board: GridInventory, rows: Array, movable: Dictionary, who: CharacterDef, items_ok: bool, levels: Dictionary) -> Dictionary:
	var got := {}
	var kept := {}
	for i in rows.size():
		var hit := _at(board, rows[i], kept)
		if hit != null:
			kept[hit.uid] = true
			got[i] = hit
	var trial := board.layout_copy()
	var lifts: Array[ItemInstance] = []
	for bags: bool in [false, true]:     # 先东西后包；包里还有不能动的就跟着不动
		for inst: ItemInstance in board.items():
			if board.acts_as_bag(inst.def) == bags and movable.has(inst.uid) and not kept.has(inst.uid) and not (bags and trial.is_bag_with_contents(inst.uid)):
				trial.remove(inst.uid)
				lifts.append(inst)
	var used := {}
	var missing: Array[Dictionary] = []
	var order: Array[int] = []
	var carried: Array = got.values().filter(func(it: ItemInstance) -> bool: return MetaState.keeps(it.def)).map(func(it: ItemInstance) -> ItemDef: return it.def)
	for i in _order(rows):
		if got.has(i):
			continue
		var row: Dictionary = rows[i]
		var pool: Array = lifts + meta.rack.items() + (meta.warehouse.items() if items_ok else [])
		var found := _pick(pool, row, used, levels)
		var inst: ItemInstance = found["item"]
		var why: StringName = found["why"]
		if inst == null and not items_ok and meta.warehouse.items().any(func(it: ItemInstance) -> bool: return String(it.def.id) == row["id"]):
			why = BARRED
		if inst != null and MetaState.keeps(inst.def) and who != null and who.carry_problem(carried + [inst.def]) != "":
			inst = null
			why = RepeatTrip.LIMIT
		if inst != null:
			var copy := inst.layout_copy()
			copy.state.erase(BoardStack.KEY)
			if not same_fold(copy, row):
				BagFold.remake(copy, row.get(FOLD, []))
			if not BoardStack.put(trial, copy, _spot(row), int(row["rot"]), row.get(TOP, false)):
				inst = null
				why = RepeatTrip.NO_ROOM
		if inst == null:
			missing.append({"row": row, "why": why})
			continue
		used[inst.uid] = true
		got[i] = inst
		order.append(i)
		if MetaState.keeps(inst.def):
			carried.append(inst.def)
	return {"got": got, "kept": kept, "lifts": lifts, "away": lifts.filter(func(it: ItemInstance) -> bool: return not used.has(it.uid)), "order": order, "missing": missing, "rows": rows}


## 包、下面那层、叠在上面的
static func _order(rows: Array) -> Array[int]:
	var out: Array[int] = []
	for top: bool in [false, true]:
		for i in rows.size():
			if bool(rows[i].get(TOP, false)) == top:
				out.append(i)
	return out


## 挑哪一件：能动的里先挑折法一样的，再挑稀有度高的，再挑编号小的
static func _pick(pool: Array, row: Dictionary, used: Dictionary, levels: Dictionary) -> Dictionary:
	var why := RepeatTrip.GONE
	var best: ItemInstance = null
	for inst: ItemInstance in pool:
		if String(inst.def.id) != row["id"] or used.has(inst.uid) or not keeps(inst):
			continue
		if not RepeatTrip.movable(inst) or AffixRefresh.held(inst):
			why = RepeatTrip.LOCKED if best == null else why
		elif not _can_fold(inst, row, int(levels.get(BagTune.FOLD, 0))):
			why = RepeatTrip.CHANGED if best == null else why
		elif best == null or _rank(inst, row) < _rank(best, row):
			best = inst
	return {"item": best, "why": &"" if best != null else why}


static func _rank(inst: ItemInstance, row: Dictionary) -> Array:
	return [0 if same_fold(inst, row) else 1, -inst.rarity(), inst.uid]


static func _can_fold(inst: ItemInstance, row: Dictionary, level: int) -> bool:
	if same_fold(inst, row):
		return true
	var want: Array = row.get(FOLD, [])
	return want.is_empty() or BagTune.kind_of(inst) in ["", BagTune.FOLD, BagTune.STRAP] and BagFold.can_remake(inst, want, level)


## 照 [param plan] 真的搬。收起来的哪件没处放就全部退回原样，返回那一件；成了返回 null
static func _carry_out(meta: MetaState, board: GridInventory, plan: Dictionary) -> ItemInstance:
	var homes: Array[Dictionary] = []
	var seats := board.order_snapshot()
	var folds := {}
	var hand := {}
	var blocked: ItemInstance = null
	board.begin_batch()
	for inst: ItemInstance in plan["lifts"]:
		homes.append(_home(board, inst))
		board.remove(inst.uid)
		hand[inst.uid] = true
	for i: int in plan["order"]:
		var inst: ItemInstance = plan["got"][i]
		if hand.has(inst.uid):
			continue
		var from: ItemContainer = (meta.rack as ItemContainer) if meta.rack.has_item(inst.uid) else (meta.warehouse.pages[maxi(0, meta.warehouse.page_of(inst.uid))] as ItemContainer)
		homes.append(_home(from, inst))
		from.remove(inst.uid)
	for inst: ItemInstance in plan["away"]:
		if not (meta.put_bag(inst) if BagRack.holds(inst.def) else meta.warehouse.try_add(inst, true)):
			blocked = inst
			break
	if blocked == null:
		for i: int in plan["order"]:
			var inst: ItemInstance = plan["got"][i]
			var row: Dictionary = plan["rows"][i]
			if not same_fold(inst, row):
				folds[inst] = (inst.state.get(BagFold.KEY, []) as Array).duplicate(true)
				if BagTune.kind_of(inst) == BagTune.STRAP:
					inst.state.erase(BagTune.KEY)
				BagFold.remake(inst, row.get(FOLD, []))
			inst.state.erase(BoardStack.KEY)
			if not BoardStack.put(board, inst, _spot(row), int(row["rot"]), row.get(TOP, false)):
				push_error("LayoutBook: %s 副本上摆得下、真棋盘摆不下" % inst.def.id)
				blocked = inst
				break
	if blocked != null:
		_undo(meta, board, homes, folds)
		board.restore_order(seats)
	board.end_batch()
	return blocked


static func _home(from: ItemContainer, inst: ItemInstance) -> Dictionary:
	return {"inst": inst, "from": from, "at": inst.origin, "rot": inst.rotation, "state": inst.state.duplicate(true),
		"index": (from as ItemStash).index_of(inst.uid) if from is ItemStash else -1}


static func _undo(meta: MetaState, board: GridInventory, homes: Array[Dictionary], folds: Dictionary) -> void:
	for h in homes:
		var uid: int = (h["inst"] as ItemInstance).uid
		if board.has_item(uid) and not board.is_bag_with_contents(uid):
			board.remove(uid)
	for h in homes:
		var inst: ItemInstance = h["inst"]
		for c: ItemContainer in [board, meta.rack] + meta.warehouse.pages:
			if c.has_item(inst.uid):
				c.remove(inst.uid)
	for inst: ItemInstance in folds:
		BagFold.remake(inst, folds[inst])
	for bags: bool in [true, false]:     # 包先回去，叠在上面的最后
		for top: bool in [false, true]:
			for h in homes:
				var inst: ItemInstance = h["inst"]
				if BagRack.holds(inst.def) != bags or (h["state"] as Dictionary).has(BoardStack.KEY) != top:
					continue
				inst.state = h["state"]
				if h["from"] is ItemStash:
					(h["from"] as ItemStash).insert(inst, h["index"])
				elif not BoardStack.put(h["from"], inst, h["at"], h["rot"], top):
					push_error("LayoutBook: %s 退不回原处" % inst.def.id)


## 穿带的重新系上。包上有别的改法就不动它
static func _tie(board: GridInventory, rows: Array, got: Dictionary, level: int) -> void:
	for i in rows.size():
		if not (rows[i] as Dictionary).has(STRAP) or not got.has(i) or not got.has(int(rows[i][STRAP])) or level <= 0:
			continue
		var item: ItemInstance = got[i]
		var bag: ItemInstance = got[int(rows[i][STRAP])]
		var touched := board.bags_touching(item.uid)
		if BagStrap.home_of(board, item) != bag.uid and touched.all(func(uid: int) -> bool: return BagTune.kind_of(board.get_item(uid)) in ["", BagTune.STRAP]):
			BagStrap.apply(board, bag, item, level)
#endregion


#region 存读
func untouched() -> bool:
	return pages.is_empty() and won.is_empty()


func to_dict() -> Dictionary:
	var out := {"pages": pages.duplicate(true)}
	if not won.is_empty():
		out["won"] = won.duplicate(true)
	return out


## 读不懂的行、空页拿掉
static func from_dict(raw: Variant) -> RefCounted:
	var book := new()
	if not raw is Dictionary:
		return book
	var list: Variant = raw.get("pages")
	for p: Variant in (list if list is Array else []):
		var page := _clean(p)
		if not page.is_empty() and page["name"] != "" and book.pages.size() < PAGES:
			book.pages.append(page)
	book.won = _clean(raw.get("won"))
	return book


static func _clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("rows") is Array:
		return {}
	var rows: Array[Dictionary] = []
	var at := {}     # 拿掉几行以后，穿带指着的行号跟着变
	var list: Array = (raw["rows"] as Array).slice(0, MAX_ROWS)
	for i in list.size():
		var row := RepeatTrip.clean_row(list[i])
		if row.is_empty():
			continue
		row.erase("mark")
		var fold := BagFold.clean(list[i].get(FOLD))
		if not fold.is_empty():
			row[FOLD] = fold
		var strap: Variant = list[i].get(STRAP)
		if (strap is int or strap is float) and at.has(int(strap)):
			row[STRAP] = at[int(strap)]
		at[i] = rows.size()
		rows.append(row)
	var name_: Variant = raw.get("name")
	return {"name": String(name_).left(NAME_MAX) if name_ is String else "", "rows": rows} if not rows.is_empty() else {}
#endregion
