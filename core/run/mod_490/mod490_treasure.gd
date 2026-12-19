## MOD-490：珍宝抽档、空档回退和多标签选件。
## 原 DropResolver.roll 的珍宝段：每次尝试先掷一次概率（这里固定必中，仍消耗一次随机）；再按 treasure_rarities（整数升序去重）抽档，
## 档权重 = treasure_weight(str(档)) + rarity_bias（截零），总和非正时不掷、取最高档；取该档候选（带珍宝标签、同档、敌人没有，按文字升序），
## 空了就按升序找别的档，全空记 treasure_missing；候选里件权重 = 1 + 各标签 category_bias/100（截零），总和非正时改等概率。
## 这里不调原选择函数，自己用同种子的随机数逐次重放两层选择，与原 roll 的结果、treasure_missing 和下一个随机值对照。不碰装包和来源聚合；只读，不改宿主。
class_name Mod490Treasure
extends RefCounted

## 库（登记次序故意打乱）：[编号, 稀有度, 标签]
const ITEMS := [
	["t5a", 5, ["treasure"]],
	["t4c", 4, ["treasure", "cursed"]],
	["t3b", 3, ["treasure", "armor"]],
	["t4a", 4, ["treasure", "weapon", "armor"]],
	["n4", 4, ["weapon"]],
	["t4b", 4, ["treasure", "ring"]],
	["t3a", 3, ["treasure", "weapon"]],
]


