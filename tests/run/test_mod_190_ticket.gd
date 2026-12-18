## MOD-190：首领制式券与实物战利品分账（真实 free_mode 开局 + 真实 MetaState.absorb；原入口 = NodeEvents._settle_won / RunResult / MetaState.absorb）。
## 同种子两局对照（开 / 关授券）：普通掉落、金币、首领倒下逐项相同，只差局内那张券。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Grid := preload("res://tests/meta/test_meta_grid.gd")
const K := preload("res://core/run/mod_190/mod190_ticket.gd")
const TID := "ticket_standard"


static func _node(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var nd := s.map.get_node(id)
		if nd.type == &"battle" and EnemyKit.has_enemy(nd.content):
			return nd
	return null


static func _win(s: RunState, cfg: Dictionary, type: StringName = &"core") -> Dictionary:
	var m := Mod190Run.attach(s)
	m.cfg = Mod190Config.from(cfg)
	var n := _node(s)
	var box := {"corpse": []}
	var cb := func(_x: MapNode, g: GridInventory) -> void:
		var ids: Array = []
		for raw in g.items():
			ids.append(String((raw as ItemInstance).def.id))
		ids.sort()
		box["corpse"] = ids
	s.events.loot_ready.connect(cb)
	var f0 := s.wallet.balance
	var r := m.settle(n, type, n.content, s.events._loot_ctx())
	s.events.loot_ready.disconnect(cb)
	r["coins"] = s.wallet.balance - f0
	r["corpse"] = box["corpse"]
	r["m"] = m
	r["n"] = n
	return r


static func _tally(s: RunState) -> int:
	return int(s.tally.get(K.tally_key(TID), 0))


static func run_grant_and_off(t: TestCase) -> void:
	t.begin("MOD-190 · 核心首领：授券一张进局内计数（不进尸体），通知一次；关项那局只少这张券，尸体、金币、首领倒下逐项相同")
	var c := TestSupport.load_content("free_mode")
	t.eq(String(c.chapter.boss_ticket), TID, "本章配的是制式券")
	var a := CS._start(c, null)
	var b := CS._start(c, null)
	var on := _win(a, {})
	var off := _win(b, {"loot.boss_ticket": false})
	t.check(bool(on["ok"]) and bool(off["ok"]), "两边核对通过 %s %s" % [str(on.get("check", "")), str(off.get("check", ""))])
	t.eq([int(on["granted"]), int(on["notice"]), _tally(a)], [1, 1, 1], "开：授一张、通知一次、局内计数 1")
	t.eq([int(off["granted"]), int(off["notice"]), _tally(b), String(off["skip"])], [0, 0, 0, K.WHY_OFF], "关：不授、不通知")
	t.eq(on["corpse"], off["corpse"], "尸体一件不差（券不进尸体）")
	t.eq(on["coins"], off["coins"], "金币同")
	t.eq([a.boss_cleared, b.boss_cleared], [true, true], "首领倒下照常")
	t.eq(String(b.events.boss_ticket), TID, "关项打完 boss_ticket 还原")
	a.dispose()
	b.dispose()


static func run_missing_and_regular(t: TestCase) -> void:
	t.begin("MOD-190 · 缺定义 / 非核心 / 关战利品：缺定义不授（与原入口同）；普通战不授；掉落规则关了照样授券")
	var c := TestSupport.load_content("free_mode")
	var s := CS._start(c, null)
	s.events.boss_ticket = &"no_such_ticket"
	var r := _win(s, {})
	t.eq([String(r["skip"]), int(r["granted"]), bool(r["ok"])], [K.WHY_MISSING, 0, true], "缺定义：不授")
	s.dispose()
	var s2 := CS._start(c, null)
	var r2 := _win(s2, {}, &"battle")
	t.eq([String(r2["skip"]), _tally(s2)], [K.WHY_NOT_CORE, 0], "普通战：不授")
	s2.dispose()
	var s3 := CS._start(c, null)
	s3.events.drop_rule = null
	var r3 := _win(s3, {})
	t.eq([int(r3["granted"]), _tally(s3), bool(r3["ok"])], [1, 1, true], "掉落规则关：券照授")
	t.eq(r3["corpse"], [], "尸体是空的")
	s3.dispose()
	var bad := Mod190Config.from({"loot.boss_ticket": 1})
	t.eq([bad.on(Mod190Config.BOSS_TICKET), bad.state_of(Mod190Config.BOSS_TICKET)], [false, "invalid"], "坏值只停这一项")


static func run_notice_and_replay(t: TestCase) -> void:
	t.begin("MOD-190 · 重复通知不记数；同一来源再报 = 回放（不再授、不再投）；回执两轮读回后仍回放；关时打的那场读档后开项也不补授")
	var c := TestSupport.load_content("free_mode")
	var s := CS._start(c, null)
	var r := _win(s, {})
	var m: Mod190Run = r["m"]
	var n: MapNode = r["n"]
	s.events.ticket_won.emit(n, StringName(TID))
	t.eq(_tally(s), 1, "多发一次通知：计数不变")
	var commits := s.loot_commits
	t.check(bool(m.settle(n, &"core", n.content).get("replay", false)), "同一来源再报：回放")
	t.eq([_tally(s), s.loot_commits], [1, commits], "不再授、不再投")
	var back := m
	for i in 2:
		back = Mod190Run.attach(s, JSON.parse_string(JSON.stringify(back.to_dict())))
		t.check(bool(back.settle(n, &"core", n.content).get("replay", false)), "第 %d 轮读回：回放" % (i + 1))
	t.eq(_tally(s), 1, "读回后也不多授")
	s.dispose()
	var s2 := CS._start(c, null)
	s2.tally[K.tally_key(TID)] = 1     # 之前那场已经授过一张（既有凭据）
	var off := _win(s2, {"loot.boss_ticket": false})
	t.eq([_tally(s2), String(off["skip"])], [1, K.WHY_OFF], "关项：已有的一张不丢，这一场不授")
	var re := Mod190Run.attach(s2, JSON.parse_string(JSON.stringify((off["m"] as Mod190Run).to_dict())))
	re.cfg = Mod190Config.from({})
	var again := re.settle(off["n"], &"core", (off["n"] as MapNode).content)
	t.check(bool(again.get("replay", false)) and _tally(s2) == 1, "读档后开项：那场回放，不补授")
	t.eq(re.rows()[0]["skip"], K.WHY_OFF, "按来源的账写着：关项没授")
	s2.dispose()


static func _meta(c: TestSupport.Content) -> MetaState:
	var m := MetaState.new(c.meta_rules)
	m.add_ticket(StringName(TID), 2)
	return m


static func run_absorb_split(t: TestCase) -> void:
	t.begin("MOD-190 · 入券夹分账：战败 = 只进局内授的券；撤离 = 授的券 + 带出的实物券（按 UID、摞数），不占仓库格；重复结算不再加；券价与出发扣券不动")
	var c := Grid._content()
	var def := c.items.get_def(StringName(TID))
	var price := ItemValue.of(def)
	for extracted in [false, true]:
		var s := Grid._extracted(c, 31, Grid._kit(c))     # 标准开局套装（带包）
		if not extracted:
			s.phase = RunState.Phase.DEFEATED
			s.end_reason = &"vitality_depleted"
		_win(s, {})
		var inst := ItemInstance.create(def, 0)
		t.check(s.board.try_add(inst), "随身一张实物券")
		var res := RunResult.estimate(s, extracted)
		var meta := _meta(c)
		var p := K.preview(res, meta)
		var froms: Array = []
		for row in p["rows"]:
			froms.append(String(row["from"]))
		t.eq(froms, ["credit", "carried"] if extracted else ["credit"], "%s：分列 %s" % ["撤离" if extracted else "战败", str(froms)])
		t.eq(int((p["want"] as Dictionary).get(TID, 0)), 2 if extracted else 1, "预期增量")
		meta.absorb(res)
		var ck := K.check(meta, p)
		t.check(bool(ck["ok"]), "原 absorb 之后核对通过 %s" % str(ck["check"]))
		t.eq(meta.ticket_count(StringName(TID)), 2 + (2 if extracted else 1), "券夹 = 原 2 张 + 增量")
		var p2 := K.preview(res, meta)
		t.check(bool(p2["dup"]), "同一局再结算：预演认出重复")
		meta.absorb(res)
		t.check(bool(K.check(meta, p2)["ok"]), "重复结算不再加")
		t.eq(ItemValue.of(def), price, "券价不变")
		s.dispose()
