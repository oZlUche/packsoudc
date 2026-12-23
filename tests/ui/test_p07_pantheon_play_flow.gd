## P07-L1-06 万神院免费演练目录 · 界面（程序驱动，中英文）：
## 入口只在营地万神院页、候选开关开着时有（出发页选神那一排没有）；目录四行按顺序、标签照账号；
## 每一行点【演练】开该身份自己的演练窗，目录让开；演练窗关掉后目录回来、焦点回到那一行、滚动回原位；
## 各身份的样本互不串（日神换了样本、再开狩猎 / 日神都从默认开始；无信者每次新的一份）；
## 【返回】关目录、焦点回入口键、开着的演练一起关；全程账号、存档文件、物品编号、设置都不动
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_pantheon_play"


static func _panel(flow: GameFlow, root: Window, mode: StringName) -> Control:
	var p = PantheonPanelScript.new()
	p.setup(flow, mode)
	root.add_child(p)
	return p


static func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "<none>"


## 演练窗关掉（各窗自己的【返回】），再把排着的删除做完（帧测试不跑帧）
static func _close_practice(w: Window) -> void:
	if w is EarthTrialWindow:
		(w as EarthTrialWindow)._close()
	else:
		w.call("close_window")
	if is_instance_valid(w):
		w.free()


