extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Trip := preload("res://tests/ui/test_q31_journal.gd")
const Trade := preload("res://tests/run/test_q39_caravan.gd")
const Journal := preload("res://ui/widgets/core_journal.gd")


static func frame_hourglass(t: TestCase, root: Window) -> void:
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
	if mode == "before":
		f.meta.core_journal = CoreEncounter.merge({}, {"chapter":"clockwork_hourglass","enemy":"pendulum_foreman"})
	if mode != "before":
		f.meta.core_clears.append(&"clockwork_hourglass")
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"clockwork_hourglass":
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
		t.eq(n.content.enemy, "great_clock", "原图身份")
		if value == 5:
			_fallback(t,r,n)
		t.check(not preview.contains("换向"), "无额外效果")
		return
	var foreman := value == 2
	t.eq(n.content.enemy, "pendulum_foreman" if foreman else "great_clock", "首胜后实际身份")
	t.check(not preview.is_empty() and f.meta.core_journal.is_empty(), "查看不写图鉴")
	t.eq(preview.contains("换向"), foreman, "仅监工明示换向")
	var original := n.content.duplicate(true)
	t.check(HourglassCore.valid(r, original), "可编译实装")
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
	if foreman:
		for item in r.board.items():
			if item.def.id == &"chana":
				t.check(InventoryService.transfer_auto(r.board,item.uid,r.storage), "收回赶路武器")
		var blade := ItemInstance.create(f.items.get_def(&"mithril_sword"))
		t.check(r.storage.admit(blade) and r.equip(blade.uid), "高单击与短剑同场")
		t.check(f.save_and_quit() and f.continue_run(), "待战续玩")
		r = f.run
		n = Q._core(r)
		r.player_baseline = CombatantBaseline.with_hp(10000)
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
	var fight := fights[0]
	var phases := []
	var heavy := false
	var quick := false
	var blade_fired := false
	var blades := {}
	for it in spec.items:
		if it.def_id == &"pendulum_blade":
			blades[it.source_uid] = true
	for ev in fight.log:
		if ev.name == BattleEvent.DAMAGE and ev.side == 0 and blades.has(ev.get_int(&"uid")):
			blade_fired = true
		if ev.name == BattleEvent.DAMAGE and ev.side == 1 and ev.get_bool(&"direct"):
			var p := ev.get_int(&"pendulum")
			if p != 0:
				phases.append(p)
				if p < 0 and ev.get_int(&"raw") == 38 * StatMath.ONE and ev.get_int(&"amount") > 0:
					heavy = true
				if p > 0 and ev.get_int(&"raw") == 8 * StatMath.ONE and ev.get_int(&"amount") > 0:
					quick = true
			print("swing ", ev.time," ",ev.payload)
	print("winner ",fight.winner," phases ",phases)
	var text := _log(fight)
	if foreman:
		t.check(heavy and quick and blade_fired,"重击穿正摆、短剑抢反摆、钟摆刃实际发动")
		t.check(fight.duration > 8 * StatMath.ONE and phases.has(6 * StatMath.ONE) and phases.count(-2 * StatMath.ONE) > 1,"跨两个窗口")
		t.check(text.contains("正摆") and text.contains("反摆首击"),"战记说明")
	else:
		t.check(phases.is_empty() and not text.contains("正摆"),"大钟不换向")
	var screen = game.overlay()
	screen._end_intro()
	if foreman:
		for i in 5000:
			if screen.verdict_shown():
				break
			screen.view()._process(0.1)
	else:
		screen.view().skip_to_end()
	t.eq(fight.winner,0,"战胜核心")
	if foreman:
		var replay := BattleView.new()
		game.add_child(replay)
		var saved := BattleResult.from_dict(fight.to_dict(),fight.buffs)
		replay.play(saved)
		replay.skip_to_end()
		t.check(replay.ended_by_jump and _log(saved) == text, "同场读回跳过")
		replay.free()
	t.check(screen.verdict_shown() and _log(fight) == text, "重开战记一致")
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
	t.check(camp._journal_page.visible and f.meta.core_journal.get("clockwork_hourglass",{}).has(original.enemy), "真实身份入册")
	t.eq(f.meta.core_clears.count(&"clockwork_hourglass"),1,"不重发首胜")


static func _log(fight: BattleResult) -> String:
	var lines: Array[String] = []
	for line in BattleNarrator.lines(fight, ["玩家","核心"]):
		lines.append(BattleNarrator.plain(line))
	return "\n".join(lines)


static func _fallback(t: TestCase, r: RunState, n: MapNode) -> void:
	var db := r.enemies
	var original := n.content.duplicate(true)
	r.enemies = EnemyDatabase.new()
	HourglassCore.apply(r,r.difficulty,{})
	t.eq(n.content,original,"全无保持原状")
	r.enemies.register_enemy(db.enemy(&"pendulum_foreman"))
	HourglassCore.apply(r,r.difficulty,{})
	t.eq(n.content.enemy,"pendulum_foreman","唯一有效候选")
	r.enemies = db
	n.content = original
