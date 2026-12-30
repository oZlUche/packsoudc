## LINK-01 接着走下一张图：每个存档键、每个模块都写了归整趟还是归这张图；换图前后逐件一致；整趟的只算一次、每张图的重新算；
## 第二张图输了，第一张图记下的和送回营的都在；换图那一刻断电不重不丢；不接着走和以前一样
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "link_01"
const NEXT := &"clockwork_hourglass"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties", "buffs", "meta_rules", "faiths"])


## 正式出征（小图），站上出生点
static func _flow(t: TestCase, c: TestSupport.Content, seed_ := 5, ways := true, as_who := &"marcus") -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	Support.pass_tutorials(f)
	var ch := f.chapter_of(&"free_mode")
	var who: CharacterDef = CS._character(c, as_who)
	var hard: DifficultyDef = c.difficulties[0]
	var r := f.begin(ch, null, seed_, [] as Array[int], who, [], hard, &"small")
	t.not_null(r, "开局")
	if r == null:
		return f
	r.ways_out = ways
	f.pick_spawn(r.map.entry_ids[0])
	Support.settle(f)
	return f


## 【构造】核心打赢了，东西也收完了
static func _win(f: GameFlow) -> void:
	f.run.boss_cleared = true
	f.run.tally["core_won:colossus"] = 1
	f.run.tally["boss_won"] = 1
	f.run.tally["battles_won"] = int(f.run.tally.get("battles_won", 0)) + 1
	f._flush()
	f.leave_trophy()     # TROPHY-01 的大件这里不搬


static func _rows(r: RunState) -> Array:
	var out: Array = []
	for inst: ItemInstance in r.board.items():
		out.append(JSON.stringify(MapGraph.normalize(inst.to_dict())))
	out.sort()
	return out


static func run_tables(t: TestCase) -> void:
	t.begin("LINK-01 · 一局存档的每个键、每个模块都写了归整趟、归这张图，还是各有各的")
	var c := _content()
	var f := _flow(t, c)
	var keys := LinkedTrip.TRIP + LinkedTrip.MAP + LinkedTrip.MIXED
	var seen := {}
	for k in keys:
		t.check(not seen.has(k), "%s 只写一处" % k)
		seen[k] = true
	var src := FileAccess.get_file_as_string("res://core/run/run_state.gd")
	var body := src.substr(src.find("func to_dict() -> Dictionary:"))
	body = body.substr(0, body.find("\n\n\n"))
	var re := RegEx.create_from_string("(?m)^\\t\\t\"(\\w+)\": |out\\[\"(\\w+)\"\\]")
	var wrote := {}
	for m in re.search_all(body):
		wrote[m.get_string(1) + m.get_string(2)] = true
	t.check(wrote.size() > 60, "数得到存档键（%d）" % wrote.size())
	for k: String in wrote.keys() + f.run.to_dict().keys():
		t.check(seen.has(k), "存档键 %s 没写归哪边" % k)
	var mods := {}
	for path in DirAccess.get_files_at("res://core/run/modules"):
		if not path.ends_with("_module.gd"):
			continue
		var id: Variant = (load("res://core/run/modules/" + path) as GDScript).get_script_constant_map().get("ID")
		if id != null:
			mods[StringName(id)] = true
	for id: StringName in f.run.modules:
		mods[id] = true
	for id: StringName in mods:
		t.check(LinkedTrip.MODULES.has(id), "模块 %s 没写归哪边" % id)
	Support.cleanup(PREFIX)


