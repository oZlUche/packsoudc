## 信仰流派（093，作者表 + 拍板）：四位神的文件、体积档与献祭规矩、6 种按量累计的行为、战斗账汇总、信仰级效果的各个落点、神坛（献祭 / 特殊操作共享一次机会）
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


## 一件道具的体积档名（格子数 → 档位 → 名字）
static func _grade(def: ItemDef) -> String:
	return ItemVolume.grade_name(ItemVolume.grade_of_cells(ItemVolume.cells_of(def)))


## 这一层的套件要信仰定义表（神坛要知道献祭给谁）
static func _flow(c) -> GameFlow:
	var f := Support.flow(c, "093")
	f.faith_defs = FaithDef.load_all()
	return f


static func _event(name: StringName, side: int, payload: Dictionary) -> BattleEvent:
	var e := BattleEvent.new()
	e.name = name
	e.side = side
	e.payload = payload
	return e


static func run_faith_files(t: TestCase) -> void:
	t.begin("093 · 信仰文件：蛮神 / 日神 / 自然 / 大地各一份（旧的暴力 / 太阳与火合并改名），行为、献祭规矩、神赐效果都从数据来；体积五档；胫骨大棒归蛮神")
	var defs := FaithDef.load_all()
	for id in [&"brute", &"sun", &"nature", &"earth", &"hunt", &"skill", &"church"]:
		t.check(defs.has(id), "有 %s" % id)
	t.check(not defs.has(&"war"), "战争之神删了（104）")
	t.check(not defs.has(&"violence") and not defs.has(&"sunfire"), "暴力之神 / 太阳与火之神合并进蛮神 / 日神")
	var brute: FaithDef = defs.get(&"brute", null)
	if brute == null:
		return
	t.eq(brute.deeds.size(), 2, "两条增长方式（反击、低血打赢；372 起打赢是通用经验值）")
	t.eq(brute.offerings.size(), 3, "三条献祭规矩（250：骨与血肉并成兽材）")
	t.eq(brute.perks.size(), 4, "四条效果（388：怒气、祈求赐福、献祭生命上限、按【神罚】牌给次数的秒杀；阶的那几句改成了质变牌）")
	var db := ItemDatabase.new()
	db.load_dir()
	t.eq(db.get_def(&"tibia_violence").faith_tag(), &"faith:brute", "胫骨大棒归蛮神")
	# 体积（档位 = 格子数查表，名字跟着序号）
	t.eq(_grade(db.get_def(&"knife")), "小", "匕首 2 格：小")
	t.eq(_grade(db.get_def(&"shortsword")), "小", "短剑 3 格：小")
	t.eq(_grade(db.get_def(&"warhammer")), "中", "战锤 5 格：中")
	t.eq(_grade(db.get_def(&"plate_cuirass")), "中", "板甲 8 格（366 收小）：中")
	t.eq(_grade(db.get_def(&"tower_shield")), "大", "塔盾 12 格：大")
	t.eq(ItemVolume.grade_name(ItemVolume.grade_of_cells(13)), "极大", "13 格：极大")
	# 献祭规矩：一件满足几条算几次；2^稀有度 × 倍率（104：倍率照神明总表）
	var sword := db.get_def(&"shortsword")     # 稀有度 0（279 待定 5）、武器、金属
	t.eq(brute.offering_value(sword), 2, "蛮神：短剑只算「武器」一条 → 1 × 2 = 2")
	t.check(not brute.accepts_offering(db.get_def(&"dried_herbs")), "干草药束（草药）不是蛮神的祭品")
	t.check(not brute.accepts_offering(db.get_def(&"ration")) and brute.accepts_offering(db.get_def(&"antler")), "250：蛮神收兽材（鹿角）；口粮不是兽材，不收")
	var sun: FaithDef = defs[&"sun"]
	t.eq(sun.offering_value(sword), 0, "日神：短剑不是魔晶石、火、贵重品，体积是小不是中 → 不收（250：金属那条换掉了）")
	t.eq(sun.offering_value(db.get_def(&"warhammer")), 10, "日神：战锤稀有度 1、体积正好为中 → 只算一条：2 × 5 = 10")
	t.eq(sun.offering_value(db.get_def(&"fire_crystal")), 40, "日神：火晶石是魔晶石 → 2^3 × 5 = 40")
	var earth: FaithDef = defs[&"earth"]
	t.eq(earth.offering_value(db.get_def(&"plate_cuirass")), 0, "大地：板甲 366 收到 8 格，不到 9 格不收")
	t.eq(earth.offering_value(db.get_def(&"tower_shield")), 2 * 5 * 12, "大地：塔盾稀有度 1 → 2 × 5 × 12 格 = 120")
	t.eq(earth.offering_value(sword), 0, "大地不收小东西")
	var nature: FaithDef = defs[&"nature"]
	t.eq(nature.offering_value(db.get_def(&"ration")), 5 + 5, "自然：口粮既是自然又是食物 → 两条各 1 × 5")
	t.check(sun.accepts_offering(db.get_def(&"fire_crystal")), "日神收宝石")


