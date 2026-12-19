## MOD-492：节点额外奖励的有效档位与材料例外。
## 原 DropRule.bounty_rarities / bounty_weight 取这类点的档位与权重，DropResolver.bounty_candidates 列每档合格件，bounty_pick 跳过空档与非正权重后
## 按档加权、档内等机会、有放回地抽。这里按自己的库表独立列有效池（去包、金银；素材与零件只留白名单），用同种子随机数重放每次抽取，
## 与原入口的候选次序、每次结果和下一随机值对照；配了却全空会报错，这种情形只在工具里跑（测试套件不触发引擎报错）。只读，不改宿主。
class_name Mod492Bounty
extends RefCounted

const NODE := &"elite"
const DRAWS := 6

## 库：[编号, 稀有度, 标签, 是否包]
const ITEMS := [
	["w2", 2, ["weapon"], false],
	["a2", 2, ["armor"], false],
	["ore2", 2, ["material"], false],
	["gear2", 2, ["component"], false],
	["bag2", 2, [], true],
	["gold2", 2, ["bullion"], false],
	["w3", 3, ["weapon"], false],
	["ore3", 3, ["material"], false],
	["r5", 5, ["ring"], false],
	["bag1", 1, [], true],
	["gold1", 1, ["bullion"], false],
	["ore1", 1, ["material"], false],
]


static func scenes() -> Array:
	return [
		{"name": "未配置", "weights": {"core": {"2": 1}}, "seed": 4921},
		{"name": "配齐却无合法件", "weights": {"elite": {"1": 2}}, "seed": 4922, "error": true},
		{"name": "仅一档", "weights": {"elite": {"3": 2}}, "seed": 4923},
		{"name": "混合空档", "weights": {"elite": {"1": 5, "2": 3, "3": 0, "5": 2}}, "seed": 4924},
		{"name": "普通件与素材零件同档", "weights": {"elite": {"2": 1}}, "seed": 4925},
		{"name": "白名单命中", "weights": {"elite": {"2": 1, "3": 1}}, "white": ["gear2", "ore2", "ore3", "bag2"], "seed": 4926},
		{"name": "负权重", "weights": {"elite": {"2": -1, "3": 1}}, "seed": 4927},
		{"name": "调换库插入序", "weights": {"elite": {"1": 5, "2": 3, "3": 0, "5": 2}}, "seed": 4924, "reverse": true},
		{"name": "档位键重复", "weights": {"elite": {"3": 1, "03": 5}}, "seed": 4928, "note": true},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func build(sc: Dictionary) -> Dictionary:
	var db := ItemDatabase.new()
	var rows := ITEMS.duplicate()
	if bool(sc.get("reverse", false)):
		rows.reverse()
	for row: Array in rows:
		var d := ItemDef.new()
		d.id = StringName(String(row[0]))
		d.rarity = int(row[1])
		d.shape = ItemShape.new()
		var cs: Array[Vector2i] = [Vector2i.ZERO]
		d.shape.cells = cs
		var tags: Array[StringName] = []
		for t: String in row[2]:
			tags.append(StringName(t))
		d.tags = tags
		d.is_bag = bool(row[3])
		db.register(d)
	var rule := DropRule.new()
	rule.id = &"mod492"
	rule.bounty_weights = (sc["weights"] as Dictionary).duplicate(true)
	var white: Array[StringName] = []
	for id: String in sc.get("white", ["gear2"]):
		white.append(StringName(id))
	rule.bounty_materials = white
	return {"db": db, "rule": rule}


# ---------- 独立计算 ----------

## 配置条目：每个键一条，[稀有度, 该键自己的权重]，按稀有度再按键排
static func my_entries(sc: Dictionary) -> Array:
	var cfg: Variant = (sc["weights"] as Dictionary).get(String(NODE), null)
	if not (cfg is Dictionary):
		return []
	var keys: Array = (cfg as Dictionary).keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ra := String(a).to_int()
		var rb := String(b).to_int()
		return ra < rb or (ra == rb and String(a) < String(b)))
	return keys.map(func(k: Variant) -> Array: return [String(k).to_int(), float(cfg[k])])


