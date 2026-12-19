## MOD-600：独立副本上的重试循环（原 MapGenerator.generate 照抄：同一 derive_seed、同一上限；用尽不 push_error，
## 原来报错里那段末次诊断留在 last_text）。三条走法：
## - full：完整流程，不早停（对照原 generate）。
## - replay：补位后覆盖不达标且前提都确认了就结束这次尝试；诊断先空着，要看（diagnose）时用同一派生种子把这次
##   尝试完整重放一遍补齐 —— 按需重放。
## - roads：同样早停，当场只补「可证不变」的那几条校验（通用、道路、高危区、覆盖、喘气处、出生点、点数、缺区、出生间隔）；
##   配额、相邻、高危区内容、撤离间距、撤离环间要等后面的步骤，不补。不拿半成品图做全套校验。
## 前提确认不了的那次照走完整流程（不早停）。不改生成器，不碰正式入口。
class_name Mod600Retry
extends RefCounted

const MODES := ["full", "replay", "roads"]
## 早停当场能补的类型规矩（其余类型规矩要等后续步骤）
const PROVEN_TYPE_RULES := ["coverage", "no_haven_in_danger_above", "spawn_typed_entries", "node_range"]


## 返回 {graph, dict（成图的 to_dict 文本，失败为空）, attempts_used, rows: [{i, seed, stopped, fallback, pending, failures}],
## tally, last_text, stops, fallbacks, us（整次微秒）}；replay 走法 rows 里早停的那几次 pending = true
static func run(cfg: RingMapConfig, base_seed: int, attempts: int, mode: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var gen := Mod600Gen.new()
	gen.stop_early = mode != "full"
	var rng := RandomNumberGenerator.new()
	var rows: Array = []
	var out := {"graph": null, "dict": "", "attempts_used": 0, "rows": rows, "stops": 0, "fallbacks": 0, "mode": mode,
		"cfg": cfg, "seed": base_seed}
	for i in maxi(1, attempts):
		out.attempts_used = i + 1
		var s := MapGenerator.derive_seed(base_seed, i)
		rng.seed = s
		gen.build_note = ""
		var graph := gen.build(cfg, rng)
		var v := MapValidation.new()
		var row := {"i": i, "seed": s, "stopped": false, "fallback": [], "pending": false, "failures": []}
		var typer: Mod600Typer = gen.last_typer
		if typer != null and not typer.fallback.is_empty():
			row.fallback = typer.fallback.duplicate()
			out.fallbacks += 1
		if graph == null and gen.stopped_graph != null:
			row.stopped = true
			out.stops += 1
			if mode == "replay":
				row.pending = true
			else:
				roads(gen, gen.stopped_graph, cfg, v)
		elif graph == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "生成器没能造出图")
		else:
			gen.validate(graph, v)
		row.failures = pairs(v)
		rows.append(row)
		if graph != null and v.ok():
			out.graph = graph
			out.dict = var_to_str(graph.to_dict())
			break
	out.us = Time.get_ticks_usec() - t0
	_sum(out)
	return out


## 只补可证不变的那几条：把图上的类型规矩换成只剩覆盖、出生点、点数这几项，再走原生成器的校验（去传送、道路、高危区、缺区、出生间隔）
static func roads(gen: Mod600Gen, g: MapGraph, cfg: RingMapConfig, v: MapValidation) -> void:
	var all := RingTypeAssigner.rules_from_config(cfg)
	var some := {}
	for k in PROVEN_TYPE_RULES:
		if all.has(k):
			some[k] = all[k]
	var keep: Variant = g.layout_meta.get("type_rules")
	g.layout_meta["type_rules"] = some
	gen.validate(g, v)
	if keep == null:
		g.layout_meta.erase("type_rules")
	else:
		g.layout_meta["type_rules"] = keep


## 按需重放：把 pending 的那几次用同一派生种子、完整流程重放一遍补上诊断。返回重放用的微秒
static func diagnose(res: Dictionary) -> int:
	var t0 := Time.get_ticks_usec()
	for row in res.rows:
		if not bool(row.pending):
			continue
		var gen := Mod600Gen.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(row.seed)
		var g := gen.build(res.cfg, rng)
		var v := MapValidation.new()
		if g == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "生成器没能造出图")
		else:
			gen.validate(g, v)
		row.failures = pairs(v)
		row.pending = false
	_sum(res)
	return Time.get_ticks_usec() - t0


