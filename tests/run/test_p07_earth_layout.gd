## P07-1M try the earth batch just dealt with this run's own bag ([P07EarthLayout]): samples from a real
## new run (tools/p07/earth_layout.gd: free mode, standard kit placed by the start call, first character,
## earth); what may open (opening, level-up, short pool, stone) and what may not (regular pick, batch not
## dealt, select first, faith-change repick, generic fallback, faithless, no earth card, no run); every look
## starts from the same unpicked start and matches a run that never opened the practice; moves (legal,
## rotation, off the board, no bag, push out, undo, restore, stone locked) and the edge / inner trade;
## previewed then picked = just picked (whole run, next batch, save and load); any change to the live run
## (reroll with the same cards, pick, moved item, ground item, faith) makes it stale and refuses everything;
## the sample runs, the item uid counter and the global random stream stay as they were.
extends RefCounted

const L := preload("res://core/run/faith/p07_earth_layout.gd")
const TOOL := preload("res://tools/p07/earth_layout.gd")
const ROCK := &"god_earth_rock"
const LIGHT := &"god_earth_light"
const PILLAR := &"god_earth_pillar"
const ECHO := &"god_earth_echo"
const SWORD := TOOL.SWORD
const SALVE := TOOL.SALVE
const BANDAGE := TOOL.BANDAGE
const RATION := TOOL.RATION


static func _gain(p, uid: int, k: String, layout: GridInventory = null) -> int:
	for row in p.gains(p.start if layout == null else layout):
		if int(row["uid"]) == uid:
			return int(row[k])
	return 0


static func _change(p, uid: int) -> Dictionary:
	for row in p.changes():
		if int(row["uid"]) == uid:
			return row
	return {}


static func _sn(a: Array) -> Array:
	return a.map(func(x): return StringName(x))


static func run_samples(t: TestCase) -> void:
	t.begin("P07-1M · 样例：真实开局（自由模式、标准行囊由开局放好、第一个角色、大地），开局批次照发出的顺序；升级样例真的拿过牌；十份样例各自能不能开")
	var samples := TOOL.make_samples()
	t.eq(samples.size(), TOOL.OPEN.size() + TOOL.SHUT.size(), "十份样例都开得出来")
	var opening := TOOL.sample(samples, "opening")
	var line := TOOL.describe_run(opening, "standard")
	print("   ", line)
	t.check(opening.run_seed == 1 and opening.chapter.id == &"free_mode" and opening.character != null and opening.board.size == Vector2i(7, 6), "开局：种子 1、自由模式、有角色、7×6 背包（%s）" % line)
	var pieces: Array = []
	for inst: ItemInstance in opening.board.items():
		pieces.append([inst.uid, String(inst.def.id), inst.origin])
	t.eq(pieces.slice(4), [[SWORD, "shortsword", Vector2i(0, 0)], [SALVE, "salve", Vector2i(1, 0)], [BANDAGE, "bandage", Vector2i(2, 0)], [RATION, "ration", Vector2i(3, 0)]],
		"行囊里四件装备（四个皮包之后）在开局放的格子")
	var lv := LevelModule.of(opening)
	var can := lv.rules().card_ids().filter(func(id: StringName) -> bool: return lv.rules().is_qual(id) and lv.eligible(id))
	t.eq([lv.offer_ids.size(), lv.draws, bool(lv.current_pick().get("qual", false))], [can.size(), 1, true], "开局：欠一张大地质变，能出的全发出来了（抽过一次）")
	var p := L.open(opening)
	t.eq(Array(p.cards), _sn(lv.offer_ids), "试摆的牌 = 发出的这一批，顺序不变")
	t.check([ROCK, LIGHT, PILLAR, ECHO].all(func(c: StringName) -> bool: return p.cards.has(c)), "磐石、举重若轻、支柱、大地回响都在")
	p.close()
	var up := LevelModule.of(TOOL.sample(samples, "levelup"))
	t.check(up.count_of(ROCK) == 1 and up.level() == TOOL.LEVEL and bool(up.current_pick().get("qual", false)) and up.offer_ids.size() == 3,
		"升级样例：磐石已拿，第 %d 级，下一个大地质变已发（%s）" % [TOOL.LEVEL, up.offer_ids])
	var want := {"opening": "", "levelup": "", "short": "", "stone": "", "normal": L.R_NORMAL, "not_dealt": L.R_NOT_DEALT,
		"select": L.R_SPECIAL, "repick": L.R_REPICK, "generic": L.R_GENERIC, "faithless": L.R_NOT_EARTH}
	for s in samples:
		var why := L.why_not(s["run"])
		t.eq(why, want[s["key"]], "%s：%s" % [s["key"], "能开" if why == "" else why])
		t.eq(L.open(s["run"]) == null, why != "", "%s：打不开时 open 给 null" % s["key"])
	TOOL.dispose(samples)


