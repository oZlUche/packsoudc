## 局内商店排版审阅。默认留空桌，加 --refresh 可检查解锁换货及补差状态。
## 使用独立临时档和 test_shop_keys 的固定货物种子。满载场景在截图后用临时档验证成交与取回。
extends CliTool

const Keys := preload("res://tests/ui/test_shop_keys.gd")

var _fixed: Array = []
var _out := "user://"
var _frames := 0
var _screen = null
var _session: ShopSession = null
var _refreshes := 0
var _full := false
var _ground: GroundLayer
var _stage := SubViewport.new()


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
	_refreshes = 1 if args.has("--refresh") else 0
	# 沿用商店测试种子，在固定视口加载正式交易界面。
	var c = Keys.NodeScreens._content()
	var flow: GameFlow = Keys.Support.flow(c, "shop_layout_review")
	flow.begin(c.chapter, Keys.NodeScreens._kit(c), 1)
	_full = args.has("--full")
	if _full:
		_pack(flow.run)
		_ground = GroundLayer.new()
		_ground.visible = false
		_ground.fills_screen = true
		_ground.stash = flow.run.storage
		GroundLayer.set_current(_ground)
	flow.run.wallet.earn(1000, &"test")
	var econ := (load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules).duplicate() as EconomyRules
	econ.belt_picks = 2
	var node := MapNode.new()
	node.content_seed = 17
	flow.run.events.economy = econ
	flow.run.events._open_shop(node)
	_session = flow.run.events.current_shop
	if _full:
		var keg := ItemInstance.create(flow.run.items.get_def("ale"))
		assert(_session.board.try_add(keg))
		_session._owned[keg.uid] = [keg.origin, keg.rotation, keg.def, _session.board]
	_session.refreshes = _refreshes
	_screen = load("res://ui/game/shop_screen.gd").new()
	_screen.flow = flow
	_screen.font = UiPalette.cjk_font()
	_stage.add_child(_screen)
	_screen.open({"node": node, "session": _session})
	if _full:
		_stage.add_child(_ground)
		_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_session.home_board = _screen.flow.run.board     # 正式开店是 RunState 接上的
	_session.home_ground = _screen.flow.run.storage


