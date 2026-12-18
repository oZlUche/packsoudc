## MOD-189：精英与首领额外掉落的去向（真实 free_mode 开局；原入口 = NodeEvents._settle_won / bounty_drop / _gets_elite_chest / _leave_elite_chest）。
## 同种子两局对照：开着本层（额外一件照原规则走）与关项（借没有额外档的规则副本），普通掉落、保底、金币逐项比。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const B := preload("res://core/run/mod_189/mod189_bounty.gd")


static func _pair(c: TestSupport.Content) -> Array:
	return [CS._start(c, null), CS._start(c, null)]


static func _node(s: RunState, skip: int = 0) -> MapNode:
	var n := 0
	for id in s.map.node_ids():
		var nd := s.map.get_node(id)
		if nd.type == &"battle" and EnemyKit.has_enemy(nd.content):
			if n == skip:
				return nd
			n += 1
	return null


static func _ctx(s: RunState, elite_rarity: int) -> LootContext:
	var c := s.events._loot_ctx()
	c.elite_rarity = elite_rarity
	return c


static func _settle(s: RunState, cfg: Dictionary, type: StringName, er: int, skip: int = 0) -> Dictionary:
	var m := Mod189Run.attach(s)
	m.cfg = Mod189Config.from(cfg)
	var n := _node(s, skip)
	var f0 := s.wallet.balance
	var fid := m.capture(n, type)
	var r := m.settle(n, type, n.content, _ctx(s, er), fid)
	r["fight"] = fid
	r["coins"] = s.wallet.balance - f0
	r["prize"] = String(ChestPlacer.prize_of(n))
	r["m"] = m
	r["n"] = n
	return r


## 多重集差：a 比 b 多出来的
static func _extra(a: Array, b: Array) -> Array:
	var rest := b.duplicate()
	var out: Array = []
	for x in a:
		var i := rest.find(x)
		if i >= 0:
			rest.remove_at(i)
		else:
			out.append(x)
	return out


static func run_chest(t: TestCase) -> void:
	t.begin("MOD-189 · 精英留得下宝箱：额外一件只进宝箱；尸体、保底、金币与关项那局逐项相同；开箱仍走原 open_chest")
	var c := TestSupport.load_content("free_mode")
	var p := _pair(c)
	var on := _settle(p[0], {}, &"elite", 2)
	var off := _settle(p[1], {"loot.bounty": false}, &"elite", 2)
	t.check(bool(on["ok"]) and bool(off["ok"]), "两边核对通过 %s %s" % [str(on.get("check", "")), str(off.get("check", ""))])
	t.eq(String(on["route"]), B.ROUTE_CHEST, "去向 = 宝箱")
	t.check(String(on["pick"]) != "", "额外一件：%s" % String(on["pick"]))
	t.eq(String(on["chest"]), String(on["final"]), "宝箱里记的就是它")
	t.eq(String(off["chest"]), "", "关项：宝箱里没有额外一件")
	t.eq(on["corpse"], off["corpse"], "尸体一件不差（额外一件不随战利品）")
	t.eq(on["prize"], off["prize"], "宝箱保底同一件")
	t.eq(on["coins"], off["coins"], "金币同")
	var n: MapNode = on["n"]
	t.check(ChestPlacer.waiting(n), "宝箱等着开（不重做开箱）")
	for s in p:
		(s as RunState).dispose()


