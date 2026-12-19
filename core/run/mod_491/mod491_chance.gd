## MOD-491：同一组难度与幸运修正对两种掉率的影响。
## 原 DropResolver：共用加成 = max(0, 难度) × difficulty_bonus + 幸运 × luck_bonus；
## 持有物 = (base_of(稀有度) + 共用 + 专用定点加成) × 倍率；珍宝 = (treasure_chance + 共用（仅 treasure_modified）) × 倍率；都在末端钳到 [0, 1]。
## 专用加成走 LootContext.add_drop_owned_chance，每次加完就钳。这里自己逐步算每一步的数（另列「只在末端钳」的对照），
## 再用同种子独立重放真实 roll 的两次判定（一件普通持有物、一档一件珍宝；关必掉、保底和额外来源），原 roll 跑两次核同种子一致。只读，不改宿主。
class_name Mod491Chance
extends RefCounted

const ONE := 10000
const BASE := [0.6, 0.45, 0.3, 0.15, 0.05, 0.02]
const DIFF_BONUS := 0.05
const LUCK_BONUS := 0.02
const TREASURE := 0.05
const SEEDS := [4911, 4912, 4913]


static func scenes() -> Array:
	return [
		{"name": "基线"},
		{"name": "难度负值", "diff": -3},
		{"name": "难度正", "diff": 4},
		{"name": "幸运正", "luck": 10},
		{"name": "幸运负", "luck": -30, "rarity": 0},
		{"name": "珍宝不吃修正", "diff": 4, "luck": 5, "modified": false},
		{"name": "先减后加", "steps": [-30, 50]},
		{"name": "先加越顶再减", "steps": [80, 80, -50]},
		{"name": "倍率为零", "luck": 10, "mult": 0.0},
		{"name": "倍率大于一", "luck": 10, "mult": 2.5},
		{"name": "稀有度越表（高）", "rarity": 9},
		{"name": "稀有度越表（低）", "rarity": -2},
		{"name": "缺上下文", "ctx": false, "diff": 4, "luck": 10, "steps": [30]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func _fix(p: int) -> int:
	@warning_ignore("integer_division")
	return (ONE * p + (50 if p >= 0 else -50)) / 100


# ---------- 独立计算 ----------

static func expect(sc: Dictionary) -> Dictionary:
	var has_ctx := bool(sc.get("ctx", true))
	var diff := int(sc.get("diff", 0))
	var luck := int(sc.get("luck", 0))
	var mult := float(sc.get("mult", 1.0))
	var rarity := int(sc.get("rarity", 2))
	var modified := bool(sc.get("modified", true))
	var steps: Array = []
	var v := 0
	var raw := 0
	for p: int in (sc.get("steps", []) if has_ctx else []):     # 没有上下文就没有地方加
		var a := _fix(p)
		raw += a
		v = clampi(v + a, 0, ONE)
		steps.append({"add": a, "after": v})
	var end_clamp := clampi(raw, 0, ONE)
	var base := float(BASE[clampi(rarity, 0, BASE.size() - 1)])
	var common := 0.0
	var own_bonus := 0.0
	var m := 1.0
	if has_ctx:
		common = float(maxi(0, diff)) * DIFF_BONUS + float(luck) * LUCK_BONUS
		own_bonus = float(v) / float(ONE)
		m = mult
	var owned_raw := (base + common + own_bonus) * m
	var treasure_raw := (TREASURE + (common if modified else 0.0)) * m
	return {
		"base": base, "common": common, "steps": steps, "own_fixed": v, "end_clamp": end_clamp, "own_bonus": own_bonus, "mult": m,
		"owned_raw": owned_raw, "owned": clampf(owned_raw, 0.0, 1.0),
		"treasure_raw": treasure_raw, "treasure": clampf(treasure_raw, 0.0, 1.0),
	}


static func replay(p_owned: float, p_treasure: float, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var r1 := rng.randf()
	var r2 := rng.randf()
	var hit := r2 < p_treasure
	if hit:
		rng.randf()     # 抽档（只有一档，权重为正，仍掷）
		rng.randf()     # 抽件（只有一件，权重为正，仍掷）
	return {"r1": r1, "dropped": r1 < p_owned, "r2": r2, "treasure": hit, "next": rng.randf()}


# ---------- 原入口 ----------

static func build(sc: Dictionary) -> Dictionary:
	var db := ItemDatabase.new()
	for spec: Array in [["own", int(sc.get("rarity", 2)), []], ["gem", 4, [&"treasure"]]]:
		var d := ItemDef.new()
		d.id = StringName(String(spec[0]))
		d.rarity = int(spec[1])
		d.shape = ItemShape.new()
		var cs: Array[Vector2i] = [Vector2i.ZERO]
		d.shape.cells = cs
		var tags: Array[StringName] = []
		tags.assign(spec[2])
		d.tags = tags
		db.register(d)
	var rule := DropRule.new()
	rule.treasure_weights = {"4": 1}
	rule.treasure_modified = bool(sc.get("modified", true))
	rule.carried_always_drop = false
	rule.bags_always_drop = false
	rule.min_drops = 0
	var ctx: LootContext = null
	var trail: Array = []
	if bool(sc.get("ctx", true)):
		ctx = LootContext.new()
		ctx.difficulty = int(sc.get("diff", 0))
		ctx.luck = int(sc.get("luck", 0))
		for p: int in sc.get("steps", []):
			ctx.add_drop_owned_chance(_fix(p))
			trail.append(ctx.drop_owned_chance)
		ctx.drop_mult = float(sc.get("mult", 1.0))
	return {"db": db, "rule": rule, "ctx": ctx, "trail": trail}


static func host(sc: Dictionary, sd: int) -> Dictionary:
	var b := build(sc)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var out := DropResolver.roll({"items": [{"id": "own", "carried": false}]}, b["rule"], b["ctx"], b["db"], rng)
	return {"dropped": (out["dropped"] as Array).has(&"own"), "treasure": (out["treasure"] as Array).has(&"gem"),
		"missing": int(out["treasure_missing"]), "next": rng.randf()}


static func run(sc: Dictionary) -> Dictionary:
	var e := expect(sc)
	var b := build(sc)
	var owned := DropResolver.owned_chance(b["rule"], b["ctx"], (b["db"] as ItemDatabase).get_def(&"own"))
	var treasure := DropResolver.treasure_chance(b["rule"], b["ctx"])
	var bad: Array = []
	var rule: DropRule = b["rule"]
	if str(Array(rule.base_chance)) != str(BASE) or not is_equal_approx(rule.difficulty_bonus, DIFF_BONUS) or not is_equal_approx(rule.luck_bonus, LUCK_BONUS) or not is_equal_approx(rule.treasure_chance, TREASURE):
		bad.append("规则默认值与本卡所用不同")
	if not is_equal_approx(owned, float(e["owned"])):
		bad.append("owned_chance 预期 %s 实得 %s" % [e["owned"], owned])
	if not is_equal_approx(treasure, float(e["treasure"])):
		bad.append("treasure_chance 预期 %s 实得 %s" % [e["treasure"], treasure])
	if str(b["trail"]) != str((e["steps"] as Array).map(func(x: Dictionary) -> int: return int(x["after"]))):
		bad.append("专用加成逐步 %s" % [b["trail"]])
	var draws: Array = []
	for s: int in SEEDS:
		var want := replay(float(e["owned"]), float(e["treasure"]), s)
		var g1 := host(sc, s)
		var g2 := host(sc, s)
		if str(g1) != str(g2):
			bad.append("种子 %d 两次判定不同" % s)
		if bool(g1["dropped"]) != bool(want["dropped"]) or bool(g1["treasure"]) != bool(want["treasure"]) or not is_equal_approx(float(g1["next"]), float(want["next"])):
			bad.append("种子 %d 预期 %s 实得 %s" % [s, want, g1])
		draws.append({"seed": s, "want": want, "got": g1})
	return {"name": sc["name"], "expect": e, "owned": owned, "treasure": treasure, "draws": draws, "bad": bad}


static func look(cfg: Mod491Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod491Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var out: Array = []
	for s: Dictionary in scenes():
		out.append(run(s))
	return {"rows": out}
