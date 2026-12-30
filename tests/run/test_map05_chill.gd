extends RefCounted
## MAP05-B 寒意与火堆：3 步升 1 级、5 级后改扣体力、踏上休息点清零；0～5 级开战分别带 0～10 层【寒冷】；
## 火堆的预告和点火后一致、点完就存、读档拿不回燃料、存不进去整笔退回；放不进去的有原因；
## 没点着的原位退回、放不下落地；没写规则的章节什么都没有。

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "map05_chill"


static func run(t: TestCase) -> void:
	_rule(t)
	_other_chapters(t)
	var c := TestSupport.load_content("frozen_ford", ["events", "loadouts"])
	_walking(t, c)
	_battle(t, c)
	_fuel(t, c)
	_fire(t, c)
	_return(t, c)
	_save_failure(t, c)
	S.cleanup(PREFIX)


static func _start(c: TestSupport.Content) -> GameFlow:
	for seed_ in range(1, 60):
		var f := S.flow(c, PREFIX)
		f.meta.grant_unlock(&"main:frozen_ford")
		var rs := f.begin(c.chapter, null, seed_)
		if rs != null and f.pick_spawn(rs.map.entry_ids[0]):
			S.settle(f)
			if f.screen == GameFlow.Screen.MAP and ChillModule.can_open(rs):
				return f
	return null


static func _give(rs: RunState, id: StringName, ground: bool = false) -> ItemInstance:
	var inst := ItemInstance.create(rs.items.get_def(id))
	if ground:
		rs.storage.insert(inst)
	elif not rs.board.try_add(inst):
		return null
	return inst


## 棋盘上只留一只包
static func _clear(rs: RunState) -> void:
	for i in rs.board.items().duplicate():
		rs.board.remove((i as ItemInstance).uid)
	rs.board.try_add(ItemInstance.create(rs.items.get_def(&"bag_leather")))


static func _to_pit(rs: RunState, inst: ItemInstance) -> bool:
	return InventoryService.transfer_auto(rs.holder_of(inst.uid), inst.uid, ChillModule.of(rs).pit)


static func _rule(t: TestCase) -> void:
	t.begin("MAP05-B · 规则：3 步 1 级、满级扣体力、休息点清零、手炉抵一级")
	var r := ChillRule.new()
	var b := &"battle"
	t.eq(r.walk(0, 0, [b, b]), {"level": 0, "steps": 2, "vitality": 0}, "两步不升")
	t.eq(r.walk(0, 2, [b]), {"level": 1, "steps": 0, "vitality": 0}, "第三步升 1 级")
	t.eq(r.walk(4, 2, [b]), {"level": 5, "steps": 0, "vitality": 0}, "升到 5 级不扣体力")
	t.eq(r.walk(5, 2, [b]), {"level": 5, "steps": 0, "vitality": 1}, "5 级再升：体力 −1，等级不变")
	t.eq(r.walk(3, 2, [&"rest", b]), {"level": 0, "steps": 1, "vitality": 0}, "途经休息点清零，之后重新攒")
	t.eq(r.walk(2, 2, [b], func(_n: int) -> bool: return true), {"level": 2, "steps": 0, "vitality": 0}, "抵掉的一级不升")


static func _other_chapters(t: TestCase) -> void:
	t.begin("MAP05-B · 没写规则的章节：没有模块、存档没有键、开不了火堆、没有读数")
	for ch in GameFlow.load_chapters():
		t.eq(ch.chill_rule != null, ch.id == &"frozen_ford", "%s 的寒意规则" % ch.id)
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var f := S.flow(c, PREFIX)
	var rs := f.begin(c.chapter, null, 1)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	t.check(ChillModule.of(rs) == null and not (rs.to_dict()["modules"] as Dictionary).has("chill"), "没有模块、没有存档键")
	t.check(not f.open_fire() and f.screen != GameFlow.Screen.FIRE, "开不了火堆")
	var w := HudWidgets.create(&"chill")
	w.setup(rs, null)
	t.check(not w.has_content(), "顶栏没有这一格")
	w.free()


