## 作者 12-05：「【药材感知】选了之后不会获得道具，看看同类效果」—— 道具其实给了，但悄悄进了背包，看不出来。
## 作者 12-05 改：「改成一个弹窗提示获得了什么，然后掉到地上，以后所有这种直接给道具的都这么做」。
## 这里走真的游戏屏：走进各种点时弹的选牌、同类给道具的牌（食材感知、培育、甄选、初种采摘），每次东西在地上、弹窗写了是什么；奇迹（换素材）告示
extends RefCounted

const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "card_gifts"


static func _new_game(root: Window, c: TestSupport.Content, kit: LoadoutDef, seed_: int, entry: int) -> Node:
	var ch := c.chapter.duplicate() as ChapterDef
	ch.coaches = {}
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [ch] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.begin(ch, kit, seed_, [] as Array[int], null)
	game.base().pick_spawn(entry)
	Support.skip_opening_pick(game.base(), flow.run)
	return game


static func _done(game: Node) -> void:
	game.queue_free()
	Support.cleanup(PREFIX)


static func _uids(run: RunState) -> Dictionary:
	var out := {}
	for inst in run.board.items():
		out[(inst as ItemInstance).uid] = "board"
	for inst in run.storage.items():
		out[(inst as ItemInstance).uid] = "ground"
	return out


## 选牌窗里点第一张，先把它换成 [param cid]。返回新多出来的那件 {inst, where}
static func _pick(map: Node, run: RunState, cid: StringName) -> Dictionary:
	var lv := LevelModule.of(run)
	var panel: LevelPickPanel = map.level_pick_panel()
	if panel == null:
		return {}
	lv.offer()
	if cid != &"":
		lv.offer_ids[0] = String(cid)
	var before := _uids(run)
	panel.choose(0)
	var after := _uids(run)
	for uid in after:
		if not before.has(uid):
			var inst: ItemInstance = run.board.get_item(uid) if after[uid] == "board" else (run.storage.get_item(uid) as ItemInstance)
			return {"inst": inst, "where": after[uid]}
	return {}


## 弹窗开着、里面有 [param def] 那一行；看完关掉
static func _popup_shows(map: Node, def: ItemDef) -> bool:
	var pop: Control = map.gift_popup()
	if pop == null or def == null:
		return false
	var ok := pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Names.of(def))
	map.close_gifts()
	return ok


static func _fill_bag(run: RunState) -> void:
	var filler := run.items.get_def(&"dried_herbs")
	var guard := 0
	while guard < 300 and run.board.try_add(ItemInstance.create(filler)):
		guard += 1


static func frame_herb_sense_on_arrival(t: TestCase, root: Window) -> void:
	t.begin("药材感知：走进各种点时弹的选牌里拿，药材掉在地上（背包有空也一样），弹窗写了是什么；点的界面开过、看完还在")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var types: Array[StringName] = [&"battle", &"search", &"event", &"shop", &"rest", &"chest"]
	for i in types.size():
		var type := types[i]
		var found := GF._seed_with(c, type, kit.items)
		if found.is_empty():
			continue
		var game := _new_game(root, c, kit, int(found["seed"]), int(found["entry"]))
		var flow: GameFlow = game.flow
		var run := flow.run
		var map = game.base()
		Support.follow(run, &"nature")
		var full := i == 0     # 第一种点顺便看背包满了的那一路（一样在地上）
		if full:
			_fill_bag(run)
		var lv := LevelModule.of(run)
		lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
		map.step(int(found["next"]))
		map._arrive_pending = lv.pending() - 1
		map._view.finish_hop()
		map._view.finish_land()
		t.check(map.level_pick_open(), "%s：走进点时弹了选牌" % type)
		var got := _pick(map, run, &"god_nature_herb_sense")
		var inst := got.get("inst", null) as ItemInstance
		t.check(inst != null and NatureGifts.is_herb(inst.def), "%s：给了一件药材（%s）" % [type, String(inst.def.id) if inst != null else "无"])
		if inst == null:
			_done(game)
			continue
		t.eq(String(got["where"]), "ground", "%s：掉在地上%s" % [type, "（背包满了）" if full else "（背包有空也不进）"])
		map._show_gifts()
		t.check(_popup_shows(map, inst.def), "%s：弹窗写了给的是什么" % type)
		game._try_release()
		Support.settle(flow)
		t.check(_uids(run).has(inst.uid), "%s：点的界面看完，那件还在" % type)
		_done(game)


