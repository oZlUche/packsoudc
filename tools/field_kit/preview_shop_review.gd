## 局内商店排版审阅。默认留空桌，加 --refresh 可检查解锁换货及补差状态。
## 使用独立临时档和 test_shop_keys 的固定货物种子。测试窗口不执行成交。
extends CliTool

const Keys := preload("res://tests/ui/test_shop_keys.gd")

var _out := "user://"
var _frames := 0
var _screen = null
var _session: ShopSession = null
var _refreshes := 0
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
	flow.run.wallet.earn(1000, &"test")
	var econ := (load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules).duplicate() as EconomyRules
	econ.belt_picks = 2
	var node := MapNode.new()
	node.content_seed = 17
	flow.run.events.economy = econ
	flow.run.events._open_shop(node)
	_session = flow.run.events.current_shop
	_session.refreshes = _refreshes
	_screen = load("res://ui/game/shop_screen.gd").new()
	_screen.flow = flow
	_screen.font = UiPalette.cjk_font()
	_stage.add_child(_screen)
	_screen.open({"node": node, "session": _session})
	_session.home_board = _screen.flow.run.board     # 正式开店是 RunState 接上的
	_session.home_ground = _screen.flow.run.storage


func _shot(p_name: String) -> void:
	print(p_name, " viewport ",_stage.get_visible_rect(), " merchant ",_screen._view.get_global_rect()," player ",_screen._inv.board_view.get_global_rect(), " scale ",_screen._scale.get_global_rect(), " pouches ", _screen._his_pouch.get_global_rect()," ",_screen._pouch.get_global_rect(), " status ", _session.status())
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
		if best == null or _session.tag_price(inst) < _session.tag_price(best):
			best = inst
	return best

func _finish_review() -> void:
	_screen.free()
	Keys.Support.cleanup("shop_layout_review")
	finish(0)
