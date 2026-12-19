## MOD-445：包内规则的回复倍率与每场限次。
## 原 BattleCompiler.compile 第 6 步对每件参战物：bag_fx_of（整件所在、而且对口的包；跨包 / 不对口 / 无包 = 无）→
## amount_scaled_rules（规则里正数、不读属性的 ChangeResource 量 × 倍率，取整，改副本）→ extra_uses_rules（UsesCost 限 max(1, N) + 加次，改副本）；
## 第 4 步 _apply_bag_effects 再把这件自己的资源基础值（max_* / regen_* 的正基础值）× 倍率取整。
## 这里用测试配置的通用消耗品与包，经原 compile 编译、经原 run_context 实战，按 UID 分列基础资源值、规则固定获得量、按属性读取量、
## 每场限次与实战生效次数，和独立推算对照。只读，不改宿主。
class_name Mod445Budget
extends RefCounted

## 通用消耗品的四条规则（都是每 1 秒自发）：
## 0 固定回血 5、限 2 次；1 按属性 heal_amount 回血 + 固定扣耐力 2、限 1 次且另耗 1 耐力（混合消耗）；
## 2 固定回耐力 3、无次数限制；3 固定回血 1、限次写 0（原入口按 1 次算）
const RULE_SPEC := [
	{"fx": [{"key": "hp", "amount": 5.0}], "uses": 2},
	{"fx": [{"key": "hp", "amount": 1.0, "stat": "heal_amount"}, {"key": "stamina", "amount": -2.0}], "uses": 1, "pay": 1.0},
	{"fx": [{"key": "stamina", "amount": 3.0}], "uses": -1},
	{"fx": [{"key": "hp", "amount": 1.0}], "uses": 0},
]
## 消耗品自己的基础属性：两条正资源、一条负资源、一条按属性读取的量
const STATS := {"max_hp": 3.0, "regen_hp": 5.0, "max_stamina": -2.0, "heal_amount": 6.0, "crit_chance": 0.0}
const RES_KEYS := ["max_hp", "regen_hp", "max_stamina", "heal_amount"]
const OWN_MAX := 5000     # 留足空间：几件药的 regen 与回血都不会顶到上限（实战回血量按实际回了多少记）
const OWN_CUR := 50
const FIGHT_SEC := 6.5


# ---------------------------------------------------------------- 构造

static func _rule(spec: Dictionary) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	cd.use_haste = false
	r.cadence = cd
	var costs: Array[Cost] = []
	if int(spec["uses"]) >= 0:
		var u := UsesCost.new()
		u.max_uses = int(spec["uses"])
		costs.append(u)
	if spec.has("pay"):
		var rc := ResourceCost.new()
		rc.resource_key = BattleStats.RES_STAMINA
		rc.amount = float(spec["pay"])
		costs.append(rc)
	r.costs = costs
	var fx: Array[CombatEffect] = []
	for f: Dictionary in spec["fx"]:
		var cr := ChangeResource.new()
		cr.target = CombatEffect.Target.SELF
		cr.resource_key = StringName(String(f["key"]))
		cr.amount = float(f["amount"])
		cr.amount_stat = StringName(String(f.get("stat", "")))
		fx.append(cr)
	r.effects = fx
	return r


## 通用消耗品：标签 consumable + potion；wide = 横两格（用来跨包）
static func potion(wide: bool = false, tags: Array = ["consumable", "potion"]) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"mod445_potion_wide" if wide else &"mod445_potion"
	def.shape = ItemShape.new()
	if wide:
		def.shape.cells = [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i]
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(String(x)))
	def.tags = t
	var prof := CombatProfile.new()
	prof.base_stats = STATS.duplicate()
	var rules: Array[AbilityRule] = []
	for s: Dictionary in RULE_SPEC:
		rules.append(_rule(s))
	prof.rules = rules
	def.combat = prof
	return def


## 通用包：2×2，倍率 mult、加次 extra、对口标签 targets（空 = 都给）
static func bag(id: String, mult: float, extra: int, targets: Array = []) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.is_bag = true
	def.shape = ItemShape.new()
	def.shape.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i]
	def.bag_amount_mult = mult
	def.bag_extra_uses = extra
	var t: Array[StringName] = []
	for x in targets:
		t.append(StringName(String(x)))
	def.bag_target_tags = t
	return def


