extends RefCounted
## MOD-139：主动技能发动 / 代扣与开战标记（通用替身 + 已定稿的安德烈乌斯「偷袭」；失败不扣、代扣不二次发动、步进与休息、
## 关主动后已有标记自动兑现一次、读档后连续两场、战中拒新操作、固有被动与腰带独立）。

const SK := preload("res://tests/run/test_character_skills.gd")


## 通用替身：数自己被发动了几次；fail 时拒绝
class Probe extends RunSkill:
	var hits := 0
	var fail := false

	func is_active() -> bool:
		return true

	func activate(_run: RunState) -> String:
		hits += 1
		return "nope" if fail else ""


static func _probe_char(c: TestSupport.Content) -> CharacterDef:
	var ch := SK._character(c, &"marcus").duplicate(true) as CharacterDef
	var p := Probe.new()
	p.id = &"probe"
	p.display_name = "probe"
	p.uses = 2
	p.cooldown_steps = 2
	var a := AssaultSkill.new()
	a.id = &"assault"
	a.display_name = "assault"
	a.uses = 3
	var e := EvadeSkill.new()
	e.id = &"evade"
	e.display_name = "evade"
	e.uses = 2
	ch.skills = [p, a, e] as Array[RunSkill]
	return ch


static func _fight(s: RunState) -> int:
	var node := SK._battle_node(s)
	s.events.fight_content(node, &"battle", node.content)
	return (s.events.last_battle["enemy"] as CombatantSpec).max_hp


static func _plain_hp(s: RunState, c: TestSupport.Content) -> int:
	var node := SK._battle_node(s)
	return EnemyKit.spec_of(node.content, c.enemies, s.pool, c.items).max_hp