static func run_offer(t: TestCase) -> void:
	t.begin("LINK-01 · 打赢核心先问一句：列开着的别的主图；普通撤离、谈判、教学、固定地图、不是正式出征都不问；回营和以前一样结算")
	var c := _content()
	var f := _flow(t, c)
	t.eq(f.link_targets(), [], "没打赢首领不能接着走")
	_win(f)
	t.eq(f.screen, GameFlow.Screen.LINK, "打赢：问回营还是接着走")
	t.eq(f.link_targets().map(func(x: ChapterDef) -> StringName: return x.id), [NEXT], "只有刚打开的下一张；刚走过的不列")
	t.check(not f.hide_overlay(), "收不起来")
	var again := _reload(f, c)
	t.eq(again.screen, GameFlow.Screen.LINK, "这时退出，回来还问")
	t.check(again.link_home(), "回营")
	t.eq([again.screen, again.result.reason, again.result.first], [GameFlow.Screen.RESULT, &"boss", {}], "照打赢首领结算，没有第一张图那一段")
	for how: String in ["negotiated", "off", "fixed", "scale"]:
		var g := _flow(t, c)
		match how:
			"negotiated":
				g.run.core_negotiated = true
			"off":
				g.run.ways_out = false
			"scale":
				g.run.map_scale = &"trial_tiny"
			"fixed":
				g.run.chapter = g.run.chapter.duplicate()
				g.run.chapter.map_source = g.run.chapter.map_source.duplicate()
				g.run.chapter.map_source.mode = MapSource.Mode.PRESET
		_win(g)
		if how != "negotiated":     # 谈判过关的直接结算
			t.eq(g.screen, GameFlow.Screen.BOSS_LEAVE, "%s：不问接着走，只问撤不撤离" % how)
			g.leave_after_boss()
		t.eq(g.screen, GameFlow.Screen.RESULT, "%s：结算" % how)
	Support.cleanup(PREFIX)


## 退出再进（局外和这一局都从盘上读）
static func _reload(f: GameFlow, c: TestSupport.Content) -> GameFlow:
	var p := Support.paths(PREFIX)
	var g := Support.flow(c, PREFIX, 10000.0, null, true)
	g.chapters = f.chapters
	g.meta = MetaSave.read(c.items, p["meta"], f.meta_rules, f.tech_defs)
	t_ok = g.continue_run()
	return g

static var t_ok := false


## 走到第二张图：带着一身东西，送回 [param send] 里的几样
static func _linked(t: TestCase, c: TestSupport.Content, send: Array[StringName] = [], before := Callable(), as_who := &"marcus") -> GameFlow:
	var f := _flow(t, c, 5, true, as_who)
	if before.is_valid():
		before.call(f)
	for id in send:
		var it := ItemInstance.create(f.items.get_def(id))
		f.run.storage.insert(it)
		f.run.record_source(it, "search")
		f.run.found_marks[str(it.uid)] = String(id)
	_win(f)
	for id in send:
		for it: ItemInstance in f.run.storage.items():
			if it.def.id == id:
				f.run.storage.remove(it.uid)
				t.check(f.run.cart.bed.try_add(it, true), "%s 摆上去" % id)
				break
	t.eq(f.take_link(f.chapter_of(NEXT)), "", "接着走")
	return f


static func run_carry(t: TestCase) -> void:
	t.begin("LINK-01 · 换图：背包逐件一致，押台、现钱、信仰、牌、等级原样；体力加一；时钟、猎手、侵蚀、图都是新的；经验多一半")
	var c := _content()
	var was := {}
	var f := _linked(t, c, [], func(g: GameFlow) -> void:
		var r0 := g.run
		r0.wallet.earn(123, &"loot")
		r0.vitality.change(-3, &"test")
		LevelModule.of(r0).gain(80.0, &"battle")
		for i in 2:
			r0.board.try_add(ItemInstance.create(r0.items.get_def(&"round_shield")), true)
		var it: ItemInstance = r0.board.items().back()
		it.state["erosion"] = 2
		r0.travel.clock.spend(7)
		was.merge({"items": _rows(r0), "cash": r0.wallet.balance, "hp": r0.vitality.current, "lv": LevelModule.of(r0).level(), "xp": LevelModule.of(r0).xp,
			"id": r0.run_id, "cards": LevelModule.of(r0).taken.duplicate(), "next": ItemInstance._next_uid}))
	var r := f.run
	t.eq(r.chapter.id, NEXT, "到了下一张图")
	t.eq(r.phase, RunState.Phase.PICK_SPAWN, "先挑从哪边进")
	t.eq(_rows(r), was["items"], "背包逐件一致：编号、位置、状态")
	t.eq([r.wallet.balance, r.run_id, r.vitality.current], [was["cash"], was["id"], int(was["hp"]) + 1], "现钱、同一趟、体力加一")
	var lv := LevelModule.of(r)
	t.eq([lv.level(), lv.xp, lv.taken], [was["lv"], was["xp"], was["cards"]], "等级、经验、牌")
	t.eq([r.travel.clock.total, r.boss_cleared, r.searched_nodes.size()], [0, false, 0], "时钟、首领、搜过的点从头算")
	t.check(r.pick_spawn(r.map.entry_ids[0]) and ItemInstance._next_uid >= int(was["next"]), "站上出生点；新东西不用旧编号")
	var need := lv.rules().total_for(lv.level() + 1) - lv.xp
	var start := lv.level()
	lv.xp += need + 0.01
	t.eq(lv.level(), start, "原来够升一级的经验，现在不够")
	lv.xp += need * 0.5 + 0.01
	t.eq(lv.level(), start + 1, "多一半才升")
	var old := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)
	old.set_character(r.character)
	t.eq(JSON.stringify(old.to_dict()), JSON.stringify(r.to_dict()), "第二张图存读一字不变")
	Support.cleanup(PREFIX)


