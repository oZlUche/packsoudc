## 探针：集市药铺开「按数量买」小窗截图（作者 2026-12-05）。不读写真存档（临时 user:// 档）
##     godot --path . --script res://tools/probe_market_qty.gd -- <输出.png> [金币]
extends CliTool

var _frames := 0
var _out := "user://market_qty_probe.png"
var _funds := 300
var _flow: GameFlow = null
var _screen: Control = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_funds = int(args[1])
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
		p.show_stall(&"remedy")
	if _frames == 4:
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
