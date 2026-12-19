## MOD-546 大型环图从覆盖拒绝到最终出图的重试代价：同一组根种子走真实 generate（原上限），记每次 build 与校验；
## 另外自己按「hash(根种子:第几次)」逐次设种子、直接调原 build 与 validate 重放，比次数、每次的种子与结果、failure_tally 与成图。
## 每次尝试只归一类：建图中止 / 类型分配失败 / 覆盖拒绝 / 其他校验失败 / 通过（多条拒因不重复计）；规则另按条计。
## 以根种子为单位看首轮通过、重试成功、耗尽与尝试次数；耗尽另用限次的自重放副本单列（不动配额，不调 generate）。只读，不改宿主。
class_name Mod546Retry
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium", "small", ""]
## #2543（MOD-532）证据表里的口径：走到类型分配的次数、覆盖拒图次数（每档 80 个根种子 5301 起）
const REF := {"large": [273, 188], "medium": [97, 8], "small": [106, 2], "": [97, 8]}


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func my_seed(base: int, attempt: int) -> int:
	return hash("%d:%d" % [base, attempt])


## 覆盖失败里是哪种喘气处（说明里「最近的 X 超过」）
static func cov_types(fails: Array) -> Array:
	var out: Array = []
	for f: Dictionary in fails:
		if StringName(f["rule"]) != &"coverage":
			continue
		var m := String(f["message"])
		var i := m.find("最近的 ")
		var j := m.find(" 超过")
		var t := m.substr(i + 4, j - i - 4) if i >= 0 and j > i else "?"
		if not out.has(t):
			out.append(t)
	out.sort()
	return out


static func rules_of(fails: Array) -> Dictionary:
	var out := {}
	for f: Dictionary in fails:
		var r := String(f["rule"])
		out[r] = int(out.get(r, 0)) + 1
	return out


static func classify(t: Dictionary) -> String:
	if not bool(t["built"]):
		return "类型分配失败" if bool(t["typed"]) else "建图中止"
	var fails: Array = t["fails"]
	if fails.is_empty():
		return "通过"
	if rules_of(fails).has("coverage"):
		return "覆盖拒绝"
	return "其他校验失败"


## 自重放：第 i 次直接设种子调原 build，出图了再调原 validate；通过即停。另起一个原生成器实例，不走 generate
static func replay(cfg: RingMapConfig, base: int, limit: int) -> Dictionary:
	var gen := Mod546Gen.new()
	var rows: Array = []
	var tally := {}
	var made: MapGraph = null
	for i in limit:
		var rng := RandomNumberGenerator.new()
		rng.seed = my_seed(base, i)
		gen.build_note = ""
		var g := gen.build(cfg, rng)
		var v := MapValidation.new()
		if g == null:
			v.fail(&"build", gen.build_note if gen.build_note != "" else "生成器没能造出图")
		else:
			gen.validate(g, v)
		var t: Dictionary = gen.tries[-1]
		rows.append(t)
		for r in v.tally():
			tally[String(r)] = int(tally.get(String(r), 0)) + int(v.tally()[r])
		if v.ok():
			made = g
			break
	return {"rows": rows, "tally": tally, "made": made}


static func graph_sum(g: MapGraph) -> Dictionary:
	if g == null:
		return {}
	var types := {}
	for id in g.node_ids():
		var t := String(g.get_node(id).type)
		types[t] = int(types.get(t, 0)) + 1
	return {"nodes": g.node_count(), "edges": g.edges.size(), "rest": int(types.get("rest", 0)), "shop": int(types.get("shop", 0)), "zones": g.zones.size()}