static func _walking(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 真走：预告和走完一致，休息点清零，传送不算步，冻死算战败")
	var f := _start(c)
	t.not_null(f, "开得了局")
	if f == null:
		return
	var rs := f.run
	var m := ChillModule.of(rs)
	rs.hunters = null
	rs.travel.on_node_event = func(n: MapNode) -> void:     # 只看走路：点上的事不发生
		n.state = MapNode.State.VISITED
		rs.arrived.emit(n.id, true)
	t.eq([m.level, m.steps], [0, 0], "开局不冷")
	var saw_rise := false
	for i in 12:
		var to := -1
		for id in rs.travel.available_moves():
			if to < 0 or not rs.travel.arrivals.has(id):
				to = id
		if to < 0:
			break
		var intent := MapNavigator.resolve_step(rs.map, rs.travel.current_id, to)
		var want := m.forecast(intent)
		var shown := ActionPreview.of(rs, [to] as Array[int])
		var was := m.level
		var vit := rs.vitality.current
		if not rs.step_to(to):
			break
		if NodeEvents.effective_type(rs.map.get_node(to)) == &"rest":
			t.eq([m.level, m.steps], [0, 0], "第 %d 步踏上休息点：清零" % i)
		else:
			t.eq([m.level, m.steps], [want["level"], want["steps"]], "第 %d 步：和预告一致" % i)
		var line: Array = shown[ActionPreview.CHILL]
		t.eq(line.is_empty(), was == m.level and vit == rs.vitality.current, "第 %d 步：有变化才写在浮窗里" % i)
		saw_rise = saw_rise or m.level > was
	t.check(saw_rise, "走着走着升过级")

	m.level = 5
	m.steps = 2
	rs.vitality.current = 1
	var next := -1
	for id in rs.travel.available_moves():
		if NodeEvents.effective_type(rs.map.get_node(id)) != &"rest":
			next = id
	var step := MapNavigator.resolve_step(rs.map, rs.travel.current_id, next)
	var tele := MoveIntent.new()
	tele.kind = MoveIntent.TELEPORT
	tele.from_id = step.from_id
	tele.to_id = step.to_id
	m._on_walking(tele)
	t.eq([m.level, m.steps, rs.vitality.current], [5, 2, 1], "传送不算步")
	m._on_walking(step)
	t.eq([m.level, rs.vitality.current], [5, 0], "5 级再升：体力 −1，等级不变")
	t.check(rs.phase == RunState.Phase.DEFEATED and rs.end_reason == &"vitality_depleted", "体力耗尽算战败")


static func _battle(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 0～5 级开战带 0 / 2 / 4 / 6 / 8 / 10 层【寒冷】，走现有状态")
	var f := _start(c)
	var m := ChillModule.of(f.run)
	for lv in 6:
		m.level = lv
		var result := BattleSim.run(f.run.compile_player(true), f.run.compile_player(true), RandomNumberGenerator.new(), 1.0)
		var got := 0
		for e in result.log:
			var ev := e as BattleEvent
			if ev.name == BattleEvent.STATUS_STACKED and ev.side == 0 and ev.time == 0 and String(ev.payload.get("buff", "")) == "chill":
				got += int(ev.payload.get("delta", 0))
		t.eq(got, lv * 2, "%d 级" % lv)


static func _fuel(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 能烧什么、每件降几级、放不进去的原因")
	var rs := _start(c).run
	var m := ChillModule.of(rs)
	for id in [&"wooden_stick", &"oak_log", &"linen_bolt", &"wool_cloth", &"silk_bolt", &"tapestry", &"brocade_tapestry", &"wooden_idol", &"pine_resin"]:
		var inst := ItemInstance.create(rs.items.get_def(id))
		t.check(m.why_not(inst) == "" and m.fits_empty(inst.def), "%s 能烧、放得下" % id)
	var lv := func(ids: Array) -> int:
		return m.rule.levels_of(ids.map(func(i): return ItemInstance.create(rs.items.get_def(i))))
	t.eq(lv.call([&"rope_coil"]), 1, "1 格：1 级")
	t.eq(lv.call([&"rope_coil", &"rope_coil"]), 1, "两件凑 2 格：1 级")
	t.eq(lv.call([&"oak_log"]), 2, "3 格：零头按 1 级算")
	t.eq(lv.call([&"tapestry"]), 3, "6 格：3 级")
	t.eq(lv.call([&"pine_resin", &"rope_coil"]), 3, "松脂固定 2 级，另算 1 格")
	var weapon := ItemInstance.create(rs.items.get_def(&"shortsword"))
	t.eq(m.why_not(weapon), "weapon", "武器")
	t.eq(m.why_not(ItemInstance.create(rs.items.get_def(&"silk_scroll"))), "fuel", "丝绸画卷不在名单里")
	for i in rs.board.bags():
		t.check(m.why_not(i) in ["bag", "borrowed"], "包放不进去")
	var stick := ItemInstance.create(rs.items.get_def(&"wooden_stick"))
	stick.state[ItemInstance.LOCKED_KEY] = true
	t.eq(m.why_not(stick), "kept", "锁着的")
	stick.state = {ItemInstance.ISSUED_KEY: "trial"}
	t.eq(m.why_not(stick), "borrowed", "配发的")
	var big: ItemDef = rs.items.get_def(&"wooden_stick").duplicate()
	big.tags = big.tags.duplicate()
	big.tags.append(ItemDef.COMMISSION)
	t.eq(m.why_not(ItemInstance.create(big)), "commission", "委托物")
	for lang in ["zh", "en"]:
		var keep := UiText.lang
		UiText.lang = lang
		for w in ["gone", "merchant", "weapon", "bag", "commission", "borrowed", "kept", "fuel", "size"]:
			t.check(UiText.t("fire.why_" + w) != "fire.why_" + w, "%s：%s 有话说" % [lang, w])
		UiText.lang = keep


static func _fire(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 点火：预告 = 结果，花 1 点行动钟，立刻存档，读回来没有燃料")
	var f := _start(c)
	var rs := f.run
	var m := ChillModule.of(rs)
	_clear(rs)
	rs.hunters = null
	var a := _give(rs, &"wool_cloth")
	var b := _give(rs, &"pine_resin")
	t.check(a != null and b != null, "背包里有两件")
	t.check(f.open_fire() and f.screen == GameFlow.Screen.FIRE, "打开火堆")
	t.eq(m.preview()["reason"], "empty", "空着不能点")
	_to_pit(rs, a)
	_to_pit(rs, b)
	t.eq(m.preview()["reason"], "not_cold", "不冷不能点")
	t.check(not f.ignite_fire() and m.pit.item_count() == 2, "点不了，东西还在")
	m.level = 4
	var p := m.preview()
	var total := rs.travel.clock.total
	t.eq([p["reason"], p["after"], p["waste"]], ["", 1, 0], "4 级烧掉 3 级")
	t.check(f.ignite_fire(), "点着了")
	t.eq(m.level, p["after"], "降到预告的那级")
	t.eq(rs.travel.clock.total - total, 1, "花 1 点行动钟，和件数无关")
	var cd := CountdownModule.of(rs)
	t.eq(cd.left(), p["left_after"], "倒计时和预告一致")
	t.check(m.pit.item_count() == 0 and rs.holder_of(a.uid) == null and rs.holder_of(b.uid) == null, "烧没了")
	var back := RunSave.read(rs.items, rs.enemies, rs.sets, f.save_path)
	t.not_null(back, "存档读得回来")
	if back != null:
		t.eq(ChillModule.of(back).level, 1, "读回来的寒意是烧完的")
		var ids := (back.board.items() + back.storage.items()).map(func(i): return i.uid)
		t.check(a.uid not in ids and b.uid not in ids, "读回来没有燃料")
	S.settle(f)
	m.level = 1
	var c1 := _give(rs, &"pine_resin")
	f.open_fire()
	_to_pit(rs, c1)
	t.eq([m.preview()["after"], m.preview()["waste"]], [0, 1], "多出来的写明，不返还")
	f.close_fire()
	rs.travel.clock.total += cd.left() - 1
	f.open_fire()
	_to_pit(rs, c1)
	t.eq(m.preview()["reason"], "no_time", "点了时间就耗尽：不让点")
	# CHK-1225-135：返还的、多给的倒计时要算进去
	cd.hour_clock = 6
	p = m.preview()
	t.eq([p["reason"], p["left"], p["left_after"]], ["", 7, 6], "多给 6 点：够用就让点")
	t.check(f.ignite_fire() and cd.left() == int(p["left_after"]), "倒计时和预告一致")


static func _return(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 没点着的退回：原位、地上的回地上、放不下落地、读档退回")
	var f := _start(c)
	var rs := f.run
	var m := ChillModule.of(rs)
	_clear(rs)
	_give(rs, &"rope_coil")
	var a := _give(rs, &"wool_cloth")
	var g := _give(rs, &"pine_resin", true)
	var at := [a.origin, a.rotation]
	f.open_fire()
	_to_pit(rs, a)
	_to_pit(rs, g)
	t.eq(m.pit.item_count(), 2, "都在火堆上")
	t.check(a in rs._owned_now(), "还算在手上")
	f.hide_overlay()
	t.check(rs.board.has_item(a.uid) and [a.origin, a.rotation] == at, "背包里的回原位")
	t.check(rs.storage.has_item(g.uid), "地上的回地上")
	t.eq(f.last_fire_dropped, 0, "没有东西算「放不下」")
	f.open_fire()
	_to_pit(rs, a)
	var full := 0
	while _give(rs, &"rope_coil") != null:
		full += 1
	f.close_fire()
	t.check(full > 0 and rs.storage.has_item(a.uid) and f.last_fire_dropped == 1, "背包满了：落地并记一件")
	f.open_fire()
	_to_pit(rs, a)
	var back := RunState.from_dict(rs.to_dict().duplicate(true), rs.chapter, rs.items, rs.enemies, rs.sets)
	t.check(back.holder_of(a.uid) != null and ChillModule.of(back).pit.item_count() == 0, "放着东西存了档：读回来退回手上")


static func _save_failure(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("MAP05-B · 存不进去：整笔退回，寒意、时间、东西都还在")
	var f := _start(c)
	var rs := f.run
	_clear(rs)
	var a := _give(rs, &"wool_cloth")
	ChillModule.of(rs).level = 3
	f.open_fire()
	_to_pit(rs, a)
	var total := rs.travel.clock.total
	var block := AtomicFile.tmp_path(f.save_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(block))
	var ok := f.ignite_fire()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(block))
	t.check(not ok and String(f.last_fire["reason"]) == "save_failed", "报存不进去")
	t.eq([ChillModule.of(f.run).level, f.run.travel.clock.total], [3, total], "寒意和时间退回")
	t.check(f.run.holder_of(a.uid) != null and f.screen == GameFlow.Screen.MAP, "东西还在手上，回到地图")
