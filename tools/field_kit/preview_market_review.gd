## 集市现状验收。独立临时档，参数为截图输出目录。
extends CliTool

var _frames := 0
var _out := "user://market_review"
var _funds := 3000
var _flow: GameFlow = null
var _screen: Control = null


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
	UiTheme.install()     # 同导演：主题挂上，石板才有底
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var db := ItemDatabase.new()
	db.load_dir()
	_flow = GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	_flow.meta_path = "user://field_kit_market_review_meta.json"
	_flow.settings_path = "user://field_kit_market_review_settings.json"
	_flow.tech_defs = GameFlow.load_techs()
	_flow.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 2, "smithy": 0}
	_flow.derive_techs()
	_flow.ensure_market()
	_flow.meta.funds = _funds
	ItemFavorites.attach(_flow.meta)
	_screen = load("res://ui/game/meta_screen.gd").new()
	_screen.flow = _flow
	_screen.font = UiPalette.cjk_font()
	_screen.screen = GameFlow.Screen.META
	_stage.add_child(_screen)
	_screen.open({})


var _stage := SubViewport.new()
var _id: StringName
var _panel
var _remaining := 0

func _shot(key: String) -> void:
	var img := _stage.get_texture().get_image()
	assert(img.get_size() == Vector2i(1920, 1080))
	assert(img.save_png(_out.path_join(key + ".png")) == OK)
	print("SHOT ", key, " funds=", _flow.meta.funds, " notice=", _screen.notice_layer().current_text())

func _fill(left: int) -> void:
	var w := _flow.meta.warehouse
	var def := _flow.items.get_def(_id)
	var free := 0
	for page in w.pages:
		free += page.free_cell_count()
	for i in free - left:
		var inst := ItemInstance.create(def)
		inst.uid = _flow.meta.allocate_uid()
		assert(w.try_add(inst))
	assert(w.room_for(def, 1000) == left)
	_flow.meta.changed.emit()

func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_screen.show_tab("market")
		_panel = _screen.market_panel()
		assert(Market.level(_flow.meta) == 3 and _flow.meta.market_stock.size() == 8)
		_panel.show_stall(Market.LOOSE)
	if _frames == 22:
		_shot("loose")
		assert(_panel.toggle_lock(0))
		assert(_panel.buy(1) == "")
	if _frames == 36:
		_screen.notice_layer().clear()
	if _frames == 42:
		_shot("locked")
	var order := [&"food", &"arms", &"armor", &"goods", &"remedy"]
	for i in order.size():
		if _frames == 43 + 14 * i:
			_panel.show_stall(order[i])
		if _frames == 56 + 14 * i:
			_shot(order[i])
			print("PAGES ", order[i], " ", _panel.stall_view().page_count())
	if _frames == 113:
		for id in _panel.stall_view().ids():
			if _flow.items.get_def(id).cell_count() == 1:
				_id = id
				break
		var m: QtyBuyModal = _panel.ask_qty(_id)
		assert(m != null and m.most >= 3)
		m.set_qty(3)
		print("QTY ", _id, " ", m.most)
	if _frames == 128:
		_shot("batch")
		_panel.qty_modal.close()
	if _frames == 132:
		_fill(2)
	if _frames == 142:
		var m: QtyBuyModal = _panel.ask_qty(_id)
		assert(m != null and m.most == 2)
		m.set_qty(2)
	if _frames == 156:
		_shot("two")
		_panel.qty_modal.confirm()
	if _frames == 169:
		assert(_flow.meta.warehouse.room_for(_flow.items.get_def(_id), 1) == 0)
		_shot("bought")
		_screen.notice_layer().clear()
		_remaining = _flow.meta.funds
	if _frames == 175:
		_shot("full")
		assert(_panel.ask_qty(_id) == null)
	if _frames == 189:
		assert(_flow.meta.funds == _remaining)
		_shot("blocked")
		_screen.notice_layer().clear()
		_panel.show_stall(Market.LOOSE)
	if _frames == 201:
		assert(_panel.buy(2) == UiText.t("market.full"))
	if _frames == 215:
		assert(_flow.meta.funds == _remaining)
		_shot("loose_full")
		MetaSave.remove(_flow.meta_path)
		GameSettings.remove(_flow.settings_path)
		finish(0)
		return true
	return false
