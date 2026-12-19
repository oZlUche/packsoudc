## MOD-534：真实生成器的记录版。同环道路抽断这一步前后记下边表（次序、两端、种类、单向）、受保护的边、随机数状态与抽断概率；生成本身原样。
class_name Mod534Gen
extends RingMapGenerator

var ran := false
var before_edges: Array = []
var after_edges: Array = []
var before_state := 0
var after_state := 0
var protected_keys: Array = []
var chance := 0.0


static func edge_rows(g: MapGraph) -> Array:
	var out: Array = []
	for e in g.edges:
		out.append([e.from_id, e.to_id, String(e.kind), e.directed])
	return out


func _break_tangentials() -> void:
	ran = true
	before_edges = edge_rows(_graph)
	before_state = _rng.state
	protected_keys = _protected_edges.keys()
	protected_keys.sort()
	chance = _cfg.tangential_break_chance
	super._break_tangentials()
	after_edges = edge_rows(_graph)
	after_state = _rng.state
