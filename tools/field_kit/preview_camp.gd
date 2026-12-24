## 导航稿各页的实机截图：基地总览、铁匠铺、仓库、科技、委托、苗圃。独立临时档，参数：截图输出目录 [只拍哪几张的开头，逗号隔开]
extends CliTool

const STEP_FRAMES := 14

var _out := "user://camp"
var _frames := 0
var _at := 0
var _flow: GameFlow = null
var _screen: Control = null
var _stage := SubViewport.new()
var _steps: Array = []


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_stage.size = Vector2i(1920, 1080)
	_stage.size_2d_override = Vector2i(1778, 1000)
	_stage.size_2d_override_stretch = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_stage)
	UiTheme.install()
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var db := ItemDatabase.new()
	db.load_dir()
	_flow = GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	_flow.meta_path = "user://field_kit_camp_meta.json"
	_flow.settings_path = "user://field_kit_camp_settings.json"
	_flow.tech_defs = GameFlow.load_techs()
	_flow.smith_recipes = SmithRecipeDef.load_all()
	var m := _flow.meta
	m.tech_levels = {"warehouse": 1, "pack": 1, "market": 2, "smithy": 3}
	_flow.derive_techs()
	_flow.ensure_market()
	m.funds = 1860
	for f in ["growers", "greylamp", "society", "pantheon"]:
		m.commissions.rep[f] = 60
		m.commissions.arrived[f] = 1
	m.set_flag(&"arrival_seen_pantheon")
	m.commissions.grants["nursery"] = true
	_flow.characters = GameFlow.load_characters()
	m.last_character = _flow.characters[0].id
	m.history = [{"outcome": "extracted", "value": 1240, "battles_won": 7, "items": range(14)}]
	_fill(db)
	ItemFavorites.attach(m)
	if _flow.settings != null:
		_flow.settings.first_hints = false     # 初次提示的纸条会盖住版面
	_screen = load("res://ui/game/meta_screen.gd").new()
	_screen.flow = _flow
	_screen.font = UiPalette.cjk_font()
	_screen.screen = GameFlow.Screen.META
	_stage.add_child(_screen)
	_screen.open({})
	_steps = [
		["overview", func(): _screen.show_tab("expedition")],
		["overview_nav", func(): _screen.camp_bar().nav_btn.pressed.emit()],
		["warehouse_intake", func(): _screen.show_tab("warehouse")],
		["warehouse_dual", func():
			_flow.store_all()
			_screen._refresh()],
		["warehouse_sell", func(): _screen.set_sell_mode(true)],
		["market", func(): _screen.show_tab("market")],
		["alchemy", _show_alchemy],
		["alchemy_precious", func(): _screen.alchemy_panel().press_go()],
		["canteen", _show_canteen],
		["canteen_roast", func(): _screen.canteen_panel().open_roast()],
		["canteen_brew", func():
			_screen.canteen_panel().roast_sheet.close()
			_screen.canteen_panel().show_brew(true)],
		["pantheon", _show_pantheon],
		["pantheon_open", func(): _screen.pantheon_panel().select(&"sun")],
		["god_cards", func(): _screen.pantheon_panel().open_book()],
		["god_cards_stats", func(): _screen.pantheon_panel().book.toggle_stats()],
		["lib", _show_library.bind("")],
		["lib_codex", _show_library.bind("codex")],
		["lib_records", _show_library.bind("records")],
		["lib_records_pack", func(): (_screen.records_window().find_child("Depart", true, false) as Button).pressed.emit()],
		["lib_case", _show_library.bind("keepsakes")],
		["lib_case_pick", func(): _screen.showcase().start_picking(4)],
		["lib_ach", _show_library.bind("achievements")],
		["lib_book", _show_library.bind("encyclopedia")],
		["nursery", _show_nursery],
		["nursery_gear", func():
			_screen.nursery_panel().show_plot(1)
			_screen.nursery_panel().show_group(&"gear")],
		["smithy", func(): _screen.show_tab("smithy")],
		["smithy_open", func(): _screen.smithy_panel().open_recipe(SHOWN)],
		["smithy_pick", func():
			_screen.smithy_panel().press_main()
			_pick_dear()],
		["smithy_filled", func(): _screen.smithy_panel().press_main()],
		["smithy_check", func(): _screen.smithy_panel().press_main()],
		["tech", func():
			_screen.show_tab("tech")
			_flow.meta.tech_levels["warehouse"] = 5
			_give_tech(&"warehouse", 1)
			_screen.tech_panel().select(&"warehouse")],
		["tech_mechanism", func():
			_flow.meta.insight = 2
			_screen.tech_panel().show_tree(TechDef.TREE_MECHANISM)],
		["tech_precious", _show_precious],
		["commission_story", func():
			_screen.close_precious()
			_screen.show_tab("commission_story")],
		["commission_regular", func(): _screen.show_tab("commission_regular")],
		["commission_reputation", func(): _screen.show_tab("commission_reputation")],
	]
	if args.size() > 1:     # 只拍名字以这几样开头的
		_steps = _steps.filter(func(s: Array) -> bool: return Array(args[1].split(",")).any(func(k: String) -> bool: return String(s[0]).begins_with(k)))


