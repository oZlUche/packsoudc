## 集市现状验收。独立临时档，参数为截图输出目录。
extends CliTool

var _frames := 0
var _filter_step := 0
var _goods_step := 0
var _food_step := 0
var _arms_step := 4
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

var _shelf := Rect2()
var _wallet := Rect2()
var _body := Rect2()
var _arms_seen := {}

func _audit(key: String) -> void:
	var fixed: StallView = _panel.stall_view()
	var loose: bool = _panel.on_loose()
	var views: Array = _panel.views() if loose else fixed.views()
	var prices: Array = _panel.prices() if loose else fixed.prices()
	var blocked: Array[Control] = [_panel._capacity, _panel.funds_label() if loose else fixed.funds]
	if loose:
		blocked.append_array([_panel.refresh_key(), _panel.restock_note(), _panel.npc])
	else:
		var first := fixed.slot_rect(0)
		var stage := fixed.stage
		var grid: Dictionary = stage.layout().grid
		var cabinet := stage.interior()
		if not _body.has_area():
			_body = cabinet
		assert(cabinet == _body and cabinet.grow(1).encloses(stage.to_local_rect(grid)))
		assert(fixed.scroll.visible == (fixed.page_count() > 1))
		print("POS ", key, " ", fixed.size, " ", stage.scale_factor(), " ", stage.global_position, " ", fixed.get_viewport_rect())
		assert(stage.global_position.y + cabinet.end.y + stage.BASE * stage.scale_factor() <= stage.get_viewport_rect().size.y + 1)
		assert(views.size() == mini(fixed.per_page(), fixed._defs.size() - fixed.first_index()))
		for i in fixed.per_page():
			var slot := fixed.slot_rect(i)
			assert(is_equal_approx(slot.size.x, first.size.x))
			assert(is_equal_approx(slot.size.y, first.size.y))
			if i < views.size():
				var area := Rect2(stage.at(slot.position), slot.size * stage.scale_factor()).grow(1)
				assert(area.encloses(Rect2(prices[i].position, prices[i].size * prices[i].scale)), "%s %d exceeds %s" % [key, i, area])
				if views[i].rotation == 0.0:     # 斜着的按图的不透明轮廓摆，空的角会出格
					assert(area.encloses(views[i].get_rect()), "%s %d exceeds %s" % [key, i, area])
		assert(is_equal_approx(float(grid.w), 1020.0))
		print("GRID ", key, " ", fixed.size, " ", stage.scale_factor(), " ", stage.global_position, " ", first.size, " ", fixed.page_count(), " ", fixed.first_index())
		var bounds := fixed.stage.get_global_rect()
		if not _shelf.has_area():
			_shelf = bounds
			_wallet = fixed.funds.get_global_rect()
		assert(bounds == _shelf and fixed.funds.get_global_rect() == _wallet)
	if fixed.filters.visible and not loose:
		blocked.append(fixed.filters)
	for i in views.size():
		var def := Market.def_at(_flow.meta, _flow.items, i) if loose else _flow.items.get_def(fixed.ids()[i])
		if not def.tags.has(&"weapon"):
			assert(views[i].cell_px <= InventoryView.CELL)
	if _panel.stall_id() == &"arms" and not key.begins_with("filter"):
		assert(fixed.first_index() == _arms_seen.size())
		for i in fixed.ids().size():
			var id := fixed.ids()[i]
			assert(not _arms_seen.has(id))
			_arms_seen[id] = true
			print("WEAPON ", key, " ", id, " ", views[i].size)
		if fixed.page == fixed.page_count() - 1:
			assert(_arms_seen.size() == fixed._defs.size())
	if loose and key == "loose":
		for i in views.size():
			print("LOOSE ", Market.def_at(_flow.meta, _flow.items, i).id, " ", views[i].size)
	var seen: Array[Rect2] = []
	for c in blocked + prices + views.filter(func(v: Control) -> bool: return v.rotation == 0.0):
		var rect: Rect2 = c.get_global_rect()
		assert(rect.has_area())
		for prior in seen:
			assert(not prior.intersects(rect), "%s %s %s %s" % [key, c.name, prior, rect])
		seen.append(rect)
	var free := 0
	for page in _flow.meta.warehouse.pages:
		free += page.free_cell_count()
	assert(_panel._capacity_text.text == UiText.t("market.capacity") % [free, 160])
	print("AUDIT ", key, " ", _panel._capacity_text.text, " ", views.size())