static func run_moved(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 先送回营的那件拿掉移来的词条，原有的不变；带着走的那件照用，存读还在，离场才拿掉")
	var c := _content()
	var own := {"v": ItemAffixes.RULES_VERSION, "src": "loot", "slots": 1, "rolls": [{"id": "pct", "value": 5}]}
	var f := _flow(t, c, 5, true, &"scavenger")
	var made: Array[ItemInstance] = []
	for i in 2:
		var it := ItemInstance.create(f.items.get_def(&"knife"))
		it.state[ItemAffixes.KEY] = own.duplicate(true)
		MovedAffix.put(it, 0, "flat", 1)
		made.append(it)
	var kept := made[1].uid
	for old: ItemInstance in f.run.board.items():
		if not old.def.is_bag:
			f.run.board.remove(old.uid)
	t.check(f.run.board.try_add(made[1], true), "一件带着走")
	_win(f)
	t.check(f.run.cart.bed.try_add(made[0], true), "一件摆上去")
	t.eq(f.take_link(f.chapter_of(NEXT)), "", "接着走")
	var g := _reload(f, c)
	var home := g.meta.warehouse.items().filter(func(x: ItemInstance) -> bool: return x.def.id == &"knife")
	t.eq(home.size(), 1, "仓库里一件")
	for it: ItemInstance in home:
		t.check(not it.state.has(MovedAffix.KEY), "移来的词条没跟进仓库")
		t.eq((it.state[ItemAffixes.KEY]["rolls"] as Array).map(func(x: Dictionary) -> Array: return [x["id"], int(x["value"])]), [["pct", 5]], "原有的不变")
	var on := g.run.board.get_item(kept)
	t.check(on != null and not MovedAffix.of(on).is_empty(), "带着走的那件，读档后还照用")
	g.run.pick_spawn(g.run.map.entry_ids[0])
	g.run._set_phase(RunState.Phase.EXTRACTED, &"extract")
	g._settle_run()
	t.check(g.meta.warehouse.items().all(func(x: ItemInstance) -> bool: return not x.state.has(MovedAffix.KEY)), "离场后仓库里都没有")
	Support.cleanup(PREFIX)


static func run_places(t: TestCase) -> void:
	t.begin("CHK-1225-130 · 第二张图也带着修好的那一处、帮过谁的记录和没露面的东西，和单独出征一样")
	var c := _content()
	var picks := {String(Sides.PUMP): "legion", String(Sides.STONE): ""}
	var f := _linked(t, c, [], func(g: GameFlow) -> void:
		g.meta.mended[String(NEXT)] = {"given": [3], "run": "", "put": [0], "day": "2026-12-29"}
		g.meta.sides = picks.duplicate()
		g.run.unopened = ["mended_places"] as Array[String])
	t.check(MendedPlaces.on(f.run, NEXT), "钟修好了")
	t.eq(CountdownModule.of(f.run).limit(), CountdownModule.of(_plain(f)).limit() + MendedPlaces.CLOCK_EXTRA, "行动钟多两点")
	t.eq(f.run.sides, picks, "遇到过的、帮过谁")
	t.eq(f.run.unopened, ["mended_places"] as Array[String], "没露面的")
	Support.cleanup(PREFIX)


## 同一张图、同一个种子，没有修好那一处
static func _plain(f: GameFlow) -> RunState:
	var r := f.run
	var d := r.to_dict()
	var inputs := {RunState.FAITH_INPUT: d["faith_access"], RunState.SWITCH_INPUT: d["module_switches"], LinkedTrip.INPUT: {"leg": 2}}
	return RunState.start(r.chapter, r.run_seed, f.items, f.enemies, f.sets, [] as Array[StringName], f.buff_defs, [] as Array[StringName], r.character, [], r.difficulty,
		f.hunter_defs, r.map_scale, inputs)


static func run_harder(t: TestCase) -> void:
	t.begin("LINK-01 · 第二张图：敌人和首领生命 ×1.25（读档不叠），搜索、宝箱、首领掉落按更深一环")
	var c := _content()
	var f := _linked(t, c)
	var r := f.run
	var plain := RunState.start(r.chapter, r.run_seed, f.items, f.enemies, f.sets, [] as Array[StringName], f.buff_defs, [] as Array[StringName], r.character, [], r.difficulty,
		f.hunter_defs, r.map_scale, {RunState.FAITH_INPUT: r.to_dict()["faith_access"], RunState.SWITCH_INPUT: r.to_dict()["module_switches"], Weather.INPUT: String(r.weather)})
	f.scaling_restore(plain)
	var hp := func(x: RunState, id: int) -> float: return float(x.map.get_node(id).content.get(EnemyKit.HP_MULT, 1.0))
	var fights := 0
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.type in [&"battle", &"elite", &"core"] and EnemyKit.has_enemy(n.content):
			fights += 1
			t.check(is_equal_approx(hp.call(r, id), hp.call(plain, id) * 1.25), "%s %d：%s ×1.25" % [n.type, id, hp.call(plain, id)])
	t.check(fights > 3, "有得比")
	t.check(is_equal_approx(r.events.enemy_hp_mult, plain.events.enemy_hp_mult * 1.25), "现造的敌人也是")
	t.eq([r.events.link_ring, plain.events.link_ring, plain.events.link_depth], [1, 0, 0.0], "平常的一局没有")
	t.check(r.events.link_depth > 0.0 and r.events.link_depth < 1.0, "深一环 = %s" % r.events.link_depth)
	var node := r.map.get_node(r.map.entry_ids[0])
	t.check(is_equal_approx(r.events._loot_depth(node), r.events._depth_of(node) + r.events.link_depth), "搜索按深一环")
	var better := [0, 0]
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"chest":
			better[0] += ChestPlacer.rarity_of(r.map.get_node(id))
			better[1] += ChestPlacer.rarity_of(plain.map.get_node(id))
	t.check(better[0] >= better[1], "宝箱不比平常差：%s" % [better])
	var tops := [0, 0]
	for i in 600:
		for k in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = i
			tops[k] += f.items.get_def(DropResolver.bounty_pick(r.events.drop_rule, f.items, &"core", rng, r.events.link_depth if k == 1 else 0.0)).rarity
	t.check(tops[1] > tops[0], "首领多给的那件更稀有：%s" % [tops])
	plain.dispose()
	Support.cleanup(PREFIX)


static func run_leg(t: TestCase) -> void:
	t.begin("LINK-01 · 接着走那一刻：第一张图的核心、下一张图、难度、送回营的都记下；第二张图输了不收回；整趟只算一次出征")
	var c := _content()
	var base := {}
	var f := _linked(t, c, [&"round_shield"], func(g: GameFlow) -> void:
		g.run.difficulty = Pact.compose(Pact.legacy(3))     # 【构造】契约局（和开局一样三处都写），看第一张图记没记点数
		g.run.difficulty_id = g.run.difficulty.id
		g.run.difficulty_rules = JSON.stringify(ResourceSnapshot.dump(g.run.difficulty))
		base.merge({"runs": g.meta.runs, "ware": g.meta.warehouse.items().size(), "kills": g.meta.boss_kills, "funds": g.meta.funds, "stock": JSON.stringify(g.meta.to_dict().get("market", {}))}))
	var m := f.meta
	t.eq([m.boss_kills, m.core_clears.has(&"free_mode"), m.has_unlock(&"main:clockwork_hourglass"), m.core_kills.get("free_mode", [])],
		[int(base["kills"]) + 1, true, true, ["colossus"]], "核心、下一张图")
	t.eq(m.chapter_extractions_of(&"free_mode"), 1, "这张图算走通一次")
	t.eq([m.pact_best, m.has_unlock(Pact.UNLOCK)], [Pact.points(Pact.legacy(3)), true], "记下最高契约点数（466）")
	t.eq(m.warehouse.items().size(), int(base["ware"]) + 1, "送回营的进了仓库")
	t.check(m.extracted_defs.has("round_shield") and int(m.codex.get("round_shield", 0)) == 1, "图鉴和带出都记上")
	t.eq([m.runs, m.settled_runs.has(f.run.run_id), JSON.stringify(m.to_dict().get("market", {}))], [base["runs"], false, base["stock"]], "出征次数、市场还没动")
	f.pick_spawn(f.run.map.entry_ids[0])
	Support.settle(f)
	f.run.fail(&"vitality_depleted")
	f._flush()
	t.eq([f.screen, f.result.is_extracted(), m.runs, m.deaths], [GameFlow.Screen.RESULT, false, int(base["runs"]) + 1, 1], "第二张图输了：一趟、一次战败")
	t.eq([m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"round_shield").size() >= 1, m.core_clears.has(&"free_mode"), m.boss_kills], [true, true, int(base["kills"]) + 1], "第一张图的都在")
	t.eq([String(f.result.first["chapter"]), f.result.visited >= int(f.result.first["visited"]) + 1], ["free_mode", true], "结算带着第一张图那一段，点数合计")
	Support.cleanup(PREFIX)


