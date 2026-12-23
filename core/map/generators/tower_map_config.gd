## 塔形（8-2，报告 078；作者第二轮定义）：等腰三角形，底层最宽、一层层向上收窄到塔尖；出生在底层，终点在塔尖。
## **横向的层，登上一层就不能向下**：同层可以自由横着走，层与层之间的路只许向上（作者定的塔的规则，默认开着；
## `one_way` 关掉就是一座能上下的塔）。数值全是占位。
class_name TowerMapConfig
extends Resource

@export_group("形状")
## 底层几列
@export var base_width: int = 7
## 每上一层，两边各收几列（等腰：每层窄 2 × 它）
@export var shrink_per_row: int = 1
## 几层。0 = 收窄到 1 列为止
@export var floors: int = 0
## 每层填几成格子（底层、塔尖全填）
@export var fill: float = 0.8
@export var entry_count: int = 2

@export_group("边")
@export var forward_reach: int = 1
@export var lateral_span: int = 1
@export var forward_break_chance: float = 0.3
@export var lateral_break_chance: float = 0.35

@export_group("不回头")
## 登上一层就不能向下：层与层之间的路只许向上走，同层照旧自由横着走。塔的定义，默认开着
@export var one_way: bool = true
## 从第几层起单向（0 = 出生那层）
@export var one_way_from_floor: int = 0

@export_group("分档")
@export var erosion_reversed: bool = false
@export var danger_by_row: Array[int] = []

@export_group("类型")
## 类型规则。`extract_rows` 空且 `extract_per_row` 开着时，撤离层由 [method extract_rows_for] 按层数算（半山一层 + 山顶下一层）
@export var rules: LatticeTypeRules = null

@export_group("规模")
## MAP03-A：可挑的规模（照沙漏）；空 = 只有配置里现成的这一种
@export var scales: Array[TowerScale] = []

@export_group("材料")
## MAP03-A：整座塔的产物表（标签 → 倍率）与材料节点（种类 → 个数），一段到顶
@export var produce: Dictionary = {}
@export var material_nodes: Dictionary = {}
## MAP04-A：撤离层怎么放（`extract_per_row` 打开、`extract_rows` 留空时用）。`ridge` = 半山 + 山顶下一层（雷鸣山径）；
## `mine` = 入口下一层 + 中间层（沉根矿井，入口在最宽的底层）
@export var extract_layout: StringName = &"ridge"


## 每层的宽度，底层在前
func widths() -> Array[int]:
	var out: Array[int] = []
	var w := base_width
	var count := 0
	while w >= 1 and (floors <= 0 or count < floors):
		out.append(w)
		count += 1
		w -= 2 * maxi(0, shrink_per_row)
		if shrink_per_row <= 0 and floors <= 0:
			break     # 不收窄又不限层数：只一层，形状说不通，交给 problem() 报
	while floors > 0 and out.size() < floors:
		out.append(1)
	return out


func row_count() -> int:
	return widths().size()


## 中途撤离点默认落在正中那一层
func default_extract_rows() -> Array[int]:
	@warning_ignore("integer_division")
	return [row_count() / 2] as Array[int]


static func sample() -> TowerMapConfig:
	var cfg := TowerMapConfig.new()
	cfg.rules = LatticeTypeRules.new()
	cfg.rules.extract_rows = cfg.default_extract_rows()
	cfg.rules.extract_count = Vector2i(1, 1)
	cfg.rules.extract_min_distance = 3
	return cfg


## 撤离点放在哪几层：免费点在半山（(层数 - 1) / 2），付费点在山顶下一层（层数 - 2）。层数不足 4 时只有一处
func extract_rows_for(rows: int) -> Array[int]:
	if extract_layout == &"mine":
		@warning_ignore("integer_division")
		var deep := maxi(2, rows / 2)
		return [1, deep] as Array[int] if deep < rows - 1 else [1] as Array[int]
	@warning_ignore("integer_division")
	var mid := (rows - 1) / 2
	var out: Array[int] = [mid]
	if rows - 2 > mid:
		out.append(rows - 2)
	return out


## 交给生成器的类型规则：按层数补上撤离层（不改资产本身）
func shaped_rules() -> LatticeTypeRules:
	if rules == null or not rules.extract_per_row or not rules.extract_rows.is_empty():
		return rules
	var r := rules.duplicate(true) as LatticeTypeRules
	r.extract_rows = extract_rows_for(row_count())
	r.extract_count = Vector2i(r.extract_rows.size(), r.extract_rows.size())
	return r


func scale_by_id(id: StringName) -> TowerScale:
	for p in scales:
		if p != null and p.id == id:
			return p
	return null


## 现在这份配置对应哪一档（底宽一样的那档）；没有 null
func scale() -> TowerScale:
	for p in scales:
		if p != null and p.base_width == base_width:
			return p
	return null


## 换一档规模：底宽、覆盖要求按这一档（[param _rings] 是环形配置的参数，这里不用）
func apply_scale(id: StringName, _rings: int = 0) -> void:
	var p := scale_by_id(id)
	if p == null:
		return
	base_width = p.base_width
	if not p.coverage.is_empty() and rules != null:
		rules = rules.duplicate(true)
		for k in p.coverage:
			rules.coverage[k] = p.coverage[k]


## 材料节点一共几个；[param skip] 里的种类（稀有资源点，不保底）不算
func material_node_count(skip: Array = []) -> int:
	var n := 0
	for k in material_nodes:
		if not skip.has(String(k)):
			n += int(material_nodes[k])
	return n


## 整座塔一段
func segments() -> Array[Dictionary]:
	if produce.is_empty() and material_nodes.is_empty():
		return [] as Array[Dictionary]
	return [{"from": 0, "to": row_count() - 1, "produce": produce, "material_nodes": material_nodes}] as Array[Dictionary]
