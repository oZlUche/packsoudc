## MOD-426：道具「造成伤害后施加」简写（[member ItemDef.applies]，[method ElementApply.rule_of]）与独立手写的等价规则对照。
## 同一件武器写两份：一份只写简写，一份不写简写、把等价规则手写进自己的战斗规则；各自走 [method BattleCompiler.compile_board] 编译、
## 对同一个对手开战，按「施加方道具 UID、引起它的那次伤害、目标那一方、状态、实际层增量」逐条记施加，再两边比。
## 只看普通单元素印（不配两种元素，不碰反应、不碰晶石轮读）；不改简写、不改编译器、不注册内容。
## 编译要建物品实例：编号计数先记下、用固定起点编、编完还原（两边 UID 一样，外面看不出动过）
class_name Mod426AppliesCheck
extends RefCounted

## 两边编译用的同一个物品编号起点（编完还原成原值）
const UID_FROM := 42601
## 对手生命，够挨完样例里的全部伤害
const FOE_HP := 1000.0
const SEED := 426


## 一项简写。[param buff_id] 空串 = 不写状态；查不到的 id 也是没有状态（[member ElementApply.buff] 为 null）
static func entry(buff_id: String, stacks: int) -> ElementApply:
	var a := ElementApply.new()
	a.buff = ContentLibrary.buffs().get(StringName(buff_id), null) if buff_id != "" else null
	a.stacks = stacks
	return a


## 写法表 → 简写列表：null 原样放进去（空项），[id, 层] 变一项
static func entries(rows: Array) -> Array[ElementApply]:
	var out: Array[ElementApply] = []
	for r in rows:
		out.append(null if r == null else entry(String(r[0]), int(r[1])))
	return out


## 独立手写的等价规则：这件自己造成的伤害、打中了（没被整个取消）→ 每次都给对手施加 [param rows] 里每行 [状态, 层]。
## 层数照写，不在这里补正；空表 = 不写规则
static func hand_rule(rows: Array) -> AbilityRule:
	if rows.is_empty():
		return null
	var trig := OnDamage.new()
	trig.direction = DamageTrigger.Direction.DEALT
	trig.own_only = true
	trig.landed_only = true
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	for row in rows:
		var app := ApplyStatus.new()
		app.target = CombatEffect.Target.OPPONENT
		app.buff = ContentLibrary.buffs().get(StringName(String(row[0])), null)
		app.stacks = int(row[1])
		r.effects.append(app)
	return r


## 一条施加规则的形状：扳机、频率、每个效果的 [状态, 层, 对象]。null 规则 = {}
static func shape(r: AbilityRule) -> Dictionary:
	if r == null:
		return {}
	var trig := r.trigger as OnDamage
	var fx: Array = []
	for e in r.effects:
		var app := e as ApplyStatus
		fx.append(["?", 0, -1] if app == null else [String(app.buff.id) if app.buff != null else "", app.stacks, int(app.target)])
	return {"on_damage": trig != null, "dealt": trig != null and trig.direction == DamageTrigger.Direction.DEALT,
		"own_only": trig != null and trig.own_only, "landed_only": trig != null and trig.landed_only,
		"crit_only": trig != null and trig.crit_only, "always": r.cadence is Always, "effects": fx, "costs": r.costs.size()}


## 一件单格武器：开战那一下按 [param hits] 依次打几段固定物理伤害（空 = 不出手）。
## [param applies] 写进简写，[param hand] 非空就把手写规则接在自己的规则后面
static func weapon(id: String, hits: Array, applies: Array[ElementApply], hand: AbilityRule) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(["1"])
	d.tags = [&"weapon"] as Array[StringName]
	var c := CombatProfile.new()
	c.base_stats = {"damage": 1.0}
	var rules: Array[AbilityRule] = []
	if not hits.is_empty():
		var opener := AbilityRule.new()
		opener.trigger = OnBattleStart.new()
		opener.cadence = Always.new()
		for h in hits:
			var dmg := DealDamage.new()
			dmg.damage_stat = &""
			dmg.amount = float(h)
			dmg.damage_type = DamageTypes.PHYSICAL
			opener.effects.append(dmg)
		rules.append(opener)
	if hand != null:
		rules.append(hand)
	c.rules = rules
	d.combat = c
	d.applies = applies
	return d


