extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Trip := preload("res://tests/ui/test_q31_journal.gd")
const Trade := preload("res://tests/run/test_q39_caravan.gd")
const Journal := preload("res://ui/widgets/core_journal.gd")


static func frame_ruins(t: TestCase, root: Window) -> void:
	t.begin("Q30 正式准备页到回营")
	for value in [5, 2]:
		var samples := []
		for mode in ["before", "fight", "exit"]:
			var game = Setup._game(root, "q30")
			_trip(t, game, value, mode, samples)
			game.free()
			S.cleanup("q30")
		t.check(samples.size() == 3 and samples[0] == samples[1] and samples[1] == samples[2], "非核心与出口不变")


static func _trip(t: TestCase, game, value: int, mode: String, samples: Array) -> void:
	var f: GameFlow = game.flow
	preload("res://tests/run/p04_formal.gd").hold_later(f.items)     # 固定种子：后来才进随机池的道具先拿掉
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(f.enemies)     # RUINS-BOSS-03
	if mode == "before":
		f.meta.core_journal = CoreEncounter.merge({}, {"chapter":"free_mode","enemy":"grand_magus"})
	if mode != "before":
		f.meta.core_clears.append(&"free_mode")
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false,"准备页")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var n := Q._core(r)
	var other := []
	for id in r.map.node_ids():
		var x := r.map.get_node(id)
		if x != n:
			var c: Dictionary = x.content.duplicate(true)
			c.erase(PuzzleSpot.KEY)     # SEARCH-01：首胜后首领的机关占住几个点，那几个点不换成架子、枯井、兽窝
			other.append([x.id, x.type, c])
	var digest := JSON.stringify(other).sha256_text()
	samples.append(digest)
	var preview := Q._read(t, r, n)
	print("Q30 ",mode," seed=",value," ",r.difficulty_id," ",n.content.enemy," ",preview," other=",digest)
	if mode == "before":
		t.eq(n.content.enemy, "warden", "原图身份")
		if value == 5:
			_fallback(t,r,n)
		return
	var mage := value == 5
	t.eq(n.content.enemy, "grand_magus" if mage else "core_guardian", "首胜后实际身份")
	t.check(not preview.is_empty() and f.meta.core_journal.is_empty(), "查看不写图鉴")
	var original := n.content.duplicate(true)
	t.check(RuinsCore.valid(r, original), "可编译实装")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助配装")
	if mode == "exit":
		var done := Trade._exit(f, n.id)
		print("Q30 bypass ",r.travel.history," ",done)
		t.check(done and f.meta.core_journal.is_empty(), "离场不记")
		return
	if not Trip._walk(f,n.id) or f.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "到核心")
		return
	print("Q30 path ",r.travel.history)
	if mage:
		t.check(f.save_and_quit() and f.continue_run(), "待战续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(1)
	t.eq(n.content.items, original.items, "不重抽")
	var fights: Array[BattleResult] = []
	r.events.battle_finished.connect(func(_n, result, _won):fights.append(result))
	if not f.start_battle() or fights.is_empty():
		t.check(false, "开战")
		return
	var spec: CombatantSpec = r.events.last_battle.enemy
	t.eq(r.events.last_battle.content.enemy, original.enemy, "预告与实战敌人相同")
	# JSON 续玩后坐标和次数可能变为浮点数，统一经相同存档格式比较。
	var actual: Array = r.events.last_battle.content.items
	t.eq(JSON.parse_string(JSON.stringify(actual)), JSON.parse_string(JSON.stringify(original.items)), "预告与实战装备相同")
	print("Q30 board ", JSON.stringify(actual))
	var fired := []
	var block := 0
	var staff := {}
	for it in spec.items:
		if it.def_id == &"grand_magus_staff":
			staff[it.source_uid] = true
	for ev in fights[0].log:
		if ev.name != BattleEvent.DAMAGE:
			continue
		if ev.side == 1:
			block = maxi(block,ev.get_int(&"block"))
		elif ev.get_int(&"source_side") == 1 and staff.has(ev.get_int(&"uid")):
			fired.append(ev.get_name(&"type"))
	var cycle := RuinsCore.crystals(spec, r.items)
	print("Q30 block=",block," fired=",fired," cycle=",cycle," winner=",fights[0].winner)
	if mage:
		var owned: int = actual.filter(func(e: Dictionary) -> bool: return r.items.get_def(StringName(String(e["id"]))).has_tag(&"crystal")).size()
		t.check(cycle.size() == 3 and owned > 3, "杖上三颗，身上另有备用晶石（共 %d 颗）" % owned)
		t.eq(preview.count(" → "), 3, "预告只列装在杖上的三颗，不列备用的")
		for one in cycle:
			t.check(preview.contains("%s → %s" % [r.items.get_def(one.id).display_name, DamageTypes.name_of(one.type)]), "预告有装着的 %s" % one.id)
		t.check(not fired.is_empty() and not cycle.is_empty() and fired[0] == cycle[0].type and preview.contains(DamageTypes.name_of(fired[0])), "命中与预告")
	else:
		t.check(block > 0, "实战格挡")
	t.eq(fights[0].winner,1 if mage else 0,"胜负")
	var screen = game.overlay()
	screen._end_intro()
	screen.view().skip_to_end()
	screen.proceed()
	S.settle(f)
	if f.result == null:
		t.check(false,"局终")
		return
	f.finish_result()
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	print("Q30 camp ",Journal.entries(f)," funds=",f.meta.funds," clear=",f.meta.core_clears)
	t.check(camp._journal_page.visible and f.meta.core_journal.get("free_mode",{}).has(original.enemy), "真实身份入册")
	t.eq(f.meta.core_clears.count(&"free_mode"),1,"不重发首胜")


static func _fallback(t: TestCase, r: RunState, n: MapNode) -> void:
	t.eq(RuinsCore.guardian_weight({}), 65, "未见")
	t.eq(RuinsCore.guardian_weight({"grand_magus":{}}), 70, "只见导师")
	t.eq(RuinsCore.guardian_weight({"core_guardian":{}}), 30, "只见守卫")
	t.eq(RuinsCore.guardian_weight({"core_guardian":{}, "grand_magus":{}}), 50, "均已见")
	var initial := n.content.duplicate(true)
	var source := r.pool
	var limited := source.duplicate() as EnemyPool
	r.pool = limited
	for id in [&"core_guardian", &"grand_magus", &""]:
		limited.entries = source.entries.filter(func(e):return e.enemy == id)
		RuinsCore.apply(r, r.difficulty, {})
		print("Q30 only=",id," got=",n.content.enemy)
		if id == &"":
			t.eq(n.content, initial, "无候选退回")
		else:
			t.eq(n.content.enemy, id, "单候选")
		n.content = initial.duplicate(true)
	r.pool = source
