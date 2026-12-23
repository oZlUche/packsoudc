extends SceneTree
## P07-L1-19 A2 截图（隔离存档 `user://p07_expedition_bags_trip_shot_*`，候选开关「每趟借包」在本工具里打开）：布鲁图斯第 1 趟 →
## 1 出发后的地图（局内棋盘三只借包，从仓库带的短剑在借包 A 里）→ 2 撤离结算 → 3 基地仓库页：带回来的棋盘只剩垫着短剑的借包 A（空的 B、C 已收回）→
## 4 一键置入：短剑进仓库、借包收回，包架里没有借包 → 5 下一趟准备页（第 2 趟的借包）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_expedition_bags_trip_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_expedition_bags_trip_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow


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
	var p := "%s/p07_l119_trip_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _brutus_setup():
	_flow.new_run()
	var setup = _g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == &"brutus":
			setup.choose_character(i)
	setup.close_guide()
	return setup


## 准备页出发时留下的提示条收掉（只为截图干净）
func _hush() -> void:
	var layer := NoticeLayer.current()
	if layer != null:
		for line in layer.lines():
			layer.dismiss(line)
		layer.step(60.0)


func _process(_d: float) -> bool:
	_f += 1
	if _f > 10:
		_hush()
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.expedition_bags = true
		_flow.meta.coach_seen.append("god_pick")
		_flow.meta.coach_seen.append("free_mode_map")
		UiText.lang = lang
		_brutus_setup().show_page(2)
	if _f == 10:
		var setup = _g.base()
		for inst in _flow.meta.warehouse.items():
			if (inst as ItemInstance).def.id == &"shortsword":
				setup.carry_in(inst.uid)     # 带一把短剑（不然开局会提示包里没有能出手的）
				break
		if setup.needs_spawn():
			setup.pick_spawn(int(setup._preview.entries[0]["id"]))
		if not Support.depart(setup) or _flow.run == null:
			push_error("出发失败")
			quit(1)
			return true
		Support.skip_opening_pick(_g.base(), _flow.run)
	if _f == 18:
		_g.base().toggle_bag()
	if _f == 25:
		shot("1_map_departed")
		_flow.run.force_extract()
		_flow.resume()
	if _f == 40:
		shot("2_result")
		_flow.finish_result()
	if _f == 55:
		shot("3_back_board")
		_flow.meta.store_all()
	if _f == 70:
		shot("4_stored")
		_brutus_setup().show_page(1)
	if _f == 85:
		shot("5_trip2")
		if is_instance_valid(_g):
			_g.free()
		Support.cleanup(PREFIX)
		quit(0)
	return false
