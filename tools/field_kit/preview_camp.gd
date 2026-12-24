## 导航稿三页的实机截图：基地总览、铁匠铺、仓库。独立临时档，参数：截图输出目录 [只拍哪几张的开头，逗号隔开]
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
		["nursery", func(): _screen.show_tab("nursery")],
		["smithy", func(): _screen.show_tab("smithy")],
		["smithy_open", func(): _screen.smithy_panel().open_recipe(SHOWN)],
		["smithy_pick", func():
			_screen.smithy_panel().press_main()
			_pick_dear()],
		["smithy_filled", func(): _screen.smithy_panel().press_main()],
		["smithy_check", func(): _screen.smithy_panel().press_main()],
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


## 手挑一件最贵的
func _pick_dear() -> void:
	var p = _screen.smithy_panel()
	var r := SmithRecipeDef.find(_flow.smith_recipes, SHOWN)
	p.pick_line(Smithy.line_keys(r).back())
	var all := Smithy.line_choices(_flow.meta, r, Smithy.line_keys(r).back())
	p.picker().pages.toggle_select(all.back().uid)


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
