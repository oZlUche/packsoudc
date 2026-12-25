extends "res://core/run/star_opening.gd"

const STAR_ITEMS = preload("res://core/inventory/star_items.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
const RULE_IDS: Array[String] = Numbers.IDS
const MAX_UID: int = 2147483647

var borrowed_uid: int = 0
## 占星师自己那块星轨仪的换名记录（借来的经尺用 [member distance]）
var own := Distance.new()
var learned: Dictionary[String, bool] = {}
var disabled: Dictionary[String, bool] = {}


func _init() -> void:
	models = {&"bag_star_ruler": "ruler"}
	elements = STAR_ITEMS.LISTED
	_rebuild()


## 占星师随身带的经尺（作者 12-25：开局就带，不再试借）。[code]star_loan[/code] = 改之前出发、还没走完的那一局里试借的
static func lent(bag: ItemInstance) -> bool:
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
	return out


## 有东西要存吗
func used() -> bool:
	return borrowed_uid > 0 or not learned.is_empty() or not disabled.is_empty() or own.locked_name(0) != ""


## 实走了 [param n] 点
func travel(n: int) -> void:
	distance.travel(n)
	own.travel(n)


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
	if ready_for(run):
		compile_into(input, run, commit, 0.0)


func armor_of(found: Array, run: RunState, native_armor: float) -> float:
	_found = found
	return super.armor_of(found, run, native_armor)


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
	var kits := KitModule.of(run)
	recolor = kits.tools.prism_map() if kits != null and not kits.paused else {}     # KIT-02 分光镜
	tail = StarColumns.tail(run, active_uid)     # ASTRO-MORE-01 借星
	_rebuild()
	recipes.append_array(StarGods.rows(run))     # ASTRO-GOD-01 渎神
	return true
