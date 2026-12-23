## MAP05-A 两岸图（冰封渡口）：分层格阵，左右两岸各 [member bank_width] 列，中间一列是河。
## 出生那层和首领那层横跨两岸（河在这两层冻实了）；中间层只有 [member bridges] 处冰桥能过河，桥落在哪几层每局随机。
## 上下都能走。左岸、右岸各用自己的点位权重和产物（冰岸没有林地）。撤离：免费点在入口上一层，付费的渡船在中间层的右岸
class_name FordMapConfig
extends Resource

@export_group("形状")
## 每岸几列
@export var bank_width: int = 3
## 几层（含出生那层和首领那层）
@export var rows: int = 6
## 中间层里几座冰桥
@export var bridges: int = 2
## 中间层每岸填几成格子
@export var fill: float = 0.8
@export var entry_count: int = 2

@export_group("边")
@export var forward_reach: int = 1
@export var lateral_span: int = 1
@export var forward_break_chance: float = 0.3
@export var lateral_break_chance: float = 0.35

@export_group("分档")
@export var erosion_reversed: bool = false
@export var danger_by_row: Array[int] = []

@export_group("类型")
@export var rules: LatticeTypeRules = null
## 左岸（林岸）的类型权重；空 = 照规则
@export var left_weights: Dictionary = {}
## 右岸（冰岸）的类型权重；空 = 照规则
@export var right_weights: Dictionary = {}

@export_group("规模")
@export var scales: Array[FordScale] = []

@export_group("材料")
## 两岸各自的产物表（标签 → 倍率）与材料节点（种类 → 个数）
@export var left_produce: Dictionary = {}
@export var left_material_nodes: Dictionary = {}
@export var right_produce: Dictionary = {}
@export var right_material_nodes: Dictionary = {}
## 右岸的资源点不许搜的种类
@export var right_exclude_kinds: Array = []


func cols() -> int:
	return bank_width * 2 + 1


func river_col() -> int:
	return bank_width


func left_cols() -> Array[int]:
	var out: Array[int] = []
	for c in bank_width:
		out.append(c)
	return out


func right_cols() -> Array[int]:
	var out: Array[int] = []
	for c in bank_width:
		out.append(bank_width + 1 + c)
	return out


## 撤离层：入口上一层（免费，过半关闭）+ 中间层（付费渡船，右岸）
func extract_rows() -> Array[int]:
	@warning_ignore("integer_division")
	var mid := maxi(2, rows / 2)
	return [1, mid] as Array[int] if mid < rows - 1 else [1] as Array[int]


## 交给生成器的类型规则：按层数补撤离层、渡船只在右岸、两岸各自的权重（不改资产本身）
func shaped_rules() -> LatticeTypeRules:
	if rules == null:
		return null
	var r := rules.duplicate(true) as LatticeTypeRules
	r.extract_per_row = true
	r.extract_rows = extract_rows()
	r.extract_count = Vector2i(r.extract_rows.size(), r.extract_rows.size())
	var banks: Array[int] = []
	banks.assign(left_cols() + right_cols())
	r.extract_cols = {1: banks}     # 免费点不落在河上（入口上一层若是桥层）
	if r.extract_rows.size() > 1:
		r.extract_cols[r.extract_rows[1]] = right_cols()
	r.col_weights = []
	if not left_weights.is_empty():
		r.col_weights.append({"cols": left_cols(), "weights": left_weights})
	if not right_weights.is_empty():
		r.col_weights.append({"cols": right_cols(), "weights": right_weights})
	return r


func scale_by_id(id: StringName) -> FordScale:
	for p in scales:
		if p != null and p.id == id:
			return p
	return null


## 现在这份配置对应哪一档（层数一样的那档）；没有 null
func scale() -> FordScale:
	for p in scales:
		if p != null and p.rows == rows:
			return p
	return null


func apply_scale(id: StringName, _rings: int = 0) -> void:
	var p := scale_by_id(id)
	if p == null:
		return
	rows = p.rows
	bridges = p.bridges
	if not p.coverage.is_empty() and rules != null:
		rules = rules.duplicate(true)
		for k in p.coverage:
			rules.coverage[k] = p.coverage[k]


## 材料节点一共几个；[param skip] 里的种类不算
func material_node_count(skip: Array = []) -> int:
	var n := 0
	for table in [left_material_nodes, right_material_nodes]:
		for k in table:
			if not skip.has(String(k)):
				n += int(table[k])
	return n


## 两岸各一段，从出生那层到首领那层
func segments() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not left_produce.is_empty() or not left_material_nodes.is_empty():
		out.append({"from": 0, "to": rows - 1, "cols": left_cols(), "produce": left_produce, "material_nodes": left_material_nodes})
	if not right_produce.is_empty() or not right_material_nodes.is_empty() or not right_exclude_kinds.is_empty():
		out.append({"from": 0, "to": rows - 1, "cols": right_cols(), "produce": right_produce, "material_nodes": right_material_nodes,
			"exclude_kinds": right_exclude_kinds})
	return out


static func sample() -> FordMapConfig:
	var cfg := FordMapConfig.new()
	cfg.rules = LatticeTypeRules.new()
	cfg.rules.extract_min_distance = 2
	return cfg