static func put(board: GridInventory, def: ItemDef, at: Vector2i) -> int:
	var inst := ItemInstance.create(def)
	if not board.place(inst, at, 0):
		return -1
	return inst.uid


static func compile(board: GridInventory) -> CombatantSpec:
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(OWN_MAX), "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return BattleCompiler.compile(board, inp)


# ---------------------------------------------------------------- 读编译结果 / 原定义

static func _f(v: int) -> float:
	return float(v) / float(StatMath.ONE)


static func _read_rules(rules: Array) -> Array:
	var out: Array = []
	for r in rules:
		var rule := r as AbilityRule
		var fixed: Array = []
		var by_stat: Array = []
		for e in rule.effects:
			var cr := e as ChangeResource
			if cr == null:
				continue
			if cr.amount_stat != &"":
				by_stat.append([String(cr.resource_key), String(cr.amount_stat), cr.amount])
			else:
				fixed.append([String(cr.resource_key), cr.amount])
		var uses := -1
		var other: Array = []
		for c in rule.costs:
			if c is UsesCost:
				uses = (c as UsesCost).max_uses
			else:
				other.append(RegistryLookup.class_of(c))
		out.append({"fixed": fixed, "stat": by_stat, "uses": uses, "other": other})
	return out


## 一件编译后的样子：资源基础值（只读未加修饰的合计）+ 规则
static func read(spec: CombatantSpec, uid: int) -> Dictionary:
	var it := spec.item_of(uid)
	if it == null:
		return {}
	var st := {}
	for k in RES_KEYS:
		st[k] = _f(it.stats.total_of(StringName(k)))
	return {"stats": st, "rules": _read_rules(it.rules)}


## 原定义此刻的样子（核原件不变）
static func def_now(def: ItemDef) -> Dictionary:
	var st := {}
	for k in RES_KEYS:
		st[k] = float(def.combat.base_stats.get(k, 0.0))
	return {"stats": st, "rules": _read_rules(def.combat.rules)}


# ---------------------------------------------------------------- 独立推算

static func _round(x: float) -> float:
	return float(floori(x + 0.5)) if x >= 0.0 else -float(floori(-x + 0.5))


## 卡面口径：包生效（整件、单包、对口）时倍率 mult / 加次 extra，否则 1 / 0。
## 资源基础值只放大 max_* / regen_* 的正数；规则只放大正数且不读属性的固定量；限次 = max(1, N) + extra，无限次的不变
static func expect(mult: float, extra: int) -> Dictionary:
	var st := {}
	for k in RES_KEYS:
		var v := float(STATS[k])
		var res := String(k).begins_with("max_") or String(k).begins_with("regen_")
		st[k] = _round(v * mult) if res and v > 0.0 and mult != 1.0 else v
	var rules: Array = []
	for s: Dictionary in RULE_SPEC:
		var fixed: Array = []
		var by_stat: Array = []
		for f: Dictionary in s["fx"]:
			var a := float(f["amount"])
			if String(f.get("stat", "")) != "":
				by_stat.append([String(f["key"]), String(f["stat"]), a])
			else:
				fixed.append([String(f["key"]), _round(a * mult) if a > 0.0 and mult != 1.0 else a])
		var n := int(s["uses"])
		var uses := n if n < 0 or extra <= 0 else maxi(1, n) + extra
		rules.append({"fixed": fixed, "stat": by_stat, "uses": uses, "other": ["ResourceCost"] if s.has("pay") else []})
	return {"stats": st, "rules": rules}


## 原定义应有的样子
static func base_def() -> Dictionary:
	return expect(1.0, 0)


# ---------------------------------------------------------------- 实战

static func _set_hp(who: CombatantRuntime, cur: int) -> void:
	var now := who.resources.current(BattleStats.RES_HP)
	who.resources.change(BattleStats.RES_HP, StatMath.from_float(float(cur)) - now, BattleEvent.REASON_DAMAGE)


