## MOD-29（Godot 4.7.1，正式万神院页）：分组目录接 MOD-18 ——
## 行、组、资格读 Mod18PracticeRules（未配置 = 原版一字不差；单关、同关、坏值、开发覆盖只能关）；马库斯两项经 Mod18PracticeHost
## 开窗（注入打开服务；缺 = 原开窗入口），同一时刻一扇；回目录时现读：失效行拿掉、重新可用的按原顺序补回，不自动开演练窗，
## 滚动与焦点留在原处；同组连续两轮；单入口失效只回目录；关整组目录时路由一起收回
extends RefCounted

const Groups := preload("res://tests/ui/test_p07_pantheon_groups_flow.gd")
const Play := preload("res://tests/ui/test_p07_pantheon_play_flow.gd")
const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")
const PREFIX := "mod_29_focus"
const GUARD := &"marcus_guard"
const HONOR := &"marcus_honor"
const ROLES4: Array[StringName] = [&"faithless", &"opener", &"star", &"scavenger"]


## 在同一入口（万神院页）上开带配置的分组目录；原 open_play 开的那扇先关掉
static func _open(t: TestCase, root: Window, tag: String, cfg: Dictionary = {}, dev: Dictionary = {}, opener: Callable = Callable(), lang := "") -> Dictionary:
	var d := Groups._open(t, root, PREFIX + "_" + tag, lang)
	var w0 = d.get("w", null)
	if w0 != null and is_instance_valid(w0):
		(w0 as Window).free()
	d["w"] = P07PantheonGroupsWindow.open_groups(d["p"], d["flow"], cfg, dev, opener)
	return d


## 可计数的打开服务：给一扇挂在宿主上的空窗；[param fail] 里的 ID 给 null
static func _counter(calls: Array, fail: Array = []) -> Callable:
	return func(host: Node, id: StringName) -> Window:
		calls.append(id)
		if fail.has(id):
			return null
		var w := Window.new()
		w.name = "Fake_" + String(id)
		host.add_child(w)
		return w


static func _shut(w: P07PantheonGroupsWindow) -> void:
	var pw := w.practice
	if pw != null and is_instance_valid(pw):
		pw.free()     # 演练窗离开树 = 回目录（同 Esc / 关窗）


static func frame_rows(t: TestCase, root: Window) -> void:
	t.begin("MOD-29 · 行与组读 MOD-18（中、英）：未配置同原版；单关只拿那一项；两项都关角色组原四项；坏值只停那一项；覆盖开不补")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		var d := _open(t, root, "rows_" + lang, {}, {}, Callable(), lang)
		var w: P07PantheonGroupsWindow = d["w"]
		if w == null:
			Groups._done(d)
			continue
		var orig := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
		t.eq([w.ids(), w.group_ids()], [orig.ids(), orig.group_ids()], "%s：未配置：行与组同原入口" % lang)
		orig.free()
		w.free()
		for c in [[{K.GUARD_KEY: false}, {}, [HONOR]], [{K.HONOR_KEY: false}, {}, [GUARD]], [{K.GUARD_KEY: false, K.HONOR_KEY: false}, {}, []],
				[{K.GUARD_KEY: "on"}, {}, [HONOR]], [{}, {K.HONOR_KEY: false}, [GUARD]], [{K.GUARD_KEY: false}, {K.GUARD_KEY: true}, [HONOR]]]:
			var w2 := P07PantheonGroupsWindow.open_groups(d["p"], d["flow"], c[0], c[1])
			w2.set_group(P07PantheonGroups.ROLES)
			var want: Array[StringName] = ROLES4.duplicate()
			want.append_array(c[2])
			t.eq(w2.shown(), want, "%s：配置 %s 覆盖 %s → 角色组" % [lang, str(c[0]), str(c[1])])
			w2.free()
		Groups._done(d)
	UiText.lang = keep


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("MOD-29 · 马库斯两项经 MOD-18 路由开窗：按一次开一扇，重复按不开第二扇；同组连续两轮，回来焦点、滚动、组都在；关整组目录路由收回")
	var calls: Array = []
	var d := _open(t, root, "route", {}, {}, _counter(calls))
	var w: P07PantheonGroupsWindow = d["w"]
	if w == null:
		Groups._done(d)
		return
	w.set_group(P07PantheonGroups.ROLES)
	for n in 2:
		w.scroll().scroll_vertical = 40
		var kept := w.scroll().scroll_vertical
		w.try_key(GUARD).pressed.emit()
		var pw := w.practice
		w.try_key(GUARD).pressed.emit()
		t.eq([w.practice, w.host18.open_id, w.visible], [pw, GUARD, false], "第 %d 轮：开出一扇，目录让开" % (n + 1))
		_shut(w)
		t.eq([w.visible, w.practice, w.host18.open_id, w.group, w.scroll().scroll_vertical], [true, null, &"", P07PantheonGroups.ROLES, kept],
			"第 %d 轮：回目录，路由收回，组与滚动原样" % (n + 1))
		t.check(w.try_key(GUARD).has_focus(), "第 %d 轮：焦点回协防那一行" % (n + 1))
	t.eq([calls, w.host18.opens.get(GUARD, 0)], [[GUARD, GUARD], 2], "打开服务只按 ID 调了两次")
	w.try_key(HONOR).pressed.emit()
	t.eq(w.host18.open_id, HONOR, "军功牌开着")
	w.close_window()
	t.eq(w.host18.open_id, &"", "关整组目录：路由一起收回")
	Groups._done(d)


