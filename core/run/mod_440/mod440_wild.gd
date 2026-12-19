## MOD-440：通用道具在普通与魔兽棋盘的定义选择。
## 原 BattleCompiler.profile_of(def, wild)：魔兽一侧且写了 wild 就用 wild，否则 combat；完整编译里魔兽一侧挂 wild_applies、普通一侧挂 applies，
## 魔兽一侧不跑邻接（也不跑信仰）。这里把同一批通用实物（同一块棋盘、同一组 UID）分别按普通与魔兽编译，按 UID 还原选用的定义、
## 基础伤害、规则、附加状态来源（origin + 状态 id + 层数）与邻接连结；固定种子各打一场，按原记录取每件第一次命中的伤害与随后施加的状态；
## 交换编译先后，查原定义与先前编译出的副本不变。不改任何敌人或道具配置。只读，不改宿主。
class_name Mod440Wild
extends RefCounted

const MARK_N := &"mod440_mark_normal"
const MARK_W := &"mod440_mark_wild"
const DUAL := &"mod440_dual"
const NO_WILD := &"mod440_no_wild"
const GIVER := &"mod440_giver"
const SEED := 3


# ---------------------------------------------------------------- 构造

static func mark(id: StringName) -> BuffDef:
	var b := BuffDef.new()
	b.id = id
	b.stackable = true
	return b


static func ea(buff: BuffDef, n: int) -> ElementApply:
	var e := ElementApply.new()
	e.buff = buff
	e.stacks = n
	return e


static func profile(damage: float, sec: float) -> CombatProfile:
	var p := CombatProfile.new()
	p.base_stats = {"damage": damage, "crit_chance": 0.0}
	var cd := CooldownCadence.new()
	cd.seconds = sec
	var hit := DealDamage.new()
	hit.damage_stat = &"damage"
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	r.cadence = cd
	r.effects = [hit] as Array[CombatEffect]
	p.rules = [r] as Array[AbilityRule]
	return p


## 三件：
## dual：普通 10 伤 / 1 秒、魔兽 4 伤 / 0.8 秒；applies 普通印 ×2，wild_applies 魔兽印 ×3
## no_wild：只有普通 7 伤 / 1.2 秒；applies 普通印 ×1，wild_applies 魔兽印 ×1
## giver：普通 1 伤 / 5 秒，邻接给右边一格 +5 伤；applies 普通印 ×1，wild 一面 1 伤 / 5 秒、无 wild_applies
static func defs() -> Dictionary:
	var mn := mark(MARK_N)
	var mw := mark(MARK_W)
	var dual := _def(DUAL, profile(10.0, 1.0), profile(4.0, 0.8), [ea(mn, 2)], [ea(mw, 3)])
	var no_wild := _def(NO_WILD, profile(7.0, 1.2), null, [ea(mn, 1)], [ea(mw, 1)])
	var giver := _def(GIVER, profile(1.0, 5.0), profile(1.0, 5.0), [ea(mn, 1)], [])
	var adj := AdjacencyProfile.new()
	adj.grant_cells = [Vector2i(1, 0)] as Array[Vector2i]
	adj.grant_mods = [StatModifier.make(&"damage", StatModifier.Mode.ADD, 5.0)] as Array[StatModifier]
	giver.adjacency = adj
	return {DUAL: dual, NO_WILD: no_wild, GIVER: giver, "marks": [mn, mw]}


static func _def(id: StringName, combat: CombatProfile, wild: CombatProfile, applies: Array, wild_applies: Array) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	def.combat = combat
	def.wild = wild
	var a: Array[ElementApply] = []
	for x in applies:
		a.append(x)
	def.applies = a
	var w: Array[ElementApply] = []
	for x in wild_applies:
		w.append(x)
	def.wild_applies = w
	return def


## 同一块棋盘：giver 在左、dual 在它右边一格（吃邻接）、no_wild 再右
static func board(d: Dictionary) -> Dictionary:
	var b := GridInventory.new(Vector2i(3, 1), 0, false)
	var uids := {}
	for i in 3:
		var id: StringName = [GIVER, DUAL, NO_WILD][i]
		var inst := ItemInstance.create(d[id] as ItemDef)
		b.place(inst, Vector2i(i, 0), 0)
		uids[id] = inst.uid
	return {"board": b, "uids": uids}


static func compile(b: GridInventory, wild: bool) -> CombatantSpec:
	var inp := CompileInput.new()
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": 100000.0, "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = base
	inp.wild = wild
	return BattleCompiler.compile(b, inp)


# ---------------------------------------------------------------- 读值