static func pairs(v: MapValidation) -> Array:
	var out: Array = []
	for f in v.failures:
		out.append([String(f["rule"]), String(f["message"])])
	return out


## 累计（照原 generate：成功那次之前的失败逐次累进；末次诊断 = 最后一次的 to_text）
static func _sum(res: Dictionary) -> void:
	var tally := {}
	var last := MapValidation.new()
	var pending := 0
	var rows: Array = res.rows
	for idx in rows.size():
		var row: Dictionary = rows[idx]
		last = MapValidation.new()
		for f in row.failures:
			last.fail(StringName(f[0]), String(f[1]))
		if bool(row.pending):
			pending += 1
		if res.graph != null and idx == rows.size() - 1:
			continue
		var t := last.tally()
		for r in t:
			tally[String(r)] = int(tally.get(String(r), 0)) + int(t[r])
	res.tally = tally
	res.last_text = "" if res.graph != null else last.to_text()
	res.pending = pending


## 一次尝试里重复的条数：同一规则同一句话出现第二次起各算一条
static func dups(failures: Array) -> int:
	var seen := {}
	var n := 0
	for f in failures:
		var k := "%s|%s" % [f[0], f[1]]
		if seen.has(k):
			n += 1
		seen[k] = true
	return n


## a、b 两次整次生成的首个差异（空 = 等价）：尝试次数、每次的派生种子与失败明细（顺序、重复都算）、累计、末次诊断、成图
static func first_diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var n := mini((a.rows as Array).size(), (b.rows as Array).size())
	for k in n:
		var ra: Dictionary = a.rows[k]
		var rb: Dictionary = b.rows[k]
		if int(ra.seed) != int(rb.seed):
			return {"at": k + 1, "what": "派生种子", "a": str(ra.seed), "b": str(rb.seed)}
		if ra.failures != rb.failures:
			var fa: Array = ra.failures
			var fb: Array = rb.failures
			var j := 0
			while j < mini(fa.size(), fb.size()) and fa[j] == fb[j]:
				j += 1
			var why := "失败明细第 %d 条" % (j + 1)
			if fa.size() != fb.size() and j == mini(fa.size(), fb.size()):
				why = "失败明细条数（%d / %d）" % [fa.size(), fb.size()]
			return {"at": k + 1, "what": why, "a": _f(fa, j), "b": _f(fb, j)}
	if int(a.attempts_used) != int(b.attempts_used):
		return {"at": n + 1, "what": "尝试次数", "a": str(a.attempts_used), "b": str(b.attempts_used)}
	if a.tally != b.tally:
		return {"at": 0, "what": "累计", "a": str(a.tally), "b": str(b.tally)}
	if String(a.last_text) != String(b.last_text):
		return {"at": 0, "what": "末次诊断", "a": String(a.last_text), "b": String(b.last_text)}
	if String(a.dict) != String(b.dict):
		return {"at": 0, "what": "成图", "a": str(String(a.dict).hash()), "b": str(String(b.dict).hash())}
	return {}


static func _f(fs: Array, j: int) -> String:
	return "（没有）" if j >= fs.size() else "[%s] %s" % [fs[j][0], fs[j][1]]


## 原 generate 的整次结果（对照用）：成图、尝试次数、累计。用尽时原流程会 push_error，调用方只在会成图的情形里用
static func original(cfg: RingMapConfig, base_seed: int, attempts: int) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var gen := RingMapGenerator.new()
	var g := gen.generate(cfg, base_seed, attempts)
	var us := Time.get_ticks_usec() - t0
	var tally := {}
	for r in gen.failure_tally:
		tally[String(r)] = int(gen.failure_tally[r])
	return {"dict": var_to_str(g.to_dict()) if g != null else "", "attempts_used": gen.attempts_used, "tally": tally, "us": us}
