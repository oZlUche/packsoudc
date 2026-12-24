## MAP07-A 甲板图（搁浅船骸）：[member decks] 层甲板从上往下叠，每层一排点，横着分左舷、船中、右舷三段；
## 上下两层之间两到三处舷梯，每处各在一段。入口在最上层船中，首领在最底层的一头。免费撤离点在第二层左舷那头，付费的在同一层另一头
class_name DeckMapConfig
extends Resource

## 一层至少、至多几个点
const POINTS_MIN := 4
const POINTS_MAX := 7

@export_group("形状")
@export var decks: int = 4
## 一共几个点 [至少, 至多]
@export var points: Vector2i = Vector2i(20, 23)
## 上下两层之间几处舷梯 [至少, 至多]
@export var stairs: Vector2i = Vector2i(2, 3)

@export_group("类型")
## 每层的配额、覆盖、不许相邻
@export var rules: LatticeTypeRules = null

@export_group("规模")
@export var scales: Array[DeckScale] = []


func scale_by_id(id: StringName) -> DeckScale:
	for p in scales:
		if p != null and p.id == id:
			return p
	return null


## 现在这份配置对应哪一档（层数一样的那档）；没有 null
func scale() -> DeckScale:
	for p in scales:
		if p != null and p.decks == decks:
			return p
	return null


func apply_scale(id: StringName, _rings: int = 0) -> void:
	var p := scale_by_id(id)
	if p == null:
		return
	decks = p.decks
	points = p.points
	if not p.coverage.is_empty() and rules != null:
		rules = rules.duplicate(true)
		for k in p.coverage:
			rules.coverage[k] = p.coverage[k]


static func sample() -> DeckMapConfig:
	var cfg := DeckMapConfig.new()
	cfg.rules = LatticeTypeRules.new()
	cfg.rules.quota = {"shop": [0, 1], "rest": [0, 1], "elite": [0, 2]}
	cfg.rules.coverage = {"rest": 7, "shop": 9}
	cfg.rules.extract_min_distance = 2
	return cfg
