## 探针：铁匠铺【补箭】页截图（报告 453）。不读写真存档（临时 user:// 档）
##     godot --path . --script res://tools/probe_fletching.gd -- <输出.png> [金币]
extends CliTool

var _frames := 0
var _out := "user://fletching_probe.png"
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
	UiTheme.install()
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var db := ItemDatabase.new()
	db.load_dir()
	_flow = GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	_flow.meta_path = "user://probe_fletching_meta.json"
	_flow.settings_path = "user://probe_fletching_settings.json"
	_flow.tech_defs = GameFlow.load_techs()
	_flow.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	_flow.derive_techs()
	_flow.smith_recipes = SmithRecipeDef.load_all()
	_flow.meta.funds = _funds
	for pair in [[&"arrows", 4], [&"arrows", 17], [&"iron_arrows", 9], [&"fire_arrows", 2], [&"piercing_arrows", 11]]:
		var inst := ItemInstance.create(db.get_def(pair[0]), _flow.meta.allocate_uid())
		inst.state[WearProfile.CHARGES_KEY] = int(pair[1])
		_flow.meta.warehouse.try_add(inst, true)
	_screen = load("res://ui/game/meta_screen.gd").new()
	_screen.flow = _flow
	_screen.font = UiPalette.cjk_font()
	_screen.screen = GameFlow.Screen.META
	root.add_child(_screen)
	_screen.open({})


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_screen.show_tab("smithy")
		_screen.smithy_panel().show_group("fletch")
	if _frames < 90:
		return false
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("已保存截图: %s" % _out)
	MetaSave.remove(_flow.meta_path)
	GameSettings.remove(_flow.settings_path)
	finish(0)
	return true
