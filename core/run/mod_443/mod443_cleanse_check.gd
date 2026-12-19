## MOD-443：批量净化（[RemoveStatus]）的目标集合与系统状态保护。开战前给两边挂好状态，开战那一下由己方一件道具放一次（或几次）净化；
## 记生效前每边的状态清单（id、层、保底、减益、系统），独立按「目标是哪边 → 清哪类 / 哪个 id → 系统不动 → 只能拿到保底以上」列出
## 每边应移除的集合与剩余状态，再和实际的移除事件、剩余状态对照。只看移除，不碰状态转化
class_name Mod443CleanseCheck
extends RefCounted

const SEED := 443


## 一个自建状态：[param debuff] 减益、[param system] 系统
static func buff(id: String, debuff: bool, system: bool = false) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	b.display_name = id
	b.is_debuff = debuff
	b.system = system
	b.stackable = true
	return b


## 一次净化。[param target] 用 [enum CombatEffect.Target]
static func cleanse(target: int, all_buffs: bool, all_debuffs: bool, buff_id: String = "", stacks: int = 1) -> RemoveStatus:
	var e := RemoveStatus.new()
	e.target = target as CombatEffect.Target
	e.all_buffs = all_buffs
	e.all_debuffs = all_debuffs
	e.buff_id = StringName(buff_id)
	e.stacks = stacks
	return e


static func _spec(effects: Array, extra: Array = []) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(100.0)
	var it := CompiledItem.new()
	it.source_uid = 1
	it.def_id = &"mod443_caster"
	it.stats = StatSet.new()
	if not effects.is_empty():
		var r := AbilityRule.new()
		r.trigger = OnBattleStart.new()
		r.cadence = Always.new()
		for e in effects:
			r.effects.append(e)
		it.rules.append(r)
	for r in extra:
		it.rules.append(r)
	s.add(it)
	return s


## 生效前清单：[[id, 层, 保底, 减益, 系统], …]，按身上的顺序
static func listing(who: CombatantRuntime) -> Array:
	var out: Array = []
	for b in who.buffs:
		var inst := b as BuffInstance
		out.append([String(inst.def.id), inst.stacks, inst.guard, inst.def.is_debuff, inst.def.system])
	return out


## 独立的应移除集合。[param before] 每边的生效前清单；[param casts] 依次放的几次净化。
## 返回 {removed: [[边, id, 层]…]（按放的次序、边、身上顺序），left: [{id: 层}, {id: 层}]}
static func expect(before: Array, casts: Array) -> Dictionary:
	var state: Array = [before[0].duplicate(true), before[1].duplicate(true)]
	var removed: Array = []
	for c in casts:
		var e := c as RemoveStatus
		var sides: Array = [0] if e.target == CombatEffect.Target.SELF else ([1] if e.target == CombatEffect.Target.OPPONENT else [0, 1])
		for side in sides:
			var rows: Array = state[side]
			var picks: Array = []     # [id, 要拿几层（0 = 能拿的全部）]
			if e.all_buffs or e.all_debuffs:
				for row in rows:
					if not row[4] and ((row[3] and e.all_debuffs) or (not row[3] and e.all_buffs)):
						picks.append([row[0], 0])
			elif e.buff_id != &"":
				picks.append([String(e.buff_id), e.stacks])
			for pick in picks:
				var at := -1
				for i in rows.size():
					if rows[i][0] == pick[0]:
						at = i
						break
				if at < 0 or rows[at][4]:
					continue
				var can := maxi(0, int(rows[at][1]) - int(rows[at][2]))
				var n := can if int(pick[1]) <= 0 else mini(int(pick[1]), can)
				if n <= 0:
					continue
				rows[at][1] = int(rows[at][1]) - n
				removed.append([side, pick[0], n])
				if int(rows[at][1]) <= 0:
					rows.remove_at(at)
	return {"removed": removed, "left": [_left(state[0]), _left(state[1])]}


static func _left(rows: Array) -> Dictionary:
	var d := {}
	for r in rows:
		d[r[0]] = r[1]
	return d