static func frame_same_kind_cards(t: TestCase, root: Window) -> void:
	t.begin("同类给道具的牌：食材感知、培育、甄选、初种采摘 —— 在真的选牌窗里拿，都掉在地上、都弹窗；奇迹（换背包里的素材）告示")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	var game := _new_game(root, c, kit, int(found["seed"]), int(found["entry"]))
	var flow: GameFlow = game.flow
	var run := flow.run
	var map = game.base()
	var lv := LevelModule.of(run)
	Support.follow(run, &"nature")
	run.items.set_locked([])     # 信物、赐福道具（种子带神的标签）：这份测试存档没开信仰，随机来源里本来不出
	var cases := [[&"god_nature_food_sense", &"ingredient"], [&"god_nature_sow", &"seed"]]
	for cs in cases:
		map._status.text = ""
		lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
		map.show_level_pick()
		var got := _pick(map, run, cs[0])
		var inst: ItemInstance = got.get("inst", null)
		t.check(inst != null and inst.def.has_tag(cs[1]) and got["where"] == "ground", "%s：给了一件 %s，在地上" % [cs[0], cs[1]])
		map._show_gifts()
		t.check(inst != null and _popup_shows(map, inst.def), "%s：弹窗" % cs[0])
		map.close_level_pick()
	# 初种长到一阶：选「采摘」给一件自然系道具
	lv.taken[String(NatureCyclePerk.SEED)] = 1
	lv.god_state[NatureCyclePerk.SEED_CHOICE] = true
	lv.offer_ids.clear()
	map._status.text = ""
	lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
	map.show_level_pick()
	lv.offer()
	t.check(lv.seed_offer(), "初种：摆的是继续培育 / 采摘")
	var at := lv.offer().find(NatureCyclePerk.SEED_PICK)
	var before := _uids(run)
	(map.level_pick_panel() as LevelPickPanel).choose(at)
	var fresh := _uids(run).keys().filter(func(u: int) -> bool: return not before.has(u))
	t.eq(fresh.size(), 1, "初种采摘：给了一件")
	map._show_gifts()
	t.check(not fresh.is_empty() and run.storage.has_item(fresh[0]) and _popup_shows(map, run.storage.get_item(fresh[0]).def), "初种采摘：在地上，弹窗")
	map.close_level_pick()
	# 大地之神【甄选】：三件材料挑一件
	run.selected_faith = &"earth"
	lv.offer_ids.clear()
	lv.god_state[EarthHeavenPerk.SELECT_KEY] = ["iron_ore", "copper_ingot", "dried_herbs"]
	map._status.text = ""
	lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
	map.show_level_pick()
	t.check(EarthHeavenPerk.select_offer(lv) or not lv.offer().is_empty() and EarthHeavenPerk.select_offer(lv), "甄选：摆的是三件材料")
	before = _uids(run)
	(map.level_pick_panel() as LevelPickPanel).choose(0)
	fresh = _uids(run).keys().filter(func(u: int) -> bool: return not before.has(u))
	t.eq(fresh.size(), 1, "甄选：给了一件")
	map._show_gifts()
	t.check(not fresh.is_empty() and run.storage.has_item(fresh[0]) and _popup_shows(map, run.storage.get_item(fresh[0]).def), "甄选：在地上，弹窗")
	map.close_level_pick()
	# 日神【奇迹】：背包里一件素材换成高一档的
	run.selected_faith = &"sun"
	lv.offer_ids.clear()
	run.board.try_add(ItemInstance.create(run.items.get_def(&"iron_ore")))
	map._status.text = ""
	lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
	map.show_level_pick()
	_pick(map, run, &"god_sun_miracle")
	var m: Dictionary = lv.god_state.get("miracle_last", {})
	t.check(not m.is_empty(), "奇迹：换了一件（%s）" % [m])
	var to := run.items.get_def(StringName(String(m.get("to", ""))))
	t.check(to != null and String(map._status.text).contains(Names.of(to)), "奇迹：告示写了换成什么（%s）" % map._status.text)
	_done(game)
