## MOD-588 类型分配子类：原各步一步不改。覆盖补位（rest、shop 两类都补完）之后用原校验同一判法看一眼覆盖；
## stop_early 为真且覆盖不达标时，后面各步（相邻、撤离、材料、校准、路线分）都不再跑。
## check 为假时连这一眼都不看（量原流程的纯耗时）。
class_name Mod588Typer
extends RingTypeAssigner

var check := true
var stop_early := false
var stopped := false
## 补位后覆盖不达标的各类：[{t, k, over, worst}]
var fill_fail: Array = []
var cov_us := 0
## 记不记补位后的类型（计时时关掉，免得把记录本身算进早停的成本）
var keep_types := true
## 补位后（早停判定那一刻）的类型，供与终判对照
var fill_types: Dictionary = {}


func _enforce_coverage() -> void:
	super()
	if not check:
		return
	var t0 := Time.get_ticks_usec()
	fill_fail = Mod588Typer.coverage_misses(_g, _cfg.coverage, _cfg.no_haven_in_danger_above)
	cov_us = Time.get_ticks_usec() - t0
	if keep_types:
		for id in _g.node_ids():
			fill_types[id] = String(_g.get_node(id).type)
	if stop_early and not fill_fail.is_empty():
		stopped = true


## 原 RingTypeAssigner.validate 覆盖那一段的同一判法（类型按字典序，与原校验逐类的顺序无关，只取集合）
static func coverage_misses(g: MapGraph, coverage: Dictionary, threshold: int) -> Array:
	var out: Array = []
	var ts: Array = coverage.keys()
	ts.sort()
	for t in ts:
		var k := int(coverage[t])
		var dist := MapNavigator.distances_to_type(g, StringName(t))
		var over := 0
		var worst := 0
		for id in g.node_ids():
			var d := int(dist.get(id, 1 << 20))
			if d > k and g.get_node(id).danger <= threshold:
				over += 1
				worst = maxi(worst, d)
		if over > 0:
			out.append({"t": String(t), "k": k, "over": over, "worst": worst})
	return out


## 原校验的覆盖文字（同一格式），早停时当作这次尝试的诊断
static func coverage_text(m: Dictionary) -> String:
	return "%d 个节点距最近的 %s 超过 %d 步（最远 %s）" % [int(m["over"]), m["t"], int(m["k"]), "到不了" if int(m["worst"]) >= (1 << 20) else str(m["worst"])]


func _enforce_adjacency() -> void:
	if not stopped:
		super()


func _place_extracts() -> void:
	if not stopped:
		super()


func _assign_material_kinds() -> void:
	if not stopped:
		super()


func _calibrate_routes() -> void:
	if not stopped:
		super()


func _write_route_scores() -> void:
	if not stopped:
		super()
