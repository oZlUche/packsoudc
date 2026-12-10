## 探针：散货摊摆货截图（作者 2026-12-05：稀有度底色 + 避免遮挡）。不读写真存档（临时 user:// 档）
##     godot --path . --script res://tools/probe_loose_stall.gd -- <输出.png> [id1,id2,...]
extends CliTool

var _frames := 0
var _out := "user://loose_stall_probe.png"
var _ids: Array[String] = ["knight_plate", "warhammer", "tower_shield", "longsword", "longbow", "chain_mail", "plate_cuirass", "emerald"]
var _flow: GameFlow = null
var _screen: Control = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_ids.assign(args[1].split(","))
	root.size = Vector2i(1920, 1080)
	UiTheme.install()
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var db := ItemDatabase.new()
	db.load_dir()
	_flow = GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	_flow.meta_path = "user://probe_loose_stall_meta.json"
	_flow.settings_path = "user://probe_loose_stall_settings.json"
	_flow.tech_defs = GameFlow.load_techs()
	_flow.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 2, "smithy": 0}
	_flow.derive_techs()
	_flow.ensure_market()
	_flow.meta.funds = 5000
	_flow.meta.market_stock = []
	for id in _ids:
		_flow.meta.market_stock.append({"id": id, "sold": false, "locked": false})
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
		_screen.market_panel().show_stall(Market.LOOSE)
	if _frames < 90:
		return false
	root.get_texture().get_image().save_png(_out)
	print("已保存截图: %s" % _out)
	MetaSave.remove(_flow.meta_path)
	GameSettings.remove(_flow.settings_path)
	finish(0)
	return true
