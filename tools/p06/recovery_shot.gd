extends SceneTree
## P06-4 同章追索截图（隔离存档 `user://test_shotp06r_*`，试验开关在本工具里打开，不改设置文件）：
## 第一趟地上放一件名单里的装备、战败 → 同章再出发（行囊放上图）→ 站到那个点 → 原件落地的弹窗（写明还没带出）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/recovery_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "shotp06r"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _c


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p06_recover_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _start_run() -> void:
	_run = _flow.begin(_c.chapter, NodeScreens._kit(_c), 1)
	_map = _game.base()
	if _map.rules_open():
		_map.close_rules()
	if _run.phase == RunState.Phase.PICK_SPAWN:
		_map.pick_spawn(_run.map.entry_ids[0])


func _clear_popups() -> void:
	var lp = _map.level_pick_panel()
	if lp != null:
		lp.choose(0)
	var co = _map.coach()
	if co != null:
		co.queue_free()
	_map.close_gifts()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_c = NodeScreens._content()
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.settings.p06_entrust = true
		_flow.chapters = [_c.chapter] as Array[ChapterDef]
		_flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		_flow.meta.coach_seen.append(String(_c.chapter.coach_for(&"map")))
		_start_run()
	if _f == 12:
		_clear_popups()
		var gear: Array = P06LostPack.load_rules()["eligible"]
		var g := Entrust._on_ground(_run, _c.items.get_def(StringName(gear[0])))
		_flow.lost_pack_rules = {"eligible": [String(g.def.id)], "chances": 3}
		print("FAIL ", _run.fail(&"p06_shot"))
		_flow.resume()
	if _f == 20:
		_flow.meta.board = null
		_start_run()
		print("PLACE ", _flow.last_recovery, " ", _flow.meta.lost_pack.get("status"), " ", _flow.meta.lost_pack.get("remaining"))
	if _f == 28:
		_clear_popups()
		var at := P06Recovery.placed_node(_run)
		SafeTests.stand_on(_run, _run.map.get_node(at))
		_run.arrived.emit(at, true)
		_map.refresh()
	if _f == 40:
		shot("1_found")
		Support.cleanup(PREFIX)
		quit(0)
	return false
