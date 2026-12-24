extends SceneTree
## QA-Earth-Facts（主 Codex 裁定 A 为主、B 兜底）：战后底栏左边原反馈、中间「继续」、右边大地守护；各自限在底栏里，
## 超出本侧卷动，不压时间轴、播放键和「继续」。真实开局（和 tools/p07/earth_events_shot.gd 同一条路），跳到结尾后：
## 量框，真点时间轴和播放键下沿、原反馈第一行（看信号收没收到），截一张图；有问题打 BAD 并退出 1。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/qa/earth_facts_shot.gd -- <outdir> [zh|en] [1600x900] [earth|plain]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。earth = 甲挂大地守护（有传递），plain = 不挂（没有传递）
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shotqafacts"
var out := ""
var lang := "zh"
var tier := "medium"
var win := Vector2i(1600, 900)
var earth := true
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen
var _bad := 0
var _probes: Array = []     # [点, 期望收到的信号名, 说明]
var _hits := {}     # 信号名 → 收到几次
var _before := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2:
		var wh := args[2].split("x")
		win = Vector2i(int(wh[0]), int(wh[1]))
	if args.size() > 3: earth = args[3] != "plain"
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(win)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func bad(why: String) -> void:
	_bad += 1
	print("BAD ", why)


func _r(c: Control) -> Rect2:
	return c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.damage_meter_open = false
		Formal.open_temple(_flow, TempLayers.EARTH)
		var run := Formal.depart(_g, 38, &"", -1, TempLayers.EARTH)
		if run.phase == RunState.Phase.PICK_SPAWN:
			_flow.pick_spawn(run.map.entry_ids[0])
		var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
		var a := ItemInstance.create(run.items.get_def(&"steel_round_shield"))
		var b := ItemInstance.create(run.items.get_def(&"steel_round_shield"))
		board.place(a, Vector2i(1, 1))
		board.place(b, Vector2i(3, 1))
		if earth:
			a.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": "earth"}
		run.board = board
		var node: MapNode = null
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if node == null and n.type == &"battle" and EnemyKit.has_enemy(n.content):
				node = n
		Support.settle(_flow)
		run.events.fight_content(node, &"battle", node.content)
		_flow._flush()
	if _f == 7:     # 游戏开起来会按屏幕挑一档窗口：开完再改成要的那档
		DisplayServer.window_set_size(win)
		root.size = win
	if _f == 15:
		_screen = _g.overlay()
		if _screen != null and _screen.view() != null:
			_screen.view().skip_to_end()
	if _f == 30:
		_measure()
		var tag := "%s_%s_%dx%d_%s" % [lang, tier, win.x, win.y, "earth" if earth else "plain"]
		root.get_texture().get_image().save_png("%s/qa_earth_facts_%s.png" % [out, tag])     # 点之前的样子
		print("SHOT ", tag)
	var k := _f - 32     # 每一下占 4 帧：准备、点、等、看
	var i := floori(k / 4.0)
	if k >= 0 and i < _probes.size():
		var q: Array = _probes[i]
		match k % 4:
			0:
				if q.size() > 3 and (q[3] as Callable).is_valid():
					(q[3] as Callable).call()
			1:
				_before = int(_hits.get(q[1], 0))
				_click(q[0])
			3:
				var got := int(_hits.get(q[1], 0)) - _before
				print("CLICK %s at %s -> %s %s" % [q[2], q[0], got, "ok" if got > 0 else "MISSED"])
				if got <= 0:
					bad("%s：点了没反应" % q[2])
	if _f == 32 + 4 * _probes.size() + 1:
		print("DONE %s_%s_%dx%d_%s BAD %d" % [lang, tier, win.x, win.y, "earth" if earth else "plain", _bad])
		Support.cleanup(PREFIX)
		quit(1 if _bad > 0 else 0)
	return false


## 真点一下（按下、松开）。[param p] 是画面坐标，换成窗口坐标再送（缩放过的窗口）
func _click(p: Vector2) -> void:
	var at: Vector2 = root.get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	root.push_input(m)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)


