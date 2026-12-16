## P07-L1-13 万神院分组演练与原位返回 · 界面（程序驱动，中英文，Godot 4.7.1）：
## 同一入口（「免费演练」）开出分组目录：组键「神明 / 无信角色」，每组只显示自己的行，每一行仍是原来那一项（同一 ID、标签、【演练】），
## 多写一句「要选：……」；打开组里中段的那一项再关掉：回到那一组、那一格滚动、那一行的【演练】；
## 演练期间那一项失效：拿掉那一行，焦点给同组最近的一项；整组没了：组键拿掉、换到另一组；全空只剩【返回】；
## 重开、换档按资格重读；候选开关关着没有入口。全程账号、存档文件、设置、物品编号都不动。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Play := preload("res://tests/ui/test_p07_pantheon_play_flow.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_pantheon_groups"


static func _open(t: TestCase, root: Window, prefix: String, lang: String = "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang     # 游戏一建好就按设置文件设回默认语言：建好以后再切
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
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
		t.eq(w.ids(), [&"earth", &"hunt", &"sun", &"faithless", &"opener"] as Array[StringName], "%s：五项同一 ID、同一顺序" % lang)
		t.eq(w.group_ids(), [P07PantheonGroups.GODS, P07PantheonGroups.ROLES] as Array[StringName], "%s：两个组键" % lang)
		t.eq([w.group_key(P07PantheonGroups.GODS).text, w.group_key(P07PantheonGroups.ROLES).text], [P07PantheonGroups.tx("g_gods"), P07PantheonGroups.tx("g_roles")], "%s：组键的字" % lang)
		t.eq([w.group, w.shown()], [P07PantheonGroups.GODS, [&"earth", &"hunt", &"sun"] as Array[StringName]], "%s：先看神明组" % lang)
		t.eq(w.ids().filter(func(id: StringName) -> bool: return w.row(id).visible), [&"earth", &"hunt", &"sun"], "%s：只显示神明三行" % lang)
		t.check(w.group_key(P07PantheonGroups.GODS).button_pressed and not w.group_key(P07PantheonGroups.ROLES).button_pressed, "%s：神明组键按下" % lang)
		for id in w.ids():
			var c := w.row(id).find_child("Choice", true, false) as Label
			t.eq(c.text if c != null else "", P07PantheonGroups.tx("choice") % P07PantheonGroups.tx("c_" + String(id)), "%s：%s 写要做的选择" % [lang, id])
			t.not_null(w.row(id).find_child("Try", true, false), "%s：%s 原来的【演练】" % [lang, id])
		t.not_null(w.row(&"hunt").find_child("Tag_" + P07PantheonPlay.TAG_LIVE, true, false), "%s：狩猎按本档资格标「可出征」" % lang)
		t.not_null(w.row(&"opener").find_child("Tag_" + P07PantheonPlay.TAG_ROLE, true, false), "%s：先手演练标「角色演练」" % lang)
		w.group_key(P07PantheonGroups.ROLES).pressed.emit()
		t.eq([w.group, w.shown(), w.ids().filter(func(id: StringName) -> bool: return w.row(id).visible)],
			[P07PantheonGroups.ROLES, [&"faithless", &"opener"] as Array[StringName], [&"faithless", &"opener"]], "%s：点「无信角色」：只显示安德烈乌斯两种演练" % lang)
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
	t.eq([w.ids(), w.group, w.shown()], [[&"earth", &"hunt", &"faithless", &"opener"] as Array[StringName], P07PantheonGroups.GODS, [&"earth", &"hunt"] as Array[StringName]], "日神那一行拿掉，留在神明组")
	t.check(w.try_key(&"hunt").has_focus(), "焦点给同组最近的狩猎")
	w.set_group(P07PantheonGroups.ROLES)
	w.try_key(&"opener").pressed.emit()
	flow.characters = [] as Array[CharacterDef]     # 构造：安德烈乌斯不在了 → 角色组两项都不能演练
	Play._close_practice(w.practice)
	t.eq([w.group_ids(), w.group, w.shown()], [[P07PantheonGroups.GODS] as Array[StringName], P07PantheonGroups.GODS, [&"earth", &"hunt"] as Array[StringName]], "角色组空了：组键拿掉，换到神明组")
	t.check(w.group_key(P07PantheonGroups.ROLES) == null and w.try_key(&"earth").has_focus(), "不留点不了的组键；焦点给神明组第一项")
	w.try_key(&"hunt").pressed.emit()
	flow.faith_defs.clear()
	var keep_items := flow.items
	flow.items = null     # 构造：大地试摆的内容也没了
	Play._close_practice(w.practice)
	t.eq([w.ids(), w.group_ids()], [[] as Array[StringName], [] as Array[StringName]], "全空：没有行、没有组键")
	t.check(w.back_key.has_focus(), "只剩【返回】，焦点在它上面")
	flow.items = keep_items
	flow.faith_defs = defs
	w.free()
	flow.characters = chars
	var again := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.eq(again.ids() if again != null else [], [&"earth", &"hunt", &"sun", &"faithless", &"opener"] as Array[StringName], "重开：按资格重读，五项都回来")
	flow.faith_defs.erase(&"hunt")
	again.free()
	again = (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.eq(again.shown() if again != null else [], [&"earth", &"sun"] as Array[StringName], "换档后（狩猎定义没了）重开：神明组只有大地、日神")
	flow.faith_defs = defs
	if again != null:
		again.free()
	flow.settings.earth_trial = false
	t.check((d["p"] as Node).open_play() == null, "候选开关关着：不给目录")
	d["w"] = null
	_done(d)
