## CHEST-01：三种特别的箱子 —— 拴着铃的、有夹层的、秤盘箱（[ChestTemper]）
extends RefCounted

const PREFIX := "user://test_chest_01"
const GAME := "res://ui/game/game.tscn"


static func _enter(t: TestCase, spec: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	spec["kind"] = "chest"
	t.eq(NodeTrial.enter(f, spec), "", "进得去 %s" % [spec])
	f.player_baseline = CombatantBaseline.with_hp(100000.0)
	f.run.player_baseline = f.player_baseline
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _node(f: GameFlow) -> MapNode:
	return f.run.map.get_node(NodeTrial.TARGET)


static func _reload(f: GameFlow) -> RunState:
	return RunSave.from_text(RunSave.to_text(f.run), f.items, f.enemies, f.sets)


static func _floor(f: GameFlow, ids: Array) -> int:
	var low := 99
	for id in ids:
		low = mini(low, f.items.get_def(StringName(String(id))).rarity)
	return low


static func run_roll(t: TestCase) -> void:
	t.begin("CHEST-01 · 四分之一换成三种之一；没换的、稀有度、皮肤都和原来一样；神话箱不换成秤盘箱")
	var rules := ChestRules.new()
	var count := {}
	var total := 4000
	var bad := 0
	for i in total:
		var a := MapNode.new()
		a.type = &"chest"
		a.content_seed = i * 7919
		a.tier = i % 3
		a.danger = 2 if i % 4 == 0 else 0
		var b := MapNode.from_dict(a.to_dict())
		ChestPlacer.roll_one(a, rules, &"ruins")
		ChestPlacer.roll_one(b, rules, &"ruins", true)
		var temper := ChestTemper.of(b)
		count[temper] = int(count.get(temper, 0)) + 1
		var plain := ChestPlacer.chest_of(b).duplicate()
		plain.erase(ChestTemper.KEY)
		if plain != ChestPlacer.chest_of(a) or ChestTemper.of(a) != &"":
			bad += 1
		var myth := MapNode.from_dict(a.to_dict())
		if ChestTemper.roll(myth, rules, 5) == ChestTemper.SCALE:
			bad += 1
	t.eq(bad, 0, "只多了「哪一种」")
	t.check(absf(1.0 - float(count[&""]) / total - 0.25) < 0.03, "约四分之一换了：%s" % [count])
	for k in ChestTemper.ALL:
		t.check(int(count.get(k, 0)) > total * 0.05, "%s 都有" % k)


static func run_which_maps(t: TestCase) -> void:
	t.begin("CHEST-01 · 随机图换；教学图、固定地图不换")
	for id in [&"free_mode", &"sunken_mine", &"tangled_wood"]:
		t.check(RunState.tempers_chests(load("res://data/chapters/%s.tres" % id)), "%s 换" % id)
	for id in [&"prologue", &"prologue_2"]:
		var c := load("res://data/chapters/%s.tres" % id) as ChapterDef
		t.check(c != null and not RunState.tempers_chests(c), "%s 不换" % id)
	var fixed := (load("res://data/chapters/free_mode.tres") as ChapterDef).on_fixed_map("user://x.json")
	t.check(not RunState.tempers_chests(fixed), "固定地图不换")


static func run_plain_same(t: TestCase) -> void:
	t.begin("CHEST-01 · 普通箱子开出来的，和拴铃箱除了多的那件、夹层箱上层一样多")
	var n := {}
	for k in ["", "bell_chest", "twin_chest"]:
		var f := _enter(t, {"temper": k, "rarity": 3, "items": "linen_bolt"})
		if k == "bell_chest":
			t.check(f.muffle_chest(_node(f)), "缠上")
		t.check(f.open_chest(), "%s 开了" % k)
		n[k] = f.run.events.current_search.found.duplicate()
		t.check(_floor(f, n[k]) >= 2, "史诗箱每件至少精良：%s" % [n[k]])
		_done(f)
	t.eq(n["twin_chest"], n[""], "夹层箱的上层就是普通箱子那几件")
	t.eq(n["bell_chest"].size(), n[""].size() + 1, "拴铃箱多一件")


static func run_bell_muffled(t: TestCase) -> void:
	t.begin("CHEST-01 · 用布缠住：扣一件最不值钱的布，不响；没有布缠不了")
	var f := _enter(t, {"temper": "bell_chest", "rarity": 1, "items": "silk_bolt,linen_bolt,knife"})
	t.check(ChestTemper.will_ring(_node(f)), "现在开会响")
	t.eq(ChestTemper.cloth(f.run).def.id, &"linen_bolt", "挑便宜的那卷")
	t.check(f.muffle_chest(_node(f)), "缠上了")
	var left := NodeTrial.names_in(f.run.board)
	t.check(not left.has("linen_bolt") and left.has("silk_bolt"), "只少了亚麻布卷：%s" % [left])
	t.check(not f.muffle_chest(_node(f)), "缠过不再扣")
	var back := _reload(f)
	t.check(not ChestTemper.will_ring(back.map.get_node(NodeTrial.TARGET)), "读档还缠着")
	back.dispose()
	t.check(f.open_chest() and f.screen == GameFlow.Screen.SEARCH, "开了，没打起来")
	_done(f)
	f = _enter(t, {"temper": "bell_chest", "items": "knife"})
	t.check(ChestTemper.cloth(f.run) == null and not f.muffle_chest(_node(f)), "没有布")
	t.check(f.leave_chest() and ChestPlacer.waiting(_node(f)), "不开就走，箱子还在")
	t.check(ChestTemper.will_ring(_node(f)), "走开不算响")
	_done(f)


static func run_bell_fight(t: TestCase) -> void:
	t.begin("CHEST-01 · 没有猎手时响了：约一半立刻打一场；打赢接着开，不再响，躲开了箱子也还在")
	var fights := 0
	var runs := 40
	var seen_win := false
	for i in runs:
		var f := NodeTrial.new_flow(PREFIX) if i == 0 else null
		if f == null:
			f = _keep[0]
		else:
			_keep = [f]
		NodeTrial.enter(f, {"kind": "chest", "temper": "bell_chest", "rarity": 1, "items": "knife", "seed": i + 1})
		f.open_chest()
		if f.screen != GameFlow.Screen.PREBATTLE:
			t.eq(f.screen, GameFlow.Screen.SEARCH, "没打起来就直接开了")
			continue
		fights += 1
		if seen_win:
			continue
		seen_win = true
		t.check(not ChestPlacer.is_opened(_node(f)) and ChestTemper.flag(_node(f), "rung"), "箱子还没开，铃响过了")
		var back := _reload(f)
		t.eq(String(back.events.pending_battle.get("kind", "")), NodeEvents.BELL_FIGHT, "读档还是这一场")
		back.dispose()
		f.run.player_baseline = CombatantBaseline.with_hp(100000.0)
		var rows := NodeTrial.play(f)
		var names := rows.map(func(r: Dictionary) -> String: return r["screen"])
		t.check(names.has("战斗") and names.count("搜索") == 1 and names.find("宝箱") > names.find("战斗"), "打完接着开：%s" % [names])
		t.eq(names.count("战斗"), 1, "只打一场")
	t.check(fights >= 10 and fights <= 30, "%d 次里打了 %d 场" % [runs, fights])
	var g: GameFlow = _keep[0]
	for i in runs:
		NodeTrial.enter(g, {"kind": "chest", "temper": "bell_chest", "rarity": 1, "items": "knife", "seed": i + 1})
		g.open_chest()
		if g.screen == GameFlow.Screen.PREBATTLE:
			break
	g.run.events.skip_pending_battle()
	t.check(ChestPlacer.waiting(_node(g)) and not ChestTemper.will_ring(_node(g)), "脱身以后箱子还在，不再响")
	_keep = []
	_done(g)


static var _keep: Array = []


static func run_bell_hunter(t: TestCase) -> void:
	t.begin("CHEST-01 · 有猎手时响了：不打，最近的那个朝这里走，一步比一步近；读档接着走；到了就照旧")
	var f := _enter(t, {"temper": "bell_chest", "rarity": 1, "items": "knife", "hunters": true, "difficulty": "ascension_10"})
	var run := f.run
	var g := run.map     # 【构造】小地图后面接一条八步的路，两名猎手一远一近
	for i in 8:
		var n := MapNode.new()
		n.id = 10 + i
		n.type = &"event"
		n.layout = {"col": 3 + i, "row": 0}
		g.add_node(n)
		g.connect_nodes(NodeTrial.EXIT if i == 0 else 9 + i, 10 + i)
	var sys := run.hunters
	t.check(sys != null, "这一局有猎手系统")
	sys.setup(run, sys.config, sys.defs)
	sys.has_spawned = true
	sys.hunters.clear()
	var def: HunterDef = null
	for id in sys.defs:
		if (sys.defs[id] as HunterDef).speed > 0:
			def = sys.defs[id]
			break
	for i in 2:
		var h := Hunter.new()
		h.uid = i + 1
		h.def_id = def.id
		h.node_id = [17, 15][i]
		h.home_id = h.node_id
		h.territory = [h.node_id] as Array[int]
		sys.hunters.append(h)
	f.open_chest()
	t.eq(f.screen, GameFlow.Screen.SEARCH, "没打起来，箱子开了")
	var near := sys.by_uid(2)
	t.eq([sys.by_uid(1).heard, near.heard], [-1, NodeTrial.TARGET], "只有最近的听见")
	t.check(near.territory.is_empty(), "领地不再拦它")
	t.eq(Hunter.from_dict(near.to_dict()).heard, NodeTrial.TARGET, "存得下")
	var was := sys.metric.distance(near.node_id, NodeTrial.TARGET)
	var def_sense := sys.sense_range(near)
	while was > def_sense and was > 1.0:
		sys._move(near)
		var now := sys.metric.distance(near.node_id, NodeTrial.TARGET)
		t.check(now < was, "近了：%s → %s" % [was, now])
		if now >= was:
			break
		was = now
	near.node_id = NodeTrial.TARGET
	sys._toward_noise(near, [] as Array[int])
	t.eq(near.heard, -1, "到了就不再赶")
	_done(f)


static func run_twin(t: TestCase) -> void:
	t.begin("CHEST-01 · 夹层：上层拿完露出两件，轮廓就是里面的；花 2 点撬开；走开、读档都还在、不重抽")
	var f := _enter(t, {"temper": "twin_chest", "rarity": 3, "items": "knife"})
	var node := _node(f)
	t.check(f.open_chest(), "开上层")
	var low := ChestTemper.lower(node)
	t.eq(low.size(), 2, "夹层两件")
	t.check(_floor(f, low) >= 2, "下限和这箱子一样：%s" % [low])
	t.check(not f.open_chest(), "正开着上层，撬不了")
	f.close_search()
	t.eq(f.screen, GameFlow.Screen.CHEST, "上层拿完，又回到箱子")
	t.check(f.leave_chest() and ChestPlacer.waiting(node), "先走，夹层还在")
	var back := _reload(f)
	var again := back.map.get_node(NodeTrial.TARGET)
	t.eq(ChestTemper.lower(again), low, "读档还是那两件")
	t.check(ChestPlacer.waiting(again), "读档还能撬")
	back.dispose()
	f.step_to(NodeTrial.SPAWN)
	f.step_to(NodeTrial.TARGET)
	t.eq(f.screen, GameFlow.Screen.CHEST, "走开再回来，接着给看")
	var clock := f.run.travel.clock.total
	t.check(f.pry_chest(node), "撬开")
	t.eq(f.run.travel.clock.total - clock, 2, "花了 2 点")
	t.eq(f.run.events.current_search.found, low, "就是看见轮廓的那两件")
	f.close_search()
	t.check(not ChestPlacer.waiting(node) and not f.pry_chest(node), "撬过就没了")
	_done(f)


static func run_scale(t: TestCase) -> void:
	t.begin("CHEST-01 · 秤盘箱：差一点不开、什么都不动；够了就开，放上去的留在里面；下限高一档；不能按锁")
	var f := _enter(t, {"temper": "scale_chest", "rarity": 2, "items": "linen_bolt,linen_bolt,linen_bolt,knife"})
	var node := _node(f)
	var board := f.run.board
	var uids: Array[int] = []
	for inst: ItemInstance in board.items():
		if inst.def.id == &"linen_bolt":
			uids.append(inst.uid)
	t.eq([ChestTemper.needs(node, f.run.events.chest_rules()), ChestTemper.total(f.run, uids)], [6, 6], "蓝箱要 6，三卷布正好 6")
	t.check(not f.open_chest(), "没放东西开不了")
	var before := JSON.stringify(board.to_dict())
	t.check(not f.pay_scale(node, uids.slice(0, 2)), "4 不够")
	t.check(not f.pay_scale(node, [uids[0], uids[0], uids[1]] as Array[int]), "同一件不能算两遍")
	t.eq(JSON.stringify(board.to_dict()), before, "背包一件没动")
	t.check(f.leave_chest() and ChestPlacer.waiting(node), "不放就走，箱子还在")
	t.check(f.pay_scale(node, uids), "6 够了")
	t.check(not NodeTrial.names_in(board).has("linen_bolt"), "放上去的留在里面")
	t.eq(f.screen, GameFlow.Screen.SEARCH, "开了")
	t.check(_floor(f, f.run.events.current_search.found) >= 2, "精良箱平常下限 1，现在 2")
	t.check(not f.pay_scale(node, [] as Array[int]), "只开一次")
	_done(f)


static func run_scale_refuses(t: TestCase) -> void:
	t.begin("CHEST-01 · 秤盘不收：锁住的、装着东西的包；重量按东西本来的算")
	var f := _enter(t, {"temper": "scale_chest", "rarity": 0, "items": "linen_bolt,linen_bolt,sack"})
	var bolt: ItemInstance = null
	var sack: ItemInstance = null
	for inst: ItemInstance in f.run.board.items():
		if inst.def.id == &"linen_bolt":
			bolt = inst
		elif inst.def.id == &"sack":
			sack = inst
	t.eq(ChestTemper.refusal(f.run, bolt), "", "布能放")
	bolt.set_locked(true)
	t.check(ChestTemper.refusal(f.run, bolt) != "", "锁住的不收")
	if sack != null and not f.run.board.contents_of(sack.uid).is_empty():
		t.eq(ChestTemper.refusal(f.run, sack), "x_full", "装着东西的包先倒空")
	_done(f)


static func run_scale_weight(t: TestCase) -> void:
	t.begin("CHEST-01 · 秤盘上的重量就是道具说明里那个数：没写死重量的按格数和材质算，成摞的算整摞")
	var f := _enter(t, {"temper": "scale_chest", "rarity": 1, "items": "lightning_rod,linen_bolt,earth_crystal"})
	var board := f.run.board
	var by := {}
	for inst: ItemInstance in board.items():
		by[inst.def.id] = inst
	var rod: ItemInstance = by[&"lightning_rod"]
	t.eq(rod.def.weight, 0, "避雷针没写死重量")
	t.eq([ChestTemper.weights(f.run)[rod.uid], ChestTemper.weights(f.run)[by[&"linen_bolt"].uid]], [9, 2], "避雷针 9、布 2")
	var pile: ItemInstance = by.get(&"earth_crystal")
	if pile != null:
		pile.state[ItemInstance.STACK_KEY] = 3
	ItemTooltip.weight_probe = func() -> Array: return f.run.buff_context().weight_pct
	ItemTooltip.frame_probe = f.run.haul_frame
	for inst: ItemInstance in board.items():
		var foot := String(ItemTooltip.describe_full(inst, board)["foot"])
		var nums := RegEx.create_from_string("\\d+(?=\\D*$)").search(RegEx.create_from_string("\\[[^\\]]*\\]").sub(foot, "", true))
		t.eq(int(nums.get_string()) if nums != null else -1, ChestTemper.weights(f.run)[inst.uid], "%s 和说明一致" % inst.def.id)
	ItemTooltip.weight_probe = Callable()
	ItemTooltip.frame_probe = Callable()
	t.check(f.pay_scale(_node(f), [rod.uid] as Array[int]), "9 / 5，一根避雷针就够")
	_done(f)


static func run_seen(t: TestCase) -> void:
	t.begin("CHEST-01 · 走到相邻的点才看得出是哪种；普通箱子没有这一行")
	var f := _enter(t, {"temper": "scale_chest", "rarity": 1, "items": "knife"})
	var g := f.run.map
	var node := _node(f)
	t.check(ChestTemper.seen(g, node, NodeTrial.SPAWN), "站在隔壁看得出")
	var tip := NodeTooltip.text_for(f.run, f.run.chapter, node)
	t.check(tip.contains(UiText.t("chest.scale_chest")) and tip.contains("5"), "浮窗写明是秤盘箱、要 5：%s" % tip)
	var far := MapGraph.from_dict(g.to_dict())
	for id in far.node_ids():
		far.get_node(id).state = MapNode.State.UNVISITED
	t.check(not ChestTemper.seen(far, far.get_node(NodeTrial.TARGET), -1), "隔壁都没走过就看不出")
	node.content[ChestPlacer.KEY] = {"rarity": 1, "skin": "ruins"}
	t.check(not ChestTemper.seen(g, node, NodeTrial.SPAWN), "普通箱子不写")
	_done(f)


static func _game(root: Window, spec: Dictionary):
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = PREFIX + "_ui_run.json"
	game.meta_path = PREFIX + "_ui_meta.json"
	game.settings_path = PREFIX + "_ui_settings.json"
	root.add_child(game)
	spec["kind"] = "chest"
	NodeTrial.enter(game.flow, spec)
	return game


static func _close(game) -> void:
	NodeTrial.leave(game.flow)
	NodeTrial.remove_saves(game.flow)
	game.queue_free()


static func frame_screens(t: TestCase, root: Window) -> void:
	t.begin("CHEST-01 · 屏：缠铃键、夹层的轮廓和撬开键、秤盘放上拿回")
	var game = _game(root, {"temper": "bell_chest", "rarity": 1, "items": "linen_bolt"})
	var s = game.overlay()
	t.check(s.act_key != null and not s.act_key.disabled and s.act_key.text.contains("亚麻布卷"), "键上写着用哪件")
	t.check(s.muffle() and s.act_key.disabled, "缠上以后键灰了：%s" % s.act_key.text)
	_close(game)
	game = _game(root, {"temper": "twin_chest", "rarity": 3, "items": "knife"})
	t.check(game.overlay().act_key == null, "上层没开前没有键")
	game.flow.open_chest()
	game.flow.close_search()
	s = game.overlay()
	t.check(s.lower_open and s.lower_view != null, "看得见夹层")
	var want := ChestTemper.lower(_node(game.flow))
	want.sort()
	var shown: Array[StringName] = []
	for inst: ItemInstance in s.lower_view.inventory.items():
		shown.append(inst.def.id)
		t.check(not s.lower_view.is_revealed(inst.uid), "只有轮廓")
	shown.sort()
	t.eq(shown, want, "轮廓和实物是同样两件")
	t.check(not s.press(), "箱子已经开着，不用再按")
	t.check(s.pry(), "撬开")
	t.eq(game.flow.screen, GameFlow.Screen.SEARCH, "看到里面")
	_close(game)
	game = _game(root, {"temper": "scale_chest", "rarity": 0, "items": "linen_bolt,linen_bolt,knife"})
	s = game.overlay()
	var uids: Array[int] = []
	for inst: ItemInstance in game.flow.run.board.items():
		if inst.def.id == &"linen_bolt":
			uids.append(inst.uid)
	var before := JSON.stringify(game.flow.run.board.to_dict())
	t.check(s.act_key.disabled and s.put_on(uids[0]) and s.act_key.disabled, "2 / 3 还不能确认")
	t.eq([s.act_key.text, s._pan_view.weights.values(), s._bag_view.weights[uids[0]]], ["还差 1", [2], 2], "键上写还差几，两边都标着多重")
	t.check(s.put_on(uids[1]) and not s.act_key.disabled, "4 / 3 能了")
	t.eq(s.pan.items().size(), 2, "秤盘上两件")
	t.eq(s.act_key.text, "放进去", "够了")
	var on: ItemInstance = s.pan.items()[0]
	t.check(HoverTip._told_of(s._pan_view, on.uid, on) == game.flow.run.board.get_item(uids[0]) and HoverTip._board_of(s._pan_view) == game.flow.run.board, "秤盘上停着看，写的是背包里那一件")
	t.check(s.put_on(uids[1]) and s.act_key.disabled and s.pan.items().size() == 1, "拿回来一件又不够了")
	t.eq(JSON.stringify(game.flow.run.board.to_dict()), before, "背包逐件不变")
	s.put_on(uids[1])
	t.check(s.weigh() and game.flow.screen == GameFlow.Screen.SEARCH, "放进去就开")
	_close(game)
