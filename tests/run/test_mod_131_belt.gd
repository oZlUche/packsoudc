## MOD-131：腰带收取、容量预查与使用 —— 满槽同类与异类、两件抢最后一槽、报价后容量变化、收取、关闭后恢复、重复使用
extends RefCounted

const SK := preload("res://tests/run/test_character_skills.gd")


static func _start(c: TestSupport.Content, flags: Dictionary = {}, ch: CharacterDef = null) -> RunState:
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], ch, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


static func _fill(s: RunState, kinds: Array) -> void:
	var belt := BeltModule.of(s)
	for k in kinds:
		belt.add(StringName(String(k)), 1)


static func _state(s: RunState) -> Dictionary:
	var p := Mod131Belt.probe(s)
	return {"kinds": p["kinds"], "counts": p["counts"]}


## 原入口（事件与商店共用的 belt_grant）逐行收的结果：每行收了几个
static func _original(s: RunState, lines: Array) -> Array:
	var out: Array = []
	for v in lines:
		var l := Mod131Belt._line(v)
		out.append(s.hooks.belt_grant(StringName(String(l["id"])), int(l["count"])) if s.hooks.has(&"belt_grant") else 0)
	return out


static func run_full_same_other(t: TestCase) -> void:
	t.begin("MOD-131 满槽：同类照叠、异类退回 full；预演不动腰带，实收与原入口逐行一致")
	var c := SK._content()
	var a := _start(c)
	var b := _start(c)
	t.not_null(a, "开局")
	if a == null:
		return
	for s in [a, b]:
		_fill(s, ["smoke_bomb", "aid_pack", "earth_walk"])
	var lines := [{"id": "smoke_bomb", "count": 2}, "earth_camp", {"id": "aid_pack", "count": 1}]
	var before := _state(a)
	var p := Mod131Belt.plan(a, lines)
	t.eq(_state(a), before, "预演不动腰带")
	t.eq(p["kept"], [0, 2], "同类两行收下")
	t.eq(p["back"], [1], "异类退回")
	t.eq(String(p["rows"][1]["why"]), Mod131Belt.WHY_FULL, "原因 full")
	t.eq(int(p["free_after"]), 0, "收完没空格")
	var g := Mod131Belt.grant(a, lines, p["ticket"])
	t.check(bool(g["ok"]), "实收：%s" % str(g.get("why", "")))
	t.eq(g["taken"].map(func(r: Dictionary) -> int: return int(r["count"])), [2, 1], "实收 2 + 1")
	t.eq(g["back"].map(func(r: Dictionary) -> String: return String(r["id"])), ["earth_camp"], "退回 earth_camp")
	t.eq(_original(b, lines), [2, 0, 1], "原入口逐行：2 / 0 / 1")
	t.eq(_state(a), _state(b), "收后腰带与原入口一致")
	t.eq(BeltModule.of(a).count_of(&"smoke_bomb"), 3, "烟雾弹堆到 3")