static func run_deeds_and_summary(t: TestCase) -> void:
	t.begin("093 · 六种按量累计的行为 + 一场战斗的账汇总（造成 / 受到按类型、回血、每件出手几次）")
	var d := DamageDeed.new()
	d.multiplier = 0.2
	d.cap = 30
	t.eq(d.gain(&"battle", {"dealt": {"physical": 100.0}, "taken": {"fire": 20.0}}), 24, "(100 + 20) × 0.2 = 24")
	t.eq(d.gain(&"battle", {"dealt": {"physical": 1000.0}, "taken": {}}), 30, "一场上限 30")
	t.eq(d.gain(&"travel", {}), 0, "别的事不认")
	var fire := DamageDeed.new()
	fire.damage_type = &"fire"
	fire.count_taken = false
	t.eq(fire.gain(&"battle", {"dealt": {"physical": 100.0, "fire": 15.0}, "taken": {"fire": 50.0}}), 15, "只认造成的火焰伤害")
	var v := VitalityLostDeed.new()
	t.eq(v.gain(&"vitality_change", {"delta": -1}), 50, "掉 1 体力 +50")
	t.eq(v.gain(&"vitality_change", {"delta": 2}), 0, "回体力不算")
	var cyc := ItemCycleDeed.new()
	cyc.amount = 2
	cyc.cap = 30
	t.eq(cyc.gain(&"battle", {"fired_total": 7}), 14, "7 次成功出手 × 2")
	t.eq(cyc.gain(&"battle", {"fired_total": 70}), 30, "上限")
	var h := HealDeed.new()
	t.eq(h.gain(&"battle", {"healed": 37.4}), 37, "回血 37.4 → 37")
	var it := ItemTriggeredDeed.new()
	it.tag = &"nature"
	it.amount = 3
	t.eq(it.gain(&"battle", {"fired_items": [{"tags": ["weapon", "nature"], "cells": 4, "count": 5}, {"tags": ["weapon"], "cells": 2, "count": 9}]}), 15, "只算带 nature 的那件：5 × 3")
	var mid := ItemTriggeredDeed.new()
	mid.min_cells = 5
	mid.amount = 8
	t.eq(mid.gain(&"battle", {"fired_items": [{"tags": [], "cells": 4, "count": 5}, {"tags": [], "cells": 6, "count": 2}]}), 16, "只算 5 格以上的：2 × 8")
	var en := EnterNodeDeed.new()
	t.eq(en.gain(&"travel", {"first_visit": true, "node_type": "junction"}), 20, "头一回踩岔路 +20")
	t.eq(en.gain(&"travel", {"first_visit": true, "node_type": "battle"}), 0, "头一回踩战斗点不算")
	t.eq(en.gain(&"travel", {"first_visit": false, "node_type": "battle"}), 1, "再踩用过的点 +1")
	# 账汇总
	var r := BattleResult.new()
	r.log = [
		_event(BattleEvent.DAMAGE, 1, {"type": "physical", "amount": StatMath.from_float(12.0)}),
		_event(BattleEvent.DAMAGE, 1, {"type": "fire", "amount": StatMath.from_float(3.0)}),
		_event(BattleEvent.DAMAGE, 0, {"type": "physical", "amount": StatMath.from_float(7.5)}),
		_event(BattleEvent.RESOURCE_CHANGED, 0, {"key": "hp", "delta": StatMath.from_float(4.0), "reason": "heal"}),
		_event(BattleEvent.RESOURCE_CHANGED, 0, {"key": "hp", "delta": StatMath.from_float(-4.0), "reason": "damage"}),
		_event(BattleEvent.RESOURCE_CHANGED, 1, {"key": "hp", "delta": StatMath.from_float(9.0), "reason": "heal"}),
		_event(BattleEvent.ITEM_FIRED, 0, {"uid": 5}),
		_event(BattleEvent.ITEM_FIRED, 0, {"uid": 5}),
		_event(BattleEvent.ITEM_FIRED, 1, {"uid": 77}),
	]
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	var db := ItemDatabase.new()
	db.load_dir()
	var bow := ItemInstance.create(db.get_def(&"longbow"))
	bow.uid = 5
	board.place(bow, Vector2i.ZERO)
	var s := RunState.battle_summary(r, true, board)
	t.check(bool(s["won"]), "赢了")
	t.eq(float((s["dealt"] as Dictionary).get("physical", 0.0)), 12.0, "造成：物理 12")
	t.eq(float((s["dealt"] as Dictionary).get("fire", 0.0)), 3.0, "造成：火焰 3")
	t.eq(float((s["taken"] as Dictionary).get("physical", 0.0)), 7.5, "受到：物理 7.5")
	t.eq(float(s["healed"]), 4.0, "我方回血 4（敌方的、扣血的不算）")
	t.eq(int(s["fired_total"]), 2, "我方出手 2 次（敌方的不算）")
	var fi: Array = s["fired_items"]
	t.check(fi.size() == 1 and int(fi[0]["count"]) == 2 and (fi[0]["tags"] as Array).has("nature") and int(fi[0]["cells"]) == 6, "出手的那件：长弓，带 nature，6 格（143），2 次")