static func run_activate(t: TestCase) -> void:
	t.begin("MOD-139 · 发动：预览不动账，发动一次记账，同号回放不二次发动")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	t.not_null(s, "开局")
	if s == null:
		return
	var p := s.skills.skill(&"probe") as Probe
	var m := Mod139Run.attach(s)
	var lk := m.look(&"probe")
	t.eq(String(lk["why"]), "", "能用")
	t.eq(int(lk["uses_after"]), 1, "用后次数")
	t.eq(int(lk["cooldown_after"]), 2, "用后冷却")
	t.eq(p.hits, 0, "预览不发动")
	t.eq(s.skills.uses_of(&"probe"), 2, "预览不扣")
	var res := m.charge("a1", lk["ticket"])
	t.check(bool(res["ok"]), "发动：%s" % str(res))
	t.eq(p.hits, 1, "发动一次")
	t.eq(s.skills.uses_of(&"probe"), 1, "次数少一")
	t.eq(s.skills.cooldown_of(&"probe"), 2, "冷却开始")
	var again := m.charge("a1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "同号回放")
	t.eq(p.hits, 1, "不二次发动")
	t.eq(s.skills.uses_of(&"probe"), 1, "不二次扣")
	t.eq(String(m.charge("a2", lk["ticket"])["why"]), Mod139Charge.WHY_STALE, "新号拿旧凭据 = stale")
	t.eq(String(m.look(&"probe")["why"]), Mod139Charge.WHY_COOLDOWN, "冷却中")
	s.dispose()


static func run_fail_no_charge(t: TestCase) -> void:
	t.begin("MOD-139 · 失败不扣：技能自己拒绝 / 次数用完 / 未知 / 被动，次数与冷却原样")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	if s == null:
		t.check(false, "开局")
		return
	var p := s.skills.skill(&"probe") as Probe
	p.fail = true
	var m := Mod139Run.attach(s)
	var res := m.charge("f1", m.look(&"probe")["ticket"])
	t.eq(String(res["why"]), Mod139Charge.WHY_ACTIVATE, "技能自己拒绝")
	t.eq(s.skills.uses_of(&"probe"), 2, "不扣次数")
	t.eq(s.skills.cooldown_of(&"probe"), 0, "不开冷却")
	t.check(not m.book.has("f1"), "失败不记账")
	p.fail = false
	s.skills.uses_left["probe"] = 0
	t.eq(String(m.look(&"probe")["why"]), Mod139Charge.WHY_NO_USES, "次数用完")
	t.eq(String(m.charge("f2", m.look(&"probe")["ticket"])["why"]), Mod139Charge.WHY_NO_USES, "用完拒绝")
	t.eq(String(m.look(&"zz_none")["why"]), Mod139Charge.WHY_UNKNOWN, "未知技能")
	var an := SK._start(c, SK._character(c, &"andreus"))
	if an != null:
		t.eq(String(Mod139Charge.look(an, &"ransom")["why"]), Mod139Charge.WHY_PASSIVE, "定稿样例：求饶是被动")
		an.dispose()
	s.dispose()


static func run_consume(t: TestCase) -> void:
	t.begin("MOD-139 · 代扣：别处已做完那件事，只记账不发动（躲避步数不动）")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	if s == null:
		t.check(false, "开局")
		return
	var p := s.skills.skill(&"probe") as Probe
	var m := Mod139Run.attach(s)
	var lk := m.look(&"probe", Mod139Charge.MODE_CONSUME)
	var res := m.charge("c1", lk["ticket"])
	t.check(bool(res["ok"]), "代扣：%s" % str(res))
	t.eq(p.hits, 0, "代扣不发动")
	t.eq(s.skills.uses_of(&"probe"), 1, "次数少一")
	var ev := m.charge("c2", m.look(&"evade", Mod139Charge.MODE_CONSUME)["ticket"])
	t.check(bool(ev["ok"]), "躲避代扣")
	t.eq(s.skills.evade_left, 0, "躲避没生效（不二次发动）")
	var ev2 := m.charge("c3", m.look(&"evade")["ticket"])
	t.check(bool(ev2["ok"]) and s.skills.evade_left > 0, "躲避实际发动才生效")
	t.eq(String(m.look(&"probe", "zz")["why"]), Mod139Charge.WHY_BAD, "模式不对")
	s.dispose()


static func run_step_rest(t: TestCase) -> void:
	t.begin("MOD-139 · 步进与休息：冷却按步减（旧凭据 stale），休息点补次（定稿样例偷袭）")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	if s == null:
		t.check(false, "开局")
		return
	var m := Mod139Run.attach(s)
	m.charge("s1", m.look(&"probe")["ticket"])
	var lk := m.look(&"probe")
	t.eq(int(lk["cooldown"]), 2, "冷却 2")
	s.skills.on_step()
	t.eq(int(m.look(&"probe")["cooldown"]), 1, "走一步少一")
	s.skills.on_step()
	var lk2 := m.look(&"probe")
	t.eq(String(lk2["why"]), "", "冷却完了能用")
	t.eq(String(m.charge("s2", lk["ticket"])["why"]), Mod139Charge.WHY_STALE, "冷却中的旧凭据 stale")
	t.check(bool(m.charge("s3", lk2["ticket"])["ok"]), "新凭据可用")
	s.dispose()
	var an := SK._start(c, SK._character(c, &"andreus"))
	if an == null:
		return
	var ma := Mod139Run.attach(an)
	var u0 := an.skills.uses_of(&"ambush")
	t.check(bool(ma.charge("r1", ma.look(&"ambush")["ticket"])["ok"]), "偷袭发动")
	t.eq(an.skills.uses_of(&"ambush"), u0 - 1, "次数少一")
	an.skills.on_rest()
	t.eq(an.skills.uses_of(&"ambush"), u0, "休息点补回（不超上限）")
	an.dispose()


static func run_off_mark(t: TestCase) -> void:
	t.begin("MOD-139 · 关主动后：新请求拒绝，已支付的旗下一场自动兑现一次、再一场不重复")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	if s == null:
		t.check(false, "开局")
		return
	var plain := _plain_hp(s, c)
	var m := Mod139Run.attach(s)
	var res := m.charge("k1", m.look(&"assault")["ticket"])
	t.check(bool(res["ok"]) and bool(res["armed"]), "突击立旗")
	t.eq(m.marks().size(), 1, "一条已支付标记")
	s.mod07 = Mod07Config.from({"run.skills": false})
	t.eq(String(m.look(&"probe")["why"]), Mod139Charge.WHY_OFF, "关主动：预览说明")
	t.eq(String(m.charge("k2", m.look(&"probe")["ticket"])["why"]), Mod139Charge.WHY_OFF, "关主动：拒绝新请求")
	var frac := (s.skills.skill(&"assault") as AssaultSkill).hp_fraction
	t.eq(_fight(s), maxi(1, int(roundf(float(plain) * (1.0 - frac)))), "下一场兑现旗子")
	t.check(bool((m.marks()[0] as Dictionary)["redeemed"]), "标记已兑现")
	t.eq(_fight(s), plain, "再一场不重复")
	s.dispose()


static func run_load_two_fights(t: TestCase) -> void:
	t.begin("MOD-139 · 读档后连续两场：旗子随原存档，第一场兑现、第二场原样；同号回放")
	var c := SK._content()
	var ch := _probe_char(c)
	var s := SK._start(c, ch)
	if s == null:
		t.check(false, "开局")
		return
	var m := Mod139Run.attach(s)
	var lk := m.look(&"assault")
	m.charge("l1", lk["ticket"])
	var skills_saved: Variant = JSON.parse_string(JSON.stringify(s.skills.to_dict()))
	var mine: Variant = JSON.parse_string(JSON.stringify(m.to_dict()))
	var s2 := SK._start(c, ch)
	s2.skills.restore(skills_saved)
	var m2 := Mod139Run.attach(s2, mine)
	var plain := _plain_hp(s2, c)
	t.check(s2.skills.is_armed(&"assault"), "读档后旗子还在")
	t.check(not bool((m2.marks()[0] as Dictionary)["redeemed"]), "标记未兑现")
	var again := m2.charge("l1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "同号回放")
	t.eq(s2.skills.uses_of(&"assault"), 2, "不再扣")
	var frac := (s2.skills.skill(&"assault") as AssaultSkill).hp_fraction
	t.eq(_fight(s2), maxi(1, int(roundf(float(plain) * (1.0 - frac)))), "第一场兑现")
	t.eq(_fight(s2), plain, "第二场原样")
	t.check(bool((m2.marks()[0] as Dictionary)["redeemed"]), "标记兑现")
	t.check(Mod139Run.attach(s2, {"book": 3, "paid": [1, {"rid": 2}]}).paid.is_empty(), "坏档不崩")
	s.dispose()
	s2.dispose()


static func run_in_battle(t: TestCase) -> void:
	t.begin("MOD-139 · 战中拒新操作；离开地图拒绝")
	var c := SK._content()
	var s := SK._start(c, _probe_char(c))
	if s == null:
		t.check(false, "开局")
		return
	var m := Mod139Run.attach(s)
	m.set_fighting(true)
	var lk := m.look(&"probe")
	t.eq(String(lk["why"]), Mod139Charge.WHY_IN_BATTLE, "战斗屏开着：拒绝")
	t.eq(String(m.charge("b1", lk["ticket"])["why"]), Mod139Charge.WHY_IN_BATTLE, "确认也拒")
	t.eq(s.skills.uses_of(&"probe"), 2, "不扣")
	m.set_fighting(false)
	s.phase = RunState.Phase.EXTRACTED
	t.eq(String(m.look(&"probe")["why"]), Mod139Charge.WHY_NOT_ON_MAP, "撤离后：不在地图上")
	s.dispose()


static func run_independent(t: TestCase) -> void:
	t.begin("MOD-139 · 固有被动与腰带独立：关主动不碰被动和腰带；关腰带照用主动")
	var c := SK._content()
	var off := SK._forgiver(SK._character(c, &"andreus"))
	var s := M_start(c, {"run.skills": false}, off)
	if s != null:
		t.check(s.buff_context().free_losses > 0, "关主动：固有被动照生效")
		t.check(BeltModule.of(s) != null, "关主动：腰带还在")
		s.dispose()
	var b := M_start(c, {"belt": false}, _probe_char(c))
	if b != null:
		t.check(BeltModule.of(b) == null, "腰带关")
		var m := Mod139Run.attach(b)
		t.check(bool(m.charge("i1", m.look(&"probe")["ticket"])["ok"]), "关腰带照用主动")
		b.dispose()


static func M_start(c: TestSupport.Content, flags: Dictionary, ch: CharacterDef) -> RunState:
	return preload("res://tests/run/test_mod_07_run.gd")._start(c, flags, ch)
