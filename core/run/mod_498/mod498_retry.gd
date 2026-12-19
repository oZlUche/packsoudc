## MOD-498：地图生成失败重试与重放定位。
## 原 MapGenerator.generate 至多 maxi(1, attempts) 轮：每轮清空 build_note、按 derive_seed 换种子 build，空图记一条 build 失败，
## 否则 validate；首个通过即返回，失败条数按规则累计进 failure_tally；用尽 push_error 返回空。
## 这里用隔离生成器按计划逐轮安排结果，自己按计划推算轮次、种子、失败轮数与同轮条数、累计表和最后一次说明，与原入口对照；
## 正式生成器（沙漏、环形）命中的那轮用新实例独立重放 build 和 validate。会走到用尽的情形只在工具的子进程里跑（报错不进测试套件）。只读，不改宿主。
class_name Mod498Retry
extends RefCounted

const LIMIT := 6
const CHAPTERS := ["res://data/chapters/clockwork_hourglass.tres", "res://data/chapters/free_mode.tres"]
const SCAN := {"res://data/chapters/clockwork_hourglass.tres": 40, "res://data/chapters/free_mode.tres": 6}


## 情形：plan / base / attempts；error = 会用尽（原入口报错，只在工具子进程跑）
static func scenes() -> Array:
	return [
		{"name": "首轮成功", "plan": ["ok"], "base": 4981, "attempts": 32},
		{"name": "先失败后成功", "plan": [{"null": "出生点放不下"}, {"fails": [["isolated", 3], ["goals", 1]]}, {"null": ""}, {"fails": [["isolated", 2]]}, "ok"], "base": 4982, "attempts": 32},
		{"name": "全败", "plan": [{"fails": [["reachable", 2]]}, {"null": "环数不够"}, {"fails": [["isolated", 1], ["goals", 2]]}], "base": 4983, "attempts": 3, "error": true},
		{"name": "次数为 0", "plan": ["ok"], "base": 4984, "attempts": 0},
		{"name": "次数为负且首轮成功", "plan": ["ok"], "base": 4985, "attempts": -3},
		{"name": "次数为负且首轮失败", "plan": [{"fails": [["goals", 1]]}, "ok"], "base": 4985, "attempts": -3, "error": true},
		{"name": "超过摘要上限", "plan": [{"fails": [["isolated", 9]]}, "ok"], "base": 4986, "attempts": 32},
		{"name": "超过摘要上限且用尽", "plan": [{"fails": [["isolated", 9]]}], "base": 4986, "attempts": 1, "error": true},
		{"name": "负种子", "plan": [{"fails": [["goals", 1]]}, "ok"], "base": -4987, "attempts": 32},
		{"name": "正种子对照", "plan": [{"fails": [["goals", 1]]}, "ok"], "base": 4987, "attempts": 32},
		{"name": "末轮空图用尽", "plan": [{"fails": [["goals", 1]]}, {"null": "出生点放不下"}], "base": 4988, "attempts": 2, "error": true},
	]


