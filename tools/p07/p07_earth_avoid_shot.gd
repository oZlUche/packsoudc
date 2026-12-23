extends SceneTree
## P07-L1-01 截图（隔离存档 `user://test_p07_l1_01_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 账号已记「分担防护」（工具直接写入，好让两项并列）→ 1 万神院大地页：「推荐分担」与「下次暂避」并列（默认不暂避）
## → 点【厚实】→ 2 选上 → 写盘失败（工具把存档位设成只读）再点【冲撞】→ 3 没能保存、给【重试】→ 恢复可写、点【重试】
## → 奉大地出发（种子 38）→ 4 普通选牌：选牌说明一行（本趟尽量避开）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_earth_avoid_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_l1_01_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map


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
	var p := "%s/p07_l1_01_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _pantheon() -> Node:
	return _g.base()._pantheon if _g.base() != null and "_pantheon" in _g.base() else null


func _press(n: String) -> void:
	var b = _pantheon().find_child(n, true, false) if _pantheon() != null else null
	if b != null:
		b.pressed.emit()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		Formal.open_temple(_flow, TempLayers.EARTH)
		_flow.meta.earth_share = {"discovered": true, "prefer": false}
		_flow.show_meta()
		_g.base().show_tab("pantheon")
		print("ROW ", _pantheon() != null and _pantheon().avoid_open())
	if _f == 25:
		shot("1_pantheon")
		_press("Avoid_god_earth_thick")
		print("PREF ", _flow.meta.earth_avoid)
	if _f == 40:
		shot("2_chosen")
		_flow.newer_slot = 1
		_press("Avoid_god_earth_ram")
		print("FAILED ", _flow.meta.earth_avoid)
	if _f == 55:
		shot("3_save_failed")
		_flow.newer_slot = 0
		_press("AvoidRetry")
		print("RETRY ", _flow.meta.earth_avoid)
		_press("Avoid_god_earth_thick")     # 回到【厚实】出发
		print("BACK ", _flow.meta.earth_avoid)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
		_map = _g.base()
		Route._to_normal_pick(LevelModule.of(_run))
		if not _flow.meta.coach_seen.has("level_pick"):
			_flow.meta.coach_seen.append("level_pick")
		_map.refresh()
		_map.show_level_pick()
		print("TRIP ", _run.earth_avoid, " OFFER ", LevelModule.of(_run).offer())
	if _f == 75:
		shot("4_pick")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