static func run_no_chest_and_core(t: TestCase) -> void:
	t.begin("MOD-189 · 不留箱的精英 / 已有箱 / 首领：额外一件随战利品，尸体正好多它一件；其余与关项那局相同")
	var c := TestSupport.load_content("free_mode")
	for case in [["elite", -1, false, "不留箱精英"], ["elite", 2, true, "已有箱精英"], ["core", -1, false, "首领"]]:
		var p := _pair(c)
		if bool(case[2]):
			for s in p:
				ChestPlacer.place_elite(_node(s), 1, &"ruins", &"", &"")     # 点上已经有一只没开的精英箱
		var on := _settle(p[0], {}, StringName(case[0]), int(case[1]))
		var off := _settle(p[1], {"loot.bounty": false}, StringName(case[0]), int(case[1]))
		t.check(bool(on["ok"]) and bool(off["ok"]), "%s：核对通过 %s" % [case[3], str(on.get("check", ""))])
		t.eq(String(on["route"]), B.ROUTE_LOOT, "%s：去向 = 战利品" % case[3])
		t.eq(_extra(on["corpse"], off["corpse"]), [String(on["final"])] if String(on["final"]) != "" else [], "%s：尸体多出来的正好是额外一件" % case[3])
		t.eq(_extra(off["corpse"], on["corpse"]), [], "%s：别的一件不少" % case[3])
		t.eq(on["coins"], off["coins"], "%s：金币同" % case[3])
		if bool(case[2]):
			t.eq([String(ChestPlacer.bonus_of(on["n"])), ChestPlacer.rarity_of(on["n"])], ["", 1], "%s：原来那只箱不动" % case[3])
		for s in p:
			(s as RunState).dispose()


