extends RefCounted
## MOD-435：战斗对白的选句时机与间隔。独立重建候选时刻与略过原因，与 BarkScript.plan 逐条对照。

const K := preload("res://core/run/mod_435/mod435_keys.gd")
const M := preload("res://core/run/mod_435/mod435_timeline.gd")


#region 构造
static func _ev(n: StringName, sec: float, side: int, payload: Dictionary = {}) -> BattleEvent:
	return BattleEvent.make(n, StatMath.from_float(sec), side, payload)


static func _hp(sec: float, side: int, cur: int, mx: int = 100) -> BattleEvent:
	return _ev(BattleEvent.RESOURCE_CHANGED, sec, side, {"key": "hp", "delta": -1, "current": cur, "max": mx})


static func _armor(sec: float, cur: int = 0) -> BattleEvent:
	return _ev(BattleEvent.RESOURCE_CHANGED, sec, 1, {"key": "armor", "delta": -5, "current": cur, "max": 30})


static func _stack(sec: float, buff: String, side: int = 1, delta: int = 1) -> BattleEvent:
	return _ev(BattleEvent.STATUS_STACKED, sec, side, {"buff": buff, "delta": delta, "stacks": delta})


static func _line(key: String, text: String, when: StringName = &"") -> BarkLine:
	var l := BarkLine.new()
	l.key = StringName(key)
	l.when = when
	l.text = text
	return l


## 固定临时词表：每个键两句，细分键只给 m435_sting
static func _def() -> BarkDef:
	var d := BarkDef.new()
	d.id = &"m435"
	var ls: Array = []
	for k in ["open", "open_won", "status", "status:m435_sting", "hp_half", "hp_low", "armor_break", "foe_low", "win", "lose"]:
		ls.append(_line(k, k + "-a"))
		ls.append(_line(k, k + "-b"))
	d.lines.assign(ls)
	return d


static func _debuffs() -> Dictionary:
	var out := {}
	for id in ["m435_sting", "m435_rot", "m435_ache"]:
		var b := BuffDef.new()
		b.id = StringName(id)
		b.is_debuff = true
		out[b.id] = b
	return out


static func _start() -> BattleEvent:
	return _ev(BattleEvent.BATTLE_START, 0.0, -1)


## 每行 [秒, 键, 原因]
static func _rows(w: Dictionary) -> Array:
	return (w["rows"] as Array).map(func(r: Dictionary) -> Array: return [StatMath.to_float(int(r["time"])), r["key"], r["why"]])


static func _same(t: TestCase, ev: Array, tag: String, memory: Dictionary = {}, p_seed: int = 0, max_mid: int = BarkScript.MAX_MID) -> Dictionary:
	var w := M.walk(ev, _def(), _debuffs(), memory, p_seed, max_mid)
	var typed: Array[BattleEvent] = []
	typed.assign(ev)
	t.eq(M.first_diff(BarkScript.plan(typed, _def(), _debuffs(), memory, p_seed, max_mid), w)["at"], -1, "%s：独立重建与 BarkScript.plan 逐条一致" % tag)
	return w
#endregion


static func _rule(effects: Array, cd: float) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cd
	r.cadence = c
	r.effects.assign(effects)
	return r


static func _hit(n: float) -> DealDamage:
	var d := DealDamage.new()
	d.amount = n
	d.damage_stat = &""
	return d


static func _give(id: String) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = _debuffs()[StringName(id)]
	e.stacks = 1
	return e


static func _item(uid: int, rules: Array, armor: float = 0.0) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m435_%d" % uid)
	it.stats = StatSet.new()
	if armor > 0.0:
		it.stats.set_base(BattleStats.MAX_ARMOR, StatMath.from_float(armor))
	it.rules.assign(rules)
	return it