static func run_last_slot(t: TestCase) -> void:
	t.begin("MOD-131 两件抢最后一槽：先到的占、后到的退回；同一技能的多份只占一格")
	var c := SK._content()
	var a := _start(c)
	var b := _start(c)
	for s in [a, b]:
		_fill(s, ["smoke_bomb", "aid_pack"])
	var lines := ["earth_walk", "earth_camp"]
	var p := Mod131Belt.plan(a, lines)
	t.eq([p["kept"], p["back"]], [[0], [1]], "先到的占、后到的退回")
	t.check(bool(p["rows"][0]["new_slot"]), "第一件占新格")
	var g := Mod131Belt.grant(a, lines, p["ticket"])
	t.eq(_original(b, lines), [1, 0], "原入口：1 / 0")
	t.eq(_state(a), _state(b), "与原入口一致")
	t.check(bool(g["ok"]), "实收核对通过")
	var a2 := _start(c)
	var b2 := _start(c)
	for s in [a2, b2]:
		_fill(s, ["smoke_bomb", "aid_pack"])
	var dup := ["earth_walk", {"id": "earth_walk", "count": 2}, "earth_camp"]
	var p2 := Mod131Belt.plan(a2, dup)
	t.eq([p2["kept"], p2["back"]], [[0, 1], [2]], "同一技能三份只占一格，第三种退回")
	t.check(bool(p2["rows"][0]["new_slot"]) and not bool(p2["rows"][1]["new_slot"]), "只有第一份占新格")
	Mod131Belt.grant(a2, dup, p2["ticket"])
	_original(b2, dup)
	t.eq(_state(a2), _state(b2), "与原入口一致（earth_walk ×3）")
	t.eq(BeltModule.of(a2).count_of(&"earth_walk"), 3, "堆数 3")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-131 报价后容量变化：预演后腰带被别处塞了一种 / 格数变了 → stale，交回新预演，不收")
	var c := SK._content()
	var s := _start(c)
	_fill(s, ["smoke_bomb", "aid_pack"])
	var lines := ["earth_walk"]
	var p := Mod131Belt.plan(s, lines)
	t.eq(p["kept"], [0], "预演能收")
	s.hooks.belt_grant(&"earth_camp", 1)
	var before := _state(s)
	var g := Mod131Belt.grant(s, lines, p["ticket"])
	t.eq(String(g["why"]), Mod131Belt.WHY_STALE, "stale")
	t.eq((g["plan"] as Dictionary)["back"], [0], "新预演：退回")
	t.eq(_state(s), before, "没收")
	var s2 := _start(c)
	_fill(s2, ["smoke_bomb", "aid_pack", "earth_walk"])
	var p2 := Mod131Belt.plan(s2, ["earth_camp"])
	BeltModule.of(s2).slots += 1
	t.eq(String(Mod131Belt.grant(s2, ["earth_camp"], p2["ticket"])["why"]), Mod131Belt.WHY_STALE, "格数变了也 stale")
	var p3 := Mod131Belt.plan(s2, ["earth_camp"])
	t.check(bool(Mod131Belt.grant(s2, ["earth_camp"], p3["ticket"])["ok"]), "按新预演收下")
	t.eq(String(Mod131Belt.grant(s2, ["earth_walk"], p3["ticket"])["why"]), Mod131Belt.WHY_STALE, "换了单也 stale")


static func run_bad_lines(t: TestCase) -> void:
	t.begin("MOD-131 认不出的技能、个数不对：逐行退回，不碍别的行")
	var c := SK._content()
	var s := _start(c)
	var lines := ["zz_nobody", {"id": "smoke_bomb", "count": 0}, "aid_pack"]
	var p := Mod131Belt.plan(s, lines)
	t.eq(p["rows"].map(func(r: Dictionary) -> String: return String(r["why"])), [Mod131Belt.WHY_UNKNOWN, Mod131Belt.WHY_BAD_COUNT, ""], "逐行原因")
	var g := Mod131Belt.grant(s, lines, p["ticket"])
	t.eq(g["taken"].map(func(r: Dictionary) -> String: return String(r["id"])), ["aid_pack"], "只收 aid_pack")


static func run_off_and_resume(t: TestCase) -> void:
	t.begin("MOD-131 关腰带：开局就关 = 没装，整单退回 no_belt、探针 0（不假定全收），固有技能照用；中途停 = paused，恢复后原样能收能用")
	var c := SK._content()
	var ch := SK._assaulter(SK._character(c, &"marcus"))
	var off := _start(c, {"belt": false}, ch)
	t.not_null(off, "开局")
	if off == null:
		return
	t.eq(String(Mod131Belt.probe(off)["why"]), Mod131Belt.WHY_NO_BELT, "没装")
	var p := Mod131Belt.plan(off, ["smoke_bomb", "aid_pack"])
	t.eq(p["back"], [0, 1], "整单退回")
	t.eq(int(Mod131Belt.room_probe(off).call()), 0, "探针 0")
	t.eq(Mod131Belt.can_use(off, &"smoke_bomb"), Mod131Belt.WHY_NO_BELT, "不能用")
	var skill: RunSkill = off.skills.active_skills()[0]
	t.eq(off.use_skill(skill.id), "", "固有主动技能照用")
	var s := _start(c)
	_fill(s, ["aid_pack", "aid_pack", "smoke_bomb"])
	var kept := _state(s)
	t.check(s.set_module_enabled(&"belt", false), "中途停腰带")
	t.eq(String(Mod131Belt.probe(s)["why"]), Mod131Belt.WHY_PAUSED, "paused")
	var pp := Mod131Belt.plan(s, ["earth_walk"])
	t.eq(String(pp["rows"][0]["why"]), Mod131Belt.WHY_PAUSED, "停着：退回 paused")
	Mod131Belt.grant(s, ["earth_walk"], pp["ticket"])
	t.eq(_state(s), kept, "停着没收")
	t.eq(int(Mod131Belt.room_probe(s).call()), 0, "停着探针 0")
	s.vitality.current = s.vitality.maximum - 2
	t.check(not bool(Mod131Belt.use(s, &"aid_pack", Mod131Belt.ticket_of(s, &"aid_pack"))["ok"]), "停着不能用")
	var d := JSON.parse_string(JSON.stringify(s.to_dict())) as Dictionary
	var back := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	t.eq(String(Mod131Belt.probe(back)["why"]), Mod131Belt.WHY_PAUSED, "读档仍停")
	t.eq(_state(back), kept, "读档原样")
	t.check(back.set_module_enabled(&"belt", true), "恢复")
	t.eq(_state(back), kept, "恢复后原样")
	back.vitality.current = back.vitality.maximum - 2
	t.check(bool(Mod131Belt.use(back, &"aid_pack", Mod131Belt.ticket_of(back, &"aid_pack"))["ok"]), "恢复后能用")
	var p2 := Mod131Belt.plan(back, ["earth_walk"])
	t.check(bool(Mod131Belt.grant(back, ["earth_walk"], p2["ticket"])["ok"]), "恢复后能收")


