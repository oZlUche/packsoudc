## P07-L2-02 carry the light ([P07SunCarry], [P07SunCarryEffect], [P07SunCarryPractice]) on the sun god's real core
## rule, real items and battle rules: the day's first qualifying direct hit gives up the basic day increment's fixed
## difference at the place it was settled (with the crit it rolled, no new roll); only the picked weapon's first
## qualifying hit in the night right after takes it, at that same place (not crit again); other weapons pass; the next
## day or the end drops it; at most one is held; endless day / night, overlap, sunset clock stop and a missing pick close
## it; a preview changes nothing; strikes, random draws and night haste are untouched; only a cash with a real, positive
## effect on the target is a discovery; the uid counter, the global random stream and user:// stay as they were.
extends RefCounted

const C := preload("res://core/run/faith/p07_sun_carry.gd")
const E := preload("res://core/run/faith/p07_sun_carry_effect.gd")
const P := preload("res://core/run/faith/p07_sun_carry_practice.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## The lines of [param r] with act [param act]
static func _acts(r: Dictionary, act: StringName) -> Array:
	var out: Array = []
	for l in r["lines"]:
		if String((l as Dictionary)["act"]) == String(act):
			out.append(l)
	return out


static func _sun(tune: Dictionary) -> SunCycle:
	return P.sun_effect(P.sun_rule(tune))


## One weapon (a copy of [param id] changed by [param change]) with the sun rule and the trial on it; the foe of s_even
static func _custom(id: StringName, change: Callable, mode: String = P.MODE_CARRY, secs: float = 13.0) -> Dictionary:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P.UID_BASE
	var base := P.items().get_def(id)
	var d := base.duplicate() as ItemDef
	d.combat = base.combat.duplicate() as CombatProfile
	d.combat.base_stats = base.combat.base_stats.duplicate()
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rr := (r as AbilityRule).duplicate() as AbilityRule
		rr.effects = rr.effects.duplicate()
		if rr.cadence != null:
			rr.cadence = rr.cadence.duplicate() as Cadence
		rules.append(rr)
	d.combat.rules = rules
	change.call(d)
	var b := GridInventory.new(Vector2i(4, 6), 1, false)
	var inst := ItemInstance.create(d)
	b.place(inst, Vector2i(0, 0), 0)
	var sr: Array[AbilityRule] = [P.sun_rule()]
	if mode != P.MODE_BASE:
		sr.append(E.rule_for(inst.uid, -1.0, mode == P.MODE_DRY))
	var spec := BattleCompiler.compile_board(b, CombatantBaseline.with_hp(P.ME_HP), [] as Array[StatModifier], sr)
	var foe := P.foe_spec("s_even")
	ItemInstance._next_uid = saved
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var res := BattleSim.run(spec, foe, rng, secs)
	var hits: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == inst.uid:
			hits.append([e.time, e.get_int(&"raw"), e.get_bool(&"crit")])
	return {"lines": C.lines_of(res.log), "hits": hits, "uid": inst.uid}


static func run_refusal(t: TestCase) -> void:
	t.begin("P07-L2-02 · 拒绝原因：永昼、永夜、相位重合、日落停表、没有基础昼增量、没选或选的不在，本次关闭")
	var basic := C.basic()
	t.eq(basic, 15.0, "基础昼增量读真实日神核心（15%）")
	t.eq(C.refusal(_sun({}), basic), &"", "核心日夜：可以借")
	t.eq(C.refusal(null, basic), C.R_NO_SUN, "没有日夜")
	t.eq(C.refusal(_sun({"night_sec": 0.0}), basic), C.R_ALWAYS_DAY, "黑夜 0 秒：永昼")
	t.eq(C.refusal(_sun({"eternal_day": 100.0}), basic), C.R_ALWAYS_DAY, "永日不落")
	t.eq(C.refusal(_sun({"day_sec": 0.0}), basic), C.R_ALWAYS_NIGHT, "白昼 0 秒：永夜")
	t.eq(C.refusal(_sun({"eternal_night": 10.0}), basic), C.R_ALWAYS_NIGHT, "永夜难明")
	for k in ["eclipse_sun", "eclipse_moon"]:
		t.eq(C.refusal(_sun({k: true}), basic), C.R_OVERLAP, "%s：昼夜同时成立" % k)
	for k in ["dusk_sec", "dawn_sec"]:
		t.eq(C.refusal(_sun({k: 2.0}), basic), C.R_OVERLAP, "%s：尾巴同时算两边" % k)
	t.eq(C.refusal(_sun({"rest_heal": 2.0}), basic), C.R_CLOCK_STOP, "日落当息：武器入夜停表")
	t.eq(C.refusal(_sun({}), 0.0), C.R_NO_BASIC, "没有基础昼增量")
	t.eq(C.refusal(_sun({"day_damage": 10.0}), basic), C.R_NO_BASIC, "昼增量比基础还少")
	# in a fight: closed, the reason written, nothing else changes
	var base := P.run("s_even", "a", P.MODE_BASE, P.SEED, {"eclipse_sun": true})
	var shut := P.run("s_even", "a", P.MODE_CARRY, P.SEED, {"eclipse_sun": true})
	t.eq(String((shut["account"] as Dictionary)["closed"]), String(C.R_OVERLAP), "开战即关闭，写原因")
	t.eq(_acts(shut, C.A_GIVE).size(), 0, "关闭后不让出")
	t.eq(String(shut["sig"]), String(base["sig"]), "关闭的一战和原路一模一样")
	var gone := P.run("s_even", "a", P.MODE_CARRY, P.SEED, {}, 999)
	t.eq(String((gone["account"] as Dictionary)["closed"]), String(C.R_RECEIVER_GONE), "选的那件不在：关闭")
	var none := P.run("s_even", "a", P.MODE_CARRY, P.SEED, {}, 0)
	t.eq(String((none["account"] as Dictionary)["closed"]), String(C.R_NO_RECEIVER), "没选：关闭")
	t.eq(String(gone["sig"]), String(P.run("s_even", "a", P.MODE_BASE)["sig"]), "关闭时不扣走注定无效的增量")


static func run_ledger(t: TestCase) -> void:
	t.begin("P07-L2-02 · 账本（纯）：每个白昼第一下让出、最多一笔；只在紧随的黑夜由指定件取回；别的件放过；再入昼或战终作废")
	var led := C.ledger()
	var day0 := {"phase": 0, "day": true, "night": false, "uid": 1, "why": &""}
	t.eq(StringName(C.decide(led, day0, 2)["act"]), C.A_GIVE, "白昼第一下合格：让出")
	C.give(led, _fp(6.0), 1, _fp(2.0), 0)
	t.eq(StringName(C.decide(led, day0, 2)["act"]), &"", "同一白昼第二下：不再让")
	t.eq(StringName(C.decide(led, {"phase": 0, "day": true, "night": false, "uid": 1, "why": C.H_STOPPED}, 2)["act"]), &"", "让过之后被挡的也不记")
	var other := {"phase": 1, "day": false, "night": true, "uid": 1, "why": &""}
	t.eq(StringName(C.decide(led, other, 2)["act"]), C.A_PASS, "黑夜里别的件先打中：放过，不拦截")
	led["pass_phase"] = 1
	t.eq(StringName(C.decide(led, other, 2)["act"]), &"", "同一夜只记一次放过")
	t.eq(StringName(C.decide(led, {"phase": 1, "day": false, "night": true, "uid": 2, "why": C.H_REPEAT}, 2)["act"]), &"", "指定件同一下的后段：不取")
	t.eq(int(led["seen"]), 1, "指定件夜里出手记一次（取不取都记）")
	t.eq(StringName(C.decide(led, {"phase": 1, "day": false, "night": true, "uid": 2, "why": &""}, 2)["act"]), C.A_CASH, "指定件夜里第一下合格：取回")
	t.eq(C.cash(led), _fp(6.0), "取回的是同一笔差额")
	t.eq(int(led["held"]), 0, "取完清空")
	t.eq(StringName(C.decide(led, {"phase": 1, "day": false, "night": true, "uid": 2, "why": &""}, 2)["act"]), &"", "没有存的就没有可取的")
	# a missed night
	var led2 := C.ledger()
	C.give(led2, _fp(6.0), 1, _fp(2.0), 0)
	t.eq(C.advance(led2, 1), {}, "进入紧随的黑夜：还留着")
	var gone := C.advance(led2, 2)
	t.eq(StringName(gone.get("why", &"")), C.L_DAY_AGAIN, "再入白昼：作废")
	t.eq(int(gone["diff"]), _fp(6.0), "作废的是那一笔")
	t.eq(int(led2["held"]), 0, "作废后不留")
	t.eq(C.advance(led2, 4), {}, "没有存的不再作废")
	var led3 := C.ledger()
	C.give(led3, _fp(6.0), 1, _fp(2.0), 0)
	t.eq(StringName(C.decide(led3, {"phase": 3, "day": false, "night": true, "uid": 2, "why": &""}, 2)["act"]), &"", "隔一夜不能取（第二夜不是紧随的那一夜）")
	t.eq(StringName(C.drop(led3, C.L_FIGHT_END)["why"]), C.L_FIGHT_END, "战终作废")
	t.eq(C.drop(led3, C.L_FIGHT_END), {}, "作废后再结束不重复")
	t.eq(StringName(C.decide(C.ledger(), {"phase": 0, "day": true, "night": false, "uid": 1, "why": C.H_STOPPED}, 2)["act"]), C.A_SKIP, "白昼被挡的那下：写明没让")
	t.eq(StringName(C.decide(C.ledger(), {"phase": 0, "day": true, "night": false, "uid": 1, "why": C.H_NOT_AUTO}, 2)["act"]), &"", "连带出手不算，不写")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-02 · A1：日击 40、夜击 80、昼增量 15%：原样 46 / 80，借明 40 / 86；同防御下总伤害不变；白昼结束和夜里有防护")
	var c := P.compare("p_a1", "b")
	var keep: Dictionary = c["keep"]
	var carry: Dictionary = c["carry"]
	var g: Dictionary = _acts(carry, C.A_GIVE)[0]
	t.eq(int(g["t"]), _fp(2.0), "第 2 秒的日击（A）让出")
	t.eq([int(g["raw_before"]), int(g["raw_after"]), int(g["diff"])], [_fp(46.0), _fp(40.0), _fp(6.0)], "日击 46 → 40，差额 6")
	t.eq(int(P.hit_at(keep, _fp(2.0), "a")["raw"]), _fp(46.0), "原样那一下是 46")
	t.eq(int(P.hit_at(carry, _fp(2.0), "a")["raw"]), _fp(40.0), "借明那一下是 40")
	var k: Dictionary = _acts(carry, C.A_CASH)[0]
	t.eq([int(k["t"]), String(P.key_of(carry, int(k["uid"])))], [_fp(7.0), "b"], "夜里第 7 秒 B 的第一下取回")
	t.eq([int(k["raw_before"]), int(k["raw_after"])], [_fp(80.0), _fp(86.0)], "夜击 80 → 86")
	t.eq(int(P.hit_at(keep, _fp(7.0), "b")["raw"]), _fp(80.0), "原样夜击 80")
	t.eq(int(P.hit_at(carry, _fp(7.0), "b")["raw"]), _fp(86.0), "借明夜击 86")
	t.eq(int(carry["dealt"]), int(keep["dealt"]), "同防御下总伤害不变（如实不加码）")
	var acc: Dictionary = carry["account"]
	t.eq(int(acc["gain"]) + int(acc["loss"]), 0, "实收与少打相抵")
	t.check(bool(acc["discovered"]), "夜击因差额真的多打了：给发现事实")
	t.check(not bool((keep["account"] as Dictionary)["discovered"]), "只预览不给发现")
	t.eq(int((_acts(keep, C.A_GIVE)[0] as Dictionary)["raw_after"]), _fp(40.0), "预览写的是同一笔（会少成 40）")
	# a pick that hits later: the other weapon's first night hit does not take it
	var ca := P.compare("p_a1", "a")
	var pa: Array = _acts(ca["carry"], C.A_PASS)
	t.eq(pa.size() > 0 and int((pa[0] as Dictionary)["t"]) == _fp(7.0), true, "选 A：B 第 7 秒先打中，放过")
	t.eq(int(P.hit_at(ca["carry"], _fp(7.0), "b")["raw"]), _fp(80.0), "放过的那下照旧 80")
	var ka: Dictionary = _acts(ca["carry"], C.A_CASH)[0]
	t.eq([int(ka["t"]), int(ka["raw_before"]), int(ka["raw_after"])], [_fp(8.0), _fp(40.0), _fp(46.0)], "A 第 8 秒取回：40 → 46")
	# ends in the day: what was given is lost
	var sc := P.compare("p_short", "b")
	var lapse: Array = _acts(sc["carry"], C.A_LAPSE)
	t.eq(lapse.size(), 1, "白昼就结束：作废一笔")
	t.eq(String((lapse[0] as Dictionary)["why"]), String(C.L_FIGHT_END), "原因：战斗结束")
	t.eq(int((sc["carry"]["account"] as Dictionary)["cashed"]), 0, "没有夜晚可取")
	t.check(int(sc["carry"]["dead_at"]) > int(sc["keep"]["dead_at"]), "少了那几点，倒下得更晚（%.1f → %.1f 秒）" % [
		StatMath.to_float(int(sc["keep"]["dead_at"])), StatMath.to_float(int(sc["carry"]["dead_at"]))])
	t.check(int(sc["carry"]["dead_at"]) < _fp(6.0), "两边都在白昼结束")
	# protection at night: the cash lands on nothing
	var gc := P.compare("s_guard", "a")
	var landed: Array = _acts(gc["carry"], C.A_LANDED)
	var cash_effect := 0
	for l in landed:
		if String((l as Dictionary)["of"]) == String(C.A_CASH):
			cash_effect += int((l as Dictionary)["change"])
	t.eq(cash_effect, 0, "夜里格挡更高：取回的全被挡下，零效果")
	t.check(not bool((gc["carry"]["account"] as Dictionary)["discovered"]), "零效果不给发现")
	t.eq(int(gc["carry"]["dealt"]) - int(gc["keep"]["dealt"]), int((gc["carry"]["account"] as Dictionary)["loss"]), "白天少打的就是净损失")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-L2-02 · A2：其他件先中、连续两夜、多段、暴击、零效果、换件、耗尽、重合、临界帧；出手、随机、黑夜急速不变")
	# strikes, random draws, haste: every sample, every pick
	for scene in P.SCENES:
		for recv in P.keys_of(scene):
			var c := P.compare(scene, recv)
			var ch: Dictionary = c["checks"]
			t.check(bool(ch["same_as_base"]), "%s/%s：只预览的一战和原路逐条相同" % [scene, recv])
			t.check(bool(ch["fires_same"]), "%s/%s：出手时刻一样（黑夜急速未变）%s" % [scene, recv, str(ch["fires"])])
			t.check(bool(ch["rolls_same"]), "%s/%s：随机消耗一样 %s" % [scene, recv, str(ch["rolls"])])
			var acc: Dictionary = c["carry"]["account"]
			t.check(int(acc["cashed"]) + int(acc["lapsed"]) == int(acc["given"]), "%s/%s：让出的要么取回要么作废" % [scene, recv])
			t.check(bool(acc["sure"]), "%s/%s：目标变化可核对" % [scene, recv])
			if int(c["carry"]["dead_at"]) < 0 and int(c["keep"]["dead_at"]) < 0:
				t.eq(int(c["carry"]["dealt"]) - int(c["keep"]["dealt"]), int(acc["gain"]) + int(acc["loss"]), "%s/%s：实收 + 少打 = 两战总伤害之差" % [scene, recv])
			for g in _acts(c["carry"], C.A_GIVE):
				var key := P.key_of(c["carry"], int((g as Dictionary)["uid"]))
				t.eq(int(P.hit_at(c["keep"], int(g["t"]), key)["raw"]), int(g["raw_before"]), "%s/%s：让出那下原本的数" % [scene, recv])
				t.eq(int(P.hit_at(c["carry"], int(g["t"]), key)["raw"]), int(g["raw_after"]), "%s/%s：让出那下实际的数" % [scene, recv])
			for k in _acts(c["carry"], C.A_CASH):
				t.eq(P.key_of(c["carry"], int((k as Dictionary)["uid"])), recv, "%s/%s：只有指定件取回" % [scene, recv])
				t.eq(int(P.hit_at(c["carry"], int(k["t"]), recv)["raw"]), int(k["raw_before"]) + int(k["diff"]), "%s/%s：取回加在原始值上" % [scene, recv])
	# two nights: each night takes its own day's; a missed night is not made up later
	var two := P.run("p_a1", "a", P.MODE_CARRY)
	var cashes := _acts(two, C.A_CASH)
	t.eq(cashes.size(), 2, "两个昼夜：两笔各取各的")
	t.eq([int(cashes[0]["from_t"]), int(cashes[1]["from_t"])], [_fp(2.0), int(_acts(two, C.A_GIVE)[1]["t"])], "第二夜取的是第二个白昼的那笔")
	t.eq(int(cashes[1]["diff"]), _fp(12.0), "第二个白昼先出手的是 B：让出 92 → 80 的 12（基础昼增量的那份）")
	var dr := P.compare("s_drained", "a")
	var lp: Array = _acts(dr["carry"], C.A_LAPSE)
	t.eq(lp.size(), 1, "耗尽：作废一笔")
	t.eq([String(lp[0]["why"]), int(lp[0]["at"]), int(lp[0]["seen"])], [String(C.L_DAY_AGAIN), _fp(12.0), 0], "第 12 秒再入白昼作废；夜里它一次也没出手")
	var night_fires := 0
	for f in dr["carry"]["fires"]:
		if int(f[0]) >= _fp(6.0) and int(f[0]) < _fp(12.0):
			night_fires += 1
	t.eq(night_fires, 0, "耐力耗尽：夜里没有出手")
	t.eq(_acts(dr["carry"], C.A_GIVE).size(), 1, "作废的那笔不再补，第二个白昼也没再让（它一直没出手）")
	# multi-hit: only a strike's first part
	var twice := func(d: ItemDef) -> void:
		var r := d.combat.rules[0]
		r.effects.append(r.effects[0])
	var multi := _custom(P.WEAPON_A, twice)
	var day_hits: Array = []
	for h in multi["hits"]:
		if int(h[0]) == _fp(2.6):
			day_hits.append(int(h[1]))
	t.eq(day_hits, [_fp(41.0), _fp(47.15)], "多段：只有第一段让出（41），第二段照旧 47.15")
	var mc: Array = _acts(multi, C.A_CASH)
	t.eq(mc.size(), 1, "多段：夜里只取一次")
	var night_hits: Array = []
	for h in multi["hits"]:
		if not mc.is_empty() and int(h[0]) == int(mc[0]["t"]):
			night_hits.append(int(h[1]))
	t.eq(night_hits, [_fp(47.15), _fp(41.0)], "多段：夜里只加在第一段")
	# crit: the day's share is worth what the crit made it; at night it is added after the crit
	var always := func(d: ItemDef) -> void:
		d.combat.base_stats["crit_chance"] = 1.0
	var crit := _custom(P.WEAPON_A, always)
	var cm := BattleStats.default_base(BattleStats.CRIT_DAMAGE)
	var cgs := _acts(crit, C.A_GIVE)
	var ccs := _acts(crit, C.A_CASH)
	t.check(cgs.size() > 0 and ccs.size() > 0, "必暴的武器照样让出、取回")
	if cgs.size() > 0 and ccs.size() > 0:
		var cg: Dictionary = cgs[0]
		t.check(bool(cg["crit"]), "日击暴击")
		t.eq(int(cg["diff"]), StatMath.mul(_fp(6.15), cm), "让出的是这一下暴击后的那份（6.15 × 暴伤），不另掷")
		var cc: Dictionary = ccs[0]
		t.check(bool(cc["crit"]), "夜击也暴击")
		t.eq(int(cc["raw_after"]), StatMath.mul(_fp(41.0), cm) + int(cg["diff"]), "夜里加在暴击之后，不再乘一次")
	# a card raising the day increment: only the basic share moves
	var noon := P.run("s_even", "a", P.MODE_CARRY, P.SEED, {"day_damage": 25.0})
	var ngs := _acts(noon, C.A_GIVE)
	t.eq([int(ngs[0]["raw_before"]), int(ngs[0]["diff"])] if not ngs.is_empty() else [], [_fp(51.25), _fp(6.15)], "正午加到 25%：日击 51.25，只让出基础 15% 的 6.15")
	# a boundary frame: a strike exactly at sunset belongs to the phase its numbers came from
	var at_sunset := func(d: ItemDef) -> void:
		(d.combat.rules[0].cadence as CooldownCadence).seconds = 6.0
	var edge := _custom(P.WEAPON_A, at_sunset, P.MODE_CARRY, 13.0)
	var eh: Array = edge["hits"]
	t.eq(int(eh[0][0]) if not eh.is_empty() else -1, _fp(6.0), "第一下正好落在第 6 秒")
	var gave_at_edge := _acts(edge, C.A_GIVE).size() > 0 and int(_acts(edge, C.A_GIVE)[0]["t"]) == _fp(6.0)
	var base_edge := _custom(P.WEAPON_A, at_sunset, P.MODE_BASE, 13.0)
	var had_share := int(base_edge["hits"][0][1]) == _fp(47.15)
	t.eq(gave_at_edge, had_share, "临界帧：带着昼增量的才让（这一下原值 %.1f）" % StatMath.to_float(int(base_edge["hits"][0][1])))
	t.check(not gave_at_edge or int(eh[0][1]) == _fp(41.0), "临界帧让出时少成 41")


static func run_hit_why(t: TestCase) -> void:
	t.begin("P07-L2-02 · 哪一下算：己方武器自己按冷却打出的第一段直击；连带、附魔、额外、被调用、后段、真实、被挡、非武器都不算")
	var mine := P.me("s_even", "a", P.MODE_BASE)
	var me_rt := CombatantRuntime.from_spec(mine["spec"] as CombatantSpec, 0)
	var foe_rt := CombatantRuntime.from_spec(P.foe_spec("s_even"), 1)
	var bc := BattleContext.create(me_rt, foe_rt, RandomNumberGenerator.new())
	var uid := int((mine["uids"] as Dictionary)["a"])
	var fire := func(kind: StringName) -> void:
		bc.event_meta[bc.event_seq] = {"parent": -1, "root": bc.event_seq, "name": String(BattleEvent.ITEM_FIRED), "kind": String(kind), "uid": uid, "side": 0}
		bc.event_seq += 2
	var pk := func(route: int = DamagePacket.Route.ATTACK, from_uid: int = uid) -> DamagePacket:
		return DamagePacket.create(DamageTypes.PHYSICAL, _fp(10.0), foe_rt, 0, from_uid, route)
	var seen := {}
	fire.call(RuleEngine.KIND_AUTO)
	t.eq(C.hit_why(bc, me_rt, pk.call(), seen), &"", "自己按冷却出手的第一段：算")
	t.eq(C.hit_why(bc, me_rt, pk.call(), seen), C.H_REPEAT, "同一下的后段（附魔追加、第二段）：不算")
	fire.call(RuleEngine.KIND_AUTO)
	t.eq(C.hit_why(bc, me_rt, pk.call(), seen), &"", "下一次出手又算")
	for kind in [RuleEngine.KIND_CHAIN, RuleEngine.KIND_EXTRA, RuleEngine.KIND_CALL, RuleEngine.KIND_ENCHANT]:
		fire.call(kind)
		t.eq(C.hit_why(bc, me_rt, pk.call(), {}), C.H_NOT_AUTO, "%s 出手：不算" % kind)
	fire.call(RuleEngine.KIND_AUTO)
	t.eq(C.hit_why(bc, me_rt, pk.call(DamagePacket.Route.DOT), {}), C.H_NOT_ATTACK, "持续伤害：不算")
	t.eq(C.hit_why(bc, me_rt, pk.call(DamagePacket.Route.ATTACK, 0), {}), C.H_NO_ITEM, "没有来源道具：不算")
	t.eq(C.hit_why(bc, me_rt, pk.call(DamagePacket.Route.ATTACK, 12345), {}), C.H_NOT_WEAPON, "不是武器：不算")
	var pure: DamagePacket = pk.call()
	pure.pure = true
	t.eq(C.hit_why(bc, me_rt, pure, {}), C.H_PURE, "真实伤害：不算")
	var stopped: DamagePacket = pk.call()
	stopped.cancelled = true
	t.eq(C.hit_why(bc, me_rt, stopped, {}), C.H_STOPPED, "被取消的：不算")
	var zero: DamagePacket = pk.call()
	zero.raw = 0
	t.eq(C.hit_why(bc, me_rt, zero, {}), C.H_ZERO, "零伤害：不算")
	t.eq(C.receiver_why(me_rt, uid), &"", "选的武器在、会自己出手：可以")
	t.eq(C.receiver_why(me_rt, 0), C.R_NO_RECEIVER, "没选")
	t.eq(C.receiver_why(me_rt, 12345), C.R_RECEIVER_GONE, "选的不在")


static func run_effect_numbers(t: TestCase) -> void:
	t.begin("P07-L2-02 · 目标实际变化：按记下的减伤、格挡、护甲余量反推有无差额两种结果")
	var rec := {"raw": _fp(86.0), "percent": 0, "flat": 0, "cut": 0, "taken": 0, "post": [StatMath.ONE, 0.0, StatMath.ONE], "final": _fp(86.0),
		"cancelled": false, "inverted": false, "odd": false, "room": _fp(1000.0)}
	t.eq(C.effect_of(rec, _fp(6.0))["effect"], _fp(6.0), "无防护：多 6")
	var blocked := rec.duplicate()
	blocked["cut"] = _fp(84.0)
	blocked["taken"] = _fp(84.0)
	blocked["final"] = _fp(2.0)
	t.eq(C.effect_of(blocked, _fp(6.0))["effect"], _fp(2.0), "格挡 84：80 被挡光，86 剩 2")
	var stopped := rec.duplicate()
	stopped["cut"] = _fp(90.0)
	stopped["taken"] = _fp(86.0)
	stopped["final"] = 0
	var se := C.effect_of(stopped, _fp(6.0))
	t.eq([se["effect"], se["sure"]], [0, true], "格挡 90：两种都挡光，零效果，可核对")
	var room := rec.duplicate()
	room["room"] = _fp(83.0)
	t.eq(C.effect_of(room, _fp(6.0))["effect"], _fp(3.0), "目标只剩 83：多出的超出部分不算")
	var half := rec.duplicate()
	half["percent"] = -StatMath.from_percent(50)
	half["final"] = _fp(43.0)
	t.eq(C.effect_of(half, _fp(6.0))["effect"], _fp(3.0), "减伤一半：多 3")
	var day := rec.duplicate()
	day["raw"] = _fp(40.0)
	day["final"] = _fp(40.0)
	t.eq(C.effect_of(day, -_fp(6.0))["effect"], -_fp(6.0), "白昼让出：少 6")
	t.eq(C.effect_of(day, _fp(6.0), false)["effect"], _fp(6.0), "只预览：按没改的那下推算")
	var wrong := rec.duplicate()
	wrong["final"] = _fp(70.0)
	t.check(not bool(C.effect_of(wrong, _fp(6.0))["sure"]), "对不上的（另有乘区）：标成计算预览")


## s_even's foe with a damage immunity on its own (a real [OnBeforeDamage] + [ModifyDamage] cancel rule, runs after the
## trial in the same dispatch): [param uses] > 0 = only the first that many hits, else every [param cool] seconds
static func _immune_foe(uses: int, cool: float) -> CombatantSpec:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P.UID_BASE
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	var r := AbilityRule.new()
	r.trigger = trig
	if uses > 0:
		r.cadence = Always.new()
		var u := UsesCost.new()
		u.max_uses = uses
		var costs: Array[Cost] = [u]
		r.costs = costs
	else:
		var cd := CooldownCadence.new()
		cd.seconds = cool
		r.cadence = cd
	var m := ModifyDamage.new()
	m.cancel = true
	var fx: Array[CombatEffect] = [m]
	r.effects = fx
	var rules: Array[AbilityRule] = [r]
	var spec := BattleCompiler.compile_board(GridInventory.new(Vector2i(4, 4), 1, false), CombatantBaseline.with_hp(5000.0), [] as Array[StatModifier], rules)
	ItemInstance._next_uid = saved
	return spec


## s_even (one weapon, receiver a) against [method _immune_foe]: {lines, account, hits [[t, raw, amount, cancelled]], dealt}
static func _vs_immune(uses: int, cool: float, mode: String) -> Dictionary:
	var mine := P.me("s_even", "a", mode)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var res := BattleSim.run(mine["spec"] as CombatantSpec, _immune_foe(uses, cool), rng, P.SECONDS)
	var hits: Array = []
	var dealt := 0
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			hits.append([e.time, e.get_int(&"raw"), e.get_int(&"amount"), e.get_bool(&"cancelled")])
			dealt += e.get_int(&"amount") + e.get_int(&"absorbed")
	var lines := C.lines_of(res.log)
	return {"lines": lines, "account": C.account(lines), "hits": hits, "dealt": dealt}


static func run_undo(t: TestCase) -> void:
	t.begin("P07-L2-02 · 取消：让出或取回那一下在借明之后才被对手的免疫取消，就撤回这一步：让出的回到白昼下一下再让，取回的留到这一夜指定件下一下再取；对目标的账照实")
	# the day's first hit is cancelled: the give is taken back, the next day hit gives
	var base := _vs_immune(1, 0.0, P.MODE_BASE)
	var day := _vs_immune(1, 0.0, P.MODE_CARRY)
	var acts: Array = (day["lines"] as Array).map(func(l) -> String: return "%s@%s" % [String(l["act"]), str(StatMath.to_float(int(l["t"])))])
	t.check(acts.slice(0, 5) == ["open@0.0", "give@2.6", "undo@2.6", "give@5.2", "landed@5.2"], "白昼第一下被取消：撤回，第二下再让 %s" % str(acts.slice(0, 5)))
	var undo: Array = _acts(day, C.A_UNDO)
	t.eq([undo.size(), String(undo[0]["of"]) if not undo.is_empty() else "", int(undo[0]["diff"]) if not undo.is_empty() else 0], [1, String(C.A_GIVE), _fp(6.15)], "撤回的是那一笔让出")
	var acc: Dictionary = day["account"]
	t.eq(int(acc["given"]), int(acc["cashed"]) + int(acc["lapsed"]), "撤回后：让出的要么取回要么作废")
	t.eq(int(day["dealt"]) - int(base["dealt"]), int(acc["gain"]) + int(acc["loss"]), "实收 + 少打 = 两战总伤害之差")
	t.eq((day["hits"] as Array).map(func(h) -> Array: return [h[0], h[3]]), (base["hits"] as Array).map(func(h) -> Array: return [h[0], h[3]]), "出手时刻和被取消的那几下与原路一样")
	# the night take is cancelled: kept for the receiver's next hit that same night
	var base2 := _vs_immune(0, 5.0, P.MODE_BASE)
	var night := _vs_immune(0, 5.0, P.MODE_CARRY)
	var cashes: Array = _acts(night, C.A_CASH)
	var undos: Array = _acts(night, C.A_UNDO)
	t.check(undos.size() >= 1 and String(undos[0]["of"]) == String(C.A_CASH) and int(undos[0]["t"]) == _fp(7.8), "第 7.8 秒夜里取回那下被取消：撤回")
	t.check(cashes.size() >= 2 and int(cashes[0]["t"]) == _fp(7.8) and int(cashes[1]["t"]) > _fp(7.8) and int(cashes[1]["t"]) < _fp(12.0)
		and int(cashes[1]["from_t"]) == _fp(2.6), "留到同一夜指定件下一下再取，取的还是第 2.6 秒那笔")
	var landed_cash := (night["lines"] as Array).filter(func(l) -> bool: return String(l["act"]) == String(C.A_LANDED) and String(l["of"]) == String(C.A_CASH))
	t.check(not landed_cash.is_empty() and int(landed_cash[0]["change"]) == _fp(6.15) and int(landed_cash[0]["t"]) == int(cashes[1]["t"] if cashes.size() >= 2 else -1),
		"被取消的那下不记对目标的影响，再取的那下多打 6.15")
	var acc2: Dictionary = night["account"]
	t.eq(int(acc2["given"]), int(acc2["cashed"]) + int(acc2["lapsed"]), "撤回取回后：账照样对得上")
	t.eq(int(night["dealt"]) - int(base2["dealt"]), int(acc2["gain"]) + int(acc2["loss"]), "实收 + 少打 = 两战总伤害之差")
	t.check(bool(acc2["discovered"]), "再取的那下真的多打：算发现")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-02 · 隔离：演练跑完，物品编号计数器、全局随机流、user:// 都不变；同一场打两次一样")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(4242)
	var r0 := randi()
	seed(4242)
	for scene in P.SCENES:
		for recv in P.keys_of(scene):
			P.compare(scene, recv)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
	var a := P.run("p_even", "b", P.MODE_CARRY)
	var b := P.run("p_even", "b", P.MODE_CARRY)
	t.eq(JSON.stringify(a), JSON.stringify(b), "同一场打两次一样（可重放）")
	t.eq(int(P.weapon_def("p_even", "a").combat.base_stats["damage"]), 41, "借样不改真实物品的数")
	t.eq(int(P.weapon_def("p_a1", "a").combat.base_stats["damage"]), 40, "借样 A 是 40")
	t.eq(int(P.items().get_def(P.WEAPON_A).combat.base_stats["damage"]), 41, "借样后真实定义照旧 41")