func _shot(p_name: String) -> void:
	print(p_name, " viewport ",_stage.get_visible_rect(), " merchant ",_screen._view.get_global_rect()," player ",_screen._inv.board_view.get_global_rect(), " scale ",_screen._scale.get_global_rect(), " pouches ", _screen._his_pouch.get_global_rect()," ",_screen._pouch.get_global_rect(), " status ", _session.status())
	print("NET ", _screen._scale.plate)
	var merchant: Rect2 = _screen._view.get_global_rect()
	var player: Rect2 = _screen._inv.board_view.get_global_rect()
	assert(merchant.position.y == player.position.y)
	assert(absf(_screen._scale.get_global_rect().get_center().x - 889.0) <= 1)
	assert(_screen._clear_btn.visible == (p_name in ["multi.png", "both.png", "ground.png", "sizes.png", "overflow.png", "page1.png"]))
	if _full:
		var positions := [merchant, player, _screen._scale.get_global_rect()]
		if _fixed.is_empty():
			_fixed = positions
		assert(_fixed == positions)
		var tray = _screen._tray
		assert(tray.visible == (not _screen.flow.run.storage.items().is_empty()))
		if tray.visible:
			assert(not tray.get_global_rect().intersects(_screen._clear_btn.get_global_rect()))
			assert(not tray.get_global_rect().intersects(_screen._pouch.get_global_rect()))
			if p_name == "sizes.png":
				assert(tray.pages.size() == 1 and tray.pages[0].size() == 5)
			var covered := {}
			for sheet in tray.pages:
				var areas: Array[Rect2] = []
				for uid in sheet:
					assert(not covered.has(uid))
					covered[uid] = true
					var rect: Rect2 = sheet[uid].rect
					assert(Rect2(Vector2.ZERO, tray.size).encloses(rect))
					for other in areas:
						assert(not rect.intersects(other))
					areas.append(rect)
			assert(covered.size() == _screen.flow.run.storage.items().size())
			for uid in tray.pages[tray.page]:
				var center: Vector2 = tray.item_rect(uid).get_center()
				assert(tray.uid_at_local(center) == uid)
				var it: ItemInstance = tray.stash.get_item(uid)
				assert(it.def.cells_rotated(it.rotation).has(tray.grab_cell_at(uid, center)))
			print("TRAY ", tray.page + 1, "/", tray.pages.size(), " ", covered.size())
	var img := _stage.get_texture().get_image()
	assert(img.get_size() == Vector2i(1920, 1080))
	assert(img.save_png(_out.path_join(p_name)) == OK)
	print("已保存截图: %s" % _out.path_join(p_name))


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 6:
		if _refreshes == 0:
			_shot("first.png")
		_screen.notice_layer().clear()
		if _screen.npc != null:
			_screen.npc.close()
	if _full:
		return _full_tick()
	if _frames == 10:
		if _refreshes == 0:
			_shot("idle.png")
			_finish_review()
			return true
		_shot("refresh.png")
		var ware := _cheapest()
		_screen.take(ware.uid)
	if _frames == 30:
		_shot("buy.png")
		_session.cancel_table()
		var w: Wallet = _screen.flow.run.wallet
		var ware := _cheapest()
		w.spend(w.balance - (_session.tag_price(ware) - 2), &"probe")     # 差 2
		_screen.take(ware.uid)
		_screen.notice_layer().clear()
	if _frames == 50:
		_shot("poor.png")
		_session.cancel_table()
		if _screen.npc != null:
			_screen.npc.close()
		_screen.flow.run.wallet.earn(1000, &"probe")
		_session.purse = 3
		var mine: ItemInstance = null
		for v in _screen.flow.run.board.items():
			var it := v as ItemInstance
			if _session.refuse_reason(it) == "" and _session.sell_price_of(it.def, it) > 3:
				mine = it
				break
		if mine != null:
			_screen.offer(mine.uid)
		_session.sync()
		_screen.notice_layer().clear()
	if _frames < 70:
		return false
	if _frames == 70:
		_shot("broke.png")
		_session.cancel_table()
		_session.purse = 999
		if _screen.npc != null:
			_screen.npc.close()
		_screen.take(_cheapest().uid)
		for it in _screen.flow.run.board.items():
			if _session.refuse_reason(it) == "" and not _screen.pending(it.uid):
				if _screen.offer(it.uid):
					break
		_session.sync()
		_screen.notice_layer().clear()
	if _frames < 90:
		return false
	assert(not _session.given.is_empty() and not _session.table_empty())
	_shot("both.png")
	_finish_review()
	return true


func _cheapest() -> ItemInstance:
	var best: ItemInstance = null
	for v in _session.board.items():
		var inst := v as ItemInstance
		if _session.given.has(inst.uid):
			continue
		if best == null or _session.tag_price(inst) < _session.tag_price(best):
			best = inst
	return best

func _finish_review() -> void:
	if _full:
		GroundLayer.set_current(null)
	_screen.free()
	Keys.Support.cleanup("shop_layout_review")
	finish(0)

func _pack(state: RunState) -> void:
	state.board = GridInventory.new(Vector2i(9,6),1,true)
	var board := state.board
	for entry in [["tool_roll",4,2],["war_pack",0,0],["lone_king_pack",4,0],["sack",7,0],["bag_leather",0,3],["treasure_satchel",3,3],["bag_long",3,5],["hunting_bag",7,3]]:
		assert(board.place(ItemInstance.create(state.items.get_def(entry[0])),Vector2i(entry[1],entry[2])))
	assert(board.place(ItemInstance.create(state.items.get_def("fanny_pack")),Vector2i(6,3),1))
	var pool := ["steel_axe","plate_cuirass","ale","big_pumpkin","panacea","smoked_fish","brass_compass","healing_draught","star_astrolabe","blood_ruby","emerald","ration","blood_tusk","dried_fruit","dried_herbs","silver_brooch","fire_crystal","arc_coil_core","crystal_shards"]
	for id in pool + pool + pool + pool:
		var it := ItemInstance.create(state.items.get_def(id))
		for pos in 54:
			var at := Vector2i(pos%9,floori(pos/9.0))
			if board.can_place_item(it,at,0):
				assert(board.place(it,at))
				break
	for i in 54:
		assert(board.cell_uid(Vector2i(i % 9, floori(i / 9.0))) != GridInventory.EMPTY_UID)

