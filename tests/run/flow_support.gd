## 一局级套件共用的帮助函数（102 第 A-4 / A-5 条）：造一个带独立存档路径的 [GameFlow]、走到某个点、
## 把当前这一屏看完、找保险箱点。
##
## 文件名不以 `test_` 开头 —— `run_tests.gd` 扫的是套件，这里是套件的工具。
## 以前这些函数在每个 `test_author_*.gd` 里各写一份，搬用例的时候就得连着抄；收到这里之后搬用例只搬用例。
## 精简 T-1：造 [GameFlow] 的底座与「把叠层看完」也从 test_node_screens 搬了过来，那边改成调这里。
extends RefCounted


## 一组互不打扰的存档路径（同一个前缀同一组）
static func paths(prefix: String) -> Dictionary:
	return {"run": "user://test_%s_run.json" % prefix, "meta": "user://test_%s_meta.json" % prefix,
		"settings": "user://test_%s_settings.json" % prefix}


## 一个用这组路径的 [GameFlow]。先把这组路径清掉（上一次跑挂在半路可能留下存档；[param keep_saves] 为 true 时留着，
## 给「存了再读档接着走」的用例）；内容里装了的表都接上 —— 没装的留空，接上等于没接，所以各套件只要装自己原来装的；
## 玩家基线血量 [param hp]（≤ 0 不设基线、用一局默认的）；局外规则 [param rules]（null 时用内容里的，都没有就是
## [MetaState] 的默认）
static func flow(c: TestSupport.Content, prefix: String, hp: float = 10000.0, rules: MetaRules = null,
		keep_saves: bool = false) -> GameFlow:
	if not keep_saves:
		cleanup(prefix)
	var meta_rules := rules if rules != null else c.meta_rules
	var f := GameFlow.new(c.items, c.enemies, c.sets, MetaState.new(meta_rules))
	f.meta_rules = meta_rules
	f.chapters = [c.chapter] as Array[ChapterDef]
	f.loadouts = c.loadouts
	f.event_defs = c.events
	f.buff_defs = c.buffs
	f.difficulties = c.difficulties
	f.characters = c.characters
	f.hunter_defs = c.hunter_defs
	f.faith_defs = c.faiths
	f.recipes = c.recipes
	var p := paths(prefix)
	f.save_path = String(p["run"])
	f.meta_path = String(p["meta"])
	f.settings_path = String(p["settings"])
	if keep_saves and MetaSave.exists(f.meta_path):
		f.meta = MetaSave.read(c.items, f.meta_path, meta_rules)
	if hp > 0.0:
		f.player_baseline = CombatantBaseline.with_hp(hp)
	return f


## 删掉这组路径下的文件
static func cleanup(prefix: String) -> void:
	var p := paths(prefix)
	RunSave.remove(String(p["run"]))
	MetaSave.remove(String(p["meta"]))
	GameSettings.remove(String(p["settings"]))


## 奉 [param faith_id]（作者 2026-11-30 删了信物：选了就是奉着）
static func follow(run: RunState, faith_id: StringName) -> void:
	run.choose_starting_faith(faith_id)


## 把一件信仰道具放上棋盘并奉它的神；放不下就到地上并返回 null
static func activate(run: RunState, item_id: StringName) -> ItemInstance:
	var def := run.items.get_def(item_id)
	if def == null:
		return null
	var inst := ItemInstance.create(def)
	if run.board.try_add(inst, true):
		if def.has_faith():
			run.choose_starting_faith(FaithTags.id_of_tag(def.faith_tag()))     # 信仰重构 A：放上去不自动改信，测试替玩家选神
		return inst
	run.storage.admit(inst)
	return null


## 图上的保险箱点（没有 null）
static func safe_node(run: RunState) -> MapNode:
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"safe":
			return run.map.get_node(id)
	return null


## 从当前点走到某个点（沿最短路），每一步把叠层看完；到不了 / 一局结束返回 false
static func walk_to(f: GameFlow, target: int, stop_at_screen: int = -1) -> bool:
	var run := f.run
	var guard := 0
	while run.travel.current_id != target and guard < 40 and not run.is_over():
		guard += 1
		var dist := MapNavigator.distance_map(run.map, target)
		var best := -1
		for n in run.travel.available_moves():
			if dist.has(n) and (best < 0 or int(dist[n]) < int(dist[best])):
				best = n
		if best < 0 or not f.step_to(best):
			return false
		if run.travel.current_id == target and stop_at_screen >= 0:
			var g := 0
			while GameFlow.is_overlay(f.screen) and f.screen != stop_at_screen and g < 20:
				g += 1
				settle_one(f)
			return true
		settle(f)
	return run.travel.current_id == target