static func run_crash(t: TestCase) -> void:
	t.begin("LINK-01 · 换图那一刻断电：这一局写上了、局外没写上 → 读档补记，只补一次；写不进这一局 → 整个退回，东西还在手上")
	var c := _content()
	var f := _linked(t, c, [&"round_shield"])
	var ware := f.meta.warehouse.items().size()
	var g := _reload(f, c)
	t.eq([t_ok, g.run.chapter.id, g.meta.warehouse.items().size(), g.meta.boss_kills], [true, NEXT, ware, f.meta.boss_kills], "正常退出再进：不重复给")
	# 局外退回换图之前
	var p := Support.paths(PREFIX)
	var old := f.meta.to_dict()
	old["linked_run"] = ""
	old["boss_kills"] = int(old["boss_kills"]) - 1
	var stale := MetaState.from_dict(old, c.items, f.meta_rules, f.tech_defs)
	for i: ItemInstance in stale.warehouse.items():
		if i.def.id == &"round_shield":
			stale.warehouse.remove(i.uid)
			break
	MetaSave.write(stale, p["meta"])
	var h := _reload(f, c)
	t.eq([h.meta.warehouse.items().size(), h.meta.boss_kills, h.meta.linked_run], [ware, f.meta.boss_kills, h.run.run_id], "补记一次")
	h = _reload(h, c)
	t.eq(h.meta.warehouse.items().size(), ware, "再读不再补")
	var k := _flow(t, c)
	_win(k)
	var rows := _rows(k.run)
	k.save_path = "user://no_such_dir_link/run.json"
	t.eq(k.take_link(k.chapter_of(NEXT)), "save_failed", "写不进去")
	t.eq([k.screen, k.run.chapter.id, _rows(k.run), k.meta.linked_run], [GameFlow.Screen.LINK, &"free_mode", rows, ""], "退回选的那一屏，一件不少")
	Support.cleanup(PREFIX)


