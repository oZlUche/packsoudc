extends SceneTree
## P07-L1-19 A1 截图（隔离存档 `user://p07_expedition_bags_shot_*`，候选开关「每趟借包」在本工具里打开，不改设置文件）：魔法废墟开局页 →
## 1 选人页安德烈乌斯（推荐摆法、可用格数、进阶说明）→ 2 第二页安德烈乌斯三只借包与「每趟借包」→ 3 按「卸下」小包 C 的预览 →
## 4 马库斯（旧档首赠在包架，「换自有」可按）→ 5 换上自有皮革包 → 6 布鲁图斯 22 格。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_expedition_bags_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_expedition_bags_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _setup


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
	var p := "%s/p07_l119_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _pick(who: StringName) -> void:
	for i in _setup._characters.size():
		if _setup._characters[i].id == who:
			_setup.choose_character(i)


func _box() -> P07ExpeditionBagsBox:
	return _setup.loans_box()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.expedition_bags = true
		_flow.meta.coach_seen.append("god_pick")
		for c in _flow.characters:
			if c.id == &"marcus":
				_flow.meta.grant_starting_bags(c, _flow.items)     # 旧档：马库斯的首赠早领过了
		UiText.lang = lang
		_flow.new_run()
		_setup = _g.base()
		for i in _setup._chapters.size():
			if _setup._chapters[i].id == &"free_mode":
				_setup.choose_chapter(i)
		_setup.show_page(0)
		_pick(&"andreus")
		_setup.open_bar(_setup.BAR_CHARACTER)
		_setup.close_guide()
	if _f == 20:
		shot("1_charsel_andreus")
		_setup.open_bar(_setup.BAR_CHARACTER, false)
		_setup.show_page(1)
		_setup.close_guide()
	if _f == 35:
		shot("2_board_andreus")
		_box().preview("C")
	if _f == 45:
		shot("3_unload_preview")
		_box().cancel()
		_pick(&"marcus")
		_setup.close_guide()
	if _f == 60:
		shot("4_board_marcus")
		_box().swap("A")
	if _f == 70:
		shot("5_marcus_own")
		_pick(&"brutus")
		_setup.close_guide()
	if _f == 85:
		shot("6_board_brutus")
		if is_instance_valid(_g):
			_g.free()
		Support.cleanup(PREFIX)
		quit(0)
	return false