## 把叠层一路看完直到地图（最多 30 屏），每一屏按 [method settle_one] 处理 —— 撤离点的事件选第 0 项就是「撤离」
static func settle(f: GameFlow) -> void:
	var guard := 0
	while GameFlow.is_overlay(f.screen) and guard < 30:
		guard += 1
		settle_one(f)


## 只把当前这一屏看完（不像 [method settle] 那样一路看到地图）
static func settle_one(f: GameFlow) -> void:
	match f.screen:
		GameFlow.Screen.PREBATTLE:
			f.start_battle()
		GameFlow.Screen.LOOT:
			f.take_all_loot()
		GameFlow.Screen.SEARCH:
			f.run.events.current_search.leave()
		GameFlow.Screen.SHOP:
			f.run.events.current_shop.leave()
		GameFlow.Screen.RANSOM:
			f.refuse_ransom()     # 256：天平上不答复就一直停着
		GameFlow.Screen.TROPHY:
			f.leave_trophy()     # TROPHY-01：首领留下的大件不搬
		GameFlow.Screen.LINK:
			f.link_home()     # LINK-01：打赢核心以后回营
		GameFlow.Screen.BOSS_LEAVE:
			f.leave_after_boss()     # BOSS-STAY-01
		GameFlow.Screen.SIDE_PICK:
			parting(f)     # AREA-EVEN-01
		GameFlow.Screen.EVENT:
			if f.run.events.pending_event() != null:
				f.choose_event(0)
			else:
				f.resume()
		_:
			f.resume()


## 218 补充一：开局屏「出发」—— 第一次出发先弹「军团的交代」，这里替玩家点「知道了」接着出发。返回开没开成局（没弹交代就是 [method SetupScreen.depart] 的返回）
static func depart(setup) -> bool:
	var flow_: GameFlow = setup.flow
	var went: bool = setup.depart()
	if went and flow_.screen == GameFlow.Screen.EVENT and bool(flow_.last_payload.get("briefing", false)):
		flow_.close_briefing()
		return flow_.run != null
	return went


## 统一教程（方案 2026-11-18 §8.1）：教程没通时出不了常规图 —— 要直接开常规图的测试先把这份局外的教程记成通过
static func pass_tutorials(f: GameFlow) -> void:
	for c in f.tutorial_chapters():
		f.meta.grant_unlock(c.hidden_by_unlock)


## 388：开局那一次质变选牌会在地图一露面就弹出来；只看别的东西的测试先把它选掉（关掉已经弹出的那层）
static func skip_opening_pick(map: Node, run: RunState) -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if map != null and map.get("_level_pick") != null:
		map.call("_drop_level_pick")


## 小型区域离开前的三选一（AREA-EVEN-01）：挑第一件，回营地。返回挑到的
static func parting(f: GameFlow) -> ItemInstance:
	var got := f.side_pick_take(0)
	f.side_pick_go()
	return got


## 同上，只有一局、没有 [GameFlow] 走屏的时候
static func parting_run(r: RunState) -> void:
	SidePick.take(r, 0)
	r.leave_early(SideAreaDef.HOME)


## 作者 12-24 起专属牌也是随机出：抽到就用，没抽到就把它换进这一批。返回它在这一批里的下标，不能出 = -1
static func offer_slot(lv: LevelModule, cid: StringName) -> int:
	var ids := lv.offer()
	if ids.has(cid):
		return ids.find(cid)
	if ids.is_empty() or not lv.eligible(cid) or lv.rules().is_qual(cid) != bool(lv.current_pick().get("qual", false)):
		return -1
	lv.offer_ids[0] = String(cid)
	return 0


## 占星师、机关师只带星轨仪、机关匣和棘轮锤出门；要试手法的测试自己把经尺、机关匣里的东西摆上
static func fill_kit(t: TestCase, run: RunState) -> void:
	var rows: Array = {&"mechanist": [[&"knife", Vector2i(1, 0)]],
		&"astrologer": [[&"bandage", Vector2i(0, 0)], [&"salve", Vector2i(1, 0)], [&"whetstone", Vector2i(2, 0)]]}.get(run.character_id, [])
	for row: Array in rows:
		t.check(run.board.place(ItemInstance.create(run.items.get_def(row[0])), row[1]), "摆上 %s" % row[0])