## 摆一排、编两次（同一块棋盘）。返回第一次的编译结果与各件 UID，以及两次的规则条数、附加来源与道具定义有没有被改
static func compile(defs: Array) -> Dictionary:
	var keep := ItemInstance._next_uid
	ItemInstance._next_uid = UID_FROM
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array[int] = []
	var before: Array = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i])
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
		before.append([(defs[i] as ItemDef).applies.size(), (defs[i] as ItemDef).combat.rules.size()])
	ItemInstance._next_uid = keep
	var base := CombatantBaseline.with_hp(FOE_HP)
	var first := BattleCompiler.compile_board(board, base)
	var second := BattleCompiler.compile_board(board, base)
	var after: Array = []
	for d in defs:
		after.append([(d as ItemDef).applies.size(), (d as ItemDef).combat.rules.size()])
	return {"spec": first, "uids": uids, "once": counts(first, uids), "twice": counts(second, uids), "defs_same": before == after}


## 每件：[规则条数, 附加条数, 附加来源表]
static func counts(spec: CombatantSpec, uids: Array[int]) -> Array:
	var out: Array = []
	for uid in uids:
		var item := spec.item_of(uid)
		var origins: Array[String] = []
		for a in item.attached:
			origins.append(String(a["origin"]))
		out.append([item.rules.size(), item.attached.size(), origins])
	return out


## 对手：可选护甲（[param armor]）与「受伤前整个取消」（[param cancel]）
static func foe(armor: float, cancel: bool) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(FOE_HP)
	var it := CompiledItem.new()
	it.source_uid = 9
	it.def_id = &"mod426_foe"
	it.stats = StatSet.new()
	if armor > 0.0:
		it.stats.set_base(&"max_armor", StatMath.from_float(armor))
	if cancel:
		var tr_ := OnBeforeDamage.new()
		tr_.direction = DamageTrigger.Direction.TAKEN
		var md := ModifyDamage.new()
		md.cancel = true
		var r := AbilityRule.new()
		r.trigger = tr_
		r.cadence = Always.new()
		r.effects.append(md)
		it.rules.append(r)
	s.add(it)
	return s


## 开战（只跑开战那一刻的连锁）。施加记录每行 [第几次伤害, 伤害的道具 UID, 施加方道具 UID, 目标方, 状态, 层增量]；
## 伤害每行 [道具 UID, 掉血, 护甲吸收, 取消]；最后对手各状态层数与生命
static func fight(spec: CombatantSpec, enemy: CombatantSpec) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(enemy, 1), rng)
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	var nth := {}
	var hits: Array = []
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE:
			nth[e.seq] = hits.size()
			hits.append([e.get_int(&"uid"), StatMath.to_int(e.get_int(&"amount")), StatMath.to_int(e.get_int(&"absorbed")), e.get_bool(&"cancelled")])
	var rows: Array = []
	var stacks := {}
	for e in ctx.log:
		if e.name != BattleEvent.STATUS_STACKED or e.get_int(&"delta") <= 0:
			continue
		var at := -1
		var by := -1
		var p := int((ctx.event_meta.get(e.seq, {}) as Dictionary).get("parent", -1))
		while p >= 0:
			var m: Dictionary = ctx.event_meta.get(p, {})
			if by < 0 and String(m.get("name", "")) == String(BattleEvent.ITEM_FIRED):
				by = int(m.get("uid", -1))
			if nth.has(p):
				at = p
				break
			p = int(m.get("parent", -1))
		var buff := String(e.payload.get("buff", ""))
		rows.append([nth.get(at, -1), hits[nth[at]][0] if at >= 0 else -1, by, e.side, buff, e.get_int(&"delta")])
		if e.side == 1:
			stacks[buff] = ctx.sides[1].stacks_of(StringName(buff))
	return {"applied": rows, "hits": hits, "stacks": stacks,
		"hp": StatMath.to_int(ctx.sides[1].resources.current(BattleStats.RES_HP))}


