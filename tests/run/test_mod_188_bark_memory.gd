extends RefCounted
## MOD-188：战斗对白与对手记忆分开。真战果交原版 battle_finished 对照说话者、战前记忆、写后记忆；
## 连续胜负、不同说话者、无定义、无记忆来源、同一结果重发、旧场回看、切档、开关；本场用战前副本、不动战斗随机数。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const CY := preload("res://tests/battle/test_staff_cycle_175.gd")
const ST := preload("res://tests/run/test_crystal_148.gd")
const K := preload("res://core/run/mod_188/mod188_keys.gd")
const M := preload("res://core/run/mod_188/mod188_bark.gd")
const PREFIX := "mod188_"


static func _real() -> BattleResult:
	var db := CY._db()
	var b: Dictionary = ST._staff_board(db, &"fire_crystal", &"ice_crystal")
	var spec := CY._compile(b["board"], b["staff"].uid)
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(4000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(spec, BattleCompiler.compile(null, foe_in), rng, 5.0)


## 一条替身日志：对手（说话一方）打出一下 [param ty] 伤害
static func _log(ty: String) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = [BattleEvent.make(BattleEvent.BATTLE_START, 0, -1)]
	out.append(BattleEvent.make(BattleEvent.DAMAGE, StatMath.ONE, BarkScript.SPEAKER, {"amount": 5, "type": ty}))
	return out


static func _tk(slot: String, order: int, id: String = "") -> Dictionary:
	return {"slot": slot, "id": id if id != "" else "b%d" % order, "order": order}


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-188 · 真战果交原版 battle_finished：猎手 / BOSS / 普通 / 没台词文件，说话者、战前记忆、写后记忆同原版；战斗随机数不动")
	var res := _real()
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var cases := [["hunter", "hunter_1", "raider"], ["core", "", "core_guardian"], ["battle", "", "raider"], ["core", "", "nobody_mod188"]]
	for won in [true, false]:
		for cs in cases:
			var f := S.flow(c, PREFIX + "host")
			f.new_run()
			f.meta.bark_memory["hunter_1"] = {"won": true, "by": "fire"}
			f.meta.bark_memory["core_guardian"] = {"won": false, "by": ""}
			f.begin(c.chapter, kit, 1)
			var ev := f.run.events
			var type := StringName(cs[0])
			if type == &"hunter" and f.run.hunters == null:
				f.run.hunters = HunterSystem.new()     # 这一局没装猎手：给一个空的猎手系统，只为记「上一个打的猎手」
			if f.run.hunters != null:
				f.run.hunters.last_fought = StringName(cs[1])
			var hunter_in := f.run.hunters.last_fought if f.run.hunters != null else &""
			ev.last_battle = {"type": cs[0], "content": {"enemy": cs[2]}, "battle_id": "mod188"}
			var cand := MetaState.new()
			cand.bark_memory = f.meta.bark_memory.duplicate(true)
			var rng0 := JSON.stringify(f.run.rng.to_dict())
			var inp := M.input(cand, type, hunter_in, StringName(cs[2]))
			var g := M.new()
			g.record(cand, inp, res.log, won, res.buffs, _tk("slot#1", 1))
			t.eq(JSON.stringify(f.run.rng.to_dict()), rng0, "%s/%s：候选不动战斗随机数" % [cs[0], cs[2]])
			var node := f.run.map.get_node(f.run.map.entry_ids[0])
			f._queue.clear()
			ev.battle_finished.emit(node, res, won)
			var pay := {}
			for e in f._queue:
				if int(e["screen"]) == GameFlow.Screen.BATTLE:
					pay = e
			var tag := "%s/%s 胜=%s" % [cs[0], cs[2], won]
			t.eq(String(inp["say"]), String(pay.get("speaker", "?")), tag + "：说话者同原版")
			t.eq(inp["memory"], pay.get("bark_memory", {}), tag + "：战前记忆副本同原版")
			t.eq(int(inp["mid"]) if String(inp["say"]) != "" else int(pay.get("bark_mid", 0)), int(pay.get("bark_mid", 0)), tag + "：中段句数同原版")
			t.eq(cand.bark_memory, f.meta.bark_memory, tag + "：写后记忆同原版")
			S.cleanup(PREFIX + "host")


static func run_streak_and_review(t: TestCase) -> void:
	t.begin("MOD-188 · 连续胜负：下场读上次有效记忆；本场用战前副本；同一结果重发 again；旧场回看 stale 不覆盖新记忆")
	var m := MetaState.new()
	var g := M.new()
	var i1 := M.input(m, &"core", &"", &"core_guardian")
	t.eq(i1["memory"], {}, "第一次见：没记忆")
	t.check(bool(g.record(m, i1, _log("fire"), true, {}, _tk("slot#1", 1))["ok"]), "第 1 场（玩家赢）写记忆")
	t.eq(i1["memory"], {}, "本场输入是战前副本：写完不变")
	var after1: Dictionary = m.bark_memory["core_guardian"].duplicate()
	var i2 := M.input(m, &"core", &"", &"core_guardian")
	t.eq(i2["memory"], after1, "第 2 场读第 1 场写下的")
	t.check(bool(g.record(m, i2, _log("ice"), false, {}, _tk("slot#1", 2))["ok"]), "第 2 场（玩家输）写记忆")
	var after2: Dictionary = m.bark_memory["core_guardian"].duplicate()
	t.check(bool(after2["won"]), "输了：对手记得自己赢了")
	t.eq(String(g.record(m, i2, _log("ice"), false, {}, _tk("slot#1", 2))["why"]), "again", "同一结果重发：again")
	t.eq(String(g.record(m, i1, _log("fire"), true, {}, _tk("slot#1", 1, "review1"))["why"]), "stale", "旧场回看：stale")
	t.eq(m.bark_memory["core_guardian"], after2, "回看不覆盖新记忆")
	var h := M.input(m, &"hunter", &"hunter_1", &"raider")
	t.check(bool(g.record(m, h, _log("poison"), true, {}, _tk("slot#1", 1, "h1"))["ok"]), "不同说话者：各算各的顺序")
	t.eq(m.bark_memory["core_guardian"], after2, "别的说话者不受影响")


static func run_sources(t: TestCase) -> void:
	t.begin("MOD-188 · 没台词文件不说不记；普通 / 精英不记（原规则）但照说；没凭据不写")
	var m := MetaState.new()
	var g := M.new()
	var none := M.input(m, &"core", &"", &"nobody_mod188")
	t.check(String(none["say"]) == "" and String(none["why"]) == "no_speaker", "没台词文件：没人说")
	t.eq(String(g.record(m, none, _log("fire"), true, {}, _tk("s", 1))["why"]), "no_speaker", "没台词文件：不记")
	for ty in [&"battle", &"elite"]:
		var inp := M.input(m, ty, &"", &"raider")
		t.eq(String(inp["say"]), "raider", "%s：照说" % ty)
		t.eq(String(g.record(m, inp, _log("fire"), true, {}, _tk("s", 2))["why"]), "no_memory_source", "%s：不记" % ty)
	t.check(m.bark_memory.is_empty(), "什么都没写")
	var inp2 := M.input(m, &"core", &"", &"core_guardian")
	t.eq(String(g.record(m, inp2, _log("fire"), true, {}, {})["why"]), "no_ticket", "没凭据：不写")
	t.eq(String(g.record(null, inp2, _log("fire"), true, {}, _tk("s", 3))["why"]), "no_meta", "没局外档：不写")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-188 · 开关：关对白 = 不说，记忆照写；关记忆 = 不写不清旧档、本场不读；坏值只停那一项；交叉关闭")
	var m := MetaState.new()
	m.bark_memory["core_guardian"] = {"won": true, "by": "fire"}
	var old: Dictionary = m.bark_memory.duplicate(true)
	var g := M.new()
	var quiet := M.input(m, &"core", &"", &"core_guardian", {K.BARKS: false})
	t.check(String(quiet["say"]) == "" and String(quiet["why"]) == "off" and int(quiet["mid"]) == 0, "关对白：不说、中段 0")
	t.eq(String(quiet["speaker"]), "core_guardian", "说话者事实还在")
	t.check(bool(g.record(m, quiet, _log("ice"), false, {}, _tk("s", 1), {K.BARKS: false})["ok"]), "关对白：记忆照写")
	var forget := M.input(m, &"core", &"", &"core_guardian", {K.MEMORY: false})
	t.eq(forget["memory"], {}, "关记忆：本场不读旧记忆")
	t.eq(String(forget["say"]), "core_guardian", "关记忆：照说")
	var before: Dictionary = m.bark_memory.duplicate(true)
	t.eq(String(g.record(m, forget, _log("fire"), true, {}, _tk("s", 2), {K.MEMORY: false})["why"]), "off", "关记忆：不写")
	t.eq(m.bark_memory, before, "关记忆：旧档不清")
	t.eq(String(g.record(m, forget, _log("fire"), true, {}, _tk("s", 3), {K.MEMORY: "x"})["why"]), "bad_value", "记忆坏值：只停记忆")
	t.eq(String(M.input(m, &"core", &"", &"core_guardian", {K.BARKS: 0})["why"]), "bad_value", "对白坏值：只停对白")
	var both := {K.BARKS: false, K.MEMORY: false}
	var ib := M.input(m, &"core", &"", &"core_guardian", both)
	t.check(String(ib["say"]) == "" and (ib["memory"] as Dictionary).is_empty(), "两项都关：不说不读")
	t.eq(String(g.record(m, ib, _log("fire"), true, {}, _tk("s", 4), both)["why"]), "off", "两项都关：不写")
	t.check(old != m.bark_memory, "（对照）开着记忆那一场确实写了")


static func run_slots(t: TestCase) -> void:
	t.begin("MOD-188 · 切档：顺序与去重按档分开；存读两轮后下一场读上次有效记忆")
	var c := GF._content()
	var g := M.new()
	var a := MetaState.new()
	var b := MetaState.new()
	var ia := M.input(a, &"core", &"", &"core_guardian")
	t.check(bool(g.record(a, ia, _log("fire"), true, {}, _tk("slot#1", 5))["ok"]), "档 1 第 5 场写")
	var ib := M.input(b, &"core", &"", &"core_guardian")
	t.check(bool(g.record(b, ib, _log("ice"), false, {}, _tk("slot#2", 1))["ok"]), "档 2 第 1 场：不被档 1 的顺序挡")
	t.check(a.bark_memory != b.bark_memory, "两档记忆互不串")
	var path := String(S.paths(PREFIX + "meta")["meta"])
	S.cleanup(PREFIX + "meta")
	var cur := a
	for turn in 2:
		t.eq(MetaSave.write(cur, path), OK, "第 %d 轮：存盘" % (turn + 1))
		var back := MetaSave.read(c.items, path)
		t.not_null(back, "第 %d 轮：读回" % (turn + 1))
		if back == null:
			break
		t.eq(M.input(back, &"core", &"", &"core_guardian")["memory"], a.bark_memory["core_guardian"], "第 %d 轮：下一场读上次有效记忆" % (turn + 1))
		cur = back
	S.cleanup(PREFIX + "meta")
