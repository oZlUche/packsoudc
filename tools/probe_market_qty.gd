## 探针：集市药铺开「按数量买」小窗截图（作者 2026-12-05）。不读写真存档（临时 user:// 档）
##     godot --path . --script res://tools/probe_market_qty.gd -- <输出.png> [金币] [摊 id] [开小窗 1/0]
extends CliTool

var _frames := 0
var _out := "user://market_qty_probe.png"
var _funds := 300
var _stall := &"goods"
var _modal := true
var _flow: GameFlow = null
var _screen: Control = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_funds = int(args[1])
	if args.size() > 2:
		_stall = StringName(args[2])
	if args.size() > 3:
		_modal = args[3] != "0"
	root.size = Vector2i(1920, 1080)
	UiTheme.install()     # 同导演：主题挂上，石板才有底
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var db := ItemDatabase.new()
	db.load_dir()
	_flow = GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	_flow.meta_path = "user://probe_market_qty_meta.json"
	_flow.settings_path = "user://probe_market_qty_settings.json"
	_flow.tech_defs = GameFlow.load_techs()
	_flow.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 2, "smithy": 0}
	_flow.derive_techs()
	_flow.ensure_market()
	_flow.meta.funds = _funds
	ItemFavorites.attach(_flow.meta)
	var goods: Array[StringName] = []
	for i in _flow.meta.market_stock.size():
		goods.append(Market.def_at(_flow.meta, _flow.items, i).id)
	if Market.stall(_stall).fixed:
		goods = Market.catalogue(_flow.market(), _flow.items, Market.stall(_stall), Market.level(_flow.meta))
	_flow.meta.toggle_favorite(goods[1])     # 收藏一件看星
	for d in _flow.tech_defs:     # 追踪一项缺本摊货的科技看追踪标记
		var short := TechTarget.shortfall(_flow.meta, d)
		if (short.get("items", {}) as Dictionary).keys().any(func(k) -> bool: return goods.has(StringName(String(k)))):
			_flow.meta.tracked_tech = d.id
			break
	_screen = load("res://ui/game/meta_screen.gd").new()
	_screen.flow = _flow
	_screen.font = UiPalette.cjk_font()
	_screen.screen = GameFlow.Screen.META
	root.add_child(_screen)
	_screen.open({})


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_screen.show_tab("market")
		var p = _screen.market_panel()
		p.show_stall(_stall)
	if _frames == 4 and _modal:
		var p = _screen.market_panel()
		var id: StringName = p.stall_view().ids()[0]
		var m: QtyBuyModal = p.ask_qty(id)
		if m != null:
			m.set_qty(3)
	if _frames < 90:
		return false
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("已保存截图: %s" % _out)
	MetaSave.remove(_flow.meta_path)
	GameSettings.remove(_flow.settings_path)
	finish(0)
	return true