func _full_tick() -> bool:
	if _frames == 12:
		_shot("full.png")
		assert(_screen.take(_cheapest().uid))
		assert(_screen.take(_cheapest().uid))
		assert(_session.taken.size() == 2)
		assert(_screen.flow.run.storage.items().size() >= 2)
	if _frames == 84:
		_shot("ground.png")
		for inst in _session.board.items():
			if inst.def.id in [&"ale", &"longsword", &"short_spear"]:
				assert(_screen.take(inst.uid))
		assert(_session.taken.size() == 5)
	if _frames == 140:
		_shot("sizes.png")
		for inst in _session.board.items():
			assert(_screen.take(inst.uid))
	if _frames == 196:
		assert(_screen._tray.pages.size() == 2)
		if _screen._tray.page == 0:
			_screen._tray.following.pressed.emit()
	if _frames == 199:
		_shot("overflow.png")
		_screen._tray.previous.pressed.emit()
	if _frames == 201:
		_shot("page1.png")
		_clear_order()
		assert(_session.table_empty())
		assert(_screen.flow.run.storage.items().is_empty())
	if _frames == 206:
		for item in _screen.flow.run.board.items():
			if _session.refuse_reason(item) == "" and _session.sell_price_of(item.def, item) <= 100 and item.def.shape.size_rotated(item.rotation) == Vector2i.ONE:
				if _screen.offer(item.uid) and _session.given.size() == 2:
					break
		_screen.notice_layer().clear()
		assert(_screen.take(_cheapest().uid))
		assert(_screen.take(_cheapest().uid))
	if _frames == 236:
		assert(_session.taken.size() == 2 and _session.given.size() == 2)
		assert(_session.can_deal())
		print("MIXED ", _session.goods_left(), " ", _session.goods_right())
		_shot("multi.png")
		_clear_order()
	if _frames == 250:
		assert(_session.table_empty() and _session.active)
		_shot("clear.png")
		_verify_pickup()
		_finish_review()
		return true
	return false

func _verify_pickup() -> void:
	var state: RunState = _screen.flow.run
	var tray = _screen._tray
	var item := _cheapest()
	assert(_screen.take(item.uid))
	tray._repack()
	assert(tray.visible and _screen.pending(item.uid))
	tray.item_double_clicked.emit(tray, item.uid)
	assert(_session.table_empty() and _session.board.has_item(item.uid))
	var balance := state.wallet.balance
	var price := _session.tag_price(item)
	assert(_screen.take(item.uid))
	assert(_screen.deal())
	assert(state.wallet.balance == balance - price and state.storage.has_item(item.uid))
	assert(not _screen.pending(item.uid))
	for other in state.board.items():
		if other.def.shape.size_rotated(other.rotation) == Vector2i.ONE and _screen.offer(other.uid):
			break
	tray._repack()
	tray.item_double_clicked.emit(tray, item.uid)
	assert(state.board.has_item(item.uid) and state.storage.items().is_empty())
	print("PICKUP OK ", item.def.id, " ", price)


func _clear_order() -> void:
	var coins: int = _screen.flow.run.wallet.balance
	assert(_screen._clear_btn.visible)
	_screen._clear_btn.pressed.emit()
	assert(not _screen._clear_btn.visible and coins == _screen.flow.run.wallet.balance)
	assert(_screen.flow.run.storage.items().is_empty())
