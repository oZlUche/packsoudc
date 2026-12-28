extends "res://core/run/star_opening.gd"

const STAR_ITEMS = preload("res://core/inventory/star_items.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
const RULE_IDS: Array[String] = Numbers.IDS
const MAX_UID: int = 2147483647

var borrowed_uid: int = 0
## 占星师自己那块星轨仪的换名记录（借来的经尺用 [member distance]）
var own := Distance.new()
## 这一趟在专属事件里拿到的那块盘的换名记录（ROLE-EVENT-01；是哪一块看 [method found_plate]）
var found := Distance.new()
var learned: Dictionary[String, bool] = {}
var disabled: Dictionary[String, bool] = {}


func _init() -> void:
	models = STAR_ITEMS.READERS.duplicate()
	models.erase(&"star_ruler")
	elements = STAR_ITEMS.LISTED
	_rebuild()


## 占星师随身带的经尺（作者 12-25：开局就带，不再试借）。[code]star_loan[/code] = 改之前出发、还没走完的那一局里试借的
func lent(bag: ItemInstance) -> bool:
	return bag != null and bag.def.id == &"bag_star_ruler" and bag.is_pinned() and (bag.state.has("role_loan") or bag.state.get("star_loan") == true)


func borrow(uid: int) -> bool:
	if uid <= 0 or borrowed_uid != 0:
		return false
	borrowed_uid = uid
	for id: String in RULE_IDS:
		learned[id] = true
	if active_uid == 0:
		active_uid = uid
	_rebuild()
	return true


func release(uid: int) -> bool:
	if uid <= 0 or uid != borrowed_uid:
		return false
	borrowed_uid = 0
	if active_uid == uid:
		active_uid = 0
	_rebuild()
	return true


func set_enabled(id: String, on: bool) -> void:
	if not RULE_IDS.has(id) and not StarGods.ORDERS.has(id):
		return
	if on:
		disabled.erase(id)
	else:
		disabled[id] = true
	_rebuild()


func to_dict() -> Dictionary:
	var known_out: Array[String] = []
	var disabled_out: Array[String] = []
	for id: String in RULE_IDS:
		if learned.get(id, false):
			known_out.append(id)
	for id: String in RULE_IDS + StarGods.ORDERS.keys():
		if disabled.get(id, false) and not disabled_out.has(id):
			disabled_out.append(id)
	var dist: Dictionary = {}
	if distance != null:
		dist = distance.to_dict()
	var out := {
		"borrowed_uid": borrowed_uid,
		"active_uid": active_uid,
		"known": known_out,
		"disabled": disabled_out,
		"distance": dist,
	}
	if own.locked_name(0) != "":
		out["own"] = own.to_dict()     # 没用过渎神不写键，旧档逐字节不变
	if _named(found):
		out["found"] = found.to_dict()
	return out


## 有东西要存吗
func used() -> bool:
	return borrowed_uid > 0 or not learned.is_empty() or not disabled.is_empty() or own.locked_name(0) != "" or _named(found)


static func _named(dist: Distance) -> bool:
	return range(Distance.LANE_COUNT).any(func(i: int) -> bool: return dist.locked_name(i) != "")


## 实走了 [param n] 点
func travel(n: int) -> void:
	distance.travel(n)
	own.travel(n)
	found.travel(n)


func restore(data: Dictionary) -> void:
	borrowed_uid = _parse_uid(data.get("borrowed_uid", 0))
	var active: int = _parse_uid(data.get("active_uid", 0))
	active_uid = active if borrowed_uid > 0 and active == borrowed_uid else 0
	learned.clear()
	disabled.clear()
	_read_ids(data.get("known", []), learned)
	_read_ids(data.get("disabled", []), disabled)
	if distance != null:
		var dist_value: Variant = data.get("distance", {})
		var dist: Dictionary = dist_value if dist_value is Dictionary else {}
		distance.restore(dist)
	own.restore(data.get("own", {}) if data.get("own", {}) is Dictionary else {})
	found.restore(data.get("found", {}) if data.get("found", {}) is Dictionary else {})
	_rebuild()


func _rebuild() -> void:
	var rows: Array = []
	for id: String in RULE_IDS:
		rows.append({
			"id": id,
			"pattern": id,
			"boost": id,
			"learned": bool(learned.get(id, false)),
			"available": true,
			"enabled": not bool(disabled.get(id, false)),
		})
	recipes = rows


func _read_ids(value: Variant, into: Dictionary[String, bool]) -> void:
	if not (value is Array):
		return
	var list: Array = value
	for item: Variant in list:
		if typeof(item) != TYPE_STRING:
			continue
		var id: String = item
		if RULE_IDS.has(id) or into == disabled and StarGods.ORDERS.has(id):
			into[id] = true


func _parse_uid(value: Variant) -> int:
	match typeof(value):
		TYPE_INT:
			var i: int = value
			return i if i > 0 and i <= MAX_UID else 0
		TYPE_FLOAT:
			var f: float = value
			if is_finite(f) and f == floorf(f) and f > 0.0 and f <= float(MAX_UID):
				return int(f)
			return 0
		_:
			return 0

## 上一次编译时借来的经尺读出来的线，马上由 [method put_lines] 放进战斗；不进存档
var _found: Array = []


func compile_run(input: CompileInput, run: RunState, commit: bool) -> void:
	_found = []
	var got := other_hits(run, commit)
	var amount := armor_of(got, run, 0.0)
	if amount > 0.0:
		input.baseline_mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, amount))