## 仓库里放些素材和装备，再带回一背包东西
func _fill(db: ItemDatabase) -> void:
	var ids: Array = db.ids(true)
	Ids.sort(ids)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mats := ids.filter(func(id) -> bool: return db.get_def(id).tags.has(&"material"))
	var gear := ids.filter(func(id) -> bool: return db.get_def(id).tags.has(&"weapon") or db.get_def(id).tags.has(&"armor"))
	_stock(db)
	for i in 26:
		_flow.meta.warehouse.try_add(ItemInstance.create(db.get_def(mats[rng.randi() % mats.size()])))
	for i in 9:
		_flow.meta.warehouse.try_add(ItemInstance.create(db.get_def(gear[rng.randi() % gear.size()])))
	for id in [&"iron_ingot", &"iron_ingot", &"iron_ingot", &"leather", &"leather"]:
		if db.get_def(id) != null:
			_flow.meta.warehouse.try_add(ItemInstance.create(db.get_def(id)))
	var bags := ids.filter(func(id) -> bool: return BagRack.holds(db.get_def(id)))
	for i in 5:
		_flow.meta.put_bag(ItemInstance.create(db.get_def(bags[i * 3 % bags.size()])))
	_flow.meta.board = GridInventory.new(Vector2i(8, 7))
	for i in 9:
		_flow.meta.board.try_add(ItemInstance.create(db.get_def((gear if i % 3 == 0 else mats)[rng.randi() % 20])))


const SHOWN := &"forge_flame_bonesteel_broadsword"


## 给 [constant SHOWN] 备料：每一项贵贱各几件
func _stock(db: ItemDatabase) -> void:
	var r := SmithRecipeDef.find(_flow.smith_recipes, SHOWN)
	_flow.meta.tech_levels[String(r.tech)] = r.tech_level
	var ids: Array = db.ids(true)
	Ids.sort(ids)
	for key in Smithy.line_keys(r):
		var got := 0
		for id in ids:
			if got < 5 and Smithy.line_fits(r, key, ItemInstance.create(db.get_def(id))):
				for _n in 2:
					_flow.meta.warehouse.try_add(ItemInstance.create(db.get_def(id)))
				got += 1


## 炼金：筛素材一键勾上，再手勾一件拿不回来的
func _show_alchemy() -> void:
	_flow.meta.commissions.rep["society"] = 100
	_flow.meta.commissions.grants["alchemy"] = true
	_flow.meta.dust = 1280
	var core := ItemInstance.create(_flow.items.get_def(&"jimie_core_fire"))
	_flow.meta.warehouse.try_add(core, true)
	_screen._refresh()
	_screen.show_tab("alchemy")
	_screen.shelf().set_filter(&"material", -1)
	_screen.alchemy_panel().one_click()
	_screen.shelf().toggle_select(core.uid)


## 食堂：食材仓库放些食材，锅里照一份缺料的配方
func _show_canteen() -> void:
	var m := _flow.meta
	m.commissions.grants["canteen"] = true
	m.commissions.rep["greylamp"] = 100
	_screen._refresh()
	var give := func(ids: Array) -> void:
		for id: StringName in ids:
			m.canteen.store.try_add(ItemInstance.create(_flow.items.get_def(id)), true)
	give.call([&"big_pumpkin", &"mountain_pear", &"mint_bundle", &"fragrant_root", &"game_meat"])
	_screen.show_tab("canteen")
	var p = _screen.canteen_panel()
	for it: ItemInstance in m.canteen.store.items():
		InventoryService.transfer_auto(m.canteen.store, it.uid, m.canteen.pot)
	p.save_menu("林地炖锅")
	for it: ItemInstance in m.canteen.pot.items().slice(3):
		m.canteen.pot.remove(it.uid)
	give.call([&"turnip", &"honey_pomelo", &"long_scallion", &"black_bean", &"game_meat", &"game_meat", &"mountain_yam", &"wild_berry"])
	p.refresh()


## 万神院：解锁了两座，日神的牌选过几张
func _show_pantheon() -> void:
	var m := _flow.meta
	if _screen.pantheon_panel() != null and _screen.pantheon_panel().book != null:
		_screen.pantheon_panel().escape()
	_flow.faith_defs = FaithDef.load_all()
	_flow.buff_defs = RunBuffs.load_all()
	m.temples = [&"brute", &"sun"]
	m.commissions.rep["pantheon"] = 100
	m.commissions.entries["pantheon_temple_50"] = {"state": CommissionBook.DONE, "times": 1}
	m.commissions.entries["pantheon_temple_100"] = {"state": CommissionBook.DONE, "times": 1}
	m.card_tally = {"god_sun_sunbath": [6, 6, 4, 2], "god_sun_sunbath_up": [3, 3, 3, 2], "god_sun_dusk": [2, 2, 1, 0], "god_sun_noon": [5, 3, 1, 1]}
	_screen.show_tab("pantheon")
	_screen.pantheon_panel().refresh()


