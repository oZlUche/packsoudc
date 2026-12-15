extends SceneTree
## P06-4 出发和地图提示截图（隔离存档 `user://test_shotp06h_*`，试验开关在本工具里打开，不改设置文件）：
## 第一趟地上放一件名单里的装备、战败 → 改成末次、地图协会到结案 → 开局屏第三页（遗失物便条）→ 出发 → 地图（提示 + 精确标记）。
## 同一落点三档提示文本打印成 `TIER <档> <文本>`（基础 / 调查 / 结案）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/hint_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "shotp06h"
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
	var p := "%s/p06_hint_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _clear_popups() -> void:
	var lp = _map.level_pick_panel()
	if lp != null:
		lp.choose(0)
	var co = _map.coach()
	if co != null:
		co.queue_free()
	_map.close_gifts()
	if _map.rules_open():
		_map.close_rules()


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
		_run = _flow.begin(_c.chapter, NodeScreens._kit(_c), 1)
		_map = _game.base()
		if _run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(_run.map.entry_ids[0])
	if _f == 12:
		_clear_popups()
		var gear: Array = P06LostPack.load_rules()["eligible"]
		var g := Entrust._on_ground(_run, _c.items.get_def(StringName(gear[0])))
		_flow.lost_pack_rules = {"eligible": [String(g.def.id)], "chances": 3}
		print("FAIL ", _run.fail(&"p06_shot"))
		_flow.resume()
	if _f == 20:
		_flow.meta.board = null
		_flow.meta.lost_pack["remaining"] = 1     # 末次
		_flow.meta.commissions.rep[String(P06Recovery.SOCIETY)] = 25     # 地图协会结案
		_flow.new_run()
	if _f == 30:
		var setup = _game.base()
		setup.show_page(setup.last_page())
		print("NOTE ", setup.lost_pack_note())
	if _f == 40:
		shot("1_depart")
		_run = _flow.begin(_c.chapter, NodeScreens._kit(_c), 1)
		_map = _game.base()
		if _run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(_run.map.entry_ids[0])
		print("PLACE ", _flow.last_recovery, " ", _flow.meta.lost_pack.get("status"), " ", _flow.meta.lost_pack.get("remaining"))
	if _f == 48:
		_clear_popups()
		var pos: Dictionary = _map.get("_view").unit_positions()
		for lv in 3:
			print("TIER ", lv, " ", P06Recovery.map_hint(_flow.meta, _run, _flow.items, pos, lv))
		_map.refresh()
		print("POPUP ", _map.show_pack_hint())
		var view = _map.get("_view")
		view.focus(P06Recovery.placed_node(_run))
		print("MARK ", view.pack_mark, " at ", P06Recovery.placed_node(_run))
	if _f == 70:
		shot("2_map")
		Support.cleanup(PREFIX)
		quit(0)
	return false
