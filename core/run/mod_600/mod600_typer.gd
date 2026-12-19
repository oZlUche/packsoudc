## MOD-600 类型分配子类：原各步一步不改。覆盖补位（_enforce_coverage）之后，开了早停就按原校验同一判法看覆盖；
## 不达标且下列前提都能确认时才停（后面的相邻、撤离、材料、校准、路线分都不跑），有一条确认不了就照走完整流程：
## 必须型（覆盖的每一类都是必须型，后续步骤不会新放）；覆盖规则（校验用的覆盖表就是配置的覆盖表）；
## 相邻那步不碰喘气处（此刻没有一对禁止相邻的点里有覆盖类）；传送（此刻图上没有传送边，校验也会摘掉）；全部定型（没有空类型）。
class_name Mod600Typer
extends RingTypeAssigner

var stop_early := false
var stopped := false
## 覆盖不达标、但前提确认不了而照走完整流程时，确认不了的是哪几条
var fallback: Array = []
## 补位后覆盖不达标的那几条（原校验文字）
var misses: Array = []


func _enforce_coverage() -> void:
	super()
	if not stop_early:
		return
	var rules := RingTypeAssigner.rules_from_config(_cfg)
	misses = coverage_misses(_g, rules)
	if misses.is_empty():
		return
	fallback = unconfirmed(_g, _cfg, rules)
	stopped = fallback.is_empty()


## 原 RingTypeAssigner.validate 覆盖那一段（同一顺序、同一文字）
static func coverage_misses(g: MapGraph, rules: Dictionary) -> Array:
	var out: Array = []
	var threshold := int(rules.get("no_haven_in_danger_above", 1))
	var coverage: Dictionary = rules.get("coverage", {})
	for t in coverage:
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
			out.append("%d 个节点距最近的 %s 超过 %d 步（最远 %s）" % [over, t, k, "到不了" if worst >= (1 << 20) else str(worst)])
	return out


## 早停前提里确认不了的几条（空 = 都确认了）
static func unconfirmed(g: MapGraph, cfg: RingMapConfig, rules: Dictionary) -> Array:
	var out: Array = []
	var haven: Array = (rules.get("coverage", {}) as Dictionary).keys()
	for t in haven:
		if not cfg.mandatory_types.has(StringName(t)):
			out.append("必须型：%s 不是必须型" % t)
	if haven.is_empty() or rules.get("coverage", {}) != cfg.coverage:
		out.append("覆盖规则：校验用的覆盖表与配置不一致")
	for e in g.edges:
		var ta := g.get_node(e.from_id).type
		var tb := g.get_node(e.to_id).type
		if MapNodeTypes.pair_forbidden(cfg.no_adjacent, ta, tb) and (haven.has(String(ta)) or haven.has(String(tb))):
			out.append("相邻：%d（%s）与 %d（%s）禁止相邻，相邻那步可能改掉喘气处" % [e.from_id, ta, e.to_id, tb])
			break
	for e in g.edges:
		if e.is_portal():
			out.append("传送：此刻图上已有传送边")
			break
	for id in g.node_ids():
		if g.get_node(id).type == &"":
			out.append("定型：节点 %d 还没有类型" % id)
			break
	return out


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