## 走两张图回来，局外存档里许和只走一张图不同的：第二张图挣的（核心、开图、成绩）、编号、按开着的图重排的（天候、市场的货）
const MAY_DIFFER := ["unlocks", "core_clears", "pending_maps", "score", "best_run", "history", "chapter_extractions", "boss_kills", "battles_won",
	"weather", "market_stock", "settled_runs", "departed_run", "linked_run", "core_kills"]


static func run_once(t: TestCase) -> void:
	t.begin("LINK-01 · 走两张图回来，局外每次出征一次的只走一格：和只走一张图比，差的只有第二张图自己挣的")
	var c := _content()
	var one := _flow(t, c)
	var start := one.meta.to_dict().duplicate(true)
	_win(one)
	one.link_home()
	var a := one.meta.to_dict()
	var f := _linked(t, c, [], func(g: GameFlow) -> void: g.meta.extractions = 50)
	t.eq([f.meta.nursery.last_run, f.meta.letters], ["", {}], "接着走那一刻，苗圃没长、信没来")
	f.meta.extractions = 0
	f.pick_spawn(f.run.map.entry_ids[0])
	Support.settle(f)
	_win(f)
	t.check(f.leave_after_boss(), "撤离")     # BOSS-STAY-01
	t.eq([f.screen, f.result.reason], [GameFlow.Screen.RESULT, &"boss"], "第二张图打赢就回营，不再问接着走")
	var b := f.meta.to_dict()
	t.check((b["feats"] as Dictionary).erase("second_map"), "记下「还没走够」（ACH-02），别的一次成绩不变")
	var moved := []
	var apart := []
	t.check((b["flags"] as Dictionary).erase("met:linked_trip"), "百科记住走过第二张图（CODEX-01），别的旗标一样")
	for k in b:
		if JSON.stringify(a.get(k)) != JSON.stringify(start.get(k)):
			moved.append(k)
		if JSON.stringify(a.get(k)) != JSON.stringify(b[k]):
			apart.append(k)
	t.check(moved.has("runs") and moved.has("market_seed"), "单图回来：出征次数、市场各走一格")
	for k in apart:
		t.check(MAY_DIFFER.has(k), "%s 和只走一张图不一样：%s → %s" % [k, JSON.stringify(a.get(k)).left(80), JSON.stringify(b[k]).left(80)])
	Support.cleanup(PREFIX)


