## P07-T07 从万神院连续试大地与狩猎 · 界面（程序驱动，中英文，Godot 4.7.1）：
## A1：真实目录底下「想试什么？」开出目标选单（大地双盾、狩猎两项）；选中只展开，「去试试」才开免费副本；
## 大地从选单进写「大地 · 双盾试摆」「返回目标选单」，自由试摆与原「试一试」都在；狩猎开 T01 试题，返回 / Esc 回选单，
## 标题栏关闭结束整组；两项的结果与直接打开的原演练逐项一样（不另写判题）；重复「去试试」不重开。
## A2：目录中段开选单 → 大地移盾、Esc 回原行 → 狩猎换标记对照、返回 → 选单返回 → 目录原组、原滚动、焦点回「想试什么？」；
## 再进不沿用答案；迟到的旧回调、快速双击、资格失效、两项全空、关候选；关整组目录时选单与试摆一起关；
## 全程账号、存档文件、设置、物品编号、随机流不动。
extends RefCounted

const Groups := preload("res://tests/ui/test_p07_pantheon_groups_flow.gd")
const Play := preload("res://tests/ui/test_p07_pantheon_play_flow.gd")
const Picker := preload("res://tests/ui/test_p07_trial_picker.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_pantheon_trials"
const EARTH := "earth.share_guard"
const HUNT := "hunt.split_marks"
## P07-T17：六项（大地、狩猎 + 日神、蛮神、自然、技巧）
const SIX: Array[String] = ["earth.share_guard", "hunt.split_marks", "sun.carry", "brute.delay", "nature.graft", "skill.yield"]


## 正式状态的指纹（比较用 ==，不把整份账号打进断言）
static func _meta(flow: GameFlow) -> String:
	return "%s|%s|%d" % [JSON.stringify(flow.meta.to_dict()).sha256_text(), Play._file(flow.meta_path).sha256_text(), ItemInstance._next_uid]


## 选单走了（返回 / 整组结束）：把排着的删除做完（帧测试不跑帧），目录的回收才会到
static func _gone(p: Window) -> void:
	if p != null and is_instance_valid(p):
		p.free()


static func _texts(node: Node) -> String:
	var out := ""
	for c in node.find_children("*", "Label", true, false):
		out += (c as Label).text + "\n"
	return out


## 大地试摆窗里那一格返回键（从选单来时写「返回目标选单」）
static func _earth_back(w: P07EarthDemoWindow) -> Button:
	for c in w.controls.get_children():
		if c is Button and (c as Button).text == P07PantheonTrials.tx("back_picker"):
			return c
	return null


## 在大地试摆里把 A 盾挪一格（同 T06 测试的拖放）
static func _move_earth(w: P07EarthDemoWindow) -> void:
	var a := P07EarthDemo.guard_uid(w.current())
	w._begin(a, Vector2i.ZERO, [] as Array[int])
	var cell := w.grid.global_position + (Vector2(1, 2) + Vector2(0.5, 0.5)) * w.grid.cell_px
	w._hover(cell)
	w._drop(cell)


static func _esc_action(target: Object) -> void:
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	target.call("_input", ev)


static func _esc_key(target: Object, method: String) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	target.call(method, ev)


static func frame_a1(t: TestCase, root: Window) -> void:
	t.begin("P07-T07 A1 · 真实目录进双盾、再试狩猎（中、英）：「想试什么？」开选单；选中只展开；去试试才开；大地写来源与「返回目标选单」；狩猎返回 / Esc 回选单；结果与原演练一样；重复去试试不重开")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		var d := Groups._open(t, root, PREFIX + "_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		if w == null:
			Groups._done(d)
			continue
		var before := _meta(flow)
		Picker._mute(root, true)     # 按键声取全局随机：核随机流时先静音
		seed(20261223)
		var rand0 := randi()
		seed(20261223)
		var key := w.trials_key
		t.check(key != null and key.text == P07PantheonTrials.tx("key") and key.get_parent() == w.back_key.get_parent() and key.get_index() == w.back_key.get_index() - 1, "%s：底下【返回】旁边多一个「想试什么？」" % lang)
		t.eq(w.ids(), Groups.ALL, "%s：原目录的行原样都在" % lang)
		key.pressed.emit()
		var p := w.practice as P07TrialPickerWindow
		t.check(p != null and not w.visible and w.practice_id == P07PantheonGroupsWindow.TRIALS, "%s：开出目标选单，目录让开" % lang)
		if p == null:
			Groups._done(d)
			continue
		t.eq([p.listed, p.selected, p.child], [SIX, "", null], "%s：六项：大地双盾、狩猎与 P07-T17 四项；没选中，没开窗" % lang)
		t.eq((p.row_keys[HUNT] as Button).text, P07PantheonTrials.tx("hunt_title"), "%s：狩猎题「一战里让护甲和恢复都下降」" % lang)
		(p.row_keys[HUNT] as Button).pressed.emit()
		var more := _texts(p.row_more[HUNT] as Control)
		t.check(p.selected == HUNT and p.child == null and more.contains(P07PantheonTrials.tx("hunt_t1")) and more.contains(P07PantheonTrials.tx("hunt_about")), "%s：选中只展开已知条件与说明，不开窗" % lang)
		# 大地：去试试 → 双盾试摆（从选单来）
		(p.go_keys[EARTH] as Button).pressed.emit()
		var e := p.child as P07EarthDemoWindow
		t.check(e != null and e.free_only and e.came_from == P07EarthDemoWindow.FROM_PICKER and not p.visible, "%s：去试试才开免费双盾，选单让开" % lang)
		if e == null:
			p.close_back()
			Groups._done(d)
			continue
		t.eq(e.title, P07PantheonTrials.tx("earth_tag"), "%s：标题「大地 · 双盾试摆」" % lang)
		t.not_null(_earth_back(e), "%s：返回键写「返回目标选单」" % lang)
		t.check(e.goal_key.visible and P07EarthDemo.at_start(e.current()) and not e.goal_open, "%s：自由试摆与原「试一试」都在，从开头摆法开始" % lang)
		t.check(p.go_to(EARTH) == e, "%s：再按一次去试试：还是这一份" % lang)
		e.exclusive = false     # 同屏只能有一扇独占窗：对照窗开着时先让出
		var direct := P07EarthDemoWindow.open(root, flow.items, "t07_direct", true)
		_move_earth(e)
		_move_earth(direct)
		t.eq(e.describe(e.current().board), direct.describe(direct.current().board), "%s：大地：同一步挪盾，说明与直接打开的原试摆一字不差" % lang)
		direct._close()
		if is_instance_valid(direct):
			direct.free()
		e.exclusive = true
		_esc_key(e, "_handle")
		t.check(p.visible and p.child == null and p.selected == EARTH and e.core.is_closed(), "%s：大地 Esc：回选单原行，那份试摆已释放" % lang)
		# 狩猎：去试试 → 一战削弱两项
		(p.go_keys[HUNT] as Button).pressed.emit()
		var h := p.child as P07TrialHuntWindow
		t.check(h != null and not p.visible and h.on_exit.is_valid() and not h.on_close.is_valid(), "%s：开出狩猎试题，只挂一条退出回调" % lang)
		if h == null:
			p.close_back()
			Groups._done(d)
			continue
		t.eq(h.choice(), {"sample": P07TrialHunt.S_FULL, "primary": P07HuntSplit.recommended(P07TrialHunt.facts(P07TrialHunt.S_FULL)), "secondary": &"", "length": P07TrialHunt.L_LONG}, "%s：从样本开头开（主目标按原推荐、没有第二目标）" % lang)
		var second: StringName = h.targets().filter(func(m: StringName) -> bool: return m != h.primary)[0]
		h.pick_secondary(second)
		var got := h.fight()
		h.exclusive = false
		var alone := P07TrialHuntWindow.open(root)
		alone.pick_secondary(second)
		var want := alone.fight()
		alone.close_window()
		alone.free()
		h.exclusive = true
		t.eq(got, want, "%s：狩猎：同一选择打一场，结果与直接打开的原试题逐项一样" % lang)
		t.eq(got, P07TrialHunt.attempt(P07TrialHunt.S_FULL, h.primary, second, P07TrialHunt.L_LONG), "%s：就是原计算的结果（不另写判题）" % lang)
		h.back_key.pressed.emit()
		t.check(p.visible and p.child == null and p.selected == HUNT and h.is_closed(), "%s：狩猎返回：回选单原行" % lang)
		(p.go_keys[HUNT] as Button).pressed.emit()
		var h2 := p.child as P07TrialHuntWindow
		t.check(h2 != null and h2 != h and h2.secondary == &"" and h2.result.is_empty(), "%s：再进是新的一份，不沿用上次的选择和结果" % lang)
		if h2 != null:
			_esc_action(h2)
			t.check(p.visible and p.child == null and h2.is_closed(), "%s：狩猎 Esc = 返回，回选单" % lang)
		p.close_back()
		_gone(p)
		t.check(w.visible and w.practice == null and w.trials_key.has_focus(), "%s：选单返回：目录回来，焦点回「想试什么？」" % lang)
		t.check(_meta(flow) == before and randi() == rand0, "%s：账号、存档文件、物品编号、随机流都没动" % lang)
		Picker._mute(root, false)
		Groups._done(d)
	UiText.lang = keep_lang


static func frame_close_all(t: TestCase, root: Window) -> void:
	t.begin("P07-T07 A1 · 标题栏关闭结束整组：狩猎 / 大地的标题栏关闭都不重开选单，回到目录；关整组目录时选单与试摆一起关")
	var d := Groups._open(t, root, PREFIX + "_all")
	var w: P07PantheonGroupsWindow = d["w"]
	if w == null:
		Groups._done(d)
		return
	for id in [HUNT, EARTH]:
		var p := w.open_trials() as P07TrialPickerWindow
		var c := p.go_to(id) if p != null else null
		t.not_null(c, "%s：开出试摆" % id)
		if c == null:
			continue
		c.close_requested.emit()     # 试摆自己的标题栏关闭
		t.check(p.is_queued_for_deletion() and not p.visible, "%s：标题栏关闭：选单跟着结束，不重开" % id)
		_gone(p)
		if is_instance_valid(c):
			c.free()
		t.check(w.visible and w.practice == null and w.trials_key.has_focus(), "%s：回到目录，焦点回「想试什么？」" % id)
	var p2 := w.open_trials() as P07TrialPickerWindow
	var h := p2.go_to(HUNT) as P07TrialHuntWindow if p2 != null else null
	w.close_window()
	t.check(p2 != null and (not is_instance_valid(p2) or p2.is_queued_for_deletion()), "关整组目录：选单一起关")
	t.check(h != null and (not is_instance_valid(h) or h.is_queued_for_deletion()), "开着的狩猎试题也一起关")
	for x in [h, p2]:
		if x != null and is_instance_valid(x):
			x.free()
	t.eq([w.practice, w.visible], [null, false], "过期回调不把目录重开")
	w.free()
	d["w"] = null
	Groups._done(d)


## 读档后重开：同一份存档另起一局游戏（[param prefix] 下的账号、设置都还在）
static func _reopen(t: TestCase, root: Window, prefix: String) -> Dictionary:
	var g := Groups.Formal.game(root, prefix, true)
	var flow: GameFlow = g.flow
	flow.settings.p07_faith_runs = true
	var p := Play._panel(flow, root, PantheonPanelScript.VIEW)
	var w := p.open_play() as P07PantheonGroupsWindow
	t.not_null(w, "读档后开出分组目录")
	return {"g": g, "flow": flow, "p": p, "w": w}


## [param host] 底下某类窗的个数（双击不多开）
static func _count(host: Node, cls: String) -> int:
	return host.find_children("*", "Window", true, false).filter(func(n: Node) -> bool: return Groups._window_name(n as Window) == cls).size()


static func frame_a2_back(t: TestCase, root: Window) -> void:
	t.begin("P07-T07 A2 · 回到刚才的位置（中、英，信号驱动）：目录中段开选单 → 大地移盾、Esc 回原行 → 狩猎换标记对照、返回 → 选单返回 → 目录原组、原滚动、焦点回「想试什么？」；万神院页的选神与页签不动；再进不沿用答案")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		var d := Groups._open(t, root, PREFIX + "_a2_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		var panel: Control = d["p"]
		if w == null or w.trials_key == null:
			Groups._done(d)
			continue
		Picker._mute(root, true)
		var page0 := [panel.get("selected"), panel.get("mode"), panel.visible]
		w.set_group(P07PantheonGroups.ROLES)     # 中段：在角色组、往下滚了一截
		w.scroll().scroll_vertical = 40
		var kept := w.scroll().scroll_vertical
		var before := _meta(flow)
		w.trials_key.pressed.emit()
		var p := w.practice as P07TrialPickerWindow
		if p == null:
			t.check(false, "%s：开出目标选单" % lang)
			Groups._done(d)
			continue
		(p.row_keys[EARTH] as Button).pressed.emit()
		(p.go_keys[EARTH] as Button).pressed.emit()
		var e := p.child as P07EarthDemoWindow
		if e != null:
			_move_earth(e)
			t.check(not P07EarthDemo.at_start(e.current()), "%s：大地：A 盾挪了一格" % lang)
			_esc_key(e, "_handle")
		p.settle()
		t.check(p.visible and p.child == null and p.selected == EARTH and (p.go_keys[EARTH] as Button).has_focus(), "%s：大地 Esc：回选单原行，焦点在它的「去试试」" % lang)
		(p.row_keys[HUNT] as Button).pressed.emit()
		(p.go_keys[HUNT] as Button).pressed.emit()
		var h := p.child as P07TrialHuntWindow
		if h != null:
			var second: StringName = h.targets().filter(func(m: StringName) -> bool: return m != h.primary)[0]
			h.pick_secondary(second)     # 换标记：第二档改拆另一项
			var got := h.fight()
			t.eq(got, P07TrialHunt.attempt(P07TrialHunt.S_FULL, h.primary, second, P07TrialHunt.L_LONG), "%s：狩猎：换标记打一场，与原计算对照一致" % lang)
			h.back_key.pressed.emit()
		p.settle()
		t.check(p.visible and p.child == null and p.selected == HUNT and (p.go_keys[HUNT] as Button).has_focus(), "%s：狩猎返回：回选单原行，焦点在它的「去试试」" % lang)
		p.back_key.pressed.emit()
		_gone(p)
		t.eq([w.visible, w.practice, w.group, w.scroll().scroll_vertical], [true, null, P07PantheonGroups.ROLES, kept], "%s：选单返回：目录原组（角色）、原滚动" % lang)
		t.check(w.trials_key.has_focus(), "%s：焦点回「想试什么？」" % lang)
		t.eq([panel.get("selected"), panel.get("mode"), panel.visible], page0, "%s：万神院页的选神（草稿）与页签不动，没退出万神院页" % lang)
		w.trials_key.pressed.emit()
		var p2 := w.practice as P07TrialPickerWindow
		t.check(p2 != null and p2 != p and p2.selected == "" and p2.child == null, "%s：再进：新选单，没有上次选中的行" % lang)
		if p2 != null:
			var e2 := p2.go_to(EARTH) as P07EarthDemoWindow
			t.check(e2 != null and P07EarthDemo.at_start(e2.current()), "%s：再进大地：从开头摆法开始，不沿用上次挪的盾" % lang)
			if e2 != null:
				_esc_key(e2, "_handle")
			var h2 := p2.go_to(HUNT) as P07TrialHuntWindow
			t.check(h2 != null and h2.secondary == &"" and h2.result.is_empty(), "%s：再进狩猎：没有上次的第二目标与结果" % lang)
			if h2 != null:
				_esc_action(h2)
			_esc_key(p2, "_handle")     # 选单自己的 Esc = 返回
			_gone(p2)
		t.check(w.visible and w.trials_key.has_focus() and w.group == P07PantheonGroups.ROLES, "%s：选单 Esc 与返回同义：回目录原组，焦点回入口" % lang)
		t.check(_meta(flow) == before, "%s：账号、存档文件、物品编号都没动" % lang)
		Picker._mute(root, false)
		Groups._done(d)
	UiText.lang = keep_lang


static func frame_a2_edges(t: TestCase, root: Window) -> void:
	t.begin("P07-T07 A2 · 边界（信号驱动）：迟到的旧回调、快速双击、资格失效（取同组相邻项）、两项全空、候选关、初次全空不给入口、读档重取资格不恢复旧窗")
	var d := Groups._open(t, root, PREFIX + "_edge")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null or w.trials_key == null:
		Groups._done(d)
		return
	Picker._mute(root, true)
	for g in [&"sun", &"brute", &"nature", &"skill"]:
		flow.faith_defs.erase(g)     # P07-T17 构造：这一组边界只看 T07 的两项（六项的缺项与回退另在 test_p07_pantheon_trials_six）
	var host := w.get_parent()
	# 快速双击
	w.trials_key.pressed.emit()
	var p := w.practice as P07TrialPickerWindow
	w.trials_key.pressed.emit()
	t.check(p != null and w.practice == p and w.open_trials() == null and _count(host, "P07TrialPickerWindow") == 1, "「想试什么？」连按：只开一张选单")
	if p == null:
		Groups._done(d)
		return
	(p.go_keys[HUNT] as Button).pressed.emit()
	var h := p.child as P07TrialHuntWindow
	(p.go_keys[HUNT] as Button).pressed.emit()
	t.check(h != null and p.child == h and _count(host, "P07TrialHuntWindow") == 1, "「去试试」连按：只开一份狩猎试题")
	# 迟到的旧回调
	var old_exit: Callable = h.on_exit
	_esc_action(h)
	var e := p.go_to(EARTH) as P07EarthDemoWindow
	var old_end: Callable = e.on_end
	var old_all: Callable = e.on_close_all
	old_exit.call(P07TrialHuntWindow.EXIT_ALL)
	t.check(p.child == e and not p.visible and not p.is_queued_for_deletion() and w.practice == p, "狩猎的旧退出回调晚到（结束整组）：选单、大地都不动")
	_esc_key(e, "_handle")
	(p.go_keys[HUNT] as Button).pressed.emit()
	var h2 := p.child as P07TrialHuntWindow
	old_end.call()
	old_all.call()
	t.check(p.child == h2 and h2 != null and not h2.is_closed() and not p.is_queued_for_deletion(), "大地的旧返回 / 旧结束回调晚到：新开的狩猎不被关、选单不重开")
	# 资格失效：狩猎开着时狩猎没了 → 回来停在相邻的大地
	var defs := flow.faith_defs.duplicate()
	flow.faith_defs.erase(&"hunt")
	h2.back_key.pressed.emit()
	t.eq([p.listed, p.selected, p.child], [[EARTH], EARTH, null], "狩猎回来时已不能开：拿掉那一行，停在相邻的大地")
	t.eq(p.snapshot()["note"], P07TrialPickerWindow.tx("moved") % P07PantheonTrials.tx("hunt_title"), "说明那一项打不开了，已停在相邻的一项")
	flow.faith_defs = defs.duplicate()
	var items := flow.items
	(p.go_keys[EARTH] as Button).pressed.emit()
	e = p.child as P07EarthDemoWindow
	flow.items = null     # 构造：大地开着时双盾内容没了
	if e != null:
		_esc_key(e, "_handle")
	t.eq([p.listed, p.selected], [[HUNT], HUNT], "大地回来时已不能开：停在后一项狩猎（先往后）")
	# 两项全空
	(p.go_keys[HUNT] as Button).pressed.emit()
	h = p.child as P07TrialHuntWindow
	flow.faith_defs.erase(&"hunt")
	if h != null:
		h.back_key.pressed.emit()
	p.settle()
	t.eq([p.listed, p.selected, p.scroll.visible, p._empty.visible], [[] as Array[String], "", false, true], "两项全空：没有行，只有说明")
	t.check(p.back_key.visible and p.back_key.has_focus(), "只留【返回】，焦点在它上面")
	p.back_key.pressed.emit()
	_gone(p)
	t.check(w.visible and w.trials_key.visible and w.trials_key.has_focus(), "回目录：「想试什么？」还在（选单里会写明没有能开的）")
	w.trials_key.pressed.emit()
	p = w.practice as P07TrialPickerWindow
	t.check(p != null and p.listed.is_empty() and p._empty.visible and p.back_key.has_focus(), "再开：空选单只留返回和说明")
	if p != null:
		p.close_back()
		_gone(p)
	w.free()
	d["w"] = null
	var none := (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	t.check(none != null and none.trials_key == null and none.find_child(P07PantheonTrials.KEY_NAME, true, false) == null, "初次两项全空：目录不给「想试什么？」")
	if none != null:
		none.free()
	flow.items = items
	flow.faith_defs = defs
	# 候选关：试摆开着时关掉 → 回来选单全空；再回目录只剩【返回】
	w = (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	d["w"] = w
	p = w.open_trials() as P07TrialPickerWindow
	e = p.go_to(EARTH) as P07EarthDemoWindow if p != null else null
	flow.settings.p07_faith_runs = false
	if e != null:
		_esc_key(e, "_handle")
	t.check(p != null and p.listed.is_empty() and p._empty.visible, "候选关了：选单回来时两项都拿掉，只留说明与返回")
	if p != null:
		p.close_back()
		_gone(p)
	t.check(w.ids().is_empty() and not w.trials_key.visible and w.back_key.has_focus(), "回目录：候选关了，没有行，「想试什么？」也不给，只剩【返回】")
	flow.settings.p07_faith_runs = true
	w.free()
	w = (d["p"] as Node).open_play() as P07PantheonGroupsWindow
	d["w"] = w
	# 读档：开着选单与狩猎时离开，同一份存档另起；资格重读，不恢复旧窗
	p = w.open_trials() as P07TrialPickerWindow
	t.check(p != null and p.go_to(HUNT) != null, "读档前：选单与狩猎开着")
	flow.faith_defs.erase(&"hunt")     # 构造：旧局里狩猎没了（不写存档）
	var prefix := PREFIX + "_edge"
	w.free()
	d["w"] = null
	Groups._done(d)
	var d2 := _reopen(t, root, prefix)
	var w2: P07PantheonGroupsWindow = d2["w"]
	t.check(w2 != null and w2.practice == null and w2.visible and w2.trials_key != null and w2.trials_key.visible, "读档后：目录照常开，「想试什么？」按新档资格给")
	t.eq(_count(root, "P07TrialPickerWindow") + _count(root, "P07TrialHuntWindow"), 0, "旧选单、旧试摆不跨档恢复")
	if w2 != null:
		w2.trials_key.pressed.emit()
		var p3 := w2.practice as P07TrialPickerWindow
		t.check(p3 != null and p3.listed == SIX and p3.selected == "" and p3.child == null, "重新取资格：两项都在，没选中、没开窗")
		if p3 != null:
			p3.close_back()
			_gone(p3)
	Picker._mute(root, false)
	Groups._done(d2)
