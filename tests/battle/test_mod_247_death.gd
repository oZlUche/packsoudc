## MOD-247 致死伤害、坚持期与治疗救回（[Mod247Config] [Mod247Death] [Mod247Run]）：原 BattleSim.run_context 打真实时序，
## 只读日志区分归零、进入坚持期、真正倒下；无坚持、期内再次归零、到期前救回、到期同刻规则治疗（来不及）与同刻自然回复（算得上）、
## 持续零血、救回后再归零（只用一次）、未触发、期限前结束；DIED 与结局一致；关明细与回放读回对照。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")


static func _heal(amount: float) -> ChangeResource:
	var e := ChangeResource.new()
	e.target = CombatEffect.Target.SELF
	e.resource_key = BattleStats.RES_HP
	e.amount = amount
	return e


static func _every(cd: float, effects: Array) -> AbilityRule:
	return H._rule(OnSchedule.new(), H._cooldown(cd), effects)


static func _opener(amount: float) -> AbilityRule:
	return H._rule(OnBattleStart.new(), Always.new(), [H._damage(amount)])


## 打一场：hero（0 方，10 血）带 undying 秒与 hero_rules；foe（1 方，1000 血）带 foe_rules
static func _fight(undying: float, hero_rules: Array, foe_rules: Array, sec: float = 4.0, regen: float = 0.0) -> Dictionary:
	var hero := H._spec(10.0, [H._compiled(1, "hero", {}, hero_rules)])
	hero.undying_sec = undying
	if regen > 0.0:
		hero.baseline = StatSet.new()
		hero.baseline.set_base(BattleStats.REGEN_HP, StatMath.from_float(regen))
	var foe := H._spec(1000.0, [H._compiled(2, "foe", {}, foe_rules)])
	var ctx := H._battle(hero, foe, 3)
	ctx.overtime = OvertimeRules.or_default(null)
	var res := BattleSim.run_context(ctx, sec)
	var read := Mod247Run.read(res.log)
	return {"ctx": ctx, "result": res, "read": read, "hero": (read["sides"] as Array)[0], "secs": [StatMath.from_float(undying), 0]}


static func _s(v: float) -> int:
	return StatMath.from_float(v)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-247 · 开关：缺省开，关 / 非布尔只停明细（返回原因），存读")
	t.eq(Mod247Config.from({}).why(), "", "缺省开")
	t.eq(Mod247Run.read([], Mod247Config.from({"death.detail": false})), {"why": "off"}, "关")
	t.eq(Mod247Run.read([], Mod247Config.from({"death.detail": 0})), {"why": "invalid"}, "非布尔")
	t.eq(Mod247Run.restore(Mod247Run.save(Mod247Config.from({"death.detail": false}))).why(), "off", "存读")
	t.eq(Mod247Run.restore({}).why(), "", "旧档：开")


static func run_plain_and_hold(t: TestCase) -> void:
	t.begin("MOD-247 · 无坚持：归零当场倒下；有坚持、持续零血：0 秒进坚持、2 秒到期那刻倒下；DIED 各一次、与结局一致")
	var f := _fight(0.0, [], [_opener(50.0)])
	var h: Dictionary = f["hero"]
	t.eq([String(h["outcome"]), h["undying"], (h["died"] as Array).size(), int(h["died"][0]["at"])], ["died_plain", null, 1, 0], "无坚持：0 秒倒下，没有期限")
	t.eq(int(f["result"].winner), 1, "对手赢")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")
	f = _fight(2.0, [], [_opener(50.0)])
	h = f["hero"]
	t.eq([int(h["undying"]["at"]), int(h["undying"]["until"]), int(h["undying"]["count"])], [0, _s(2.0), 1], "0 秒归零进坚持，到 2 秒，只一次")
	t.eq([String(h["outcome"]), (h["died"] as Array).size(), int(h["died"][0]["at"])], ["died_after_undying", 1, _s(2.0)], "持续零血：到期那刻倒下")
	t.eq(h["verdict"], {"at": _s(2.0), "kind": "died"}, "判定：2 秒、倒下")
	t.eq(int(f["result"].winner), 1, "对手赢")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")