static func run_undying(t: TestCase) -> void:
	t.begin("093 · 蛮神 4 级「不死 10 秒」：血归零不倒、进坚持期（回放里有 undying 一条）、期间耐力花了就补、伤害照记；到期血还是 0 才发 DIED；被治回来就活；一场只一次；没这条的照旧当场倒下")
	var a := BattleCompiler.compile_board(null, CombatantBaseline.with_hp(10.0))
	a.undying_sec = 10.0
	var b := BattleCompiler.compile_board(null, CombatantBaseline.with_hp(10.0))
	var ra := CombatantRuntime.from_spec(a, 0)
	var rb := CombatantRuntime.from_spec(b, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(ra, rb, rng)
	t.eq(ra.undying_sec, StatMath.from_float(10.0), "从 flags 读进单位")
	ctx.now = StatMath.from_float(2.0)
	# 打到 0
	DamageResolver.resolve(ctx, DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(50.0), ra, 1, 0))
	t.eq(ra.resources.current(BattleStats.RES_HP), 0, "血归零")
	t.check(ra.is_alive() and ra.undying_active() and not ra.dead, "没倒：进坚持期")
	t.eq(ra.undying_until, StatMath.from_float(12.0), "到 12.0 秒为止")
	var died := 0
	var undying_notes := 0
	var dmg_after := 0
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DIED and ev.side == 0:
			died += 1
		if ev.name == BattleEvent.EFFECT_RESOLVED and ev.side == 0 and String(ev.payload.get("effect", "")) == "undying":
			undying_notes += 1
	t.eq(died, 0, "没发 DIED")
	t.eq(undying_notes, 1, "回放里有一条「不死」")
	# 期间再挨打：伤害照记、还是不倒
	var log_before := ctx.log.size()
	DamageResolver.resolve(ctx, DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(7.0), ra, 1, 0))
	for i in range(log_before, ctx.log.size()):
		var ev := ctx.log[i] as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side == 0 and int(ev.payload.get("amount", 0)) > 0:
			dmg_after += 1
	t.check(dmg_after == 1 and ra.is_alive(), "坚持期里挨打：伤害事件照发、还活着")
	# 耐力无限：花掉立刻补回
	if ra.resources.maximum(BattleStats.RES_STAMINA) > 0:
		var full := ra.resources.maximum(BattleStats.RES_STAMINA)
		ra.resources.change(BattleStats.RES_STAMINA, -mini(3, full), BattleEvent.REASON_COST)
		t.eq(ra.resources.current(BattleStats.RES_STAMINA), full, "耐力花了就补满")
	t.eq(ra.next_expiry(), ra.undying_until, "到期时刻算进「下一个要醒的时刻」")
	# 没到期不倒；到期血还是 0 就真倒
	t.check(not ra.settle_undying(StatMath.from_float(11.9)), "11.9 秒：还没到")
	t.check(ra.settle_undying(StatMath.from_float(12.0)) and ra.dead and not ra.is_alive(), "12.0 秒：真倒下")
	t.check(not ra.mark_dead(), "死了不再发第二次")
	# 被治回来的：到期活着
	var c2 := BattleCompiler.compile_board(null, CombatantBaseline.with_hp(10.0))
	c2.undying_sec = 10.0
	var rc := CombatantRuntime.from_spec(c2, 0)
	var ctx2 := BattleContext.create(rc, CombatantRuntime.from_spec(b, 1), rng)
	DamageResolver.resolve(ctx2, DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(50.0), rc, 1, 0))
	t.check(rc.undying_active(), "进坚持期")
	rc.resources.change(BattleStats.RES_HP, StatMath.from_float(4.0), BattleEvent.REASON_HEAL)
	t.check(not rc.settle_undying(StatMath.from_float(10.0)) and rc.is_alive() and not rc.undying_active(), "到期时血 > 0：活着、坚持期结束")
	DamageResolver.resolve(ctx2, DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(50.0), rc, 1, 0))
	t.check(rc.dead and not rc.is_alive(), "再归零：一场只一次，当场倒下")
	# 没这条的照旧
	var plain := CombatantRuntime.from_spec(b, 0)
	var ctx3 := BattleContext.create(plain, CombatantRuntime.from_spec(b, 1), rng)
	DamageResolver.resolve(ctx3, DamagePacket.create(DamageTypes.PHYSICAL, StatMath.from_float(50.0), plain, 1, 0))
	t.check(plain.dead and not plain.is_alive(), "没有不死：当场倒下")


static func run_faith_call(t: TestCase) -> void:
	t.begin("093 → 作者 2026-11-30「删掉这个信物设计」：各神的护符和「触发信仰」（无名祭坛）事件都没了；老存档里的护符读档时丢掉；图上不再铺它")
	var db := ItemDatabase.new()
	db.load_dir()
	var events := EventPlacer.load_all()
	for fid in ["brute", "sun", "nature", "earth", "hunt", "skill"]:
		var cid := StringName("charm_" + fid)
		t.check(db.get_def(cid) == null, "%s 删了" % cid)
		t.eq(IdAliases.RETIRED_ITEMS.get(cid, {}), {"drop": true}, "%s：老存档里读到就丢掉" % cid)
		t.check(not events.has(StringName("faith_call_" + fid)), "faith_call_%s 删了" % fid)
	t.check(not events.has(&"faith_call"), "「触发信仰」删了")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	for seed_ in range(1, 5):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, kit.items)
		if s == null:
			continue
		var calls := s.map.node_ids().filter(func(id: int) -> bool: return String(s.map.get_node(id).content.get("event", "")).begins_with("faith_call"))
		t.eq(calls.size(), 0, "种子 %d：图上没有无名祭坛" % seed_)
		s.dispose()
