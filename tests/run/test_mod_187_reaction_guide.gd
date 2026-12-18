extends RefCounted
## MOD-187：首次反应讲解与百科记录分开。真开战对照原版 battle_finished 的 new_reactions 与 reactions_seen；
## 替身日志：无反应、同场多种、重复日志、已见再遇、重报、关 / 坏值、切档、重启（局外档存读）。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_187/mod187_keys.gd")
const M := preload("res://core/run/mod_187/mod187_guide.gd")
const PREFIX := "mod187_"
const CY := preload("res://tests/battle/test_staff_cycle_175.gd")
const ST := preload("res://tests/run/test_crystal_148.gd")


static func _ev(id: String, at: int) -> BattleEvent:
	return BattleEvent.make(BattleEvent.EFFECT_RESOLVED, at * StatMath.ONE, 1, {"effect": ReactionResolver.EFFECT, "reaction": id})


static func _log(ids: Array) -> Array:
	var out: Array = [BattleEvent.make(BattleEvent.BATTLE_START, 0, -1)]
	var at := 1
	for id in ids:
		out.append(_ev(String(id), at))
		at += 1
	return out


static func _names(a: Array) -> Array:
	return a.map(func(x) -> String: return String(x))


static func _meta(seen: Array = []) -> MetaState:
	var m := MetaState.new()
	for id in seen:
		m.reactions_seen.append(StringName(String(id)))
	return m


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-187 · 真开战：候选讲解清单与登记结果同原版（新档 / 已见过一种）")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁有战斗的种子")
		return
	for pre in [[], ["fire_ice"]]:
		var f := S.flow(c, PREFIX + "host")
		f.new_run()
		for id in pre:
			f.meta.reactions_seen.append(StringName(id))
		var before := _names(f.meta.reactions_seen)
		f.begin(c.chapter, kit, int(found["seed"]))
		f.pick_spawn(int(found["entry"]))
		f.step_to(int(found["next"]))
		f.start_battle()
		var res: BattleResult = f.last_payload.get("result", null)
		if res == null:
			t.check(false, "没打成")
			S.cleanup(PREFIX + "host")
			return
		var cand := _meta(before)
		var g := M.new()
		var r := g.apply(cand, res.log, "slot#1:run:1")
		t.eq(_names(r["fresh"]), _names(f.last_payload.get("new_reactions", [])), "已见 %s：讲解清单同原版" % [before])
		t.eq(_names(cand.reactions_seen), _names(f.meta.reactions_seen), "已见 %s：登记结果同原版" % [before])
		t.eq(_names(r["ids"]), _names(ReactionResolver.reactions_in(res.log)), "本场反应事实同 reactions_in")
		S.cleanup(PREFIX + "host")


static func run_stand_in(t: TestCase) -> void:
	t.begin("MOD-187 · 替身日志：无反应不讲不登记；同场多种按首次顺序讲一次；重复日志不重复；已见再遇不讲但登记新种")
	var g := M.new()
	var m := _meta()
	var none := g.apply(m, _log([]), "b0")
	t.check(none["fresh"].is_empty() and int(none["noted"]) == 0 and not bool(none["dirty"]), "无反应：不讲、不登记、不脏")
	t.check(m.reactions_seen.is_empty(), "无反应：存档仍是空")
	var p := M.preview(m, _log(["poison_bleed", "fire_ice", "poison_bleed"]))
	t.check(bool(p["eligible"]), "只读预览：首次有资格")
	t.check(m.reactions_seen.is_empty(), "只读预览：不登记")
	var r := g.apply(m, _log(["poison_bleed", "fire_ice", "poison_bleed"]), "b1")
	t.eq(_names(r["fresh"]), ["poison_bleed", "fire_ice"], "同场多种：按首次出现顺序，重复日志只算一次")
	t.eq(int(r["noted"]), 2, "登记 2 种")
	t.eq(g.guided, 1, "讲解 1 场")
	var r2 := g.apply(m, _log(["fire_ice", "lightning_bleed"]), "b2")
	t.check(r2["fresh"].is_empty(), "已见再遇（含新种）：原规则整个存档只讲一次")
	t.eq(int(r2["noted"]), 1, "新种照常登记")
	t.check(m.reaction_seen(&"lightning_bleed"), "百科能点亮")
	t.eq(g.guided, 1, "讲解仍 1 场")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-187 · 同一场重报：不再登记、不再讲，结果事实还在")
	var g := M.new()
	var m := _meta()
	var lg := _log(["poison_bleed"])
	var r := g.apply(m, lg, "slot#1:r:7")
	t.eq(_names(r["fresh"]), ["poison_bleed"], "第一次：讲")
	var again := g.apply(m, lg, "slot#1:r:7")
	t.eq(String(again["why"]), "again", "重报：again")
	t.check(again["fresh"].is_empty() and int(again["noted"]) == 0, "重报：不讲、不登记")
	t.eq(_names(again["ids"]), ["poison_bleed"], "重报：反应事实照给")
	t.eq(g.guided, 1, "首次提示次数仍 1")
	t.eq(String(g.apply(m, lg, "")["why"]), "no_ticket", "没凭据：不做")
	t.eq(String(g.apply(null, lg, "x")["why"]), "no_meta", "没局外档：不做")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-187 · 开关：关 = 不讲但照常登记；开回来不补放关着那场；坏值只停讲解；关着时没打出反应，开回来第一次照讲")
	var g := M.new()
	var m := _meta()
	var off := g.apply(m, _log(["poison_bleed"]), "s1", {K.KEY: false})
	t.check(off["fresh"].is_empty() and String(off["why"]) == "off", "关：不讲")
	t.check(m.reaction_seen(&"poison_bleed") and bool(off["dirty"]), "关：照常登记（百科点亮不丢）")
	var on := g.apply(m, _log(["fire_ice"]), "s2", {K.KEY: true})
	t.check(on["fresh"].is_empty(), "开回来：不补放关着那场的讲解（存档已见过反应）")
	var m2 := _meta()
	var g2 := M.new()
	var bad := g2.apply(m2, _log(["poison_bleed"]), "s3", {K.KEY: 1})
	t.eq(String(bad["why"]), "bad_value", "坏值：只停讲解并说明")
	t.check(m2.reaction_seen(&"poison_bleed"), "坏值：照常登记")
	var m3 := _meta()
	var g3 := M.new()
	g3.apply(m3, _log([]), "s4", {K.KEY: false})
	t.eq(_names(g3.apply(m3, _log(["fire_ice"]), "s5")["fresh"]), ["fire_ice"], "关着那场没反应：开回来首次照讲")
	t.eq(String(K.resolve({})["why"]), "default", "缺键 = 默认讲")