## 通用实战：我方每秒打 150 并挂刺，2.5 秒挂一次腐；对手护甲 300、生命 1000，每秒回打 50；我方生命 500
static func _battle(p_seed: int = 9) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(500.0)
	a.add(_item(1, [_rule([_hit(150.0), _give("m435_sting")], 1.0)]))
	a.add(_item(2, [_rule([_give("m435_rot")], 2.5)]))
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	b.add(_item(11, [_rule([_hit(50.0)], 1.0)], 300.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 30.0)
	return ctx


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-435 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var ev: Array = [_start()]
	t.eq(M.detail(ev, _def(), {}, {}, 0, 5, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var d := M.detail(ev, _def())
	t.eq([d["said"].size(), d["diff"]["at"]], [1, -1], "缺键：照常出表，开场一句，与宿主一致")
	t.eq(M.walk(ev, null)["said"], [], "没有词表：什么也不说")


static func run_bands(t: TestCase) -> void:
	t.begin("MOD-435 · 降血一次跨两档、回血再下穿")
	var w := _same(t, [_start(), _hp(5.0, 1, 20), _hp(10.0, 1, 60), _hp(15.0, 1, 45), _hp(20.0, 1, 60), _hp(25.0, 1, 20)], "跨档")
	t.eq(_rows(w), [[0.0, "open", "said"], [5.0, "hp_low", "said"], [15.0, "hp_half", "said"], [25.0, "hp_low", "dup"]],
		"100→20 一次跨两档只出「低血」；回到 60 不出；再降到 45 下穿半血出「半血」；再到 20 低血已说过")
	var edge := _same(t, [_start(), _hp(5.0, 1, 50), _hp(10.0, 1, 25), _hp(15.0, 0, 30), _hp(20.0, 0, 31), _hp(25.0, 0, 30)], "恰在线上")
	t.eq(_rows(edge), [[0.0, "open", "said"], [5.0, "hp_half", "said"], [10.0, "hp_low", "said"], [15.0, "foe_low", "said"], [25.0, "foe_low", "dup"]],
		"恰好一半、恰好四分之一、对手恰好 30% 都算下穿；31% 回升后再到 30% 已说过")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-435 · 破甲与减益同刻、专用键缺失")
	var w := _same(t, [_start(), _armor(5.0), _stack(5.0, "m435_sting"), _stack(9.0, "m435_rot"), _stack(13.0, "m435_sting"), _stack(17.0, "m435_rot"),
		_stack(21.0, "m435_ache"), _armor(25.0, 5), _stack(26.0, "m435_sting", 0)], "同刻")
	t.eq(_rows(w), [[0.0, "open", "said"], [5.0, "armor_break", "said"], [5.0, "status", "gap"], [9.0, "status", "said"], [13.0, "status:m435_sting", "said"],
		[17.0, "status", "dup"], [21.0, "status", "general_used"]],
		"同刻先到的破甲说、减益落在间隔内；腐没有专用句走通用句（连同细分键记为已说）；刺有专用句照说；腐再来算已说；新来的疼也没专用句、通用句已用；没破完的护甲和玩家身上的减益不是候选")
	t.eq((w["rows"] as Array).map(func(r: Dictionary) -> String: return r["narrow"]), ["", "", "status:m435_sting", "status:m435_rot", "status:m435_sting", "status:m435_rot", "status:m435_ache"], "细分键照记")


static func run_gap(t: TestCase) -> void:
	t.begin("MOD-435 · 间隔两侧与恰好四秒")
	var w := _same(t, [_start(), _stack(3.9999, "m435_sting"), _stack(4.0, "m435_rot"), _armor(7.9999), _hp(8.0001, 1, 45), _hp(12.0, 0, 20)], "间隔")
	t.eq(_rows(w), [[0.0, "open", "said"], [3.9999, "status", "gap"], [4.0, "status", "said"], [7.9999, "armor_break", "gap"], [8.0001, "hp_half", "said"],
		[12.0, "foe_low", "gap"]], "差一个定点单位挡、恰好 4 秒放行；放行后从这一句重新起算；被挡的候选不补说")


static func run_budget(t: TestCase) -> void:
	t.begin("MOD-435 · 局中条数用尽与终场、开场记忆")
	var ev: Array = [_start(), _stack(4.0, "m435_sting"), _stack(8.0, "m435_rot"), _armor(12.0), _hp(16.0, 1, 45), _ev(BattleEvent.DIED, 17.0, 1)]
	var w := _same(t, ev, "两句上限", {}, 0, 2)
	t.eq(_rows(w), [[0.0, "open", "said"], [4.0, "status:m435_sting", "said"], [8.0, "status", "said"], [12.0, "armor_break", "budget"], [16.0, "hp_half", "budget"],
		[17.0, "lose", "said"]], "局中两句用尽后再来都挡；终场 1 秒后照说，不看间隔与条数")
	var win := _same(t, [_start(), _stack(1.0, "m435_sting"), _ev(BattleEvent.DIED, 1.5, 0)], "玩家倒下")
	t.eq(_rows(win), [[0.0, "open", "said"], [1.0, "status", "gap"], [1.5, "win", "said"]], "玩家倒下：胜利句，紧跟也说")
	t.eq(_rows(_same(t, [_start()], "赢过", {"won": true, "by": ""})), [[0.0, "open_won", "said"]], "上次赢了：专用开场")
	t.eq(_rows(_same(t, [_start()], "输过", {"won": false, "by": "m435_sting"})), [[0.0, "open_lost", "said"]], "上次输了且无此键：退回通用开场句（记作输过）")
	t.eq(M.walk([_start()], _def(), {}, {"won": false, "by": "m435_sting"})["said"][0]["text"].begins_with("open-"), true, "选的是通用开场词")


static func _rng_state(ctx: BattleContext) -> int:
	return int(ctx.rng.state)


static func run_real(t: TestCase) -> void:
	t.begin("MOD-435 · 通用实战完整记录：重建一致、重复播放同时序同选句、不动战斗随机")
	var ctx := _battle()
	var before := _rng_state(ctx)
	var w := _same(t, ctx.log, "实战")
	t.eq(_rows(w).filter(func(r: Array) -> bool: return r[2] == "said"), [[0.0, "open", "said"], [4.0, "status:m435_sting", "said"], [9.0, "lose", "said"]],
		"实战只说三句：开场、刺、败")
	t.eq(_rows(w).filter(func(r: Array) -> bool: return r[1] in ["armor_break", "hp_half", "hp_low", "foe_low"]).map(func(r: Array) -> Array: return [r[0], r[1], r[2]]),
		[[2.0, "armor_break", "gap"], [6.0, "hp_half", "gap"], [7.0, "hp_low", "gap"], [7.0, "foe_low", "gap"]], "破甲与三条血线都落在间隔里，之后不补")
	t.eq(_rng_state(ctx), before, "重建与宿主计划都不动战斗随机")
	var again: Array[BattleEvent] = []
	for e in ctx.log:
		again.append(BattleEvent.from_dict(e.to_dict()))
	var p1 := M.host_rows(BarkScript.plan(ctx.log, _def(), _debuffs(), {}, 31))
	var p2 := M.host_rows(BarkScript.plan(again, _def(), _debuffs(), {}, 31))
	t.eq(p2, p1, "同一记录序列化后重放：时刻、键、句子都相同")
	t.eq(M.first_diff(BarkScript.plan(again, _def(), _debuffs(), {}, 31), M.walk(again, _def(), _debuffs(), {}, 31))["at"], -1, "重放记录也与独立重建一致")
	var twin := _battle()
	t.eq(M.host_rows(BarkScript.plan(twin.log, _def(), _debuffs(), {}, 31)), p1, "同种子再打一场：同时序同选句")