static func run_refuse(t: TestCase) -> void:
	t.begin("P07-1M · 不该开的情形：没有局、局已结束、批次里没有大地牌、普通 / 选定 / 改信仰重选 / 通用兜底 / 没信仰；打不开时什么都不复制")
	var samples := TOOL.make_samples()
	var opening := TOOL.sample(samples, "opening")
	t.eq(L.why_not(null), L.R_NO_RUN, "没有局")
	var none := TOOL.full_copy(opening)
	LevelModule.of(none).offer_ids.assign(["card_vitality", "card_hp_pct"])
	t.eq(L.why_not(none), L.R_NO_CARD, "这一批里没有大地牌：不开")
	none.dispose()
	var shut := ["normal", "not_dealt", "select", "repick", "generic", "faithless"]
	for key in shut:
		var r := TOOL.sample(samples, key)
		var before := JSON.stringify(r.to_dict())
		var uid0 := ItemInstance._next_uid
		t.check(L.open(r) == null and JSON.stringify(r.to_dict()) == before and ItemInstance._next_uid == uid0, "%s：不开，局和编号计数器不动" % key)
	var generic := LevelModule.of(TOOL.sample(samples, "generic"))
	t.check(bool(generic.current_pick().get("generic", false)) and not generic.offer_ids.is_empty(), "通用兜底样例：这一格确实发的是通用牌（%s）" % [generic.offer_ids])
	TOOL.dispose(samples)


static func run_look(t: TestCase) -> void:
	t.begin("P07-1M · 点牌：每次都从同一份没选的开局拿牌；看谁得到多少；不在这一批的牌拒绝；换牌摆法保留；再点收起；原局不动")
	var samples := TOOL.make_samples()
	var opening := TOOL.sample(samples, "opening")
	var before := JSON.stringify(opening.to_dict())
	var p := L.open(opening)
	var rep := p.look(ROCK)
	t.check(p.shown == ROCK and not rep.is_empty() and p.picked().count_of(ROCK) == 1 and p.level().count_of(ROCK) == 0, "点磐石：另一份副本真拿了，试摆局还没拿")
	t.eq([_gain(p, SWORD, "armor"), _gain(p, SALVE, "armor"), _gain(p, BANDAGE, "armor"), _gain(p, RATION, "armor")], [24, 8, 8, 8], "磐石在原摆法：短剑 +24、伤药 / 纱布 / 口粮各 +8（都贴边）")
	t.eq(int(rep["start"]["with"]["armor"]) - int(rep["start"]["without"]["armor"]), 48, "合计护甲 +48")
	var first := JSON.stringify(p.picked().to_dict())
	p.look(LIGHT)
	t.check(p.shown == LIGHT and p.gains(p.start).is_empty() and p.picked().count_of(ROCK) == 0 and p.picked().count_of(LIGHT) == 1, "换举重若轻：从没选的开局重新拿，不带着磐石；没有按件的数")
	p.look(ROCK)
	t.eq(JSON.stringify(p.picked().to_dict()), first, "再点磐石：和第一次拿到的一模一样（同一份没选的开局）")
	t.check(p.look(&"card_marcus_front").is_empty() and p.reason == L.R_NOT_IN_BATCH and p.shown == ROCK, "不在这一批的牌：拒绝，仍显示磐石")
	t.check(p.move(SWORD, Vector2i(1, 1), 0), "挪短剑")
	p.look(PILLAR)
	t.check(p.shown == PILLAR and p.board.get_item(SWORD).origin == Vector2i(1, 1), "换支柱：摆法保留")
	p.unlook()
	t.check(p.shown == &"" and p.picked() == null and p.report().is_empty() and p.gains(p.board).is_empty(), "收起：没有显示的牌")
	p.close()
	t.eq(JSON.stringify(opening.to_dict()), before, "原局一字不动")
	TOOL.dispose(samples)