static func run_slots_and_restart(t: TestCase) -> void:
	t.begin("MOD-187 · 切档各算各的；重启（局外档存读两轮）后同一场重报不再讲；没存盘就重启的照实重新登记")
	var c := GF._content()
	var g := M.new()
	var a := _meta()
	var b := _meta()
	t.eq(_names(g.apply(a, _log(["poison_bleed"]), "slot#1:r:1")["fresh"]), ["poison_bleed"], "档 1：讲")
	t.eq(_names(g.apply(b, _log(["poison_bleed"]), "slot#2:r:1")["fresh"]), ["poison_bleed"], "档 2：各自首次也讲")
	t.check(not b.reaction_seen(&"fire_ice") and a.reactions_seen.size() == 1, "两档登记互不串")
	var path := String(S.paths(PREFIX + "meta")["meta"])
	S.cleanup(PREFIX + "meta")
	var cur := a
	for turn in 2:
		t.eq(MetaSave.write(cur, path), OK, "第 %d 轮：局外档存盘" % (turn + 1))
		var back := MetaSave.read(c.items, path)
		t.not_null(back, "第 %d 轮：读回" % (turn + 1))
		if back == null:
			break
		t.eq(_names(back.reactions_seen), _names(a.reactions_seen), "第 %d 轮：登记读回一致" % (turn + 1))
		var fresh_g := M.new()     # 重启：本次开机的凭据表是空的
		var re := fresh_g.apply(back, _log(["poison_bleed"]), "slot#1:r:1")
		t.check(re["fresh"].is_empty() and int(re["noted"]) == 0, "第 %d 轮：重启后同一场重报不讲、不登记" % (turn + 1))
		cur = back
	var lost := _meta()     # 讲过但没存盘就重启：存档里没有记录，照原规则重新登记并讲
	t.eq(_names(M.new().apply(lost, _log(["poison_bleed"]), "slot#1:r:1")["fresh"]), ["poison_bleed"], "没存盘的重启：照实重讲")
	S.cleanup(PREFIX + "meta")


## 真战斗（法杖冰 → 火，淬裂）的战果
static func _real_reaction() -> BattleResult:
	var db := CY._db()
	var b: Dictionary = ST._staff_board(db, &"fire_crystal", &"ice_crystal")
	var spec := CY._compile(b["board"], b["staff"].uid)
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(4000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(spec, BattleCompiler.compile(null, foe_in), rng, 5.0)


static func run_real_reaction_host(t: TestCase) -> void:
	t.begin("MOD-187 · 真反应战果交给原版 battle_finished：讲解清单、登记同原版；跳过回放（不看回放屏）也已登记；重报对照")
	var res := _real_reaction()
	t.check(ReactionResolver.reactions_in(res.log).has(&"fire_ice"), "真战斗打出淬裂")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	for pre in [[], ["poison_bleed"]]:
		var f := S.flow(c, PREFIX + "real")
		f.new_run()
		for id in pre:
			f.meta.reactions_seen.append(StringName(id))
		var before := _names(f.meta.reactions_seen)
		f.begin(c.chapter, kit, 1)
		var node := f.run.current_node() if f.run.current_node() != null else f.run.map.get_node(f.run.map.entry_ids[0])
		f._queue.clear()
		f.run.events.battle_finished.emit(node, res, true)
		var host: Array = []
		for e in f._queue:
			if int(e["screen"]) == GameFlow.Screen.BATTLE:
				host = e.get("new_reactions", [])
		var cand := _meta(before)
		var g := M.new()
		var r := g.apply(cand, res.log, "slot#1:%s:1" % f.run.run_id)
		t.eq(_names(r["fresh"]), _names(host), "已见 %s：讲解清单同原版（%s）" % [before, _names(host)])
		t.eq(_names(cand.reactions_seen), _names(f.meta.reactions_seen), "已见 %s：登记同原版（回放屏没开也已登记）" % [before])
		f._queue.clear()
		f.run.events.battle_finished.emit(node, res, true)     # 原版重报
		var host2: Array = []
		for e in f._queue:
			if int(e["screen"]) == GameFlow.Screen.BATTLE:
				host2 = e.get("new_reactions", [])
		t.check(host2.is_empty(), "原版重报：存档已见过，不再讲")
		t.check(g.apply(cand, res.log, "slot#1:%s:1" % f.run.run_id)["fresh"].is_empty(), "候选重报：不再讲")
		S.cleanup(PREFIX + "real")
