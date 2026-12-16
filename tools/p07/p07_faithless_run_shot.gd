extends SceneTree
## P07-L1-04 截图（隔离存档 `user://test_p07_faithless_run_shot_*`）：正式场景，安德烈乌斯种子 38。
## 0 旧档没有选择记录：无信者那一格下的轻提示 → 1 出发页信仰横条点了「无信者」→ 出发 → 升到 6 级 → 普通牌照原样 → 2 6 级质变位：原通用回退 + 谈判、讨个价 →
## 点谈判 → 升到 12 级 → 3 12 级只剩讨个价 → 拿讨个价 → 输一场（测试控制：空配装必输）→ 托盘放一把刀 →
## 5 天平左边一栏（原总报价、托盘、谈判多抵、偷袭、还需补；讨个价能省多少）→ 6 开讨个价 → 6b 真加键补到正好（成交扣多少）→
## 7 对照：没点「无信者」的 6 级位（原提示、只有通用牌）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_faithless_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Flow := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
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
	var p := "%s/p07_faithless_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


## Open the level pick at level [param to] and click past the normal picks
func _slot(to: int) -> void:
	var lv := LevelModule.of(_g.flow.run)
	Flow._to_level(lv, to)
	if _map.level_pick_open():
		_map.close_level_pick()
	_map.show_level_pick()
	Flow._past_normals(_map.level_pick_panel())


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, Flow.PREFIX + "_shot")
		UiText.lang = lang
		var flow: GameFlow = _g.flow
		flow.settings.earth_trial = true     # QA-Faithless-Choice：P07 试验开关开着
		var fac := Pantheon.faction()
		if fac != null:
			flow.meta.commissions.arrived[String(fac.id)] = 1
		for id in [&"god_pick", &"level_pick"]:
			flow.meta.coach_seen.append(String(id))
		flow.new_run()
		var setup = _g.base()
		setup.open_bar(setup.BAR_FAITH)
	elif _f == 12:
		shot("0_hint")     # QA-Faithless-Choice：旧档没有选择记录，无信者那一格下的轻提示
		var setup = _g.base()
		print("PICK ", setup.choose_god(&""))
	elif _f == 20:
		shot("1_setup")
		Formal.depart(_g, Flow.SEED)
		_g.flow.pick_spawn(_g.flow.run.map.entry_ids[0])
		_map = _g.base()
		print("WHY '", P07FaithlessRun.why(_g.flow.run), "'")
		_slot(6)
	elif _f == 40:
		shot("2_slot6")
		var card := _map.level_pick_panel().find_child("Own_01P2", true, false) as Button
		if card != null:
			card.pressed.emit()
		_slot(12)
	elif _f == 60:
		shot("3_slot12")
		var key := _map.level_pick_panel().find_child("Own_01S2", true, false) as Button
		if key != null:
			key.pressed.emit()
		var scr = Flow._to_ransom(_g, [])
		var knife := ItemInstance.create(_g.flow.run.items.get_def(&"knife"))
		_g.flow.run.board.try_add(knife, true)
		print("RANSOM ", scr.deal_panel() != null, " ", scr.offer(knife.uid))
	elif _f == 80:
		shot("5_ransom")
		_g.overlay().set_haggle(true)
	elif _f == 100:
		shot("6_haggle_on")
		var st: StoneStepper = _g.overlay().coin_stepper()     # sun-preview：真加键补到正好，底部写成交扣多少
		for _i in 8:
			if not st.plus.disabled:
				st.plus.pressed.emit()
		print("COINS ", _g.overlay().coins)
	elif _f == 110:
		shot("6b_covered")
		Flow._free(_g)
		_g = Formal.game(root, Flow.PREFIX + "_shot")
		UiText.lang = lang
		_g.flow.settings.earth_trial = true     # QA-Faithless-Choice：对照那一局同样开着开关，只是没选无信者
		var fac := Pantheon.faction()
		if fac != null:
			_g.flow.meta.commissions.arrived[String(fac.id)] = 1
		_g.flow.meta.coach_seen.append("level_pick")
		Formal.depart(_g, Flow.SEED)
		_g.flow.pick_spawn(_g.flow.run.map.entry_ids[0])
		_map = _g.base()
		_slot(6)
	elif _f == 130:
		shot("7_control")
		Flow._free(_g)
		return true
	return false