static func _rule_row(r: AbilityRule) -> Dictionary:
	var fx: Array = []
	for e in r.effects:
		if e is ApplyStatus:
			fx.append({"apply": String((e as ApplyStatus).buff.id), "stacks": (e as ApplyStatus).stacks})
		elif e is DealDamage:
			fx.append({"damage_stat": String((e as DealDamage).damage_stat)})
		else:
			fx.append({"kind": RegistryLookup.class_of(e)})
	var sec := (r.cadence as CooldownCadence).seconds if r.cadence is CooldownCadence else -1.0
	return {"trigger": RegistryLookup.class_of(r.trigger), "cooldown": sec, "effects": fx}


## 按 UID：选用哪一面（combat / wild）、规则与定义那一面是否同一批对象、基础伤害、附加来源、邻接连结
static func by_uid(spec: CombatantSpec, d: Dictionary, uids: Dictionary) -> Dictionary:
	var out := {}
	for id in uids:
		var uid := int(uids[id])
		var def := d[id] as ItemDef
		var ci: CompiledItem = null
		for it in spec.items:
			if (it as CompiledItem).source_uid == uid:
				ci = it
		if ci == null:
			out[String(id)] = {"uid": uid, "missing": true}
			continue
		var face := "?"
		var own: Array = ci.rules.slice(0, ci.rules.size() - ci.attached.size())
		if def.combat != null and not own.is_empty() and is_same(own[0], def.combat.rules[0]):
			face = "combat"
		elif def.wild != null and not own.is_empty() and is_same(own[0], def.wild.rules[0]):
			face = "wild"
		var attached: Array = []
		for a: Dictionary in ci.attached:
			var r := ci.rules[int(a["rule_index"])] as AbilityRule
			attached.append({"origin": String(a["origin"]), "rule": _rule_row(r)})
		var rules: Array = []
		for r in own:
			rules.append(_rule_row(r))
		var linked: Array = []
		for u in ci.linked_uids:
			linked.append(int(u))
		@warning_ignore("integer_division")
		var dmg := ci.stats.total_of(BattleStats.DAMAGE) / StatMath.ONE
		out[String(id)] = {"uid": uid, "face": face, "damage": dmg,
			"rules": rules, "attached": attached, "linked": linked}
	return out


## 卡面口径独立推：魔兽一侧有 wild 用 wild，否则 combat；附加按 wild_applies / applies；邻接只在普通一侧
static func expect(d: Dictionary, uids: Dictionary, wild: bool) -> Dictionary:
	var out := {}
	var giver_uid := int(uids[GIVER])
	for id in uids:
		var def := d[id] as ItemDef
		var use_wild := wild and def.wild != null
		var prof: CombatProfile = def.wild if use_wild else def.combat
		var dmg := float(prof.base_stats["damage"])
		var linked: Array = []
		if not wild and id == DUAL:
			dmg += 5.0
			linked = [giver_uid]
		if not wild and id == GIVER:
			linked = [int(uids[DUAL])]
		var rules: Array = []
		for r in prof.rules:
			rules.append(_rule_row(r))
		var list: Array = def.wild_applies if wild else def.applies
		var attached: Array = []
		if not list.is_empty():
			var fx: Array = []
			for x in list:
				fx.append({"apply": String((x as ElementApply).buff.id), "stacks": maxi(1, (x as ElementApply).stacks)})
			attached.append({"origin": String(ElementApply.ORIGIN), "rule": {"trigger": "OnDamage", "cooldown": -1.0, "effects": fx}})
		out[String(id)] = {"uid": int(uids[id]), "face": "wild" if use_wild else "combat", "damage": int(dmg), "rules": rules,
			"attached": attached, "linked": linked}
	return out


## 定义快照：两面规则、两组附加、邻接（对象与数值）
static func def_snapshot(d: Dictionary) -> Dictionary:
	var out := {}
	for id in [DUAL, NO_WILD, GIVER]:
		var def := d[id] as ItemDef
		var faces := {}
		for k in ["combat", "wild"]:
			var p: CombatProfile = def.combat if k == "combat" else def.wild
			if p == null:
				faces[k] = null
				continue
			var rows: Array = []
			var ids: Array = []
			for r in p.rules:
				rows.append(_rule_row(r))
				ids.append(r.get_instance_id())
			faces[k] = {"rows": rows, "ids": ids, "stats": p.base_stats.duplicate()}
		var ap: Array = []
		for x in def.applies:
			ap.append([String(x.buff.id), x.stacks])
		var wa: Array = []
		for x in def.wild_applies:
			wa.append([String(x.buff.id), x.stacks])
		var adj: Variant = null
		if def.adjacency != null:
			adj = def.adjacency.grant_mods[0].amount
		out[String(id)] = {"faces": faces, "applies": ap, "wild_applies": wa, "adj": adj}
	return out


# ---------------------------------------------------------------- 实战首次命中