static func scenes() -> Array:
	return [
		{"name": "乱序配置", "weights": {"5": 1, "3": 2, "4": 3}, "rolls": 3, "seed": 4901},
		{"name": "键写法不一", "weights": {"04": 3, "5": 1}, "rolls": 3, "seed": 4902},
		{"name": "负偏移截零", "weights": {"4": 3, "5": 1}, "bias": {4: -10}, "rolls": 3, "seed": 4903},
		{"name": "整档无候选", "weights": {"4": 1, "5": 3}, "drop": ["t5a"], "rolls": 4, "seed": 4904},
		{"name": "已携排除", "weights": {"4": 1, "5": 1}, "carried": ["t5a", "t4a", "t4b"], "rolls": 3, "seed": 4905},
		{"name": "全空", "weights": {"4": 3, "5": 1}, "only": ["n4"], "rolls": 3, "seed": 4906},
		{"name": "无可选档", "weights": {}, "rolls": 2, "seed": 4907},
		{"name": "多标签抵消", "weights": {"4": 1}, "cat": {&"weapon": 50, &"armor": -50, &"ring": -150, &"cursed": 200}, "rolls": 5, "seed": 4908},
		{"name": "档权重全零", "weights": {"3": 0, "4": 0}, "rolls": 3, "seed": 4909},
		{"name": "件权重全零", "weights": {"4": 1}, "cat": {&"weapon": -100, &"ring": -100, &"cursed": -100}, "rolls": 3, "seed": 4910},
		{"name": "多次尝试", "weights": {"3": 2, "4": 3, "5": 1}, "bias": {5: 2}, "cat": {&"weapon": 30}, "rolls": 8, "seed": 4911},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func _rows(sc: Dictionary) -> Array:
	var out: Array = []
	for row: Array in ITEMS:
		var id := String(row[0])
		if sc.has("only") and not (sc["only"] as Array).has(id):
			continue
		if (sc.get("drop", []) as Array).has(id):
			continue
		out.append(row)
	return out


static func build(sc: Dictionary) -> Dictionary:
	var db := ItemDatabase.new()
	for row: Array in _rows(sc):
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
		db.register(d)
	var rule := DropRule.new()
	rule.treasure_chance = 1.0
	rule.treasure_modified = false
	rule.treasure_weights = (sc["weights"] as Dictionary).duplicate()
	rule.min_drops = 0
	rule.carried_always_drop = true
	var ctx := LootContext.new()
	ctx.rolls = int(sc["rolls"])
	ctx.rarity_bias = (sc.get("bias", {}) as Dictionary).duplicate()
	ctx.category_bias = (sc.get("cat", {}) as Dictionary).duplicate()
	var content := {"items": (sc.get("carried", []) as Array).map(func(id: String) -> Dictionary: return {"id": id, "carried": true})}
	return {"db": db, "rule": rule, "ctx": ctx, "content": content}


# ---------- 独立计算 ----------

## 档位：键转整数、去重、升序
static func my_rarities(weights: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in weights:
		var r := String(k).to_int()
		if not out.has(r):
			out.append(r)
	out.sort()
	return out


static func my_candidates(sc: Dictionary, rarity: int) -> Array:
	var out: Array = []
	var carried: Array = sc.get("carried", [])
	for row: Array in _rows(sc):
		if int(row[1]) == rarity and (row[2] as Array).has("treasure") and not carried.has(String(row[0])):
			out.append(String(row[0]))
	out.sort()
	return out


static func _tags_of(id: String) -> Array:
	for row: Array in ITEMS:
		if String(row[0]) == id:
			return row[2]
	return []


## 按累计扣减找下标（与「权重 × 随机数」同口径）；总和非正返回 −1
static func _index(weights: Array, total: float, roll: float) -> int:
	var left := roll * total
	for i in weights.size():
		left -= float(weights[i])
		if left <= 0.0:
			return i
	return weights.size() - 1


static func replay(sc: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sc["seed"])
	var weights: Dictionary = sc["weights"]
	var bias: Dictionary = sc.get("bias", {})
	var cat: Dictionary = sc.get("cat", {})
	var rarities := my_rarities(weights)
	var tries: Array = []
	var picks: Array = []
	var missing := 0
	for i in int(sc["rolls"]):
		var t := {"no": i + 1}
		t["chance"] = rng.randf()     # 必中：概率 1，仍掷一次
		var rw: Array = []
		var total := 0.0
		for r: int in rarities:
			var w := maxf(0.0, float(weights.get(str(r), 0)) + float(bias.get(r, 0)))
			rw.append(w)
			total += w
		t["rarity_weights"] = rw
		var rarity := -1
		if rarities.is_empty():
			t["rarity_by"] = "无档"
		elif total <= 0.0:
			rarity = int(rarities[-1])
			t["rarity_by"] = "全零取最高"
		else:
			rarity = int(rarities[_index(rw, total, rng.randf())])
			t["rarity_by"] = "加权"
		t["rarity"] = rarity
		var cands := my_candidates(sc, rarity)
		var took := rarity
		if cands.is_empty():
			for r: int in rarities:
				if r != rarity:
					cands = my_candidates(sc, r)
					if not cands.is_empty():
						took = r
						break
		t["took"] = took if not cands.is_empty() else -1
		t["cands"] = cands
		if cands.is_empty():
			missing += 1
			t["pick"] = ""
			t["kind"] = "无可选档" if rarities.is_empty() else "全空"
			tries.append(t)
			continue
		t["kind"] = "改取" if took != rarity else "本档"
		var iw: Array = []
		var itotal := 0.0
		for id: String in cands:
			var w := 1.0
			for tag: String in _tags_of(id):
				w += float(cat.get(StringName(tag), 0)) / 100.0
			iw.append(maxf(0.0, w))
			itotal += maxf(0.0, w)
		t["item_weights"] = iw
		var k: int
		if itotal <= 0.0:
			k = rng.randi_range(0, cands.size() - 1)
			t["item_by"] = "全零等概率"
		else:
			k = _index(iw, itotal, rng.randf())
			t["item_by"] = "加权"
		t["pick"] = cands[k]
		picks.append(cands[k])
		tries.append(t)
	return {"tries": tries, "treasure": picks, "missing": missing, "next": rng.randf()}


# ---------- 原入口 ----------

static func host(sc: Dictionary) -> Dictionary:
	var b := build(sc)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sc["seed"])
	var out := DropResolver.roll(b["content"], b["rule"], b["ctx"], b["db"], rng)
	var carried: Array[StringName] = []
	for id: String in sc.get("carried", []):
		carried.append(StringName(id))
	var per: Dictionary = {}
	for r: int in (b["rule"] as DropRule).treasure_rarities():
		per[r] = Array(DropResolver.treasure_candidates(b["rule"], b["db"], r, carried)).map(func(x: StringName) -> String: return String(x))
	return {
		"treasure": Array(out["treasure"]).map(func(x: StringName) -> String: return String(x)),
		"missing": int(out["treasure_missing"]),
		"dropped": Array(out["dropped"]).map(func(x: StringName) -> String: return String(x)),
		"rarities": Array((b["rule"] as DropRule).treasure_rarities()),
		"weights": (b["rule"] as DropRule).treasure_rarities().map(func(r: int) -> float: return (b["rule"] as DropRule).treasure_weight(r)),
		"cands": per,
		"next": rng.randf(),
	}


static func run(sc: Dictionary) -> Dictionary:
	var mine := replay(sc)
	var got := host(sc)
	var bad: Array = []
	if str(got["treasure"]) != str(mine["treasure"]):
		bad.append("抽中 预期 %s 实得 %s" % [mine["treasure"], got["treasure"]])
	if int(got["missing"]) != int(mine["missing"]):
		bad.append("treasure_missing 预期 %d 实得 %d" % [mine["missing"], got["missing"]])
	if not is_equal_approx(float(got["next"]), float(mine["next"])):
		bad.append("下一随机值 预期 %s 实得 %s" % [mine["next"], got["next"]])
	if str(got["rarities"]) != str(my_rarities(sc["weights"])):
		bad.append("档位 预期 %s 实得 %s" % [my_rarities(sc["weights"]), got["rarities"]])
	for r: int in got["cands"]:
		if str(got["cands"][r]) != str(my_candidates(sc, r)):
			bad.append("%d 档候选 预期 %s 实得 %s" % [r, my_candidates(sc, r), got["cands"][r]])
	if str(got["dropped"]) != str(sc.get("carried", [])):
		bad.append("已携件 %s" % [got["dropped"]])
	return {"name": sc["name"], "mine": mine, "got": got, "bad": bad}


static func look(cfg: Mod490Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod490Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var out: Array = []
	for s: Dictionary in scenes():
		out.append(run(s))
	return {"rows": out}
