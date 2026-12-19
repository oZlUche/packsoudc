## MOD-600：大型环图提前结束失败尝试时保留完整诊断 —— 按需重放 / 只补可证不变的校验 与完整流程、原 generate 对照
extends RefCounted

const S := preload("res://core/run/mod_600/mod600_survey.gd")
const R := preload("res://core/run/mod_600/mod600_retry.gd")


## 卡上点名的耗尽例：上限压到原本成图的前一次
static func run_exhaust_named(t) -> void:
	var cfg := S.config("large")
	for s in S.EXHAUST:
		var n := S.attempts_to_success(cfg, s)
		t.check(n >= 2, "%d 原本要试 %d 次" % [s, n])
		var c := S.case_of(cfg, s, n - 1, false)
		t.eq(S.kind_of(c.full), "耗尽", "%d 压到 %d 次就耗尽" % [s, n - 1])
		t.check(int(c.replay.stops) > 0, "%d 有早停（%d 次）" % [s, int(c.replay.stops)])
		t.eq(c.d_replay, {}, "%d 按需重放与完整流程等价" % s)
		t.eq(c.d_roads, {}, "%d 只补可证不变的校验与完整流程等价" % s)
		t.eq(String(c.replay.last_text), String(c.full.last_text), "%d 末次诊断相同" % s)
		t.check(String(c.full.last_text).contains("[coverage]"), "%d 末次里有覆盖" % s)
		t.eq(int(c.replay.pending), 0, "%d 重放补齐后没有空着的诊断" % s)


## 成功与混合拒因、别的规模：完整流程 = 原 generate；两条早停走法等价
static func run_success_and_scales(t) -> void:
	for sc in ["small", "medium", "large"]:
		var cfg := S.config(sc)
		for s in [5301, 5302]:
			var c := S.case_of(cfg, s, MapGenerator.MAX_ATTEMPTS, true)
			t.eq(String(c.d_orig), "", "%s %d 完整流程与原 generate 一致" % [sc, s])
			t.check(c.full.graph != null, "%s %d 成图" % [sc, s])
			t.eq(c.d_replay, {}, "%s %d 按需重放等价" % [sc, s])
			t.eq(c.d_roads, {}, "%s %d 只补校验等价" % [sc, s])
			t.eq(String(c.replay.dict), String(c.orig.dict), "%s %d 早停成图与原 generate 相同" % [sc, s])


## 反例：rest 移出必须型 —— 覆盖不达标的那几次前提确认不了，照走完整流程，不早停
static func run_counter_no_mandatory(t) -> void:
	var cfg := S.no_rest_mandatory("large")
	var c := S.case_of(cfg, 5301, MapGenerator.MAX_ATTEMPTS, true)
	t.eq(int(c.replay.stops) + int(c.roads.stops), 0, "不早停")
	t.check(int(c.replay.fallbacks) > 0, "覆盖不达标的 %d 次照走完整" % int(c.replay.fallbacks))
	var why := ""
	for row in c.replay.rows:
		if not (row.fallback as Array).is_empty():
			why = String(row.fallback[0])
			break
	t.check(why.begins_with("必须型"), "确认不了的是必须型：%s" % why)
	t.eq(c.d_replay, {}, "按需重放等价")
	t.eq(c.d_roads, {}, "只补校验等价")
	t.eq(String(c.d_orig), "", "与原 generate 一致")


## 首个差异：派生种子、明细条数、第几条、次数、末次诊断、成图都认
static func run_first_diff(t) -> void:
	var a := {"rows": [{"seed": 1, "failures": [["coverage", "x"], ["isolated", "y"]]}], "attempts_used": 1, "tally": {}, "last_text": "", "dict": "g"}
	var b: Dictionary = a.duplicate(true)
	t.eq(R.first_diff(a, b), {}, "相同")
	b.rows[0].failures = [["coverage", "x"]]
	t.eq(String(R.first_diff(a, b).what), "失败明细条数（2 / 1）", "少一条")
	b = a.duplicate(true)
	b.rows[0].failures = [["isolated", "y"], ["coverage", "x"]]
	t.eq(String(R.first_diff(a, b).what), "失败明细第 1 条", "顺序不同")
	b = a.duplicate(true)
	b.rows[0].seed = 2
	t.eq(String(R.first_diff(a, b).what), "派生种子", "种子不同")
	b = a.duplicate(true)
	b.dict = "h"
	t.eq(String(R.first_diff(a, b).what), "成图", "成图不同")
	t.eq(R.dups([["a", "x"], ["a", "x"], ["a", "y"]]), 1, "重复一条")


## 只补校验不拿半成品图做全套：跑完图上的类型规矩原样放回；只留覆盖、出生点、点数几项
static func run_roads_scope(t) -> void:
	var cfg := S.config("large")
	var gen := Mod600Gen.new()
	gen.stop_early = true
	var rng := RandomNumberGenerator.new()
	var hit := false
	for i in 8:
		rng.seed = MapGenerator.derive_seed(5324, i)
		gen.build(cfg, rng)
		if gen.stopped_graph == null:
			continue
		hit = true
		var g := gen.stopped_graph
		var before: Variant = g.layout_meta.get("type_rules")
		var v := MapValidation.new()
		R.roads(gen, g, cfg, v)
		t.eq(g.layout_meta.get("type_rules"), before, "类型规矩原样放回")
		for f in v.failures:
			t.check(not ["quota", "adjacent", "zone_content", "extract_spacing", "extract_band"].has(String(f["rule"])), "不补等后续步骤的规矩：%s" % f["rule"])
		var portals := 0
		for e in g.edges:
			if e.is_portal():
				portals += 1
		t.eq(portals, 0, "早停的图上没有传送")
		break
	t.check(hit, "5324 前 8 次里有早停")


## 反例二：撤离环间那条与覆盖同次失败 —— 只补校验少了它（列首个差异，回退），按需重放仍等价
static func run_counter_extract_gap(t) -> void:
	var c := S.case_of(S.wide_extract_gap("medium"), 5301, 6, false)
	t.check(int(c.replay.stops) > 0, "有早停")
	t.eq(c.d_replay, {}, "按需重放等价")
	var d: Dictionary = c.d_roads
	t.check(not d.is_empty(), "只补校验不等价")
	t.check(String(d.get("a", "")).begins_with("[extract_band]"), "首个差异是撤离环间：%s" % d.get("a", ""))
	t.eq(String(d.get("b", "")), "（没有）", "只补校验那条缺了它")
