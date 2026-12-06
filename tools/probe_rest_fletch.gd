## 探针：休息点【削箭】截图（报告 453 A）。两张：<前缀>_before.png（营地屏，下方多一颗削箭）、<前缀>_after.png（削过以后）
##     godot --path . --script res://tools/probe_rest_fletch.gd -- <输出前缀>
extends CliTool

const F175 := preload("res://tests/run/test_forge_175.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")

var _frames := 0
var _out := "user://rest_fletch"
var _game: Node = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	root.size = Vector2i(1920, 1080)
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false


func _setup() -> void:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	Support.cleanup("probe_fletch")
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	_game.save_path = String(Support.paths("probe_fletch")["run"])
	_game.meta_path = String(Support.paths("probe_fletch")["meta"])
	_game.settings_path = String(Support.paths("probe_fletch")["settings"])
	root.add_child(_game)
	var flow: GameFlow = _game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	var node := F175._rest_next_to_spawn(flow, c, kit)
	for pair in [[&"arrows", 3], [&"iron_arrows", 10]]:
		var inst := ItemInstance.create(flow.items.get_def(pair[0]), 0)
		inst.state[WearProfile.CHARGES_KEY] = int(pair[1])
		flow.run.board.try_add(inst, true)
	flow.step_to(node.id)


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_setup()
	if _frames == 60:
		root.get_texture().get_image().save_png(_out + "_before.png")
		var screen = _game.overlay()
		var def: EventDef = _game.flow.run.events.pending_event()
		for i in def.options.size():
			if (def.options[i] as EventOption).outcomes.any(func(o): return o is RefillAmmo):
				screen.choose(i)
				print("选了削箭：%d" % i)
	if _frames < 120:
		return false
	root.get_texture().get_image().save_png(_out + "_after.png")
	print("已保存截图: %s_*.png" % _out)
	Support.cleanup("probe_fletch")
	finish(0)
	return true
