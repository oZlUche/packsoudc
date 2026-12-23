## P07-L1-13 万神院分组演练与原位返回 · 界面（程序驱动，中英文，Godot 4.7.1）：
## 同一入口（「免费演练」）开出分组目录：组键「神明 / 无信角色」，每组只显示自己的行，每一行仍是原来那一项（同一 ID、标签、【演练】），
## 多写一句「要选：……」；打开组里中段的那一项再关掉：回到那一组、那一格滚动、那一行的【演练】；
## 演练期间那一项失效：拿掉那一行，焦点给同组最近的一项；整组没了：组键拿掉、换到另一组；全空只剩【返回】；
## 重开、换档按资格重读；候选开关关着没有入口。全程账号、存档文件、设置、物品编号都不动。
## A2：神明组加压怒、接枝、让手，角色组加占星师、拾荒者，各开各的演练窗；跨组连试三项、键盘返回、关窗再出发
## （与没演练过的同种子出征对照：地图、开局背包、账号一样）、候选开关关着的对照；旧版马库斯不在目录里。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Play := preload("res://tests/ui/test_p07_pantheon_play_flow.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_pantheon_groups"
const GODS: Array[StringName] = [&"earth", &"hunt", &"sun", &"brute", &"nature", &"skill"]
const ROLES: Array[StringName] = [&"faithless", &"opener", &"star", &"scavenger", &"marcus_guard", &"marcus_honor"]     # L1-23：马库斯两项并列在后
## 目录顺序：L1-06 五项，再接 A2 五项
const ALL: Array[StringName] = [&"earth", &"hunt", &"sun", &"faithless", &"opener", &"brute", &"nature", &"skill", &"star", &"scavenger", &"marcus_guard", &"marcus_honor"]
## A2 每一项开出的窗
const WINDOWS := {&"brute": "P07BruteDelayWindow", &"nature": "P07NatureGraftWindow", &"skill": "P07SkillYieldWindow", &"star": "P07StarRerollWindow", &"scavenger": "P07ScavengerReturnWindow"}