## 跑一场：[param setup] 每边 [[BuffDef, 层, 保底]…]；[param casts] 开战那一下按顺序放的净化
## [param extra] 施放方另带的规则（例如「某状态掉光时再施加」）
static func run(setup: Array, casts: Array, extra: Array = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_spec(casts, extra), 0), CombatantRuntime.from_spec(_spec([]), 1), rng)
	for side in 2:
		for row in setup[side]:
			ctx.sides[side].apply_buff(row[0], int(row[1]))
			if int(row[2]) > 0:
				ctx.sides[side].find_buff((row[0] as BuffDef).id).guard = int(row[2])
	var before: Array = [listing(ctx.sides[0]), listing(ctx.sides[1])]
	var from := ctx.log.size()
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	var events: Array = []
	for i in range(from, ctx.log.size()):
		var e := ctx.log[i]
		if e.name == BattleEvent.STATUS_UNSTACKED:
			events.append([e.side, String(e.payload.get("buff", "")), -e.get_int(&"delta"), e.get_int(&"stacks"), String(e.payload.get("reason", ""))])
	var after: Array = [_left(listing(ctx.sides[0])), _left(listing(ctx.sides[1]))]
	var want := expect(before, casts)
	var got_removed: Array = events.map(func(ev: Array) -> Array: return [ev[0], ev[1], ev[2]])
	var kept_ok := true
	var picked := {}
	for r in want.removed:
		picked["%d:%s" % [r[0], r[1]]] = true
	for side in 2:
		for row in before[side]:
			if not picked.has("%d:%s" % [side, row[0]]) and int((after[side] as Dictionary).get(row[0], -1)) != int(row[1]):
				kept_ok = false
	var reasons_ok := events.all(func(ev: Array) -> bool: return ev[4] == "removed")
	return {"before": before, "events": events, "after": after, "want": want,
		"same_removed": got_removed == want.removed, "same_left": after == want.left, "kept_ok": kept_ok, "reasons_ok": reasons_ok,
		"ok": got_removed == want.removed and after == want.left and kept_ok and reasons_ok}


## 验收样例：[名字, 每边挂的状态, 净化列表]
static func cases() -> Array:
	var might := buff("might", false)
	var haste := buff("haste", false)
	var poison := buff("poison_x", true)
	var bleed := buff("bleed_x", true)
	var chill := buff("chill_x", true)
	var fatigue := buff("fatigue_x", true, true)
	var rally := buff("rally_x", false, true)
	var mixed := [[might, 3, 0], [poison, 2, 0], [fatigue, 4, 0], [haste, 1, 0], [rally, 2, 0], [bleed, 5, 0]]
	const S := CombatEffect.Target.SELF
	const O := CombatEffect.Target.OPPONENT
	const B := CombatEffect.Target.BOTH
	return [
		["只清增益", [mixed, []], [cleanse(S, true, false)]],
		["只清减益", [mixed, []], [cleanse(S, false, true)]],
		["两项同开", [mixed, []], [cleanse(S, true, true)]],
		["同时填单一 ID 与层数", [mixed, []], [cleanse(S, false, true, "might", 1)]],
		["单一 ID 拿 2 层", [mixed, []], [cleanse(S, false, false, "bleed_x", 2)]],
		["单一 ID 层数 0 = 全部", [mixed, []], [cleanse(S, false, false, "bleed_x", 0)]],
		["单一 ID 点名系统状态", [mixed, []], [cleanse(S, false, false, "fatigue_x", 0)]],
		["两侧同名 · 双方", [[[poison, 2, 0], [might, 1, 0]], [[poison, 3, 0], [might, 2, 0]]], [cleanse(B, false, true)]],
		["两侧同名 · 只清对手", [[[poison, 2, 0], [might, 1, 0]], [[poison, 3, 0], [might, 2, 0]]], [cleanse(O, true, true)]],
		["系统状态混排", [[[fatigue, 1, 0], [poison, 1, 0], [rally, 1, 0], [bleed, 1, 0], [buff("fatigue2_x", true, true), 1, 0], [chill, 1, 0]], []], [cleanse(S, true, true)]],
		["连续相邻减益", [[[poison, 1, 0], [bleed, 2, 0], [chill, 3, 0], [buff("d4", true), 4, 0], [buff("d5", true), 5, 0]], []], [cleanse(S, false, true)]],
		["空集合 · 什么都没有", [[], []], [cleanse(B, true, true)]],
		["空集合 · 只有系统状态", [[[fatigue, 2, 0], [rally, 1, 0]], []], [cleanse(S, true, true)]],
		["重复施放", [mixed, []], [cleanse(S, false, true), cleanse(S, false, true)]],
		["多层带保底", [[[poison, 5, 2], [bleed, 3, 3], [might, 4, 0]], []], [cleanse(S, true, true)]],
		["保底与单一 ID", [[[poison, 5, 2]], []], [cleanse(S, false, false, "poison_x", 4)]],
	]


## 掉光时再施加：施放方身上 [param watch] 掉光 → 给自己施加 1 层 [param give]
static func relapse(watch: String, give: BuffDef) -> AbilityRule:
	var tr_ := OnStatusRemoved.new()
	tr_.buff_id = StringName(watch)
	tr_.on_self = true
	var app := ApplyStatus.new()
	app.target = CombatEffect.Target.SELF
	app.buff = give
	app.stacks = 1
	var r := AbilityRule.new()
	r.trigger = tr_
	r.cadence = Always.new()
	r.effects.append(app)
	return r


## 实数据：加时规则里的系统减益「衰竭」+ 内容库里的中毒、流血（减益）与血怒（增益）
static func real_setup() -> Array:
	var lib := ContentLibrary.buffs()
	var rows: Array = [[OvertimeRules.new().decay_buff(), 2, 0]]
	for pair in [["poison", 3], ["blood_rage", 2], ["bleed", 4]]:
		if lib.has(StringName(pair[0])):
			rows.append([lib[StringName(pair[0])], pair[1], 0])
	return [rows, []]