static func run_moves(t: TestCase) -> void:
	t.begin("P07-1M · 挪动：合法、旋转、出界、没有包的格子、挤出到暂存、撤销、恢复原布局；石化的不能动也不能被压；贴边换磐石护甲、往里换支柱增益")
	var samples := TOOL.make_samples()
	var opening := TOOL.sample(samples, "opening")
	var p := L.open(opening)
	p.look(ROCK)
	t.check(p.move(SWORD, Vector2i(1, 1), 0) and EarthHeaven.roles(p.board, true)[SWORD] == EarthHeaven.PILLAR, "短剑往里一格：大地 → 支柱")
	var row := _change(p, SWORD)
	t.check(row["lost"] and int(row["was"]["armor"]) == 24 and int(row["now"]["armor"]) == 0, "磐石：短剑失去 24 护甲")
	p.look(PILLAR)
	row = _change(p, SWORD)
	t.check(row["gained"] and int(row["now"]["boons"]) == EarthHeavenPerk.pillar_stacks(p.picked()) and int(row["now"]["boons"]) > 0 and p.gains(p.start).is_empty(),
		"支柱：原摆法谁都没有，往里后短剑拿 %d 层随机增益" % int(row["now"]["boons"]))
	t.check(p.move(SWORD, Vector2i(1, 1), 1) and p.board.get_item(SWORD).rotation == 1 and EarthHeaven.roles(p.board, true)[SWORD] == EarthHeaven.PILLAR, "原地转平：仍是支柱")
	t.check(not p.move(SWORD, Vector2i(5, 4), 1) and p.reason == "trial.invalid" and p.board.get_item(SWORD).origin == Vector2i(1, 1), "伸出棋盘：拒绝，没动")
	t.check(not p.move(BANDAGE, Vector2i(6, 0), 0) and p.reason == "trial.invalid", "放到没有包的那一列：拒绝")
	t.check(p.move(RATION, Vector2i(2, 0), 0) and p.bench() == [BANDAGE], "口粮压到纱布上：纱布被挤到暂存")
	t.eq(_change(p, BANDAGE).get("role", &"x"), &"", "纱布在对比里是「不在背包里」")
	t.check(p.undo() and p.bench().is_empty() and p.board.get_item(RATION).origin == Vector2i(3, 0), "撤销：纱布、口粮回原位")
	p.restore()
	t.check(JSON.stringify(p.board.to_dict()) == JSON.stringify(p.start.to_dict()) and not p.undo() and p.shown == PILLAR, "恢复原布局：和本局背包一样，撤销记录清空，牌还显示着")
	p.close()
	var stone := TOOL.sample(samples, "stone")
	var s := L.open(stone)
	t.check(stone.board.get_item(SWORD).is_stone() and not s.move(SWORD, Vector2i(1, 1), 0) and s.reason == "trial.locked", "石化的短剑：不能动")
	t.check(not s.move(SALVE, Vector2i(0, 1), 0) and s.reason == "trial.locked" and s.board.get_item(SWORD).origin == Vector2i(0, 0), "也不能把伤药压上去")
	s.close()
	TOOL.dispose(samples)


static func run_control(t: TestCase) -> void:
	t.begin("P07-1M · 对照：没开过试摆的局，同一摆法真拿同一张牌，得到的数和试摆写的一样（四份能开的样例 × 每张牌 × 原摆法与挪过的摆法）")
	var samples := TOOL.make_samples()
	for key in TOOL.OPEN:
		var src := TOOL.sample(samples, key)
		var p := L.open(src)
		for cid in p.cards:
			p.restore()
			p.look(cid)
			var a := L.control(src, cid, p.start)
			t.eq(JSON.stringify(a), JSON.stringify(p.report()["start"]["with"]), "%s %s：原摆法一样" % [key, cid])
			if key != "stone":
				p.move(SWORD, Vector2i(1, 1), 0)
			p.move(SALVE, Vector2i(3, 2), 0)
			var b := L.control(src, cid, p.board)
			t.eq(JSON.stringify(b), JSON.stringify(p.report()["now"]["with"]), "%s %s：挪过的摆法一样" % [key, cid])
		p.close()
	TOOL.dispose(samples)


static func run_compare(t: TestCase) -> void:
	t.begin("P07-1M · 预览过再选 = 直接选：整局（背包、等级、重抽次数、抽牌计数、随机流）、下一批、存读档都一样")
	var samples := TOOL.make_samples()
	for key in ["opening", "levelup"]:
		var src := TOOL.sample(samples, key)
		var a := TOOL.full_copy(src)
		var b := TOOL.full_copy(src)
		var p := L.open(a)
		for cid in p.cards:
			p.look(cid)
			p.move(SALVE, Vector2i(3, 2), 0)
		p.move(RATION, Vector2i(2, 0), 0)
		p.undo()
		p.restore()
		p.close()
		t.eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "%s：试摆后、选之前整局一样" % key)
		var la := LevelModule.of(a)
		var lb := LevelModule.of(b)
		var cid: StringName = la.offer()[1]
		la.pick(la.offer().find(cid))
		lb.pick(lb.offer().find(cid))
		t.eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "%s：都选 %s 后整局一样" % [key, cid])
		t.eq([la.rerolls_used, la.draws, la.count_of(cid)], [lb.rerolls_used, lb.draws, lb.count_of(cid)], "%s：重抽次数、抽牌计数、拿到的牌一样" % key)
		var na := TOOL._next_batch(a)
		var nb := TOOL._next_batch(b)
		t.check(na == nb and not na.is_empty(), "%s：下一批一样（%s）" % [key, na])
		var saved := ItemInstance._next_uid
		var ra := RunState.from_dict(a.to_dict(), a.chapter, a.items, a.enemies, a.sets)
		var rb := RunState.from_dict(b.to_dict(), b.chapter, b.items, b.enemies, b.sets)
		ItemInstance._next_uid = saved
		t.eq(JSON.stringify(ra.to_dict()), JSON.stringify(rb.to_dict()), "%s：存档再读出来一样" % key)
		for r in [a, b, ra, rb]:
			(r as RunState).dispose()
	TOOL.dispose(samples)


