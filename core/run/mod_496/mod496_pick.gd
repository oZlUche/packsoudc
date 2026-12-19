## MOD-496：地图类型按权重抽选的遍历顺序与排除列表。
## 原 MapRng.pick_weighted 按 order（空则字典插入序）遍历，exclude 按字符串比跳过，再交 pick_index：总和 ≤ 0 不掷骰返回回退值，
## 否则 randf() × 总和按序扣减到 ≤ 0。这里自己列参与键与累计区间，用另一个同种子随机数掷点、按区间落点，
## 与原入口的结果、回退值、随机状态和下一随机值逐次对照；两种合法顺序结果不同时，用小表重放首个差异，
## 掷点与随机状态相同就判为顺序变化，不算随机漂移。真实路径取格阵 _weighted 与环形 _pick_weighted。只读，不改宿主。
class_name Mod496Pick
extends RefCounted

const DRAWS := 8
const DIFF_LIMIT := 64
const LATTICE_CHAPTER := "res://data/chapters/clockwork_hourglass.tres"
const RING_CHAPTER := "res://data/chapters/free_mode.tres"


## 情形：weights / order / exclude / fallback / seed；same = 应与哪个情形逐次一致
static func scenes() -> Array:
	var sn_keys := {}
	sn_keys[&"a"] = 1
	sn_keys[&"b"] = 2
	return [
		{"name": "插入序 a b c", "weights": {"a": 1, "b": 1, "c": 1}, "seed": 4961},
		{"name": "插入序 c a b", "weights": {"c": 1, "a": 1, "b": 1}, "seed": 4961},
		{"name": "显式顺序覆盖", "weights": {"c": 1, "a": 1, "b": 1}, "order": ["a", "b", "c"], "seed": 4961, "same": "插入序 a b c"},
		{"name": "显式顺序只列一部分", "weights": {"a": 1, "b": 1, "c": 1}, "order": ["c", "b"], "seed": 4962},
		{"name": "排除首", "weights": {"a": 1, "b": 1, "c": 1}, "exclude": ["a"], "seed": 4963},
		{"name": "排除尾", "weights": {"a": 1, "b": 1, "c": 1}, "exclude": ["c"], "seed": 4963},
		{"name": "排除全部", "weights": {"a": 1, "b": 1, "c": 1}, "exclude": ["a", "b", "c"], "fallback": &"battle", "seed": 4964},
		{"name": "StringName 键配字符串排除", "weights": sn_keys, "exclude": ["a"], "seed": 4965},
		{"name": "字符串键配 StringName 排除", "weights": {"a": 1, "b": 2}, "exclude": [&"b"], "seed": 4965},
		{"name": "StringName 显式顺序", "weights": {"a": 1, "b": 2}, "order": [&"b", &"a"], "seed": 4965},
		{"name": "空表", "weights": {}, "fallback": &"battle", "seed": 4966},
		{"name": "零总和", "weights": {"a": 0, "b": 0}, "fallback": &"battle", "seed": 4966},
		{"name": "单一剩余键", "weights": {"a": 1, "b": 3}, "exclude": ["b"], "seed": 4967},
		{"name": "负权重", "weights": {"a": -1, "b": 2, "c": 1}, "seed": 4968},
		{"name": "回退值空", "weights": {"a": 1}, "exclude": ["a"], "seed": 4969},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


## 独立列参与键与累计区间：[键, 起, 止]
static func intervals(weights: Dictionary, order: Array, exclude: Array) -> Dictionary:
	var ex: Array[String] = []
	for e in exclude:
		ex.append(String(e))
	var src: Array = order if not order.is_empty() else weights.keys()
	var rows: Array = []
	var lo := 0.0
	for k in src:
		var s := String(k)
		if s in ex:
			continue
		var w := float(weights[k])
		rows.append([s, lo, lo + w])
		lo += w
	return {"rows": rows, "total": lo}


## 独立一次抽取：按区间落点（roll ≤ 止 的第一个；落不进取最后一个）
static func mine_once(weights: Dictionary, order: Array, exclude: Array, fallback: StringName, rng: RandomNumberGenerator) -> Dictionary:
	var iv := intervals(weights, order, exclude)
	var rows: Array = iv["rows"]
	if rows.is_empty() or float(iv["total"]) <= 0.0:
		return {"pick": String(fallback), "drew": false, "roll": -1.0, "rows": rows, "total": iv["total"], "fallback": true}
	var roll := rng.randf() * float(iv["total"])
	var pick: String = rows[rows.size() - 1][0]
	for r: Array in rows:
		if roll <= float(r[2]):
			pick = r[0]
			break
	return {"pick": pick, "drew": true, "roll": roll, "rows": rows, "total": iv["total"], "fallback": false}


static func _rng(sd: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	return r


static func _arr(s: Dictionary, k: String) -> Array:
	return s.get(k, []) as Array


## 一个情形连抽 DRAWS 次：mine 用自己的随机数，got 走原 MapRng.pick_weighted，同种子
static func run_scene(s: Dictionary, draws: int = DRAWS) -> Dictionary:
	var fb: StringName = s.get("fallback", &"")
	var mr := _rng(int(s["seed"]))
	var gr := _rng(int(s["seed"]))
	var mine: Array = []
	var got: Array = []
	var bad: Array = []
	for i in draws:
		var before := gr.state
		var m := mine_once(s["weights"], _arr(s, "order"), _arr(s, "exclude"), fb, mr)
		var g := String(MapRng.pick_weighted(s["weights"], gr, _arr(s, "order"), _arr(s, "exclude"), fb))
		mine.append(m)
		got.append(g)
		if g != String(m["pick"]):
			bad.append("第 %d 次：原 %s，独立 %s" % [i + 1, g, m["pick"]])
		if (gr.state != before) != bool(m["drew"]):
			bad.append("第 %d 次：随机消耗不同（原%s掷骰）" % [i + 1, "有" if gr.state != before else "没"])
		if mr.state != gr.state:
			bad.append("第 %d 次后随机状态不同" % (i + 1))
	var idx := _index_check(s, int(s["seed"]))
	if not idx.is_empty():
		bad.append(idx)
	return {"name": s["name"], "mine": mine, "got": got, "picks": mine.map(func(m: Dictionary) -> String: return String(m["pick"])),
		"state": gr.state, "mine_next": mr.randf(), "got_next": gr.randf(), "bad": bad}


## pick_index 数组版独立核一次：下标与随机消耗
static func _index_check(s: Dictionary, sd: int) -> String:
	var iv := intervals(s["weights"], _arr(s, "order"), _arr(s, "exclude"))
	var ws: Array[float] = []
	for r: Array in iv["rows"]:
		ws.append(float(r[2]) - float(r[1]))
	var gr := _rng(sd)
	var mr := _rng(sd)
	var gi := MapRng.pick_index(ws, gr)
	var m := mine_once(s["weights"], _arr(s, "order"), _arr(s, "exclude"), &"", mr)
	var mi := -1
	for i in (iv["rows"] as Array).size():
		if String(iv["rows"][i][0]) == String(m["pick"]) and bool(m["drew"]):
			mi = i
			break
	if gi != mi or gr.state != mr.state:
		return "pick_index：原 %d，独立 %d" % [gi, mi]
	return ""


## 两种顺序同种子逐次比，找首个结果不同的一次，列小表；掷点与随机状态都相同 = 顺序变化（合法），否则 = 随机漂移
static func first_diff(a: Dictionary, b: Dictionary, limit: int = DIFF_LIMIT) -> Dictionary:
	var ra := _rng(int(a["seed"]))
	var rb := _rng(int(b["seed"]))
	for i in limit:
		var ma := mine_once(a["weights"], _arr(a, "order"), _arr(a, "exclude"), a.get("fallback", &""), ra)
		var mb := mine_once(b["weights"], _arr(b, "order"), _arr(b, "exclude"), b.get("fallback", &""), rb)
		if String(ma["pick"]) != String(mb["pick"]):
			var same_roll := is_equal_approx(float(ma["roll"]), float(mb["roll"])) and ra.state == rb.state
			return {"at": i + 1, "roll": ma["roll"], "roll_b": mb["roll"], "a": ma, "b": mb,
				"kind": "顺序变化" if same_roll else "随机漂移"}
	return {"at": 0, "kind": "无差异"}


## 真实路径：格阵 _weighted（插入序、回退 battle；配额超出时排除非自由类型）与环形 _pick_weighted（排序键）
static func real_paths() -> Array:
	var out: Array = []
	var ch: Resource = load(LATTICE_CHAPTER)
	var rules: LatticeTypeRules = ch.map_source.generator_config.rules
	var lw: Dictionary = rules.type_weights
	var rev := _reversed(lw)
	var la := LatticeTypeAssigner.new()
	la._rules = rules
	var non_free := la._non_free()
	for p: Array in [["格阵 按权重抽", lw, [], 4971], ["格阵 配额改型（排除非自由类型）", lw, non_free, 4972], ["格阵 同权重倒插入序", rev, [], 4971]]:
		out.append(_real(String(p[0]), "字典插入序", p[1], [], p[2], &"battle", int(p[3]),
			func(r: RandomNumberGenerator) -> String:
				la._rng = r
				return String(la._weighted(p[1], p[2]))))
	var fm: Resource = load(RING_CHAPTER)
	var rw: Dictionary = fm.map_source.generator_config.ring_template.type_weights
	var ra := RingTypeAssigner.new()
	for p: Array in [["环形 按权重抽", rw, 4973], ["环形 同权重倒插入序", _reversed(rw), 4973]]:
		out.append(_real(String(p[0]), "键按文字排序", p[1], RingTypeAssigner._sorted_keys(p[1]), [], &"", int(p[2]),
			func(r: RandomNumberGenerator) -> String:
				ra._rng = r
				return String(ra._pick_weighted(p[1]))))
	return out


static func _real(name: String, source: String, w: Dictionary, order: Array, exclude: Array, fb: StringName, sd: int, call_host: Callable) -> Dictionary:
	var gr := _rng(sd)
	var mr := _rng(sd)
	var got: Array = []
	var picks: Array = []
	var bad: Array = []
	for i in DRAWS:
		var g: String = call_host.call(gr)
		var m := mine_once(w, order, exclude, fb, mr)
		got.append(g)
		picks.append(m["pick"])
		if g != String(m["pick"]):
			bad.append("第 %d 次：原 %s，独立 %s" % [i + 1, g, m["pick"]])
		if mr.state != gr.state:
			bad.append("第 %d 次后随机状态不同" % (i + 1))
	var iv := intervals(w, order, exclude)
	return {"name": name, "source": source, "keys": w.keys().map(func(k: Variant) -> String: return String(k)), "exclude": exclude,
		"rows": iv["rows"], "total": iv["total"], "got": got, "picks": picks,
		"mine_next": mr.randf(), "got_next": gr.randf(), "bad": bad}


static func _reversed(d: Dictionary) -> Dictionary:
	var out := {}
	var ks := d.keys()
	ks.reverse()
	for k in ks:
		out[k] = d[k]
	return out


## 全部明细；关 / 非布尔只停明细
static func look(cfg: Mod496Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod496Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows, "diff": first_diff(scene("插入序 a b c"), scene("插入序 c a b")),
		"diff_real": first_diff({"weights": _real_lattice(), "seed": 4971}, {"weights": _reversed(_real_lattice()), "seed": 4971}),
		"real": real_paths()}


static func _real_lattice() -> Dictionary:
	var ch: Resource = load(LATTICE_CHAPTER)
	return (ch.map_source.generator_config.rules as LatticeTypeRules).type_weights