static func run_use_once(t: TestCase) -> void:
	t.begin("MOD-131 重复使用：同号两次只用一次（体力 +1 一次、used 一次、个数少一）；旧凭据拒；存读后同号回放")
	var c := SK._content()
	var s := _start(c)
	_fill(s, ["aid_pack", "aid_pack"])
	var m := Mod131Run.attach(s)
	s.vitality.current = s.vitality.maximum - 3
	var v0 := s.vitality.current
	var events := [0]
	BeltModule.of(s).used.connect(func(_id: StringName): events[0] += 1)
	var tk := Mod131Belt.ticket_of(s, &"aid_pack")
	var u1 := m.use("u1", &"aid_pack", tk)
	var u2 := m.use("u1", &"aid_pack", tk)
	t.check(bool(u1["ok"]) and int(u1["events"]) == 1, "第一次：用了，used 一次")
	t.check(bool(u2.get("replay", false)), "第二次：回放")
	var mend := BeltSkillDef.find(&"aid_pack").effects[0] as MendVitality
	t.eq(s.vitality.current, v0 + mend.amount, "效果一次")
	t.eq(events[0], 1, "used 一次")
	t.eq(BeltModule.of(s).count_of(&"aid_pack"), 1, "个数少一")
	t.eq(String(m.use("u2", &"aid_pack", tk)["why"]), Mod131Belt.WHY_STALE, "换号用旧凭据：stale")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	var m2 := Mod131Run.attach(back, saved)
	var r := m2.use("u1", &"aid_pack", tk)
	t.check(bool(r.get("replay", false)) and int(r["left"]) == 1, "存读后同号回放")
	t.eq(BeltModule.of(back).count_of(&"aid_pack"), 1, "没多用")
	var g1 := m2.grant("g1", ["smoke_bomb"], m2.plan(["smoke_bomb"])["ticket"])
	var g2 := m2.grant("g1", ["smoke_bomb"], {})
	t.check(bool(g1["ok"]) and bool(g2.get("replay", false)), "收取同号回放")
	t.eq(BeltModule.of(back).count_of(&"smoke_bomb"), 1, "只收一次")
	t.eq(String(m2.use("", &"aid_pack", {}).get("why", "")), Mod131Belt.WHY_BAD, "空请求号不收")


static func run_timing(t: TestCase) -> void:
	t.begin("MOD-131 使用时机照原规则：急救包地图上、烟雾弹只在开战前；不加战中操作")
	var c := SK._content()
	var s := _start(c)
	_fill(s, ["aid_pack", "smoke_bomb"])
	s.vitality.current = s.vitality.maximum
	t.ne(Mod131Belt.can_use(s, &"aid_pack"), "", "满体力不能用（原因照原）")
	t.ne(Mod131Belt.can_use(s, &"smoke_bomb"), "", "地图上烟雾弹不能用")
	var r := Mod131Belt.use(s, &"smoke_bomb", Mod131Belt.ticket_of(s, &"smoke_bomb"))
	t.check(not bool(r["ok"]) and BeltModule.of(s).count_of(&"smoke_bomb") == 1, "拒了，个数不动")


static func _lines_of(lines: Array) -> Array:
	return Mod131Belt._lines(lines).map(func(l: Dictionary) -> String: return "%s×%d" % [String(l["id"]), int(l["count"])])
