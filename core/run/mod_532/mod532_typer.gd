## MOD-532 记录用类型分配器：覆盖 _enforce_coverage（前后各记一份类型、逐轮在改型前现算独立预测、结束时记每个类型的收尾），
## 覆盖 _put_type（覆盖那一步记本轮；之后记喘气处被改掉的点和是哪一步改的），其余步骤只记步骤名后原样调父类。只给对照用。
class_name Mod532Typer
extends RingTypeAssigner

var rounds: Array = []
var before: Dictionary = {}
var after: Dictionary = {}
var tail: Array = []
var ends: Array = []
var stage: String = ""
var _in_cov := false


## 合成图用：assign 开头那一段（路线索引、环计数、终点固定），再按 fixed 记固定点；不跑别的步骤
func prime(g: MapGraph, cfg: RingMapConfig, rng: RandomNumberGenerator, fixed: Array = []) -> void:
	_g = g
	_cfg = cfg
	_rng = rng
	_fixed = {}
	_assigned = {}
	_haven = _sorted_keys(cfg.coverage)
	_mandatory = []
	for t in cfg.mandatory_types:
		_mandatory.append(String(t))
	_index_routes()
	_by_ring = {}
	_counts = {}
	for id in g.node_ids():
		var r := _ring(id)
		if not _by_ring.has(r):
			_by_ring[r] = [] as Array[int]
			_counts[r] = {}
		(_by_ring[r] as Array[int]).append(id)
		_bump(r, String(g.get_node(id).type), 1)
	for id in g.goal_ids:
		_fixed[id] = true
	for id in fixed:
		_fixed[int(id)] = true


static func types_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out


func _enforce_coverage() -> void:
	before = types_of(_g)
	stage = "覆盖"
	_in_cov = true
	super()
	_in_cov = false
	after = types_of(_g)
	for t in _haven:
		ends.append(Mod532Cover.round_of(self, t, -2))
	stage = ""


func _put_type(id: int, type: StringName, fix: bool) -> void:
	if _in_cov:
		rounds.append(Mod532Cover.round_of(self, String(type), id))
	elif not after.is_empty():
		var old := String(_g.get_node(id).type)
		if _haven.has(old) and old != String(type):
			tail.append({"id": id, "from": old, "to": String(type), "stage": stage})
	super(id, type, fix)


func _enforce_adjacency() -> void:
	stage = "相邻修正"
	super()


func _place_extracts() -> void:
	stage = "撤离点"
	super()


func _assign_material_kinds() -> void:
	stage = "材料种类"
	super()


func _calibrate_routes() -> void:
	stage = "路线校准"
	super()