## 同一生成器连调两次：第二次的计数、累计表与说明不能串进上一次
static func repeats() -> Array:
	return [
		{"name": "成功后再调", "first": "先失败后成功", "then": {"plan": [{"fails": [["goals", 1]]}, "ok"], "base": 4989, "attempts": 32}},
		{"name": "成功后再调首轮成功", "first": "先失败后成功", "then": {"plan": ["ok"], "base": 4990, "attempts": 32}},
		{"name": "用尽后再调", "first": "全败", "then": {"plan": ["ok"], "base": 4991, "attempts": 32}, "error": true},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


## 独立的第 i 轮种子：「基础:轮次」的字符串哈希
static func my_seed(base: int, i: int) -> int:
	return hash(str(base) + ":" + str(i))


static func _msgs(st: Variant) -> Array:
	if st is Dictionary and (st as Dictionary).has("null"):
		var note := String(st["null"])
		return [["build", note if note != "" else "生成器没能造出图"]]
	var out: Array = []
	if st is Dictionary and (st as Dictionary).has("fails"):
		for f: Array in st["fails"]:
			for n in int(f[1]):
				out.append([String(f[0]), "%s 第 %d 条" % [f[0], n + 1]])
	return out


## 自己的说明文字：前 LIMIT 条「✗ [规则] 消息」，多了写「另有 N 条」
static func my_text(msgs: Array, limit: int = LIMIT) -> String:
	if msgs.is_empty():
		return "✓ 没有问题"
	var lines: Array = []
	for i in mini(msgs.size(), limit):
		lines.append("✗ [%s] %s" % [msgs[i][0], msgs[i][1]])
	if msgs.size() > limit:
		lines.append("…… 另有 %d 条" % (msgs.size() - limit))
	return "\n".join(lines)


## 按计划推算一次 generate
static func expect(s: Dictionary) -> Dictionary:
	var plan: Array = s["plan"]
	var n := maxi(1, int(s["attempts"]))
	var seeds: Array = []
	var tally := {}
	var rounds: Array = []
	var last: Array = []
	var note := ""
	var hit := -1
	for i in n:
		seeds.append(my_seed(int(s["base"]), i))
		var st: Variant = plan[i] if i < plan.size() else "ok"
		note = String(st["null"]) if st is Dictionary and (st as Dictionary).has("null") else ""
		var m := _msgs(st)
		last = m
		if m.is_empty():
			hit = i
			break
		var per := {}
		for x: Array in m:
			per[x[0]] = int(per.get(x[0], 0)) + 1
			tally[x[0]] = int(tally.get(x[0], 0)) + 1
		rounds.append(per)
	return {"used": (hit + 1) if hit >= 0 else n, "ok": hit >= 0, "seeds": seeds, "tally": tally, "failed_rounds": rounds.size(),
		"rounds": rounds, "note": note, "last_text": my_text(last), "tally_parts": _parts(tally)}


static func _parts(tally: Dictionary) -> Array:
	var out: Array = []
	for k in tally:
		out.append("%s × %d" % [k, tally[k]])
	out.sort()
	return out


static func _strkeys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


## 原入口跑一次（用传进来的隔离生成器）
static func host(gen: Mod498Stub, s: Dictionary) -> Dictionary:
	gen.set_plan(s["plan"])
	var g := gen.generate(null, int(s["base"]), int(s["attempts"]))
	var last_text := ""
	# 末轮造出了图才走到 validate，那一轮的校验对象就是 checks 的最后一个
	if not gen.graphs.is_empty() and gen.graphs[gen.graphs.size() - 1] != null:
		last_text = (gen.checks[gen.checks.size() - 1] as MapValidation).to_text()
	var hit_same := g != null and not gen.graphs.is_empty() and is_same(g, gen.graphs[gen.attempts_used - 1])
	var derive: Array = []
	for i in gen.attempts_used:
		derive.append(MapGenerator.derive_seed(int(s["base"]), i))
	return {"ok": g != null, "hit_same": hit_same, "used": gen.attempts_used, "seeds": gen.seeds.duplicate(), "derive": derive,
		"tally": _strkeys(gen.failure_tally), "note": gen.build_note, "last_text": last_text, "builds": gen.seeds.size()}


static func compare(m: Dictionary, h: Dictionary) -> Array:
	var bad: Array = []
	if bool(m["ok"]) != bool(h["ok"]):
		bad.append("结果：原%s，独立%s" % ["有图" if h["ok"] else "空", "有图" if m["ok"] else "空"])
	if bool(h["ok"]) and not bool(h["hit_same"]):
		bad.append("返回的不是命中那轮造的图")
	if int(m["used"]) != int(h["used"]):
		bad.append("轮数：原 %d，独立 %d" % [h["used"], m["used"]])
	if int(h["builds"]) != int(m["used"]):
		bad.append("build 调用 %d 次" % h["builds"])
	if str(m["seeds"]) != str(h["seeds"]):
		bad.append("种子次序不同")
	if str(h["derive"]) != str(h["seeds"]):
		bad.append("derive_seed 单独复现不同")
	if m["tally"] != h["tally"]:
		bad.append("累计表：原 %s，独立 %s" % [h["tally"], m["tally"]])
	if String(m["note"]) != String(h["note"]):
		bad.append("build_note：原「%s」，独立「%s」" % [h["note"], m["note"]])
	if String(h["last_text"]) != "" and String(h["last_text"]) != String(m["last_text"]):
		bad.append("最后一次说明不同")
	return bad


## 不会用尽的情形逐个对照（with_error = 连同会用尽的一起跑，只给工具子进程）
static func run_all(with_error: bool = false) -> Array:
	var rows: Array = []
	for s: Dictionary in scenes():
		var m := expect(s)
		if bool(s.get("error", false)) and not with_error:
			rows.append({"name": s["name"], "mine": m, "host": {}, "bad": [], "skipped": true})
			continue
		var h := host(Mod498Stub.new(), s)
		rows.append({"name": s["name"], "mine": m, "host": h, "bad": compare(m, h), "skipped": false})
	return rows


static func run_repeats(with_error: bool = false) -> Array:
	var rows: Array = []
	for r: Dictionary in repeats():
		if bool(r.get("error", false)) and not with_error:
			rows.append({"name": r["name"], "skipped": true, "bad": []})
			continue
		var gen := Mod498Stub.new()
		var first := scene(String(r["first"]))
		var h1 := host(gen, first)
		var then: Dictionary = r["then"]
		var m2 := expect(then)
		var h2 := host(gen, then)
		var bad := compare(expect(first), h1) + compare(m2, h2)
		rows.append({"name": r["name"], "first": h1, "mine": m2, "host": h2, "bad": bad, "skipped": false})
	return rows


## 正式生成器：扫种子找第一个需要重试的（没有就取最后一个），再用新实例独立重放每一轮 build + validate
static func replay_real(path: String, scan: int) -> Dictionary:
	var ch: Resource = load(path)
	var src: Resource = ch.map_source
	var id: StringName = src.generator_id
	var cfg: Resource = src.generator_config
	var gen := MapGeneratorRegistry.create(id)
	var base := 1
	var g: MapGraph = null
	for b in range(1, scan + 1):
		base = b
		g = gen.generate(cfg, b)
		if gen.attempts_used > 1:
			break
	var used := gen.attempts_used
	var host_tally := _strkeys(gen.failure_tally)
	var gen2 := MapGeneratorRegistry.create(id)
	var rng := RandomNumberGenerator.new()
	var mine_tally := {}
	var rounds: Array = []
	var hit: MapGraph = null
	var bad: Array = []
	for i in used:
		rng.seed = my_seed(base, i)
		gen2.build_note = ""
		var gi := gen2.build(cfg, rng)
		var v := MapValidation.new()
		if gi == null:
			v.fail(&"build", gen2.build_note if gen2.build_note != "" else "生成器没能造出图")
		else:
			gen2.validate(gi, v)
		var t := _strkeys(v.tally())
		rounds.append({"round": i + 1, "ok": v.ok(), "tally": t, "text": v.to_text()})
		if v.ok():
			hit = gi
			if i != used - 1:
				bad.append("第 %d 轮已通过，原入口却用了 %d 轮" % [i + 1, used])
			break
		for k in t:
			mine_tally[k] = int(mine_tally.get(k, 0)) + int(t[k])
	if hit == null:
		bad.append("重放没有一轮通过")
	elif g == null or str(hit.to_dict()) != str(g.to_dict()):
		bad.append("命中那轮重放的图与原入口返回的不同")
	if mine_tally != host_tally:
		bad.append("累计表：原 %s，重放 %s" % [host_tally, mine_tally])
	return {"chapter": path, "generator": String(id), "base": base, "used": used, "tally": host_tally, "rounds": rounds,
		"nodes": g.node_ids().size() if g != null else 0, "bad": bad}


static func look(cfg: Mod498Config = null, with_error: bool = false) -> Dictionary:
	var c := cfg if cfg != null else Mod498Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var real: Array = []
	for p: String in CHAPTERS:
		real.append(replay_real(p, int(SCAN[p])))
	return {"rows": run_all(with_error), "repeats": run_repeats(with_error), "real": real}