## 按原记录：每件第一次打出的伤害（raw），以及它出手后同一窗口里第一次施加到对手的状态
static func first_hits(spec: CombatantSpec, sec: float = 2.0, seed_value: int = SEED) -> Dictionary:
	var foe := compile(null, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, sec)
	var out := {}
	var cur := 0
	for e in ctx.trace.entries:
		var k := String(e["kind"])
		var d: Dictionary = e["data"]
		if k == BattleTrace.RULE_FIRE and int(e["side"]) == 0:
			cur = int(d.get("uid", 0))
			continue
		if k != BattleTrace.EVENT or int(e["side"]) != 1:
			continue
		var p: Dictionary = d.get("payload", {})
		var name := String(d.get("name", ""))
		if name == String(BattleEvent.DAMAGE) and int(p.get("uid", 0)) != 0:
			var u := int(p["uid"])
			if not out.has(u):
				@warning_ignore("integer_division")
				out[u] = {"damage": int(p["raw"]) / StatMath.ONE, "t": int(e["t"]), "status": null}
		elif name == String(BattleEvent.STATUS_APPLIED) and cur != 0 and out.has(cur) and out[cur]["status"] == null:
			out[cur]["status"] = {"buff": String(p["buff"]), "delta": int(p["delta"])}
	return out


# ---------------------------------------------------------------- 汇总

static func run_all() -> Dictionary:
	var d := defs()
	var made := board(d)
	var b: GridInventory = made["board"]
	var uids: Dictionary = made["uids"]
	var snap0 := def_snapshot(d)
	var normal1 := compile(b, false)
	var n1 := by_uid(normal1, d, uids)
	var wild1 := compile(b, true)
	var w1 := by_uid(wild1, d, uids)
	# 交换先后：先魔兽再普通，再魔兽一次
	var wild2 := compile(b, true)
	var normal2 := compile(b, false)
	var w2 := by_uid(wild2, d, uids)
	var n2 := by_uid(normal2, d, uids)
	# 先前编出的副本在后面的编译之后是否还一样
	var n1_again := by_uid(normal1, d, uids)
	var w1_again := by_uid(wild1, d, uids)
	var checks: Array = []
	checks.append(_c("normal.by_uid", n1, expect(d, uids, false)))
	checks.append(_c("wild.by_uid", w1, expect(d, uids, true)))
	checks.append(_c("swap.normal_same", n2, n1))
	checks.append(_c("swap.wild_same", w2, w1))
	checks.append(_c("earlier_copy.normal_unchanged", n1_again, n1))
	checks.append(_c("earlier_copy.wild_unchanged", w1_again, w1))
	checks.append(_c("def.unchanged", def_snapshot(d), snap0))
	checks.append(_c("board.same_uids", [normal1.items.map(func(x): return x.source_uid), wild1.items.map(func(x): return x.source_uid)],
		[normal1.items.map(func(x): return x.source_uid), normal1.items.map(func(x): return x.source_uid)]))
	checks.append(_c("loads.wild_empty", wild1.loads.is_empty(), true))
	# 附加规则副本：两次编译、两侧之间不是同一对象
	var a_n1 := _attached_rule(normal1, int(uids[DUAL]))
	var a_n2 := _attached_rule(normal2, int(uids[DUAL]))
	var a_w1 := _attached_rule(wild1, int(uids[DUAL]))
	checks.append(_c("attached.distinct_copies", is_same(a_n1, a_n2) or is_same(a_n1, a_w1), false))
	# 实战首次命中
	var fn := first_hits(compile(b, false))
	var fw := first_hits(compile(b, true))
	var want_hits := {
		"normal": {int(uids[DUAL]): {"damage": 15, "status": {"buff": String(MARK_N), "delta": 2}},
			int(uids[NO_WILD]): {"damage": 7, "status": {"buff": String(MARK_N), "delta": 1}}},
		"wild": {int(uids[DUAL]): {"damage": 4, "status": {"buff": String(MARK_W), "delta": 3}},
			int(uids[NO_WILD]): {"damage": 7, "status": {"buff": String(MARK_W), "delta": 1}}},
	}
	for side in ["normal", "wild"]:
		var got: Dictionary = fn if side == "normal" else fw
		for u in want_hits[side]:
			var g: Dictionary = got.get(u, {})
			checks.append(_c("fight.%s.%d" % [side, u], {"damage": g.get("damage"), "status": g.get("status")}, want_hits[side][u]))
	# giver 5 秒才出手，2 秒内不该出现
	checks.append(_c("fight.giver_silent", fn.has(int(uids[GIVER])) or fw.has(int(uids[GIVER])), false))
	return {"checks": checks, "normal": n1, "wild": w1, "fight_normal": fn, "fight_wild": fw, "uids": uids}


static func _attached_rule(spec: CombatantSpec, uid: int) -> AbilityRule:
	for it in spec.items:
		var ci := it as CompiledItem
		if ci.source_uid == uid and not ci.attached.is_empty():
			return ci.rules[int(ci.attached[0]["rule_index"])]
	return null


static func _c(id: String, got: Variant, want: Variant) -> Dictionary:
	return {"id": id, "ok": got == want, "got": got, "want": want}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod440Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