## 固定种子打 FIGHT_SEC 秒：按 UID 数每条规则的出手次数（按规则登记先后排）和每次回血量
static func fight(board: GridInventory) -> Dictionary:
	var me := compile(board)
	var foe := compile(GridInventory.new(Vector2i(1, 1), 0, false))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	_set_hp(ctx.sides[0], OWN_CUR)
	ctx.trace = BattleTrace.new()
	BattleSim.run_context(ctx, FIGHT_SEC)
	var orders := {}     # uid -> {order: fires}
	for en: Dictionary in ctx.trace.entries:
		if String(en["kind"]) != BattleTrace.RULE_FIRE or int(en["side"]) != 0:
			continue
		var d: Dictionary = en["data"]
		var u := int(d.get("uid", 0))
		if not orders.has(u):
			orders[u] = {}
		var o := int(d.get("order", 0))
		orders[u][o] = int(orders[u].get(o, 0)) + 1
	var heals := {}     # uid -> [每次回血量]
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name != BattleEvent.EFFECT_RESOLVED or ev.side != 0:
			continue
		if String(ev.payload.get("effect", "")) != "change_resource" or String(ev.payload.get("key", "")) != "hp":
			continue
		var u2 := int(ev.payload.get("uid", 0))
		if not heals.has(u2):
			heals[u2] = []
		(heals[u2] as Array).append(_f(int(ev.payload.get("amount", 0))))
	var out := {}
	for u3 in orders:
		var keys: Array = (orders[u3] as Dictionary).keys()
		keys.sort()
		var fires: Array = []
		for k in keys:
			fires.append(int(orders[u3][k]))
		out[u3] = {"fires": fires, "heals": heals.get(u3, [])}
	return out


## 独立推算实战：无限次那条（规则 2）出手几次 = 时长内的冷却轮数；限次的 = min(限次, 那个数)；
## 限次写 0 的按 1 次（原 UsesCost.can_pay 的 max(1, N)）；
## 回血每次：规则 0 = 放大后的固定量、规则 1 = 属性 heal_amount、规则 3 = 放大后的固定量（上限留足，不封顶）
static func expect_fight(want: Dictionary, rounds: int) -> Dictionary:
	var fires: Array = []
	for r: Dictionary in want["rules"]:
		var n := int(r["uses"])
		fires.append(rounds if n < 0 else mini(maxi(1, n), rounds))     # 原 UsesCost.can_pay：限次写 0 按 1 次
	var heals: Array = []
	var each := [float(want["rules"][0]["fixed"][0][1]), float(want["stats"]["heal_amount"]), float(want["rules"][3]["fixed"][0][1])]
	for i in [0, 1, 3]:
		var amt: float = each[[0, 1, 3].find(i)]
		for _k in int(fires[i]):
			heals.append(amt)
	heals.sort()
	return {"fires": fires, "heals": heals}


static func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


# ---------------------------------------------------------------- 场景

## 一件的对照行
static func row(name: String, spec: CombatantSpec, uid: int, mult: float, extra: int, live: Dictionary = {}) -> Dictionary:
	var got := read(spec, uid)
	var want := expect(mult, extra)
	var r := {"name": name, "uid": uid, "mult": mult, "extra": extra, "got": got, "want": want, "ok": got == want}
	if live.has(uid):
		var lv: Dictionary = live[uid]
		var rounds := int(lv["fires"][2]) if (lv["fires"] as Array).size() > 2 else 0
		var wl := expect_fight(want, rounds)
		var gl := {"fires": lv["fires"], "heals": _sorted(lv["heals"])}
		r["live"] = gl
		r["live_want"] = wl
		r["live_ok"] = gl == wl and rounds >= 4
		r["ok"] = bool(r["ok"]) and bool(r["live_ok"])
	return r