static func run_roles(t: TestCase) -> void:
	t.begin("LINK-01 · 行商、收藏家、赌徒按图算的账在新图重开；整趟的（余数、私铺、押的）带过去")
	var c := _content()
	var gambler := preload("res://core/run/roles/gambler_table.gd").KEY
	var route := preload("res://core/run/roles/merchant_route.gd")
	var f := _linked(t, c, [], func(g: GameFlow) -> void:
		g.run.wallet.earn(200, &"loot")
		route.state(g.run)["earned"] = 77, &"merchant")
	f.pick_spawn(f.run.map.entry_ids[0])
	var st := route.state(f.run)
	t.eq([st.get("start_funds"), st.get("earned"), st.get("passed"), (st.get("orders", []) as Array).is_empty()], [f.run.wallet.balance, 0, false, false], "行商：本钱从现在算，重新开单")
	f = _linked(t, c, [], func(g: GameFlow) -> void: g.run.exhibit.merge({"visits": {"map": "x", "n": {"3": 2}}, "gold_rem": 40, "wealth": {"x": 1}}, true), &"collector")
	t.eq([f.run.exhibit.has("visits"), f.run.exhibit.has("wealth"), int(f.run.exhibit.get("gold_rem", 0))], [false, false, 40], "收藏家：到过几次重算，余数带着")
	f = _linked(t, c, [], func(g: GameFlow) -> void: g.run.map.layout_meta[gambler] = {"used": 9}, &"gambler")
	t.check(int((f.run.map.layout_meta.get(gambler, {}) as Dictionary).get("used", 0)) == 0, "赌徒：牌桌重开")
	Support.cleanup(PREFIX)


static func run_old(t: TestCase) -> void:
	t.begin("LINK-01 · 旧的局内存档没有这一项：读得进、接着玩、打赢照样能问；平常的一局存档里不多一个键")
	var c := _content()
	var f := _flow(t, c)
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.run.to_dict()))
	t.check(not d.has("link"), "没接着走不写")
	var r := RunState.from_dict(d, f.run.chapter, f.items, f.enemies, f.sets)
	t.eq([r.link, r.enemy_hp_mult(), r.events.link_ring, LinkedTrip.level_xp(r, 100.0)], [{}, f.run.enemy_hp_mult(), 0, LinkedTrip.level_xp(f.run, 100.0)], "照旧")
	Support.cleanup(PREFIX)