## 两片地：种上几样、过两局，手里再有几件种苗
func _show_nursery() -> void:
	var m := _flow.meta
	m.commissions.grants["canteen"] = true
	m.nursery.fit(2)
	for crop in [&"honeydew", &"big_pumpkin", &"wild_scallion", &"long_scallion", &"bitter_endive", &"wild_berry", &"fragrant_root", &"turnip"]:
		for id in (Nursery.CROPS[crop] as Dictionary)["seed"]:
			for _n in 2:
				m.stash_item(ItemInstance.create(_flow.items.get_def(StringName(String(id)))))
	for pair in [[0, &"fragrant_root"], [0, &"wild_berry"], [0, &"long_scallion"], [0, &"honeydew"], [1, &"wild_scallion"]]:
		_flow.sow_crop(pair[0], pair[1])
	for k in 2:
		Nursery.advance(m, "preview%d" % k)
	_screen.show_tab("nursery")
	_screen.nursery_panel().show_group(&"veg")


## 图书馆：点亮一半道具，过几局，摆几件
func _show_library(page: String) -> void:
	var m := _flow.meta
	if m.showcase.is_empty():
		var ids := _flow.items.ids(true)
		for i in ids.size():
			if i % 3 != 0:
				m.codex[String(ids[i])] = 1 + i % 4
		for id in _flow.items.keepsake_ids().slice(0, 2):
			m.grant_keepsake(StringName(String(id)))
		_flow.help_pages = GameFlow.load_help_pages()
		_flow.achievement_defs = GameFlow.load_achievements()
		_flow.chapters = GameFlow.load_chapters()
		_flow.buff_defs = RunBuffs.load_all()
		m.showcase.assign([&"broadsword", &"blessed_shield", &"blessed_longbow", &"bone_greatsword"])
		for i in 6:
			var r := RunResult.new()
			r.outcome = &"defeated" if i == 2 else &"extracted"
			r.reason = &"vitality_depleted" if i == 2 else &"extract"
			r.chapter_id = _flow.chapters[0].id
			r.character_id = _flow.characters[0].id
			r.value = 400 + 90 * i
			r.steps = 31 + i
			r.battles_won = 7 + i
			r.run_level = 6
			r.scale_id = &"medium"
			r.ended_at = 1766500000 + 5000 * i
			for id in ids.slice(10 * i, 10 * i + 14):
				r.carried.append(ItemInstance.create(_flow.items.get_def(id)))
			r.carried.append(ItemInstance.create(_flow.items.get_def(ids[10 * i])))
			for id: StringName in [&"god_sun_sunbath", &"god_sun_dusk", &"god_sun_noon"]:
				r.cards.append({"id": id, "count": 1 + i % 2})
			m.absorb(r)
			m.history[0]["depart"] = {"size": [8, 6], "rows": [["broadsword", 0, 0, 0], ["great_axe", 3, 0, 0], ["longbow", 6, 0, 0]]}
			m.history[0]["dmg"] = [["great_axe", 1840], ["longbow", 960], ["broadsword", 410]]
	_screen._refresh()
	_screen.show_tab("shelf")
	if page != "":
		_screen.open_shelf(page)


## 手挑一件最贵的
func _pick_dear() -> void:
	var p = _screen.smithy_panel()
	var r := SmithRecipeDef.find(_flow.smith_recipes, SHOWN)
	p.pick_line(Smithy.line_keys(r).back())
	var all := Smithy.line_choices(_flow.meta, r, Smithy.line_keys(r).back())
	p.picker().pages.toggle_select(all.back().uid)


## 给这项科技的下一级备 [param lack] 件不够的料，别的都够
func _give_tech(id: StringName, lack: int) -> TechTier:
	var tier := TechService.next_tier(_flow.meta, _flow.tech_of(id))
	for key in tier.items:
		var def := _flow.items.get_def(StringName(String(key)))
		for _n in int(tier.items[key]) - lack:
			_flow.meta.warehouse.try_add(ItemInstance.create(def))
		lack = 0
	return tier


## 找一项要史诗材料的科技，升到那一级前面，按【一键交付】
func _show_precious() -> void:
	for def: TechDef in _flow.tech_defs:
		for lv in def.max_level():
			if (def.tiers[lv] as TechTier).items.keys().any(func(k) -> bool: return _flow.items.get_def(StringName(String(k))) != null and _flow.items.get_def(StringName(String(k))).rarity >= 3):
				for req in def.requires:
					_flow.meta.tech_levels[String(req)] = maxi(1, TechService.level(_flow.meta, req))
				_flow.meta.tech_levels[String(def.id)] = lv
				_give_tech(def.id, 0)
				_flow.meta.changed.emit()
				_screen.tech_panel().select(def.id)
				_screen.tech_panel().ask_submit(_screen.tech_panel().givable())
				return


func tick(_delta: float) -> bool:
	_frames += 1
	if _at >= _steps.size():
		finish(0)
		return true
	if _frames % STEP_FRAMES == 2:
		(_steps[_at][1] as Callable).call()
	elif _frames % STEP_FRAMES == 0:
		_stage.get_texture().get_image().save_png("%s/%02d_%s.png" % [_out, _at, _steps[_at][0]])
		_at += 1
	return false