static func cases() -> Dictionary:
	var rows: Array = []
	var notes: Dictionary = {}
	var pot := potion()
	var wide := potion(true)
	var food := potion(false, ["consumable", "food"])
	var p := bag("mod445_bag_p", 1.5, 1, ["potion"])
	var q := bag("mod445_bag_q", 2.5, 2, [])
	var f := bag("mod445_bag_food", 2.0, 3, ["food_only"])
	var neutral := bag("mod445_bag_plain", 1.0, 0, [])

	# A 整件入包（对口）+ 同定义两件 + 标签不符的同包件
	var ba := GridInventory.new(Vector2i(6, 2), 1, true)
	put(ba, p, Vector2i(0, 0))
	put(ba, f, Vector2i(2, 0))
	put(ba, neutral, Vector2i(4, 0))
	var a1 := put(ba, pot, Vector2i(0, 0))
	var a2 := put(ba, pot, Vector2i(1, 1))
	var a3 := put(ba, food, Vector2i(0, 1))
	var a4 := put(ba, pot, Vector2i(2, 0))
	var a5 := put(ba, pot, Vector2i(4, 0))
	var sa := compile(ba)
	var la := fight(ba)
	rows.append(row("整件入包 · 对口（×1.5，+1 次）", sa, a1, 1.5, 1, la))
	rows.append(row("同包同定义第二件", sa, a2, 1.5, 1, la))
	rows.append(row("同包标签不符（food 进 potion 包）", sa, a3, 1.0, 0, la))
	rows.append(row("包对口标签不符（potion 进只给 food_only 的包）", sa, a4, 1.0, 0, la))
	rows.append(row("中性包（×1，+0）", sa, a5, 1.0, 0, la))
	var r1 := sa.item_of(a1).rules
	var r2 := sa.item_of(a2).rules
	notes["two_copies_apart"] = r1[0] != r2[0] and r1[0].effects[0] != r2[0].effects[0] and r1[0].costs[0] != r2[0].costs[0]
	notes["scaled_not_def"] = r1[0] != pot.combat.rules[0] and r1[0].effects[0] != pot.combat.rules[0].effects[0]
	notes["unlimited_rule_shared"] = r1[2] == pot.combat.rules[2]     # 无次数限制那条：限次步原样返回规则（固定量那步已改副本 → 不同）
	notes["neutral_shares_def"] = sa.item_of(a5).rules[0] == pot.combat.rules[0]

	# B 跨包：横两格压在两个对口包之间
	var bb := GridInventory.new(Vector2i(4, 2), 1, true)
	put(bb, p, Vector2i(0, 0))
	put(bb, q, Vector2i(2, 0))
	var b1 := put(bb, wide, Vector2i(1, 0))
	var b2 := put(bb, pot, Vector2i(2, 1))
	var sb := compile(bb)
	var lb := fight(bb)
	notes["across_bag_of"] = bb.bag_of(b1)
	rows.append(row("跨两个包（都对口）", sb, b1, 1.0, 0, lb))
	rows.append(row("Q 包整件（×2.5，+2 次，对口为空 = 都给）", sb, b2, 2.5, 2, lb))

	# C 无包棋盘
	var bc := GridInventory.new(Vector2i(2, 1), 0, false)
	var c1 := put(bc, pot, Vector2i(0, 0))
	rows.append(row("无包棋盘", compile(bc), c1, 1.0, 0, fight(bc)))

	# D 换包：P → Q → P，每次重编译
	var bd := GridInventory.new(Vector2i(4, 2), 1, true)
	put(bd, p, Vector2i(0, 0))
	put(bd, q, Vector2i(2, 0))
	var d1 := put(bd, pot, Vector2i(0, 0))
	rows.append(row("换包前：在 P", compile(bd), d1, 1.5, 1))
	var inst := bd.remove(d1)
	bd.place(inst, Vector2i(3, 1), 0)
	rows.append(row("换到 Q", compile(bd), d1, 2.5, 2, fight(bd)))
	inst = bd.remove(d1)
	bd.place(inst, Vector2i(1, 0), 0)
	rows.append(row("换回 P", compile(bd), d1, 1.5, 1))

	# E 次场重编译：同一块棋盘编两次
	var s1 := compile(ba)
	var s2 := compile(ba)
	rows.append(row("次场重编译 · 第一次", s1, a1, 1.5, 1))
	rows.append(row("次场重编译 · 第二次", s2, a1, 1.5, 1))
	notes["recompile_same"] = read(s1, a1) == read(s2, a1)

	# 原件不变
	var base := base_def()
	notes["def_potion"] = def_now(pot) == base
	notes["def_wide"] = def_now(wide) == base
	notes["def_food"] = def_now(food) == base
	notes["bags_unchanged"] = p.bag_amount_mult == 1.5 and p.bag_extra_uses == 1 and q.bag_amount_mult == 2.5 and q.bag_extra_uses == 2
	return {"rows": rows, "notes": notes}


static func run_all() -> Dictionary:
	return cases()


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod445Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
