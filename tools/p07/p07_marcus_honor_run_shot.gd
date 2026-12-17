extends SceneTree
## P07-L1-21 截图（隔离存档 `user://p07_marcus_honor_run_shot*`，候选开关「军功换位预览」在本工具里打开）：马库斯第 1 趟，
## 开局棋盘上手放两把匕首竖放 (2,0)、(4,0)（构造），军功牌在自带格 (3,2) →
## 1 银阶 3 点，拿起军功牌悬在小包 (3,1)：两把都新受益 → 2 放下后再拿起悬到皮革包 (1,2)：银阶不含对角，两把都不再受益 →
## 3 记到 10 点（金阶）再悬在 (1,2)：对角那把仍受益、另一把失去 → 4 铜阶（另开一局，0 点）悬在 (3,1)：只有位置。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_marcus_honor_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const F := preload("res://tests/ui/test_p07_marcus_honor_run_flow.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_marcus_honor_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _panel: Control
var _lay := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_l121_honor_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p, " HINT ", _panel.drag_layer().drop_hint if _panel != null and is_instance_valid(_panel) else "",
		" NOTE ", _panel.honor_note.texts() if _panel != null and is_instance_valid(_panel) and _panel.honor_note != null else [])


func _hover(c: Vector2i) -> void:
	var at := U.at_cell(_panel, c)
	root.warp_mouse(at)
	_panel.drag_layer().update_preview(at)


func _hush() -> void:
	var layer := NoticeLayer.current()
	if layer != null:
		for line in layer.lines():
			layer.dismiss(line)
		layer.step(60.0)


func _start(pts: int) -> bool:
	if is_instance_valid(_g):
		_g.free()
	_g = Formal.game(root, PREFIX)
	_flow = _g.flow
	_flow.settings.honor_preview = true
	_flow.meta.coach_seen.append("god_pick")
	_flow.meta.coach_seen.append("free_mode_map")
	UiText.lang = lang
	_flow.new_run()
	var setup = _g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == &"marcus":
			setup.choose_character(i)
	setup.close_guide()
	if setup.needs_spawn():
		setup.pick_spawn(int(setup._preview.entries[0]["id"]))
	if not Formal.FlowSupport.depart(setup) or _flow.run == null:
		return false
	Formal.FlowSupport.skip_opening_pick(_g.base(), _flow.run)
	_run = _flow.run
	_lay = F._lay(_flow, _run, pts)
	_panel = U.open_bag(_g)
	return _panel != null


func _process(_d: float) -> bool:
	_f += 1
	if _f > 6:
		_hush()
	if _f == 5:
		if not _start(3):
			push_error("出发失败")
			quit(1)
			return true
	if _f == 15:
		U.grab(_panel, _lay["pin"])
		_hover(Vector2i(3, 1))
	if _f == 25:
		shot("1_silver_gain")
		_panel.drag_layer().drop_at(U.at_cell(_panel, Vector2i(3, 1)))
		U.grab(_panel, _lay["pin"])
		_hover(Vector2i(1, 2))
	if _f == 35:
		shot("2_silver_lose")
		_panel.drag_layer().cancel()
		GrowthProfile.add_honor(_run.board.get_item(_lay["pin"]), 7)     # 构造：记到 10 点（金阶）
		U.grab(_panel, _lay["pin"])
		_hover(Vector2i(1, 2))
	if _f == 45:
		shot("3_gold_diagonal")
		_panel.drag_layer().cancel()
		if not _start(0):
			quit(1)
			return true
	if _f == 55:
		U.grab(_panel, _lay["pin"])
		_hover(Vector2i(3, 1))
	if _f == 65:
		shot("4_bronze_position")
		_panel.drag_layer().cancel()
		if is_instance_valid(_g):
			_g.free()
		Formal.FlowSupport.cleanup(PREFIX)
		quit(0)
	return false