static func run_stale(t: TestCase) -> void:
	t.begin("P07-1M · 失效：本局换了一批（哪怕牌一样）、真选了、挪了背包、动了地上的东西、换了信仰、关掉，之后一律拒绝，不能盖到新状态上")
	var samples := TOOL.make_samples()
	var short := TOOL.full_copy(TOOL.sample(samples, "short"))
	short.faith_rerolls = 1
	var p := L.open(short)
	var old_ids: Array = p.cards.duplicate()
	p.look(ECHO)
	t.check(LevelModule.of(short).reroll(), "本局重抽（牌池只剩两张）")
	var new_ids := _sn(LevelModule.of(short).offer_ids)
	new_ids.sort()
	old_ids.sort()
	t.eq(new_ids, old_ids, "新一批还是这两张牌")
	t.check(p.look(LIGHT).is_empty() and p.reason == L.R_STALE and p.is_closed() and p.shown == &"" and p.picked() == null, "同一张牌跨批次：拒绝，试摆丢掉")
	t.check(not p.move(SALVE, Vector2i(3, 2), 0) and p.reason == "trial.stale" and not p.undo(), "之后挪、撤销都拒绝")
	short.dispose()
	var cases := ["pick", "board", "ground", "faith", "close"]
	for c in cases:
		var r := TOOL.full_copy(TOOL.sample(samples, "opening"))
		var q := L.open(r)
		q.look(ROCK)
		match c:
			"pick":
				LevelModule.of(r).pick(0)
			"board":
				var inst := r.board.remove(RATION)
				r.board.place(inst, Vector2i(4, 1), 0)
			"ground":
				var saved := ItemInstance._next_uid
				r.storage.admit(ItemInstance.create(r.items.get_def(&"ration")))
				ItemInstance._next_uid = saved
			"faith":
				r.selected_faith = &"hunt"
			"close":
				q.close()
		t.check(q.stale_reason() == L.R_STALE and not q.check_live() and q.look(PILLAR).is_empty() and q.reason == L.R_STALE, "%s：失效，点牌拒绝" % c)
		var board := JSON.stringify(q.board.to_dict())
		q.restore()
		t.check(not q.confirm() and JSON.stringify(q.board.to_dict()) == board, "%s：恢复不动、确认一律拒绝" % c)
		r.dispose()
	TOOL.dispose(samples)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1M · 隔离：试摆用的是副本的物件（同编号、不同对象）；整套操作后样例局、物品编号计数器、全局随机流都不动")
	var samples := TOOL.make_samples()
	var snap := TOOL.snapshot(samples)
	var uid0 := ItemInstance._next_uid
	seed(5151)
	var r0 := randi()
	seed(5151)
	var src := TOOL.sample(samples, "opening")
	var p := L.open(src)
	t.check(p.item(SWORD) != src.board.get_item(SWORD) and p.board.get_item(SWORD) != src.board.get_item(SWORD) and p.item(SWORD).uid == SWORD, "短剑：同编号，不是本局那一件")
	p.move(SWORD, Vector2i(1, 1), 0)
	t.eq(src.board.get_item(SWORD).origin, Vector2i(0, 0), "试摆里挪动，本局那件不动")
	p.close()
	for key in TOOL.OPEN:
		var q := L.open(TOOL.sample(samples, key))
		for cid in q.cards:
			q.look(cid)
			q.move(SALVE, Vector2i(3, 2), 0)
			q.undo()
		q.restore()
		q.close()
	t.eq(randi(), r0, "全局随机流没动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器没动")
	t.eq(TOOL.snapshot(samples), snap, "十份样例局（整局存档格式）原样")
	TOOL.dispose(samples)