func armor_of(hits_found: Array, run: RunState, native_armor: float) -> float:
	_found = hits_found
	return super.armor_of(hits_found, run, native_armor)


## 战斗单位编好以后：经尺上的线放进去
func put_lines(run: RunState, spec: CombatantSpec) -> void:
	StarLinesFill.put(run, spec, _found)
	_found = []


## 十七条普通星轨的配方，不管借没借经尺；[param all] = 停用的也算上
func plain_rows(all: bool = false) -> Array:
	return RULE_IDS.map(func(id: String) -> Dictionary: return {"id": id, "pattern": id, "boost": id,
		"learned": true, "available": true, "enabled": all or not disabled.has(id)})


## 借来的经尺读得了吗；读得了就把封着的、改过色的、借星的、渎神的都按现在重算一遍
func ready_for(run: RunState) -> bool:
	if borrowed_uid <= 0 or borrowed_uid != active_uid:
		return false
	var bag := run.board.get_item(active_uid)
	if not lent(bag):
		return false
	sealed = StarColumns.shut_uids(run)     # BAG-PACK-02：折着的不供星轨
	recolor = StarColumns.prism(run)     # KIT-02 分光镜
	tail = StarColumns.tail(run, active_uid)     # ASTRO-MORE-01 借星
	_rebuild()
	recipes.append_array(StarGods.rows(run))     # ASTRO-GOD-01 渎神
	return true


#region 星轨仪以外的盘
## 这一趟在专属事件里拿到、现在摆在背包里的那块盘；没有 = null
func found_plate(run: RunState) -> ItemInstance:
	for bag: ItemInstance in run.board.bags():
		if not bag.is_pinned() and bag.is_issued() and models.has(bag.def.id):
			return bag
	return null


## 星轨仪以外读得了的盘：随身的经尺在前，事件里拿到的在后。每块 {bag, model, elements, sealed, recolor, tail, rows 配方, dist 换名记录}
func readings(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ready_for(run):
		out.append({"bag": active_uid, "model": models[run.board.get_item(active_uid).def.id], "elements": elements, "sealed": sealed, "recolor": recolor, "tail": tail,
			"rows": recipes, "dist": distance})
	var more := found_plate(run)
	if more != null:
		out.append({"bag": more.uid, "model": models[more.def.id], "elements": elements, "sealed": StarColumns.shut_uids(run), "recolor": StarColumns.prism(run),
			"tail": StarColumns.tail(run, more.uid), "rows": plain_rows() + StarGods.rows(run), "dist": found})
	return out


## 一块盘上的每条线；[param ghost] 见 [method StarGrid.read]
static func read_plate(run: RunState, plate: Dictionary, ghost: Dictionary = {}) -> Array:
	return with_tail(Grid.read(run.board, plate["bag"], plate["model"], plate["elements"], plate["sealed"], plate["recolor"], ghost), plate["tail"])


## 这几块盘上每条线对上谁，接在一起
func other_hits(run: RunState, commit: bool) -> Array:
	var out: Array = []
	for plate in readings(run):
		out.append_array(name_lines(read_plate(run, plate), plate["rows"], plate["dist"], commit, run.board))
	return out
#endregion