func _count(key: String) -> Callable:
	return func() -> void: _hits[key] = int(_hits.get(key, 0)) + 1


func _measure() -> void:
	var v = _screen.view() if _screen != null else null
	if v == null:
		bad("没有战斗画面")
		return
	var footer: Control = v._footer
	var cont: Control = null
	for c in footer.get_children():
		if c is Control and (c as Control).visible and c.get_index() == 1:
			cont = c
	var facts := (v.facts_box() as Control).get_parent() as Control
	var ground := (v.earth_box() as Control).get_parent() as Control
	var timeline: Control = v._timeline
	var play: Control = v._play_btn
	var rf := _r(facts)
	var re := _r(ground)
	var rows: Array = v.earth_box().find_children("EarthFact", "Label", true, false)
	print("VIEWPORT ", root.get_visible_rect().size, " ", lang, " ", tier, " earth=", earth)
	print("FOOTER ", _r(footer), " CONTINUE ", _r(cont), " TIMELINE ", _r(timeline), " PLAY ", _r(play))
	print("LEFT ", rf, " RIGHT ", re, " EARTH ROWS ", rows.map(func(l: Label) -> String: return "%s (%d lines)" % [l.text, l.get_line_count()]))
	if not v.facts_box().visible:
		bad("左边原反馈没出")
	if earth != v.earth_box().visible or earth != ground.visible:
		bad("右边大地那块：有传递 %s，显示 %s" % [earth, ground.visible])
	if earth and rows.size() != 1:
		bad("大地那一行 %d 条" % rows.size())
	var fr := _r(footer)
	for pair in [[rf, "左"], [re, "右"]]:
		var r: Rect2 = pair[0]
		if not r.has_area():
			continue
		if r.position.y < fr.position.y - 0.5 or r.end.y > fr.end.y + 0.5:
			bad("%s块竖着出了底栏：%s / %s" % [pair[1], r, fr])
		for other in [[timeline, "时间轴"], [play, "播放键"], [cont, "继续"]]:
			if r.intersects(_r(other[0])):
				bad("%s块压住%s：%s" % [pair[1], other[1], r.intersection(_r(other[0]))])
	if rf.has_area() and rf.end.x > _r(cont).position.x:
		bad("左块越过「继续」左边")
	if re.has_area() and re.position.x < _r(cont).end.x:
		bad("右块越过「继续」右边")
	if earth and ground is ScrollContainer:
		var sc := ground as ScrollContainer
		var content_h := (v.earth_box() as Control).get_combined_minimum_size().y
		print("RIGHT CONTENT ", content_h, " FRAME ", re.size.y, " SCROLLBAR ", sc.get_v_scroll_bar().visible)
		if content_h > re.size.y + 0.5 and not sc.get_v_scroll_bar().visible:
			bad("右块装不下却没有卷动条")
		for l in rows:
			if (l as Label).get_global_rect().size.x > re.size.x + 0.5:
				bad("大地那一行比框宽：%s" % (l as Label).get_global_rect())
	# 真点：时间轴左段、中段下沿（跳到那一刻）、播放键下沿（重播）、原反馈第一行（翻到证据）
	timeline.seek_requested.connect(_count("seek").unbind(1))
	(play as BaseButton).pressed.connect(_count("play"))
	v.facts_box().fact_pressed.connect(_count("fact").unbind(1))
	var tl := _r(timeline)
	var pl := _r(play)
	_probes.append([Vector2(tl.position.x + 12.0, tl.end.y - 2.0), "seek", "时间轴左段下沿"])
	_probes.append([Vector2(tl.position.x + tl.size.x * 0.4, tl.end.y - 2.0), "seek", "时间轴中段下沿"])
	_probes.append([Vector2(pl.get_center().x, pl.end.y - 2.0), "play", "播放键下沿"])
	var buttons: Array = v.facts_box().buttons()
	if not buttons.is_empty():     # 点过时间轴、播放键会重播（反馈先收起）：先跳到结尾再点
		_probes.append([(buttons[0] as Control).get_global_rect().get_center(), "fact", "原反馈第一行", func() -> void: v.skip_to_end()])
