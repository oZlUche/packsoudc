extends "res://core/run/star_opening.gd"

const STAR_ITEMS = preload("res://core/inventory/star_items.gd")
const RULE_IDS: Array[String] = ["AA", "ABA"]
const MAX_UID: int = 2147483647

var borrowed_uid: int = 0
var learned: Dictionary[String, bool] = {}
var disabled: Dictionary[String, bool] = {}


func _init() -> void:
	models = {&"bag_star_ruler": "ruler"}
	elements = STAR_ITEMS.ELEMENTS.merged(STAR_ITEMS.CRYSTALS)
	_rebuild()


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
	if not RULE_IDS.has(id):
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
		if disabled.get(id, false):
			disabled_out.append(id)
	var dist: Dictionary = {}
	if distance != null:
		dist = distance.to_dict()
	return {
		"borrowed_uid": borrowed_uid,
		"active_uid": active_uid,
		"known": known_out,
		"disabled": disabled_out,
		"distance": dist,
	}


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
		if RULE_IDS.has(id):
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

func compile_run(input: CompileInput, run: RunState, commit: bool) -> void:
	if borrowed_uid <= 0 or borrowed_uid != active_uid:
		return
	var bag := run.board.get_item(active_uid)
	if bag == null or not bag.is_pinned() or bag.state.get("star_loan") != true:
		return
	sealed.clear()
	var safe := SafeModule.of(run)
	for item: ItemInstance in run.board.items():
		if FoldedGoods.held(item) or (safe != null and safe.is_sealed(item.uid)):     # BAG-PACK-02：折着的不供星轨
			sealed[item.uid] = true
	var kits := KitModule.of(run)
	recolor = kits.tools.prism_map() if kits != null and not kits.paused else {}     # KIT-02 分光镜
	tail = StarColumns.tail(run, active_uid)     # ASTRO-MORE-01 借星
	compile_into(input, run, commit, 0.0)