static func frame_off_and_back(t: TestCase, root: Window) -> void:
	t.begin("MOD-29 · 演练中关掉协防：退出正常，那一行拿掉、焦点给军功牌；重新打开：回目录时协防按原位置补回，不自动开演练窗；其他项照常")
	var calls: Array = []
	var dev := {}
	var d := _open(t, root, "back", {}, dev, _counter(calls))
	var w: P07PantheonGroupsWindow = d["w"]
	if w == null:
		Groups._done(d)
		return
	var full := w.ids()
	w.set_group(P07PantheonGroups.ROLES)
	w.open_practice(GUARD)
	w.practice_dev[K.GUARD_KEY] = false
	_shut(w)
	t.eq([w.ids().has(GUARD), w.group, w.practice], [false, P07PantheonGroups.ROLES, null], "关了：协防那一行拿掉，留在角色组")
	t.check(w.try_key(HONOR).has_focus(), "焦点给同组最近的军功牌（往后）")
	w.practice_dev.erase(K.GUARD_KEY)
	w.scroll().scroll_vertical = 30
	var kept := w.scroll().scroll_vertical
	w.open_practice(HONOR)
	_shut(w)
	t.eq([w.ids(), w.practice, calls.size()], [full, null, 2], "重新打开：协防按原顺序补回，没有自动开演练窗")
	var six: Array[StringName] = ROLES4.duplicate()
	six.append_array([GUARD, HONOR])
	t.eq([w.shown(), w.scroll().scroll_vertical], [six, kept], "补回的行在角色组可见，滚动原样")
	t.check(w.try_key(HONOR).has_focus(), "焦点仍回军功牌")
	t.not_null(w.row(GUARD).find_child("Choice", true, false), "补回的行同样写「要选：……」")
	w.try_key(GUARD).pressed.emit()
	t.eq([w.practice_id, calls.back()], [GUARD, GUARD], "补回的协防能按、能开")
	_shut(w)
	w.practice_dev[K.GUARD_KEY] = false
	w.practice_dev[K.HONOR_KEY] = false
	w.open_practice(&"star")
	_shut(w)
	t.eq([w.shown(), w.group_ids()], [ROLES4, [P07PantheonGroups.GODS, P07PantheonGroups.ROLES] as Array[StringName]], "两项都关：角色组原四项，组键不变")
	t.check(w.try_key(&"star").has_focus(), "别的项照常回焦")
	Groups._done(d)


static func frame_group_back(t: TestCase, root: Window) -> void:
	t.begin("MOD-29 · 组键随资格同步：只剩马库斯两项的组关掉后拿掉组键；重新可用后组键按原顺序补回")
	var calls: Array = []
	var d := _open(t, root, "group", {}, {}, _counter(calls))
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null:
		Groups._done(d)
		return
	var chars := flow.characters.duplicate()
	var keep_on := flow.settings.earth_trial
	w.open_practice(GUARD)
	flow.settings.earth_trial = false
	_shut(w)
	t.eq([w.ids(), w.group_ids()], [[] as Array[StringName], [] as Array[StringName]], "候选关了：没有行、没有组键")
	t.check(w.back_key.has_focus(), "焦点在【返回】")
	flow.settings.earth_trial = keep_on
	flow.characters = chars
	w._prune()
	t.eq([w.group_ids(), w.ids()], [[P07PantheonGroups.GODS, P07PantheonGroups.ROLES] as Array[StringName], Groups.ALL], "重新打开后同步：组键与行按原顺序补回")
	t.eq(w.practice, null, "不自动开演练窗")
	Groups._done(d)


static func frame_entry_fail(t: TestCase, root: Window) -> void:
	t.begin("MOD-29 · 单入口失效：军功牌的打开服务给不出窗 → 不开、目录回来、焦点留在那一行；协防照常；不注入服务时走原马库斯开窗入口")
	var calls: Array = []
	var d := _open(t, root, "fail", {}, {}, _counter(calls, [HONOR]))
	var w: P07PantheonGroupsWindow = d["w"]
	if w == null:
		Groups._done(d)
		return
	w.set_group(P07PantheonGroups.ROLES)
	t.eq(w.open_practice(HONOR), null, "军功牌：开不了")
	t.eq([w.visible, w.practice, w.host18.open_id, (w.host18.events.back() as Array)[2]], [true, null, &"", "mod18:no_window"], "目录回来，路由没占着")
	w.try_key(HONOR).grab_focus()
	t.check(w.try_key(HONOR).has_focus(), "焦点可留在军功牌")
	t.not_null(w.open_practice(GUARD), "协防照常开")
	_shut(w)
	Groups._done(d)
	var d2 := _open(t, root, "real")
	var w2: P07PantheonGroupsWindow = d2["w"]
	var pw := w2.open_practice(GUARD) if w2 != null else null
	t.eq(Groups._window_name(pw), "P07MarcusGuardWindow", "没注入：原协防演练窗")
	if w2 != null:
		_shut(w2)
		t.eq([w2.visible, w2.host18.open_id], [true, &""], "关掉回目录，路由收回")
	Groups._done(d2)
