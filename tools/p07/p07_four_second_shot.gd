extends SceneTree
## P07-L1-22 A2 截图（隔离存档 `user://p07_four_second_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出生点 7，
## 十牌（暗记、探头、抢先一步）用构造的无信记录直接持有，目标两处暗记也是构造的（洞察 2）→ 走进目标：
## 1 战前屏：原侦察一行 + 「前 4 秒 · 估算 ▶」收着一行 → 2 展开四行与省略项 → 构造换装：拿走最先出手的那件（落定）→
## 3 那一行括上延后 / 换了一件 → 放回原处：4 与参照相同、不标变化 → 5 滚到末行（窄屏、大字时看得到省略项）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_four_second_shot.gd -- <outdir> [zh|en] [narrow]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large；窄屏：xvfb 屏幕给 1280x1000（窗口大小在 xvfb 下不生效）并传 narrow（只改文件名）
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const PREFIX := "p07_four_second_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var narrow := false
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _tgt: MapNode
var _pre
var _four: P07FourSecondPanel
var _held: ItemInstance
var _at := Vector2i.ZERO
var _rot := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2: narrow = args[2] == "narrow"
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_l122_%s_%s%s_%s.png" % [out, lang, tier, "_narrow" if narrow else "", n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_encounter = true
		_seen(["god_pick", "level_pick", "free_mode_map"])
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_seen([_run.chapter.coach_for(&"prebattle"), _run.chapter.coach_for(&"battle"), _run.chapter.coach_for(&"map"), _run.chapter.coach_for(&"loot")])
		UiText.lang = lang
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		TT._hold(_run, ["01P4", "01S3", "01S1"])
		var tri := TT._triple(_run)
		_tgt = tri[2]
		P07AndreusTen._foe_for(_run, _tgt)["marks"] = [1, 2]     # 构造：两处暗记 = 洞察 2
		TT._put_at(_flow, tri[1])
		_g.base().refresh()
	if _f == 12:
		var lp = _g.base().level_pick_panel()     # 只为截图：开场的升级选牌先收起来
		if lp != null:
			lp.queue_free()
	if _f == 15:
		print("WALK ", _tgt.id, " ", Support.walk_to(_flow, _tgt.id, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
		_four = P07FourSecondPanel.for_page(_run, _tgt) if _pre != null else null     # 战前屏不摆它了，挂上去单拍
		if _four != null:
			_pre.add_child(_four)
		print("FOUR ", _four != null)
	if _f == 35:
		shot("1_collapsed")
		_four.set_expanded(true)
	if _f == 50:
		shot("2_expanded")
		print("ROWS ", _four.lines())
		var uid := int(_four.ref["rows"][P07FourSecond.ME_FIRST]["uid"])
		_held = _run.board.get_item(uid)
		if _held != null:
			_at = _held.origin
			_rot = _held.rotation
			_run.board.remove(uid)     # 构造换装：拿走最先出手的那件（落定）
	if _f == 65:
		shot("3_changed")
		print("ROWS ", _four.lines())
		if _held != null:
			_run.board.place(_held, _at, _rot)
	if _f == 80:
		shot("4_back")
		_four.scroll().scroll_vertical = 10000
	if _f == 90:
		shot("5_scrolled")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