static func run_stacked(t: TestCase) -> void:
	t.begin("LINK-01 + STACK-01 · 叠着的带到下一张图还叠着，额度跟着；到了船骸不能新叠，存读后也一样")
	var c := _content()
	var Rules := preload("res://tests/inventory/test_stack_01.gd")
	var pair := []
	var f := _linked(t, c, [], func(g: GameFlow) -> void:
		var b := g.run.board
		b.stack_quota = 2
		for x: ItemInstance in b.items():
			if not b.acts_as_bag(x.def) and not x.is_pinned():
				b.remove(x.uid)
		pair.append_array(preload("res://tests/ui/test_stack_01_ui.gd").stack_pair(g, b, false)))
	t.eq(pair.size(), 2, "叠上一对")
	var r := f.run
	t.eq([r.board.shared_count(), r.board.stack_quota, r.board.stack_shut], [1, 2, false], "到了下一张图还叠着")
	for it: ItemInstance in r.board.items():
		if not r.board.shared_cells(it.uid).is_empty():
			t.eq(Rules._nums(r.board, it)[1], 3.75, "圆盾还是 3.75")
	var hulk := f.chapter_of(&"stranded_hulk")
	r.chapter = r.chapter.duplicate()
	r.chapter.hull_rule = hulk.hull_rule
	r.install_modules()
	t.check(r.board.stack_shut, "会歪的船上不能新叠")


static func run_newcomers(t: TestCase) -> void:
	t.begin("LINK-01 + CARGO-01 / RELIC-01 / GATE-01 · 没送到的货在新图另定收货点；镜子一趟一次、来客写给这一趟的跟着走；碎块的账记在第一张图上")
	var c := _content()
	var f := _linked(t, c, [], func(g: GameFlow) -> void:
		var r0 := g.run
		r0.board.try_add(Cargo.make(r0.items.get_def(Cargo.EGGS), ItemInstance._next_uid + 500), true)
		var put := CargoModule.new()
		r0.modules[CargoModule.ID] = put
		put.install(r0)
		put.to = r0.travel.current_id
		r0.map.layout_meta.merge({Relics.MIRROR_USED: true, GateCallers.IN_RUN: {"shop": 1, "warm": 1}}, true))
	var r := f.run
	var mod := CargoModule.of(r)
	t.check(mod != null and mod.item() != null and mod.to == -1, "货跟着，收货点还没定")
	t.check(r.map.layout_meta.get(Relics.MIRROR_USED) == true and GateCallers._has(r, "shop"), "镜子用过了、店里还是多一件")
	f.pick_spawn(r.map.entry_ids[0])
	t.check(mod.to >= 0 and CargoModule.DEST_TYPES.has(r.map.get_node(mod.to).type), "站上出生点，定在新图上")
	var first := StringName(String(r.link["first"]["chapter"]))
	var was := [Relics.dry(f.meta, first), Relics.dry(f.meta, NEXT)]
	Relics.after_run(f.meta, r)
	t.eq([Relics.dry(f.meta, first), Relics.dry(f.meta, NEXT)], [was[0] + 1, was[1]], "只有第一张图欠一趟")
	Support.cleanup(PREFIX)


static func run_sent_affix(t: TestCase) -> void:
	t.begin("LINK-01 / SCAV-MOVE-01: only the copy sent home loses the temporary affix")
	var flow := _flow(t, _content(), 5, true, &"scavenger")
	var weapon := ItemInstance.create(flow.run.items.get_def(&"scimitar"))
	MovedAffix.put(weapon, 0, "flat", 1)
	var original := MovedAffix.of(weapon).duplicate(true)
	var sent := LinkedTrip.sent_items(LinkedTrip.record(flow.run, [weapon]), flow.run.items)
	t.eq(sent.size(), 1, "one item in the shipment")
	if sent.size() == 1:
		t.check(MovedAffix.of(sent[0]).is_empty(), "temporary affix is cleared for camp")
		t.eq(ItemAffixes.of(sent[0]), ItemAffixes.of(weapon), "permanent affixes stay intact")
	t.eq(MovedAffix.of(weapon), original, "pack item is untouched before the transfer commits")
	Support.cleanup(PREFIX)