static func run_rescue(t: TestCase) -> void:
	t.begin("MOD-247 · 到期前救回：1.5 秒回 5 → 2 秒判活；2.5 秒再归零 → 坚持已用过，当场倒下（只用一次）")
	var f := _fight(2.0, [_every(1.5, [_heal(5.0)])], [_opener(50.0), _every(2.5, [H._damage(12.0)])])
	var h: Dictionary = f["hero"]
	t.eq((h["heals_in_window"] as Array).map(func(x: Dictionary) -> Array: return [int(x["at"]), int(x["delta"]), bool(x["counted"])]), [[_s(1.5), _s(5.0), true]], "期内回复一次，算上")
	t.eq(h["verdict"], {"at": _s(2.0), "kind": "rescued"}, "判定：2 秒、救回")
	t.eq([String(h["outcome"]), int(h["died"][0]["at"]), int(h["undying"]["count"])], ["rescued_then_died", _s(2.5), 1], "再归零当场倒下，坚持只一次")
	t.eq(h["zeros"], [0, _s(2.5)], "两次归零")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-247 · 到期同刻：规则治疗在判定之后（来不及，倒下）；自然回复先补（算上，救回）")
	var f := _fight(2.0, [_every(2.0, [_heal(5.0)])], [_opener(50.0)])
	var h: Dictionary = f["hero"]
	t.eq([String(h["outcome"]), int(h["died"][0]["at"])], ["died_after_undying", _s(2.0)], "规则治疗同刻：倒下")
	var late: Array = (h["heals_in_window"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["at_deadline"]))
	t.eq(late, [], "同刻那笔治疗：到期先判倒下，倒下的一方这一刻不再出手 → 没有回血")
	t.eq(int(h["hp_end"]), 0, "停在 0 血")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")
	f = _fight(2.0, [], [_opener(50.0)], 3.0, 3.0)
	h = f["hero"]
	t.eq([String(h["outcome"]), (h["died"] as Array).size()], ["rescued", 0], "每秒回 3：到期同刻先补回复 → 救回")
	var regen: Array = (h["heals_in_window"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["at_deadline"]))
	t.check(not regen.is_empty() and String(regen[0]["reason"]) == "regen" and bool(regen[0]["counted"]), "到期那刻的自然回复算上（%s）" % [regen])
	t.eq(int(f["result"].winner), -1, "两边都活：打满")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")


static func run_rezero(t: TestCase) -> void:
	t.begin("MOD-247 · 期内再次归零：1 秒回 5、1.5 秒挨 12 → 再归零不倒、不发 DIED；2 秒回 5 → 2.5 秒到期救回")
	var f := _fight(2.5, [_every(1.0, [_heal(5.0)])], [_opener(50.0), _every(1.5, [H._damage(12.0)])], 2.8)
	var h: Dictionary = f["hero"]
	t.eq(h["rezero_in_window"], [_s(1.5)], "1.5 秒期内再归零")
	t.eq((h["died"] as Array).size(), 0, "没发 DIED")
	t.eq(h["verdict"], {"at": _s(2.5), "kind": "rescued"}, "2.5 秒判活")
	t.eq(String(h["outcome"]), "rescued", "救回")
	t.eq(int(h["hits_in_window"]), 1, "期内挨打照记（1.5 秒那下；0 秒那下是进坚持前）")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")


static func run_untriggered_pending(t: TestCase) -> void:
	t.begin("MOD-247 · 未触发不补造期限；期限前结束记 pending；对手方从未归零")
	var f := _fight(2.0, [], [_every(1.0, [H._damage(1.0)])], 3.0)
	var h: Dictionary = f["hero"]
	t.eq([String(h["outcome"]), h["undying"], h["verdict"]], ["no_zero", null, null], "有坚持但没归零：没有期限")
	t.eq(String((f["read"]["sides"] as Array)[1]["outcome"]), "no_zero", "对手没归零")
	f = _fight(5.0, [], [_opener(50.0)], 2.0)
	h = f["hero"]
	t.eq([String(h["outcome"]), int(h["undying"]["until"]), (h["died"] as Array).size()], ["pending", _s(5.0), 0], "2 秒就结束：坚持期还没到")
	t.eq(Mod247Death.check(f["read"], f["secs"]), [], "对账无差")
	var fake := {"sides": [{"side": 0, "zeros": [], "undying": {"at": 0, "until": 10, "count": 2}, "died": [{"at": 1}, {"at": 2}], "outcome": "x"},
		{"side": 1, "zeros": [], "undying": null, "died": [], "outcome": "no_zero"}], "winner": 0}
	t.eq(Mod247Death.check(fake, [5, 0]).size(), 5, "反例：两次坚持、无归零、期限不对、两次 DIED、结局不符 → 5 条")


static func run_off_replay(t: TestCase) -> void:
	t.begin("MOD-247 · 关明细：战斗本身不变（两次打日志逐条相同，读不改日志）；回放读回（JSON 往返）结果相同")
	var a := _fight(2.0, [_every(1.5, [_heal(5.0)])], [_opener(50.0), _every(2.5, [H._damage(12.0)])])
	var b := _fight(2.0, [_every(1.5, [_heal(5.0)])], [_opener(50.0), _every(2.5, [H._damage(12.0)])])
	var sig := func(evs: Array) -> String:
		return JSON.stringify(evs.map(func(e: BattleEvent) -> Array: return [String(e.name), e.time, e.side, e.payload]))
	t.eq(sig.call(a["result"].log), sig.call(b["result"].log), "同一场两次：日志相同（读不影响战斗）")
	var off := Mod247Run.read(a["result"].log, Mod247Config.from({"death.detail": false}))
	t.eq(off, {"why": "off"}, "关：不出明细")
	var dicts: Array = JSON.parse_string(JSON.stringify((a["result"].log as Array).map(func(e: BattleEvent) -> Dictionary:
		return {"name": String(e.name), "time": e.time, "side": e.side, "payload": e.payload})))
	t.eq(JSON.stringify(Mod247Death.read(dicts)), JSON.stringify(Mod247Death.read(a["result"].log)), "回放读回：明细相同")