## 一个场景两份写法各编各打，再对照。[param c]：
## hits 这件的伤害段；applies 简写写法表；hand 手写行；other 同侧另一件的伤害段（null = 没有）；armor / cancel 对手
static func run_case(c: Dictionary) -> Dictionary:
	var hits: Array = c.get("hits", [])
	var other: Variant = c.get("other", null)
	var short_rule := ElementApply.rule_of(entries(c.get("applies", [])))
	var hand := hand_rule(c.get("hand", []))
	var enemy := foe(float(c.get("armor", 0.0)), bool(c.get("cancel", false)))
	var out := {}
	for side in ["short", "hand"]:
		var list: Array[ElementApply] = []
		var own: AbilityRule = hand
		if side == "short":
			list = entries(c.get("applies", []))
			own = null
		var defs: Array = [weapon("mod426_w", hits, list, own)]
		if other != null:
			defs.append(weapon("mod426_other", other, [] as Array[ElementApply], null))
		var comp := compile(defs)
		var f := fight(comp.spec, enemy)
		f.merge({"uids": comp.uids, "once": comp.once, "twice": comp.twice, "defs_same": comp.defs_same})
		out[side] = f
	var s: Dictionary = out.short
	var h: Dictionary = out.hand
	out.shape_short = shape(short_rule)
	out.shape_hand = shape(hand)
	out.same_shape = out.shape_short == out.shape_hand
	out.same_count = (s.once as Array)[0][0] == (h.once as Array)[0][0]
	out.same_applied = s.applied == h.applied
	out.same_stacks = s.stacks == h.stacks and s.hp == h.hp
	out.no_pile = s.once == s.twice and h.once == h.twice and s.defs_same and h.defs_same
	out.ok = out.same_shape and out.same_count and out.same_applied and out.same_stacks and out.no_pile
	return out


## 验收样例（卡上八项 + 两项常规）
static func cases() -> Array:
	return [
		{"name": "常规 · 一段一层", "hits": [3], "applies": [["scorch", 1]], "hand": [["scorch", 1]]},
		{"name": "常规 · 一下三层", "hits": [3], "applies": [["chill", 3]], "hand": [["chill", 3]]},
		{"name": "空项 · 空表", "hits": [3], "applies": [], "hand": []},
		{"name": "空项 · 夹空位", "hits": [3], "applies": [null, ["scorch", 2], null], "hand": [["scorch", 2]]},
		{"name": "缺状态 · 不写 / 查不到", "hits": [3], "applies": [["", 1], ["mod426_none", 2]], "hand": []},
		{"name": "缺状态 · 混一项好的", "hits": [3], "applies": [["", 1], ["numb", 1]], "hand": [["numb", 1]]},
		{"name": "非正层数 · 0 与 -3", "hits": [3], "applies": [["scorch", 0], ["scorch", -3]], "hand": [["scorch", 1], ["scorch", 1]]},
		{"name": "同状态多项", "hits": [3], "applies": [["poison", 1], ["poison", 2]], "hand": [["poison", 1], ["poison", 2]]},
		{"name": "同侧其他武器 · 只有它打", "hits": [], "other": [3, 3], "applies": [["scorch", 1]], "hand": [["scorch", 1]]},
		{"name": "同侧其他武器 · 两边都打", "hits": [3], "other": [3, 3], "applies": [["scorch", 1]], "hand": [["scorch", 1]]},
		{"name": "取消命中", "hits": [3, 3], "cancel": true, "applies": [["scorch", 1]], "hand": [["scorch", 1]]},
		{"name": "护甲吸收", "hits": [3], "armor": 50.0, "applies": [["chill", 1]], "hand": [["chill", 1]]},
		{"name": "多段", "hits": [2, 2, 2], "applies": [["bleed", 1]], "hand": [["bleed", 1]]},
	]


## 导入这一关怎么看简写里的空项、缺状态与非正层数（只在内存里导一件单格武器，不注册）。返回 {ok, text, n, stacks}
static func import_probe(rows: Array) -> Dictionary:
	var data := {"id": "mod426_probe", "display_name": "x", "shape": ["1"], "tags": ["weapon"],
		"combat": {"base_stats": {"damage": 1}, "rules": [{"trigger": {"type": "on_schedule"}, "cadence": {"type": "cooldown", "seconds": 1.0}, "effects": [{"type": "deal_damage"}]}]}, "applies": rows}
	var rep := ImportReport.new()
	var ctx: Variant = (load("res://core/authoring/authoring_context.gd") as GDScript).call("context")
	var def := ContentImporter.import_item(data, ctx, rep)
	var stacks: Array = []
	if def != null:
		for a in def.applies:
			stacks.append(-99 if a == null else a.stacks)
	return {"ok": rep.ok(), "text": rep.to_text().strip_edges(), "n": def.applies.size() if def != null else -1, "stacks": stacks}
