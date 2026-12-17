## P07-L1-23 万神院分组目录里试马库斯协防 · 界面（程序驱动，中英文，Godot 4.7.1）：
## 同一入口（「免费演练」）开出分组目录，角色组原四项后面并列「马库斯 · 多一面盾能多挡多少」（仅演练），军功牌那一项没接上不列；
## 从目录实际按【演练】开出 L2-19 的协防演练窗（「一面一面加圆盾」）：按键依次放三面圆盾 5 → 7 → 9 → 11，
## 切到同盘原规则回 5，切回 11，撤一面 9；Esc 关掉回到角色组、原滚动、那一行的【演练】；
## 重复按【演练】只开一扇；演练期间马库斯不在 / 候选关了：那一行拿掉，焦点给同组最近的一项 / 只剩【返回】；
## 关整组目录时演练窗一起关、过期回调不重开；演练完账号、存档文件、设置、物品编号不动，同种子出征与没演练的一局一样。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Play := preload("res://tests/ui/test_p07_pantheon_play_flow.gd")
const Groups := preload("res://tests/ui/test_p07_pantheon_groups_flow.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_pantheon_marcus"
const ONE := 10000
const ROLES: Array[StringName] = [&"faithless", &"opener", &"star", &"scavenger", &"marcus_guard"]
## 卡面那条路线：依次按的键与每一步后的格挡
const STEPS := [["put:2:3,1", 7], ["put:3:1,3", 9], ["put:4:3,3", 11], ["ch:andreus", 5], ["ch:marcus", 11], ["take:4", 9]]


static func _win(pw: Window) -> int:
	var p = pw.get("practice")
	return int(p.snapshot()["win"]) if p != null else -1


static func _meta(flow: GameFlow) -> Array:
	return [JSON.stringify(flow.meta.to_dict()), Play._file(flow.meta_path), JSON.stringify(flow.settings.to_dict()) if flow.settings.has_method("to_dict") else "", ItemInstance._next_uid]


## 在协防窗里按路线下一步的键（每按一下窗会重建键，所以每次现取）
static func _press(pw: Window, id: String) -> bool:
	var keys: Dictionary = pw.get("act_keys")
	var b := keys.get(id, null) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func frame_guard(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-23 A1 · 目录里试协防（中、英）：角色组并列「马库斯 · 多一面盾能多挡多少」；实际按【演练】开出协防窗；5 → 7 → 9 → 11，原规则 5，切回 11，撤一面 9；Esc 回原组、原滚动、原焦点；不动账号与存档")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		var d := Groups._open(t, root, PREFIX + "_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		if w == null:
			Groups._done(d)
			continue
		var before := _meta(flow)
		t.eq(w.ids().slice(0, 10), Groups.ALL.slice(0, 10), "%s：原十项同一 ID、同一顺序" % lang)
		t.eq(w.ids().slice(10), [&"marcus_guard"] as Array[StringName], "%s：协防接在后面；军功牌没接上不列" % lang)
		w.set_group(P07PantheonGroups.ROLES)
		t.eq(w.shown(), ROLES, "%s：角色组：原四项 + 协防" % lang)
		var row := w.row(&"marcus_guard")
		t.eq((row.find_child("Name", true, false) as Label).text, P07PantheonMarcus.tx("n_marcus_guard"), "%s：卡面名字" % lang)
		t.not_null(row.find_child("Tag_" + P07PantheonPlay.TAG_PRACTICE, true, false), "%s：标「仅演练」" % lang)
		t.eq((row.find_child("Choice", true, false) as Label).text, P07PantheonGroups.tx("choice") % P07PantheonMarcus.tx("c_marcus_guard"), "%s：写要做的选择" % lang)
		w.scroll().scroll_vertical = 40
		var kept := w.scroll().scroll_vertical
		w.try_key(&"marcus_guard").pressed.emit()
		var pw := w.practice
		t.eq([Groups._window_name(pw), w.practice_id, w.visible], ["P07MarcusGuardWindow", &"marcus_guard", false], "%s：开出协防演练窗，目录让开" % lang)
		if pw == null:
			Groups._done(d)
			continue
		t.eq([String(pw.get("practice").route), _win(pw)], ["add_up", 5 * ONE], "%s：从「一面一面加圆盾」开，起点 5" % lang)
		w.try_key(&"marcus_guard").pressed.emit()     # 重复按（Enter 连按）：不再开第二扇
		t.eq(w.practice, pw, "%s：重复按【演练】只有一扇" % lang)
		var got: Array = []
		for s in STEPS:
			t.check(_press(pw, s[0]), "%s：%s 的键在、能按" % [lang, s[0]])
			got.append(_win(pw))
		t.eq(got, STEPS.map(func(s: Array) -> int: return int(s[1]) * ONE), "%s：放三面圆盾 7 → 9 → 11；同盘原规则 5；切回 11；撤一面 9" % lang)
		t.check(not (pw.call("report_text") as String).is_empty(), "%s：右边写着格挡与来源" % lang)
		var esc := InputEventAction.new()
		esc.action = &"ui_cancel"
		esc.pressed = true
		pw.call("_input", esc)     # 键盘返回：协防窗自己收 Esc（帧测试里窗没有尺寸，直接交给它的输入处理）
		if is_instance_valid(pw):
			pw.free()
		t.eq([w.visible, w.practice, w.group, w.scroll().scroll_vertical], [true, null, P07PantheonGroups.ROLES, kept], "%s：Esc 关掉：回到角色组、原滚动" % lang)
		t.check(w.try_key(&"marcus_guard").has_focus(), "%s：焦点回协防那一行的【演练】" % lang)
		t.eq(_meta(flow), before, "%s：账号、存档文件、设置、物品编号都没动（角色、军功、偏好、装备不变）" % lang)
		Groups._done(d)
	UiText.lang = keep_lang


static func frame_gone(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-23 A1 · 演练期间马库斯不在：协防一行拿掉、焦点给拾荒者；候选关了：只剩【返回】；关整组目录：协防窗一起关，过期回调不重开")
	var d := Groups._open(t, root, PREFIX + "_gone")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		Groups._done(d)
		return
	var chars := flow.characters.duplicate()
	w.open_practice(&"marcus_guard")
	flow.characters = chars.filter(func(c: CharacterDef) -> bool: return c.id != &"marcus") as Array[CharacterDef]     # 构造：马库斯不在了
	Play._close_practice(w.practice)
	t.eq([w.ids().has(&"marcus_guard"), w.group, w.shown()], [false, P07PantheonGroups.ROLES, [&"faithless", &"opener", &"star", &"scavenger"] as Array[StringName]], "协防那一行拿掉，留在角色组")
	t.check(w.try_key(&"scavenger").has_focus(), "焦点给同组最近的拾荒者（往前）")
	flow.characters = chars
	w.free()
	var w2 := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.check(w2 != null and w2.ids().has(&"marcus_guard"), "重开：马库斯回来，协防也回来")
	if w2 == null:
		d["w"] = null
		Groups._done(d)
		return
	w2.open_practice(&"marcus_guard")
	flow.settings.earth_trial = false     # 构造：演练开着时候选开关关了
	Play._close_practice(w2.practice)
	t.eq([w2.ids(), w2.group_ids()], [[] as Array[StringName], [] as Array[StringName]], "候选关了：没有行、没有组键")
	t.check(w2.back_key.has_focus(), "只剩【返回】，焦点在它上面")
	flow.settings.earth_trial = true
	w2.free()
	var w3 := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	var pw := w3.open_practice(&"marcus_guard") if w3 != null else null
	t.not_null(pw, "再开协防")
	if w3 != null:
		w3.close_window()     # 关整组目录：演练窗一起关
		t.check(pw == null or not is_instance_valid(pw) or pw.is_queued_for_deletion() or bool(pw.call("is_closed")), "协防窗跟着关")
		if pw != null and is_instance_valid(pw):
			pw.free()
		t.eq([w3.practice, w3.visible], [null, false], "过期回调不把目录或演练窗重开")
		w3.free()
	d["w"] = null
	Groups._done(d)


static func frame_depart(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-23 A1 · 试完协防再出发：同种子出征与没演练过的一局对照（地图、开局背包、账号、物品编号一样）")
	var plain := Formal.game(root, PREFIX + "_plain")
	var base_run := Formal.depart(plain, 38)
	var base_map := JSON.stringify(base_run.map.to_dict()) if base_run != null else ""
	var base_id := Formal.identity(base_run) if base_run != null else {}
	R._free(plain)
	var d := Groups._open(t, root, PREFIX + "_depart")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		Groups._done(d)
		return
	var meta0 := JSON.stringify(flow.meta.to_dict())
	for _i in 2:
		var pw := w.open_practice(&"marcus_guard")
		for s in STEPS:
			_press(pw, s[0])
		Play._close_practice(pw)
	w.close_window()
	w.free()
	d["w"] = null
	t.eq(JSON.stringify(flow.meta.to_dict()), meta0, "连试两遍账号一字不差")
	var run := Formal.depart(d["g"], 38)
	t.not_null(run, "关窗后照常出发")
	if run != null and base_run != null:
		t.eq(JSON.stringify(run.map.to_dict()), base_map, "地图与没演练过的同种子一局一样（随机流没被动）")
		t.eq(Formal.identity(run), base_id, "角色、难度、生命、负重、开局背包一样")
	(d["p"] as Node).free()
	R._free(d["g"])