func _shot(key: String) -> void:
	_audit(key)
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
	if _frames == 56 and _food_step < _panel.stall_view().page_count() * 4:
		var n := floori(_food_step / 4.0)
		if _food_step % 4 == 0:
			_panel.stall_view().show_page(n)
		if _food_step % 4 == 3:
			_shot("food%d" % (n + 1))
		_food_step += 1
		return false
	if _frames == 71 and _arms_step < _panel.stall_view().page_count() * 4:
		var n := floori(_arms_step / 4.0)
		if _arms_step % 4 == 0:
			_panel.stall_view().show_page(n)
		if _arms_step % 4 == 3:
			_shot("arms%d" % (n + 1))
		_arms_step += 1
		return false
	if _frames == 88 and _filter_step < 44:
		_filter_tick(_filter_step)
		_filter_step += 1
		return false
	if _frames == 98 and _goods_step < _panel.stall_view().page_count() * 4:
		var n := floori(_goods_step / 4.0)
		if _goods_step % 4 == 0:
			_panel.stall_view().show_page(n)
		if _goods_step % 4 == 3:
			_shot("goods%d" % (n + 1))
		_goods_step += 1
		return false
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
		if _frames == (90 if i == 2 else (97 if i == 3 else (104 if i == 4 else 43 + 14 * i))):
			_panel.show_stall(order[i])
		if _frames == (96 if i == 2 else 56 + 14 * i):
			_shot(order[i])
			print("PAGES ", order[i], " ", _panel.stall_view().page_count())
	if _frames == 99:
		var wheel := InputEventMouseButton.new()
		wheel.pressed = true
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		_panel.stall_view().scroll.value = 2
		_panel.stall_view().stage.gui_input.emit(wheel)
	if _frames == 103:
		assert(_panel.stall_view().first_row == 1)
		_shot("goods_scroll")
		_panel.stall_view().show_page(0)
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
	if _frames == 131:
		_fill(6)
	if _frames == 137:
		var found := false
		for id in _panel.stall_view().ids():
			var def := _flow.items.get_def(id)
			if def.cell_count() == 2:
				var m: QtyBuyModal = _panel.ask_qty(id)
				assert(m != null and m.most == 3)
				m.set_qty(3)
				found = true
				print("LIMIT ", id, " ", m.most)
				break
		assert(found)
	if _frames == 151:
		_shot("six")
		_panel.qty_modal.close()
	if _frames == 160:
		_fill(2)
	if _frames == 170:
		var m: QtyBuyModal = _panel.ask_qty(_id)
		assert(m != null and m.most == 2)
		m.set_qty(2)
	if _frames == 184:
		_shot("two")
		_panel.qty_modal.confirm()
	if _frames == 197:
		assert(_flow.meta.warehouse.room_for(_flow.items.get_def(_id), 1) == 0)
		_shot("bought")
		_screen.notice_layer().clear()
		_remaining = _flow.meta.funds
	if _frames == 203:
		_shot("full")
		assert(_panel.ask_qty(_id) == null)
	if _frames == 217:
		assert(_flow.meta.funds == _remaining)
		_shot("blocked")
		_screen.notice_layer().clear()
		_panel.show_stall(Market.LOOSE)
	if _frames == 229:
		assert(_panel.buy(2) == UiText.t("market.full"))
	if _frames == 243:
		assert(_flow.meta.funds == _remaining)
		_shot("loose_full")
		_finish()
		return true
	return false


func _filter_tick(step: int) -> void:
	var sv: StallView = _panel.stall_view()
	var sequence := ["all", "single", "single_last", "dual", "two", "two_last", "pole", "range", "range_last", "staff", "reset"]
	var key: String = sequence[floori(step / 4.0)]
	match step % 4:
		0:
			if key == "all" or key.ends_with("last"):
				sv.show_page(sv.page_count() - 1)
			else:
				var cat := StringName("all" if key == "reset" else key)
				(sv.filters.get_child(sv.GROUPS.find(cat)) as Button).pressed.emit()
				assert(sv.category == cat and sv.page == 0)
		3:
			print("CATEGORY ", key, " ", sv.page + 1, "/", sv.page_count(), " ", sv._defs.size())
			_shot("filter_" + key)


func _finish() -> void:
	MetaSave.remove(_flow.meta_path)
	GameSettings.remove(_flow.settings_path)
	finish(0)