static func run_regular_and_stream(t: TestCase) -> void:
	t.begin("MOD-189 · 普通敌人没有额外一件；额外一件走自己的随机流（节点种子 + bounty），与普通掉落、包、保底的流互不挪动")
	var c := TestSupport.load_content("free_mode")
	var p := _pair(c)
	var a := _settle(p[0], {}, &"battle", -1)
	t.eq([String(a["skip"]), String(a["route"])], [B.WHY_TYPE, B.ROUTE_NONE], "普通战：不给")
	var s: RunState = p[1]
	var n := _node(s, 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:bounty" % n.content_seed)
	var want := DropResolver.bounty_pick(s.events.drop_rule, s.items, &"elite", rng)
	var lk := Mod189Run.attach(s).look(n, &"elite", _ctx(s, 2))
	t.eq(String(lk["pick"]), String(want), "预演的那一件 = 独立流单独抽")
	t.eq(String(Mod189Run.attach(s).look(n, &"elite", _ctx(s, 2))["pick"]), String(want), "再看一次还是它（预演不推进流）")
	for x in p:
		(x as RunState).dispose()


static func run_empty_and_off(t: TestCase) -> void:
	t.begin("MOD-189 · 缺池 / 关项 / 坏值 / 交叉关闭：缺池不报错直接不给；关项只少这一件；坏值只停这一项；与地图关精英箱（MOD-07）交叉时额外一件改随战利品")
	var c := TestSupport.load_content("free_mode")
	var p := _pair(c)
	var s0: RunState = p[0]
	var held := s0.events.drop_rule
	s0.events.drop_rule = held.duplicate() as DropRule
	s0.events.drop_rule.bounty_weights = {"elite": {"5": 1}, "core": {}}
	var lk := Mod189Run.attach(s0).look(_node(s0), &"elite", _ctx(s0, 2))
	if B.live_rarities(s0.events, &"elite").is_empty():
		t.eq(String(lk["skip"]), B.WHY_EMPTY, "只配了没货的一档：缺池")
		var r := _settle(s0, {}, &"elite", 2)
		t.check(bool(r["ok"]) and String(r["chest"]) == "", "缺池：结算照常、箱里没有额外一件")
		t.check(s0.events.drop_rule.bounty_weights.has("elite"), "借来的规则还回去了")
	else:
		t.skip("这份内容第 5 档有货，缺池改用全空")
	s0.events.drop_rule = held
	var bad := Mod189Config.from({"loot.bounty": "yes"})
	t.eq([bad.on(Mod189Config.BOUNTY), bad.state_of(Mod189Config.BOUNTY)], [false, "invalid"], "坏值：只停这一项")
	var s1: RunState = p[1]
	s1.events.no_elite_chest = true
	var r2 := _settle(s1, {}, &"elite", 2)
	t.eq(String(r2["route"]), B.ROUTE_LOOT, "地图关精英箱：额外一件改随战利品")
	t.check(bool(r2["ok"]) and (r2["corpse"] as Array).has(String(r2["final"])), "尸体里有它 %s" % str(r2.get("check", "")))
	t.check(ChestPlacer.chest_of(r2["n"]).is_empty(), "不留箱")
	var p2 := _pair(c)
	(p2[0] as RunState).events.no_elite_chest = true
	var both := _settle(p2[0], {"loot.bounty": false}, &"elite", 2)
	t.eq([String(both["skip"]), String(both["route"]), bool(both["ok"])], [B.WHY_OFF, B.ROUTE_NONE, true], "两项都关：不给、不留箱、照常结算")
	for x in p + p2:
		(x as RunState).dispose()


static func run_replay_and_reload(t: TestCase) -> void:
	t.begin("MOD-189 · 同一场次重报 = 回放（不双投、不重抽、不再并战利品）；回执随档，两轮读回后再报仍回放；预演后点上变了 = stale")
	var c := TestSupport.load_content("free_mode")
	var p := _pair(c)
	var s: RunState = p[0]
	var r := _settle(s, {}, &"elite", -1)
	var m: Mod189Run = r["m"]
	var n: MapNode = r["n"]
	var commits := s.loot_commits
	var pending := s.pending_loot.item_count() if s.pending_loot != null else 0
	var fid := String(r["fight"])
	var again := m.settle(n, &"elite", n.content, _ctx(s, -1), fid)
	t.check(bool(again.get("replay", false)), "同一场再报：回放")
	t.eq([s.loot_commits, s.pending_loot.item_count() if s.pending_loot != null else 0], [commits, pending], "不再投战利品")
	var back := m
	for i in 2:
		back = Mod189Run.attach(s, JSON.parse_string(JSON.stringify(back.to_dict())))
		t.check(bool(back.settle(n, &"elite", n.content, _ctx(s, -1), fid).get("replay", false)), "第 %d 轮读回：仍回放" % (i + 1))
	t.eq(s.loot_commits, commits, "读回后也没多投")
	var s2: RunState = p[1]
	var n2 := _node(s2)
	var lk := Mod189Bounty.look(s2.events, n2, &"elite", _ctx(s2, 2), Mod189Config.from({}))
	ChestPlacer.place_elite(n2, 1, &"ruins", &"", &"")
	var st := Mod189Bounty.settle(s2.events, n2, &"elite", n2.content, _ctx(s2, 2), Mod189Config.from({}), lk["ticket"])
	t.eq(String(st["why"]), B.PREFIX + B.X_STALE, "预演后点上多了一只箱：stale，不结算")
	t.eq(s2.loot_commits, 0, "stale 不动")
	for x in p:
		(x as RunState).dispose()


static func run_fight_identity(t: TestCase) -> void:
	t.begin("MOD-189 · 补件（四线 #2090）：场次身份按事件首次捕获；已结战斗数变了重报仍回放；同点两场各算各的；序号随档不复用")
	var c := TestSupport.load_content("free_mode")
	var p := _pair(c)
	var s: RunState = p[0]
	var r := _settle(s, {}, &"elite", 2)
	var m: Mod189Run = r["m"]
	var n: MapNode = r["n"]
	var fid := String(r["fight"])
	var commits := s.loot_commits
	s.tally["battles_won"] = int(s.tally.get("battles_won", 0)) + 1
	var again := m.settle(n, &"elite", n.content, _ctx(s, 2), fid)
	t.eq([bool(again.get("replay", false)), s.loot_commits], [true, commits], "已结战斗数变了：同一身份重报仍回放，不再投")
	var fid2 := m.capture(n, &"elite")
	t.check(fid2 != fid, "同点第二场：新身份")
	var second := m.settle(n, &"elite", n.content, _ctx(s, 2), fid2)
	t.eq([bool(second.get("replay", false)), String(second.get("key", ""))], [false, fid2], "同点第二场：不被第一场吞掉")
	var back := Mod189Run.attach(s, JSON.parse_string(JSON.stringify(m.to_dict())))
	t.eq(back.seq, m.seq, "序号随档")
	t.check(back.capture(n, &"elite") != fid2 and not back.book.has(back.capture(n, &"elite")), "读回后再捕获：不复用旧序号")
	t.check(bool(back.settle(n, &"elite", n.content, _ctx(s, 2), fid).get("replay", false)) and bool(back.settle(n, &"elite", n.content, _ctx(s, 2), fid2).get("replay", false)), "读回后两场都回放")
	for x in p:
		(x as RunState).dispose()