static func frame_directory(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-06 · 万神院免费演练目录（中、英）：入口、五行、开演练让开、关掉回来回焦点、样本隔离、返回；全程不写账号与存档")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var g := Formal.game(root, PREFIX + "_" + lang)
		var flow: GameFlow = g.flow
		var p := _panel(flow, root, PantheonPanelScript.VIEW)
		t.check(p.find_child("PlayKey", true, false) == null, "%s：候选开关默认关：没有「免费演练」" % lang)
		p.free()
		flow.settings.earth_trial = true
		flow.settings.p07_faith_runs = true
		flow.settings.p07_battle_coins = true
		flow.settings.p07_encounter = true
		var pick := _panel(flow, root, PantheonPanelScript.PICK)
		t.check(pick.find_child("PlayKey", true, false) == null and pick.open_play() == null, "%s：出发页选神那一排不给目录" % lang)
		pick.free()
		p = _panel(flow, root, PantheonPanelScript.VIEW)
		var key := p.find_child("PlayKey", true, false) as Button
		t.check(key != null and key.text == P07PantheonPlay.tx("open"), "%s：开关开着：营地万神院页有「免费演练」" % lang)
		t.not_null(p.find_child("EarthTrial", true, false), "%s：大地原来的「免费试摆」键照留" % lang)
		var meta0 := JSON.stringify(flow.meta.to_dict())
		var file0 := _file(flow.meta_path)
		var set0 := _file(flow.settings_path)
		var uid0 := ItemInstance._next_uid
		var trial0 := flow.settings.earth_trial
		var w: P07PantheonPlayWindow = p.open_play()
		t.check(w != null and w.is_inside_tree() and w.title == P07PantheonPlay.tx("title"), "%s：开出目录" % lang)
		if w == null:
			p.free()
			R._free(g)
			continue
		t.eq(w.ids().slice(0, 5), [&"earth", &"hunt", &"sun", &"faithless", &"opener"] as Array[StringName], "%s：五行按顺序（P07-L1-13 分组目录的新项接在后面）" % lang)
		t.not_null(w.row(&"hunt").find_child("Tag_" + P07PantheonPlay.TAG_LIVE, true, false), "%s：狩猎按本档资格标「可出征」" % lang)
		t.check(w.row(&"hunt").find_child("Tag_" + P07PantheonPlay.TAG_PRACTICE, true, false) == null, "%s：狩猎不再写仅演练" % lang)
		t.not_null(w.row(&"faithless").find_child("Tag_" + P07PantheonPlay.TAG_ROLE, true, false), "%s：无信者标「角色演练」" % lang)
		w.scroll().scroll_vertical = 30
		var kept := w.scroll().scroll_vertical
		# 每一行：开演练（目录让开）→ 关掉（目录回来、焦点回那一行）
		var kinds := {&"earth": "EarthTrialWindow", &"hunt": "P07HuntSplitWindow", &"sun": "P07SunCarryWindow", &"faithless": "P07FaithlessChoiceWindow", &"opener": "P07AndreusOpenerWindow"}
		for id in kinds:     # 这五行（P07-L1-13 加的项由它自己的测试走）
			w.try_key(id).pressed.emit()
			var pw := w.practice
			t.check(pw != null and pw.is_inside_tree() and pw.get_script().get_global_name() == kinds[id], "%s：%s 开出自己的演练窗" % [lang, id])
			t.check(not w.visible and w.practice_id == id, "%s：%s 演练开着，目录让开" % [lang, id])
			if pw == null:
				continue
			t.check(pw.get_parent() == p, "%s：%s 演练窗挂在万神院页上（不叠在目录里）" % [lang, id])
			_close_practice(pw)
			t.check(w.visible and w.practice == null, "%s：%s 关掉，目录回来" % [lang, id])
			t.check(w.try_key(id).has_focus(), "%s：%s 焦点回到那一行的【演练】" % [lang, id])
			t.eq(w.scroll().scroll_vertical, kept, "%s：%s 滚动回原位" % [lang, id])
		# 样本隔离：日神换到第二组再关；再开日神、狩猎都从默认开始；无信者每次新的一份
		var sun := w.open_practice(&"sun") as P07SunCarryWindow
		var sun_default := sun.group
		var other := P07SunCarryPractice.GROUPS.filter(func(x: String) -> bool: return x != sun_default)
		sun.pick_group(other[0])
		t.check(sun.group != sun_default, "%s：日神换了一组" % lang)
		_close_practice(sun)
		var hunt := w.open_practice(&"hunt") as P07HuntSplitWindow
		t.eq(hunt.scene, P07HuntSplitPractice.SCENE_A1, "%s：再开狩猎从它自己的默认样本开始" % lang)
		_close_practice(hunt)
		sun = w.open_practice(&"sun") as P07SunCarryWindow
		t.eq([sun.group, sun.scene], [sun_default, "s_even"], "%s：再开日神回到默认（上一次的选择不带过来）" % lang)
		_close_practice(sun)
		var op := w.open_practice(&"opener") as P07AndreusOpenerWindow
		t.eq(op.scene, P07PantheonPlay.OPENER_AT, "%s：先手演练从第一组场景开" % lang)
		var op_other := P07AndreusOpenerWindow.scenes_of("a2")
		op.pick_scene(op_other[0])
		t.check(op.scene != P07PantheonPlay.OPENER_AT, "%s：先手演练换了一组" % lang)
		_close_practice(op)
		op = w.open_practice(&"opener") as P07AndreusOpenerWindow
		t.eq(op.scene, P07PantheonPlay.OPENER_AT, "%s：再开先手演练回到第一组" % lang)
		_close_practice(op)
		var fa := w.open_practice(&"faithless") as P07FaithlessChoiceWindow
		var plan_a := fa.plan
		_close_practice(fa)
		fa = w.open_practice(&"faithless") as P07FaithlessChoiceWindow
		t.check(fa.plan != null and fa.plan != plan_a, "%s：无信者每次新开一份演练" % lang)
		t.check(w.open_practice(&"hunt") == null, "%s：一次只开一扇演练" % lang)
		# 【返回】：开着的演练一起关，焦点回入口键
		w.back_key.pressed.emit()
		t.check(w.is_queued_for_deletion() and (not is_instance_valid(fa) or fa.is_queued_for_deletion()), "%s：【返回】关目录，开着的演练一起关" % lang)
		if is_instance_valid(fa):
			fa.free()
		w.free()
		t.check(key.has_focus(), "%s：焦点回到「免费演练」" % lang)
		t.eq([JSON.stringify(flow.meta.to_dict()) == meta0, _file(flow.meta_path) == file0, _file(flow.settings_path) == set0, ItemInstance._next_uid, flow.settings.earth_trial],
			[true, true, true, uid0, trial0], "%s：账号、存档文件、设置、物品编号都没动" % lang)
		p.free()
		R._free(g)
	UiText.lang = keep_lang


static func frame_practice_then_depart(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-06 · 演练后照常出征：日神、狩猎、无信者各打一场演练再离开；账号不记发现、不开偏好、无信者选择标记不动；随后奉日神出征，本趟借明从头开始")
	var g := Formal.game(root, PREFIX + "_route")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	Formal.open_temple(flow, &"sun")
	var flag0 := flow.meta.flag(P07FaithlessRun.FLAG)
	var p := _panel(flow, root, PantheonPanelScript.VIEW)
	var w: P07PantheonPlayWindow = p.open_play()
	t.not_null(w, "开出目录")
	if w == null:
		p.free()
		R._free(g)
		return
	var sun := w.open_practice(&"sun") as P07SunCarryWindow
	t.check(not sun.fight().is_empty(), "日神演练打了一场对照")
	_close_practice(sun)
	var hunt := w.open_practice(&"hunt") as P07HuntSplitWindow
	t.check(not hunt.fight().is_empty(), "狩猎演练打了一场对照")
	_close_practice(hunt)
	var fa := w.open_practice(&"faithless")
	t.not_null(fa, "无信者演练开过")
	_close_practice(fa)
	w.close_window()
	w.free()
	p.free()
	t.eq([flow.meta.sun_share, P07SunRun.discovered(flow.meta), flow.meta.flag(P07FaithlessRun.FLAG)], [{}, false, flag0],
		"演练不记日神发现、不开偏好；无信者选择标记不动")
	var run := Formal.depart(g, 38, &"", -1, &"sun")
	t.not_null(run, "照常出发（奉日神）")
	if run != null:
		t.eq(run.selected_faith, &"sun", "奉日神")
		var sr := run.sun_run
		t.eq([P07SunRun.mine(run), P07SunRun.preferred(run), int(sr.get("clues", -1)), sr.get("plan", null), bool(sr.get("discovered", true)), String(sr.get("trial_run", "?"))],
			[true, false, 0, {}, false, ""], "本趟借明从头开始：没有线索、没有偏好提议、没有预定、没有发现、没接受")
		t.eq(flow.sun_run_offer(), "", "还没见过昼夜线索：普通选牌不附借明（演练不算）")
	R._free(g)