static func my_pool(sc: Dictionary, rarity: int) -> Array:
	var white: Array = sc.get("white", ["gear2"])
	var out: Array = []
	for row: Array in ITEMS:
		var tags: Array = row[2]
		if int(row[1]) != rarity or bool(row[3]) or tags.has("bullion"):
			continue
		if (tags.has("material") or tags.has("component")) and not white.has(String(row[0])):
			continue
		out.append(String(row[0]))
	out.sort()
	return out


static func replay(sc: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sc["seed"])
	var entries := my_entries(sc)
	var live: Array = []
	for e: Array in entries:
		var pool := my_pool(sc, int(e[0]))
		if not pool.is_empty() and float(e[1]) > 0.0:
			live.append({"rarity": int(e[0]), "weight": float(e[1]), "pool": pool})
	var picks: Array = []
	var state := "未配置" if entries.is_empty() else ("空池" if live.is_empty() else "有池")
	for i in DRAWS:
		if live.is_empty():
			picks.append("")
			continue
		var total := 0.0
		for l: Dictionary in live:
			total += float(l["weight"])
		var left := rng.randf() * total
		var k := live.size() - 1
		for j in live.size():
			left -= float(live[j]["weight"])
			if left <= 0.0:
				k = j
				break
		var pool: Array = live[k]["pool"]
		picks.append(pool[rng.randi_range(0, pool.size() - 1)])
	return {"entries": entries, "live": live, "state": state, "picks": picks, "next": rng.randf()}


# ---------- 原入口 ----------

static func host(sc: Dictionary) -> Dictionary:
	var b := build(sc)
	var rule: DropRule = b["rule"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sc["seed"])
	var rars := rule.bounty_rarities(NODE)
	var cands := {}
	for r: int in rars:
		cands[r] = Array(DropResolver.bounty_candidates(rule, b["db"], r)).map(func(x: StringName) -> String: return String(x))
	var picks: Array = []
	for i in DRAWS:
		picks.append(String(DropResolver.bounty_pick(rule, b["db"], NODE, rng)))
	return {"rarities": Array(rars), "weights": rars.map(func(r: int) -> float: return rule.bounty_weight(NODE, r)), "cands": cands, "picks": picks, "next": rng.randf()}


static func run(sc: Dictionary) -> Dictionary:
	var mine := replay(sc)
	var got := host(sc)
	var diffs: Array = []
	var want_rars: Array = (mine["entries"] as Array).map(func(e: Array) -> int: return int(e[0]))
	if str(got["rarities"]) != str(want_rars):
		diffs.append("档位 预期 %s 实得 %s" % [want_rars, got["rarities"]])
	var want_w: Array = (mine["entries"] as Array).map(func(e: Array) -> float: return float(e[1]))
	if str(got["weights"]) != str(want_w):
		diffs.append("权重 预期 %s 实得 %s" % [want_w, got["weights"]])
	for r: int in got["cands"]:
		if str(got["cands"][r]) != str(my_pool(sc, r)):
			diffs.append("%d 档候选 预期 %s 实得 %s" % [r, my_pool(sc, r), got["cands"][r]])
	if str(got["picks"]) != str(mine["picks"]):
		diffs.append("抽取 预期 %s 实得 %s" % [mine["picks"], got["picks"]])
	if not is_equal_approx(float(got["next"]), float(mine["next"])):
		diffs.append("下一随机值 预期 %s 实得 %s" % [mine["next"], got["next"]])
	var note := bool(sc.get("note", false))
	return {"name": sc["name"], "mine": mine, "got": got, "bad": [] if note else diffs, "notes": diffs if note else []}


## [param with_error]：配了却全空的情形会让原入口报错，只在工具里传 true
static func look(cfg: Mod492Config = null, with_error: bool = false) -> Dictionary:
	var c := cfg if cfg != null else Mod492Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var out: Array = []
	for s: Dictionary in scenes():
		if bool(s.get("error", false)) and not with_error:
			out.append({"name": s["name"], "skipped": "原入口会报错，只在工具里跑", "mine": replay(s), "bad": [], "notes": []})
			continue
		out.append(run(s))
	return {"rows": out}
