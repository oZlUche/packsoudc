## MAP06-A 林中空地（缠根林海）：[member glades] 块空地连成一圈，每块 3～5 个点，块内绕成一圈；挨着的两块之间只有一条小路。
## 入口在一块，首领在圈上最远的那块，两边各有一条路过去 —— 断掉任何一条小路都还走得到。
## 每块空地有一种偏向（猎场、药圃、旧营，[member biases]），入口那块没有。免费撤离点在入口隔壁，付费的在另一边路的中段
class_name GladeMapConfig
extends Resource

## 一块空地至少、至多几个点
const POINTS_MIN := 3
const POINTS_MAX := 5

@export_group("形状")
@export var glades: int = 5
## 一共几个点 [至少, 至多]
@export var points: Vector2i = Vector2i(20, 23)

@export_group("类型")
## 每块空地的配额、覆盖、不许相邻（这里的「层」= 空地）
@export var rules: LatticeTypeRules = null
## 偏向 → {"weights": 类型权重, "produce": 产物倍率, "material_nodes": {种类: 个数}, "exclude_kinds": [不许搜的种类], "sure": {类型: 至少几个}}
@export var biases: Dictionary = {}

@export_group("规模")
@export var scales: Array[GladeScale] = []


func bias_ids() -> Array[String]:
	var out: Array[String] = []
	for k in biases:
		out.append(String(k))
	return out


func scale_by_id(id: StringName) -> GladeScale:
	for p in scales:
		if p != null and p.id == id:
			return p
	return null


## 现在这份配置对应哪一档（空地数一样的那档）；没有 null
func scale() -> GladeScale:
	for p in scales:
		if p != null and p.glades == glades:
			return p
	return null


func apply_scale(id: StringName, _rings: int = 0) -> void:
	var p := scale_by_id(id)
	if p == null:
		return
	glades = p.glades
	points = p.points
	if not p.coverage.is_empty() and rules != null:
		rules = rules.duplicate(true)
		for k in p.coverage:
			rules.coverage[k] = p.coverage[k]


static func sample() -> GladeMapConfig:
	var cfg := GladeMapConfig.new()
	cfg.rules = LatticeTypeRules.new()
	cfg.rules.quota = {"shop": [0, 1], "rest": [0, 1], "elite": [0, 2]}
	cfg.rules.coverage = {"rest": 6, "shop": 8}
	cfg.rules.extract_min_distance = 2
	cfg.biases = {"hunt": {"weights": {"battle": 5, "search": 1, "event": 1}}, "herb": {"weights": {"battle": 2, "search": 4, "event": 2}},
		"camp": {"weights": {"battle": 2, "search": 4, "chest": 3}}}
	return cfg