static func _open(t: TestCase, root: Window, prefix: String, lang: String = "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang     # 游戏一建好就按设置文件设回默认语言：建好以后再切
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	var p := Play._panel(flow, root, PantheonPanelScript.VIEW)
	var w := p.open_play() as P07PantheonGroupsWindow
	t.not_null(w, "开出分组目录")
	return {"g": g, "flow": flow, "p": p, "w": w}


static func _done(d: Dictionary) -> void:
	var w = d.get("w", null)
	if w != null and is_instance_valid(w):
		(w as Window).free()
	(d["p"] as Node).free()
	R._free(d["g"])


static func frame_groups(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-13 · A1 分组目录（中、英）：同一入口；组键「神明 / 无信角色」；每组只显示自己的行；同一 ID、标签、【演练】，多写「要选：……」")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var d := _open(t, root, PREFIX + "_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		if w == null:
			_done(d)
			continue
		var meta0 := JSON.stringify(flow.meta.to_dict())
		var file0 := Play._file(flow.meta_path)
		var uid0 := ItemInstance._next_uid
		t.eq([String(w.name), w.title], ["PantheonPlay", P07PantheonPlay.tx("title")], "%s：同一扇目录（同名、同标题）" % lang)
		t.eq(w.ids(), ALL, "%s：L1-06 五项同一 ID、同一顺序，A2 五项接在后面" % lang)
		t.eq(w.group_ids(), [P07PantheonGroups.GODS, P07PantheonGroups.ROLES] as Array[StringName], "%s：两个组键" % lang)
		t.eq([w.group_key(P07PantheonGroups.GODS).text, w.group_key(P07PantheonGroups.ROLES).text], [P07PantheonGroups.tx("g_gods"), P07PantheonGroups.tx("g_roles")], "%s：组键的字" % lang)
		t.eq([w.group, w.shown()], [P07PantheonGroups.GODS, GODS], "%s：先看神明组" % lang)
		t.eq(w.ids().filter(func(id: StringName) -> bool: return w.row(id).visible), Array(GODS), "%s：只显示神明六行" % lang)
		t.check(w.group_key(P07PantheonGroups.GODS).button_pressed and not w.group_key(P07PantheonGroups.ROLES).button_pressed, "%s：神明组键按下" % lang)
		for id in w.ids():
			var c := w.row(id).find_child("Choice", true, false) as Label
			t.eq(c.text if c != null else "", P07PantheonGroups.tx("choice") % P07PantheonGroups.tx("c_" + String(id)), "%s：%s 写要做的选择" % [lang, id])
			t.not_null(w.row(id).find_child("Try", true, false), "%s：%s 原来的【演练】" % [lang, id])
		t.not_null(w.row(&"hunt").find_child("Tag_" + P07PantheonPlay.TAG_LIVE, true, false), "%s：狩猎按本档资格标「可出征」" % lang)
		t.not_null(w.row(&"opener").find_child("Tag_" + P07PantheonPlay.TAG_ROLE, true, false), "%s：先手演练标「角色演练」" % lang)
		t.not_null(w.row(&"skill").find_child("Tag_" + P07PantheonPlay.TAG_PRACTICE, true, false), "%s：让手标「仅演练」" % lang)
		t.check(w.row(&"star").find_child("Tag_" + P07PantheonPlay.TAG_ROLE, true, false) != null and w.row(&"star").find_child("Tag_" + P07PantheonPlay.TAG_PRACTICE, true, false) != null,
			"%s：占星师标「角色演练」「仅演练」" % lang)
		w.group_key(P07PantheonGroups.ROLES).pressed.emit()
		t.eq([w.group, w.shown(), w.ids().filter(func(id: StringName) -> bool: return w.row(id).visible)],
			[P07PantheonGroups.ROLES, ROLES, Array(ROLES)], "%s：点「无信角色」：安德烈乌斯两种、占星师、拾荒者" % lang)
		t.check(w.try_key(&"faithless").has_focus() and w.scroll().scroll_vertical == 0, "%s：换组：焦点给这一组第一项、滚回顶上" % lang)
		t.eq([JSON.stringify(flow.meta.to_dict()) == meta0, Play._file(flow.meta_path) == file0, ItemInstance._next_uid], [true, true, uid0], "%s：账号、存档文件、物品编号没动" % lang)
		_done(d)
	UiText.lang = keep_lang


static func frame_return(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-13 · A1 原位返回：组里中段那一项开演练再关 → 回到那一组、那一格滚动、那一行的【演练】；另一组同样；【返回】关目录、焦点回入口键")
	var d := _open(t, root, PREFIX + "_back")
	var w: P07PantheonGroupsWindow = d["w"]
	if w == null:
		_done(d)
		return
	for row in [[P07PantheonGroups.GODS, &"hunt", "P07HuntSplitWindow"], [P07PantheonGroups.ROLES, &"opener", "P07AndreusOpenerWindow"], [P07PantheonGroups.GODS, &"sun", "P07SunCarryWindow"]]:
		w.set_group(row[0])
		w.scroll().scroll_vertical = 24
		var kept := w.scroll().scroll_vertical
		w.try_key(row[1]).pressed.emit()
		var pw := w.practice
		t.check(pw != null and pw.get_script().get_global_name() == row[2] and not w.visible, "%s：开出自己的演练窗，目录让开" % row[1])
		if pw == null:
			continue
		Play._close_practice(pw)
		t.eq([w.visible, w.group, w.scroll().scroll_vertical], [true, row[0], kept], "%s：关掉回到那一组、那一格滚动" % row[1])
		t.check(w.try_key(row[1]).has_focus(), "%s：焦点回那一行的【演练】" % row[1])
	w.set_group(P07PantheonGroups.ROLES)
	w.try_key(&"hunt").pressed.emit()     # 键盘或别处直接按到别组的那一行
	t.eq([w.group, w.practice_id], [P07PantheonGroups.GODS, &"hunt"], "按到别组的行：先停到它那一组再开")
	if w.practice != null:
		Play._close_practice(w.practice)
	t.check(w.group == P07PantheonGroups.GODS and w.try_key(&"hunt").has_focus(), "关掉：回到狩猎那一组那一行")
	var key := (d["p"] as Node).find_child("PlayKey", true, false) as Button
	w.back_key.pressed.emit()
	t.check(w.is_queued_for_deletion() and key.has_focus(), "【返回】关目录，焦点回「免费演练」")
	_done(d)


static func frame_gone(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-13 · A1 演练期间那一项失效：拿掉那一行，焦点给同组最近的一项；整组没了：组键拿掉、换到另一组；全空只剩【返回】；重开按资格重读")
	var d := _open(t, root, PREFIX + "_gone")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		_done(d)
		return
	var defs := flow.faith_defs.duplicate()
	var chars := flow.characters.duplicate()
	w.try_key(&"sun").pressed.emit()
	flow.faith_defs.erase(&"sun")     # 构造：演练开着时日神定义没了（换档 / 内容缺件）
	Play._close_practice(w.practice)
	t.eq([w.ids().has(&"sun"), w.group, w.shown()], [false, P07PantheonGroups.GODS, [&"earth", &"hunt", &"brute", &"nature", &"skill"] as Array[StringName]], "日神那一行拿掉，留在神明组")
	t.check(w.try_key(&"brute").has_focus(), "焦点给同组最近的一项（往后：压怒）")
	w.set_group(P07PantheonGroups.ROLES)
	w.try_key(&"opener").pressed.emit()
	flow.characters = [] as Array[CharacterDef]     # 构造：安德烈乌斯不在了 → 他的两项不能演练
	Play._close_practice(w.practice)
	t.eq([w.group, w.shown()], [P07PantheonGroups.ROLES, [&"star", &"scavenger"] as Array[StringName]], "安德烈乌斯两项拿掉，留在角色组")
	t.check(w.try_key(&"star").has_focus(), "焦点给同组最近的占星师（先往后）")
	w.set_group(P07PantheonGroups.GODS)
	w.try_key(&"nature").pressed.emit()
	flow.faith_defs.clear()
	var keep_items := flow.items
	flow.items = null     # 构造：神的定义和大地试摆的内容都没了 → 神明组整组不能演练
	Play._close_practice(w.practice)
	t.eq([w.group_ids(), w.group, w.shown()], [[P07PantheonGroups.ROLES] as Array[StringName], P07PantheonGroups.ROLES, [&"star", &"scavenger"] as Array[StringName]], "神明组空了：组键拿掉，换到角色组")
	t.check(w.group_key(P07PantheonGroups.GODS) == null and w.try_key(&"star").has_focus(), "不留点不了的组键；焦点给角色组第一项")
	w.try_key(&"scavenger").pressed.emit()
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false     # 构造：演练开着时候选开关关了
	Play._close_practice(w.practice)
	t.eq([w.ids(), w.group_ids()], [[] as Array[StringName], [] as Array[StringName]], "候选关了：没有行、没有组键")
	t.check(w.back_key.has_focus(), "只剩【返回】，焦点在它上面")
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	flow.items = keep_items
	flow.faith_defs = defs
	w.free()
	flow.characters = chars
	var again := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.eq(again.ids() if again != null else [], ALL, "重开：按资格重读，十项（加 L1-23 两项）都回来")
	flow.faith_defs.erase(&"hunt")
	again.free()
	again = (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.eq(again.shown() if again != null else [], [&"earth", &"sun", &"brute", &"nature", &"skill"] as Array[StringName], "换档后（狩猎定义没了）重开：神明组没有狩猎")
	flow.faith_defs = defs
	if again != null:
		again.free()
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false
	t.check((d["p"] as Node).open_play() == null, "候选开关关着：不给目录")
	d["w"] = null
	_done(d)


## 每个【演练】按下去开的是哪一扇窗（类名）
static func _window_name(w: Window) -> String:
	return w.get_script().get_global_name() if w != null and w.get_script() != null else ""


static func frame_extras(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-13 · A2 跨组连试三项（压怒 → 占星师 → 让手）：各开自己的演练窗、打一场或改一次；关掉回到那一组那一行；键盘逐个【演练】只进目录里的演练；账号、存档、物品编号不动")
	var d := _open(t, root, PREFIX + "_extras")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		_done(d)
		return
	var meta0 := JSON.stringify(flow.meta.to_dict())
	var file0 := Play._file(flow.meta_path)
	var uid0 := ItemInstance._next_uid
	for step in [[&"brute", P07PantheonGroups.GODS], [&"star", P07PantheonGroups.ROLES], [&"skill", P07PantheonGroups.GODS]]:
		var id: StringName = step[0]
		w.set_group(P07PantheonGroups.ROLES if step[1] == P07PantheonGroups.GODS else P07PantheonGroups.GODS)     # 从另一组按过去（跨组）
		w.try_key(id).pressed.emit()
		var pw := w.practice
		t.eq([_window_name(pw), w.group, w.visible], [WINDOWS[id], step[1], false], "%s：先停到它那一组，开出自己的演练窗，目录让开" % id)
		if pw == null:
			continue
		match id:
			&"brute", &"skill":
				t.check(not (pw.call("fight") as Dictionary).is_empty(), "%s：打了一场对照" % id)
			&"star":
				t.check(not (pw.call("report_text") as String).is_empty(), "占星师：样图与改星说明在")
		if id == &"skill":
			t.eq(String(pw.get("scene")), "a1_five", "让手停在 a1_five 那一组样本")
		pw.close_requested.emit()     # 键盘（Esc）/ 关窗钮：演练窗自己的关法
		if is_instance_valid(pw):
			pw.free()
		t.eq([w.visible, w.group, w.practice], [true, step[1], null], "%s：关掉回到目录、那一组" % id)
		t.check(w.try_key(id).has_focus(), "%s：焦点回那一行的【演练】" % id)
	var opened: Array[String] = []
	for id in w.ids():
		w.try_key(id).pressed.emit()     # 键盘逐个：焦点到哪一格按哪一格
		opened.append(_window_name(w.practice))
		if w.practice != null:
			Play._close_practice(w.practice)
	t.eq(opened, ["EarthTrialWindow", "P07HuntSplitWindow", "P07SunCarryWindow", "P07FaithlessChoiceWindow", "P07AndreusOpenerWindow",
		WINDOWS[&"brute"], WINDOWS[&"nature"], WINDOWS[&"skill"], WINDOWS[&"star"], WINDOWS[&"scavenger"], "P07MarcusGuardWindow", "P07MarcusHonorPreviewWindow"], "十个【演练】各开各的窗，L1-23 的马库斯两项接在后面，没有别的演练（不进旧版马库斯）")
	t.check(not w.ids().has(&"marcus") and not w.ids().has(&"marcus_formation"), "目录里没有旧版马库斯")
	t.eq(w.open_practice(&"marcus"), null, "不在目录里的项开不了")
	t.eq([JSON.stringify(flow.meta.to_dict()) == meta0, Play._file(flow.meta_path) == file0, ItemInstance._next_uid],
		[true, true, uid0], "账号（含标记）、存档文件、物品编号都没动")
	_done(d)


static func frame_depart(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-13 · A2 关窗再出发：连试接枝、拾荒者、让手后关目录，同种子出征与没演练过的一局对照（地图、开局背包、账号一样）；候选开关关着：没有入口，出征照常")
	var plain := Formal.game(root, PREFIX + "_plain")
	var base_run := Formal.depart(plain, 38)
	var base_map := JSON.stringify(base_run.map.to_dict()) if base_run != null else ""
	var base_id := Formal.identity(base_run) if base_run != null else {}
	R._free(plain)
	var d := _open(t, root, PREFIX + "_depart")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		_done(d)
		return
	var meta0 := JSON.stringify(flow.meta.to_dict())
	for id in [&"nature", &"scavenger", &"skill"]:
		var pw := w.open_practice(id)
		t.eq(_window_name(pw), WINDOWS[id], "%s：开出演练窗" % id)
		if pw != null and pw.has_method("fight"):
			pw.call("fight")
		if pw != null:
			Play._close_practice(pw)
	w.close_window()
	w.free()
	d["w"] = null
	t.eq(JSON.stringify(flow.meta.to_dict()), meta0, "演练完账号一字不差（不写发现、拜访、道具、偏好）")
	var run := Formal.depart(d["g"], 38)
	t.not_null(run, "关窗后照常出发")
	if run != null and base_run != null:
		t.eq(JSON.stringify(run.map.to_dict()), base_map, "地图与没演练过的同种子一局一样（随机流没被动）")
		t.eq(Formal.identity(run), base_id, "角色、难度、生命、负重、开局背包一样")
	(d["p"] as Node).free()
	R._free(d["g"])
	var off := _open(t, root, PREFIX + "_off")
	if off["w"] != null:
		(off["w"] as Window).free()
		off["w"] = null
	var offflow: GameFlow = off["flow"]
	offflow.settings.earth_trial = false
	offflow.settings.p07_faith_runs = false
	offflow.settings.p07_battle_coins = false
	offflow.settings.p07_encounter = false
	var p2: Node = off["p"]
	t.check(p2.open_play() == null, "候选开关关着：不给目录")
	var run2 := Formal.depart(off["g"], 38)
	t.check(run2 != null and base_run != null and JSON.stringify(run2.map.to_dict()) == base_map, "候选关着照常出征，地图同对照")
	p2.free()
	R._free(off["g"])
