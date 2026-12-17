extends SceneTree
## QA-Action-Ledger#probe-focus 截图（隔离存档 `user://qa_probe_focus_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 安德烈乌斯种子 38，出生点 7，十牌用构造的无信记录直接持有，开场欠着的选牌按第一张选掉（只为不让选牌弹窗盖住）→ 挪到目标旁边 →
## 1 焦点在「付 2」上、还没选（只有外框）→ 回车 → 2「付 2」已选（深底）且焦点在它上面 → 焦点移到「确认」→ 先存一次再挡写，回车 →
## 3 写档失败：地图重建，探头块写那一句，焦点回这个目标的「确认」。最后撤去挡写。每张都打印真实视口尺寸与焦点所在。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/qa_probe_focus_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const PREFIX := "qa_probe_focus_shot"
const CARDS := ["01P4", "01S3", "01S5"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _tid := -1
var _tmp := ""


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
	var p := "%s/qa_probe_focus_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	var f := root.gui_get_focus_owner()
	print("SHOT ", p, " viewport ", root.get_visible_rect().size, " text_scale ", UiTheme.text_scale, " focus ", String(f.name) if f != null else "-")


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


## 只为截图：出发留下的「挑一个出生点」告示收起来
func _quiet() -> void:
	var map = _g.base()
	if map != null and map.has_method("notice_layer"):
		map.notice_layer().clear()


func _row() -> Dictionary:
	var box: P07AndreusTenProbe = _g.base().probe_box()
	return box.row_of(_tid) if box != null else {}


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_seen(["god_pick", "level_pick", "free_mode_map"])
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_seen([_run.chapter.coach_for(&"prebattle"), _run.chapter.coach_for(&"battle"), _run.chapter.coach_for(&"map"), _run.chapter.coach_for(&"loot")])
		UiText.lang = lang
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		TT._hold(_run, CARDS)
		var tri := TT._triple(_run)
		_tid = (tri[2] as MapNode).id
		TT._put_at(_flow, tri[1])
		var lv := LevelModule.of(_run)     # 挪过去也会涨经验：挪完再把欠着的选牌选掉，再持一次十牌
		var guard := 0
		while lv != null and lv.pending() > 0 and guard < 12 and lv.pick(0) != &"":
			guard += 1
		TT._hold(_run, CARDS)
		var map = _g.base()
		map._drop_level_pick()
		map.refresh()
	if _f in [10, 20, 32, 46]:
		_quiet()
	if _f == 12:
		var row := _row()
		if not row.is_empty():
			(row["keys"][1] as Button).grab_focus()
	if _f == 18:
		shot("1_focus_pay2")
		var at := root.gui_get_focus_owner() as BaseButton
		if at != null:
			at.pressed.emit()     # 回车
	if _f == 26:
		shot("2_chosen_pay2")
		var row := _row()
		if not row.is_empty():
			(row["ok"] as Button).grab_focus()
	if _f == 34:
		print("SAVE ", _flow.save())
		_tmp = ProjectSettings.globalize_path(AtomicFile.tmp_path(_flow.save_path))
		print("BLOCK ", DirAccess.make_dir_recursive_absolute(_tmp))
		var at := root.gui_get_focus_owner() as BaseButton
		print("ENTER ON ", String(at.name) if at != null else "-")
		if at != null:
			at.pressed.emit()
	if _f == 50:
		shot("3_failed_confirm")
		if DirAccess.dir_exists_absolute(_tmp):
			print("UNBLOCK ", DirAccess.remove_absolute(_tmp))
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