## 一个根种子：真实 generate 与自重放逐次对照，给出这根的结局与摘要
static func real(sd: int, scale: String, limit: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var cfg := config(scale)
	var gen := Mod546Gen.new()
	var made := gen.generate(cfg, sd, limit)
	var mine := replay(cfg, sd, limit)
	var bad: Array = []
	var rows: Array = mine["rows"]
	if gen.attempts_used != rows.size():
		bad.append("尝试次数：generate %d / 重放 %d" % [gen.attempts_used, rows.size()])
	for i in mini(gen.tries.size(), rows.size()):
		var a: Dictionary = gen.tries[i]
		var b: Dictionary = rows[i]
		if int(a["seed"]) != int(b["seed"]) or int(a["seed"]) != my_seed(sd, i):
			bad.append("第 %d 次种子不同" % (i + 1))
			break
		if classify(a) != classify(b) or str(rules_of(a["fails"])) != str(rules_of(b["fails"])) or String(a["note"]) != String(b["note"]):
			bad.append("第 %d 次结果不同：%s / %s" % [i + 1, classify(a), classify(b)])
			break
	var gt := {}
	for k in gen.failure_tally:
		gt[String(k)] = int(gen.failure_tally[k])
	if str(sorted(gt)) != str(sorted(mine["tally"])):
		bad.append("failure_tally 不同：%s / %s" % [str(gt), str(mine["tally"])])
	var mm: MapGraph = mine["made"]
	if (made == null) != (mm == null) or (made != null and str(made.to_dict()) != str(mm.to_dict())):
		bad.append("成图不同")
	var cats: Array = []
	var cov := 0
	var cov_t := {}
	var typed := 0
	for t: Dictionary in rows:
		var c := classify(t)
		cats.append(c)
		if bool(t["typed"]):
			typed += 1
		if c == "覆盖拒绝":
			cov += 1
			var key := "+".join(cov_types(t["fails"]))
			cov_t[key] = int(cov_t.get(key, 0)) + 1
	var outcome := "耗尽"
	if mm != null:
		outcome = "首轮通过" if rows.size() == 1 else "重试成功"
	var first := "—"
	for c: String in cats:
		if c != "通过":
			first = c
			break
	return {"seed": sd, "scale": scale, "limit": limit, "outcome": outcome, "attempts": rows.size(), "cats": cats, "first": first,
		"typed": typed, "cov": cov, "cov_types": cov_t, "tally": mine["tally"], "sum": graph_sum(mm), "bad": bad}


static func sorted(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort()
	return ks.map(func(k: Variant) -> Array: return [k, d[k]])


## 一档：逐根结局、尝试次数分布、各类尝试数、规则条数，与 #2543 口径比
static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "roots": 0, "outcomes": {}, "hist": {}, "attempts": 0, "cats": {}, "typed": 0, "cov": 0, "cov_types": {},
		"roots_cov": 0, "first": {}, "rules": {}, "bad": 0, "rows": [], "max": 0, "eg_max": -1}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["rows"].append(r)
		out["roots"] += 1
		out["bad"] += (r["bad"] as Array).size()
		var o := String(r["outcome"])
		out["outcomes"][o] = int(out["outcomes"].get(o, 0)) + 1
		var n := int(r["attempts"])
		var hk := str(n) if n <= 3 else ("4-7" if n <= 7 else ("8-15" if n <= 15 else "16+"))
		out["hist"][hk] = int(out["hist"].get(hk, 0)) + 1
		out["attempts"] += n
		if n > int(out["max"]):
			out["max"] = n
			out["eg_max"] = sd
		out["typed"] += int(r["typed"])
		out["cov"] += int(r["cov"])
		if int(r["cov"]) > 0:
			out["roots_cov"] += 1
		for k in r["cov_types"]:
			out["cov_types"][k] = int(out["cov_types"].get(k, 0)) + int(r["cov_types"][k])
		for c: String in r["cats"]:
			out["cats"][c] = int(out["cats"].get(c, 0)) + 1
		var f := String(r["first"])
		out["first"][f] = int(out["first"].get(f, 0)) + 1
		for k in r["tally"]:
			out["rules"][k] = int(out["rules"].get(k, 0)) + int(r["tally"][k])
	var ref: Array = REF.get(scale, [])
	out["ref"] = ref
	out["ref_ok"] = ref.is_empty() or (int(ref[0]) == int(out["typed"]) and int(ref[1]) == int(out["cov"]))
	return out


## 限次副本：只用自重放、上限换成 limit，列哪些根会耗尽、耗尽前各次的类别（不调 generate，不动配额）
static func limited(scale: String, start: int, span: int, limit: int) -> Dictionary:
	var cfg := config(scale)
	var gone: Array = []
	for sd in range(start, start + span):
		var m := replay(cfg, sd, limit)
		if m["made"] == null:
			var cats: Array = (m["rows"] as Array).map(func(t: Variant) -> String: return classify(t))
			gone.append({"seed": sd, "cats": cats})
	return {"scale": scale, "limit": limit, "roots": span, "gone": gone}


static func look(cfg: Mod546Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod546Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for p: Array in [[5301, "large"], [5304, "large"], [5301, "medium"]]:
		rows.append(real(int(p[0]), String(p[1])))
	return {"rows": rows}
