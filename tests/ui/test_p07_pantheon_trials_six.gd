## P07-T17 万神院六项试题 · 界面（程序驱动，中英文，Godot 4.7.1）：
## A1：目标选单列六行；日神、蛮神、自然、技巧四行「去试试」各开原试题窗（免费副本），正反例结果与直接打开的原窗逐项一样；
## 返回键 / Esc 回选单原行，标题栏关闭结束整组。
## A2：从非首组进入，滚到技巧实做、返回仍在技巧行，切日神；逆序做自然与蛮神；六题都能进能退；返回目录恢复原组、滚动与焦点；
## 再进不带旧状态；连按只开一份；旧回调晚到不关新窗；缺项只隐藏、刷新后按编号恢复，取相邻项；全空回说明；账号、存档、物品编号不动。
extends RefCounted

const Groups := preload("res://tests/ui/test_p07_pantheon_groups_flow.gd")
const Picker := preload("res://tests/ui/test_p07_trial_picker.gd")
const Flow := preload("res://tests/ui/test_p07_pantheon_trials_flow.gd")
const SunW := preload("res://ui/game/p07_trial_sun_window.gd")
const BruteW := preload("res://ui/game/p07_trial_brute_window.gd")
const NatureW := preload("res://ui/game/p07_trial_nature_window.gd")
const SkillW := preload("res://ui/game/p07_trial_skill_window.gd")
const SunT := preload("res://core/run/faith/p07_trial_sun.gd")
const BruteT := preload("res://core/run/faith/p07_trial_brute.gd")
const NatureT := preload("res://core/run/faith/p07_trial_nature.gd")
const PREFIX := "p07_pantheon_trials_six"
const SUN := "sun.carry"
const BRUTE := "brute.delay"
const NATURE := "nature.graft"
const SKILL := "skill.yield"
const NEW: Array[String] = [SUN, BRUTE, NATURE, SKILL]


## 每项：原窗脚本、窗类名、正例 / 反例的操作（同一串操作在选单开的副本与直接打开的原窗上各做一遍）
static func _case(id: String) -> Dictionary:
	match id:
		SUN:
			return {"script": SunW, "cls": "P07TrialSunWindow",
				"pos": [["fight", []]],
				"neg": [["reset", []], ["pick_length", [SunT.L_DAY]], ["fight", []]]}
		BRUTE:
			return {"script": BruteW, "cls": "P07TrialBruteWindow",
				"pos": [["pick_rhythm", [BruteT.R_SLOW]], ["fight", []]],
				"neg": [["reset", []], ["pick_length", [BruteT.L_EARLY]], ["fight", []]]}
		NATURE:
			return {"script": NatureW, "cls": "P07TrialNatureWindow",
				"pos": [["pick_heal", [NatureT.H_FIVE]], ["fight", []]],
				"neg": [["reset", []], ["pick_foe", [NatureT.F_IMMUNE]], ["fight", []]]}
		_:
			return {"script": SkillW, "cls": "P07TrialSkillWindow",
				"pos": [["step_stamina", [-2]], ["fight", []]],
				"neg": [["reset", []], ["step_stamina", [-4]], ["fight", []]]}


static func _run(w: Window, steps: Array) -> String:
	for s in steps:
		w.callv(String(s[0]), s[1])
	return JSON.stringify(w.get("result"))


## 直接打开原窗做同一串操作（对照用）
static func _direct(root: Window, id: String, steps: Array) -> Dictionary:
	var c := _case(id)
	var w: Window = (c["script"] as GDScript).call("open", root)
	var got := _run(w, steps)
	var met := bool((w.get("result") as Dictionary).get("met", false))
	w.free()
	return {"result": got, "met": met}


static func _esc_node(w: Window) -> P07PantheonTrialsEsc:
	return w.get_node_or_null("TrialsEsc") as P07PantheonTrialsEsc if w != null else null


## 四种退出：返回键、Esc（动作）、Esc（按键）、直接调关窗
static func _leave(w: Window, how: int) -> void:
	match how % 4:
		0:
			(w.get("back_key") as Button).pressed.emit()
		1:
			Flow._esc_action(_esc_node(w))
		2:
			Flow._esc_key(_esc_node(w), "_input")
		_:
			w.call("close_window")


static func _back_ok(p: P07TrialPickerWindow, id: String) -> bool:
	p.settle()
	return p.visible and p.child == null and p.selected == id and (p.go_keys[id] as Button).has_focus()


static func frame_a1(t: TestCase, root: Window) -> void:
	t.begin("P07-T17 A1 · 选单六行；日神、蛮神、自然、技巧各从「去试试」开原试题窗，正反例与直接打开的原窗逐项一样；返回 / Esc 回原行，标题栏关闭结束整组（中、英）")
	var keep_lang := UiText.lang
	var ref := {}     # 直接打开原窗的对照（在开目录之前做，免得抢独占窗口）
	for id in NEW:
		var c := _case(id)
		ref[id] = [_direct(root, id, c["pos"]), _direct(root, id, c["pos"] + c["neg"])]
	for lang in ["zh", "en"]:
		var d := Groups._open(t, root, PREFIX + "_a1_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		if w == null or w.trials_key == null:
			t.check(false, "%s：目录有「想试什么？」" % lang)
			Groups._done(d)
			continue
		Picker._mute(root, true)
		var before := Flow._meta(flow)
		w.trials_key.pressed.emit()
		var p := w.practice as P07TrialPickerWindow
		t.check(p != null and p.listed == Flow.SIX, "%s：选单六行，次序 大地、狩猎、日神、蛮神、自然、技巧" % lang)
		if p == null:
			Groups._done(d)
			continue
		for id in NEW:
			var key := id.split(".")[0]
			t.check((p.row_keys[id] as Button).text.contains(P07PantheonTrials.tx(key + "_title")), "%s：%s 行有标题" % [lang, id])
		for i in NEW.size():
			var id := NEW[i]
			var c := _case(id)
			(p.row_keys[id] as Button).pressed.emit()
			t.check(p.child == null and p.selected == id, "%s：%s：选中只展开，不开窗" % [lang, id])
			(p.go_keys[id] as Button).pressed.emit()
			var x := p.child
			t.check(x != null and Groups._window_name(x) == String(c["cls"]) and _esc_node(x) != null, "%s：%s：「去试试」开原试题窗（%s）" % [lang, id, c["cls"]])
			if x == null:
				continue
			var pos := _run(x, c["pos"])
			var pos_met := bool((x.get("result") as Dictionary).get("met", false))
			var neg := _run(x, c["neg"])
			var neg_met := bool((x.get("result") as Dictionary).get("met", false))
			var d_pos: Dictionary = ref[id][0]
			t.check(pos_met and pos == String(d_pos["result"]), "%s：%s：正例达标，与直接打开的原窗一样" % [lang, id])
			var d_neg: Dictionary = ref[id][1]
			t.check(not neg_met and neg == String(d_neg["result"]), "%s：%s：反例不达标，与原窗一样" % [lang, id])
			_leave(x, i)
			t.check(_back_ok(p, id), "%s：%s：第 %d 种退出回选单原行，焦点在它的「去试试」" % [lang, id, i + 1])
			Flow._gone(x)
		for id in NEW:
			var x := p.go_to(id)
			t.not_null(x, "%s：%s：再开" % [lang, id])
			if x == null:
				continue
			x.close_requested.emit()     # 原窗标题栏关闭
			t.check(p.is_queued_for_deletion() and not p.visible, "%s：%s 标题栏关闭：选单跟着结束" % [lang, id])
			Flow._gone(p)
			Flow._gone(x)
			t.check(w.visible and w.practice == null and w.trials_key.has_focus(), "%s：%s：回目录，焦点回「想试什么？」" % [lang, id])
			p = w.open_trials() as P07TrialPickerWindow
			if p == null:
				break
		if p != null:
			p.close_back()
			Flow._gone(p)
		t.check(Flow._meta(flow) == before, "%s：账号、存档文件、物品编号都没动" % lang)
		Picker._mute(root, false)
		Groups._done(d)
	UiText.lang = keep_lang


static func frame_a2_route(t: TestCase, root: Window) -> void:
	t.begin("P07-T17 A2 · 连试：非首组进入 → 滚到技巧实做、返回仍在技巧行 → 切日神 → 逆序自然、蛮神 → 大地、狩猎也能进能退 → 返回目录原组、原滚动、焦点；再进不带旧状态（中、英）")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		var d := Groups._open(t, root, PREFIX + "_a2_" + lang, lang)
		var w: P07PantheonGroupsWindow = d["w"]
		var flow: GameFlow = d["flow"]
		if w == null or w.trials_key == null:
			Groups._done(d)
			continue
		Picker._mute(root, true)
		w.set_group(P07PantheonGroups.ROLES)
		w.scroll().scroll_vertical = 40
		var kept := w.scroll().scroll_vertical
		var before := Flow._meta(flow)
		w.trials_key.pressed.emit()
		var p := w.practice as P07TrialPickerWindow
		if p == null:
			t.check(false, "%s：开出选单" % lang)
			Groups._done(d)
			continue
		Picker._lay(p)
		p.scroll.scroll_vertical = 100000     # 滚到底（技巧在最后）
		var low := p.scroll.scroll_vertical
		var order: Array[String] = [SKILL, SUN, NATURE, BRUTE]
		for i in order.size():
			var id := order[i]
			(p.row_keys[id] as Button).pressed.emit()
			(p.go_keys[id] as Button).pressed.emit()
			var x := p.child
			if x == null:
				t.check(false, "%s：%s 开窗" % [lang, id])
				continue
			var r := _run(x, _case(id)["pos"])
			t.check(r != "{}" and bool((x.get("result") as Dictionary).get("met", false)), "%s：%s：实做一场达标" % [lang, id])
			_leave(x, i)
			t.check(_back_ok(p, id), "%s：%s 返回：还在 %s 行，焦点在它的「去试试」" % [lang, id, id])
			if id == SKILL:
				t.eq(p.scroll.scroll_vertical, low, "%s：技巧返回：选单滚动停在原处" % lang)
			Flow._gone(x)
		for id in [Flow.EARTH, Flow.HUNT]:
			var x := p.go_to(id)
			t.not_null(x, "%s：%s 也能开" % [lang, id])
			if x is P07EarthDemoWindow:
				Flow._esc_key(x, "_handle")
			elif x is P07TrialHuntWindow:
				(x as P07TrialHuntWindow).back_key.pressed.emit()
			t.check(_back_ok(p, id), "%s：%s 能退回原行" % [lang, id])
			Flow._gone(x)
		p.back_key.pressed.emit()
		Flow._gone(p)
		t.eq([w.visible, w.practice, w.group, w.scroll().scroll_vertical], [true, null, P07PantheonGroups.ROLES, kept], "%s：选单返回：目录原组（角色）、原滚动" % lang)
		t.check(w.trials_key.has_focus(), "%s：焦点回「想试什么？」" % lang)
		w.trials_key.pressed.emit()
		var p2 := w.practice as P07TrialPickerWindow
		t.check(p2 != null and p2 != p and p2.selected == "" and p2.child == null, "%s：再进：新选单，没有上次选中的行" % lang)
		if p2 != null:
			for id in NEW:
				var x := p2.go_to(id)
				t.check(x != null and (x.get("result") as Dictionary).is_empty() and (x.get("history") as Array).is_empty(), "%s：再进 %s：新副本，没有上次的结果与记录" % [lang, id])
				if x != null:
					_leave(x, 0)
					Flow._gone(x)
			p2.close_back()
			Flow._gone(p2)
		t.check(Flow._meta(flow) == before, "%s：账号、存档文件、物品编号都没动" % lang)
		Picker._mute(root, false)
		Groups._done(d)
	UiText.lang = keep_lang


static func frame_a2_edges(t: TestCase, root: Window) -> void:
	t.begin("P07-T17 A2 · 边界：连按只开一份；旧回调晚到不关新窗；缺项只隐藏、取相邻项、刷新后按编号恢复；六项全空只留说明，返回目录")
	var d := Groups._open(t, root, PREFIX + "_edge")
	var w: P07PantheonGroupsWindow = d["w"]
	var flow: GameFlow = d["flow"]
	if w == null or w.trials_key == null:
		Groups._done(d)
		return
	Picker._mute(root, true)
	var host := w.get_parent()
	var p := w.open_trials() as P07TrialPickerWindow
	if p == null:
		t.check(false, "开出选单")
		Groups._done(d)
		return
	# 连按
	(p.go_keys[SUN] as Button).pressed.emit()
	var s := p.child
	(p.go_keys[SUN] as Button).pressed.emit()
	t.check(s != null and p.child == s and Flow._count(host, "P07TrialSunWindow") == 1, "日神「去试试」连按：只开一份")
	# 旧回调晚到
	var old_esc := _esc_node(s)
	var old_close: Callable = s.get("on_close")
	_leave(s, 0)
	(p.go_keys[BRUTE] as Button).pressed.emit()
	var b := p.child
	old_close.call()     # 旧窗还没删掉时它的回调晚到
	old_esc._closed()
	Flow._gone(s)
	t.check(b != null and p.child == b and is_instance_valid(b) and not b.is_queued_for_deletion() and not p.is_queued_for_deletion(),
		"日神的旧回调晚到：新开的蛮神不被关，选单不结束")
	if b != null:
		_leave(b, 1)
		Flow._gone(b)
	# 缺项：技巧开着时技巧没了 → 回来停在相邻的自然（后面没有，取前一项）
	var defs := flow.faith_defs.duplicate()
	var x := p.go_to(SKILL)
	flow.faith_defs.erase(&"skill")
	if x != null:
		_leave(x, 2)
		Flow._gone(x)
	p.settle()
	t.eq([p.listed.has(SKILL), p.selected, p.child], [false, NATURE, null], "技巧回来时已不能开：只拿掉那一行，停在前一项自然")
	t.eq(p.snapshot()["note"], P07TrialPickerWindow.tx("moved") % P07PantheonTrials.tx("skill_title"), "说明那一项打不开了")
	# 日神开着时日神没了 → 先往后：蛮神
	x = p.go_to(SUN)
	flow.faith_defs.erase(&"sun")
	if x != null:
		_leave(x, 3)
		Flow._gone(x)
	t.eq([p.listed.has(SUN), p.selected], [false, BRUTE], "日神回来时已不能开：停在后一项蛮神")
	flow.faith_defs = defs.duplicate()
	p.refresh()
	p.settle()
	t.check(p.listed == Flow.SIX and p.row_keys.has(SUN) and p.row_keys.has(SKILL) and p.selected == BRUTE, "恢复资格后刷新：日神、技巧按编号回到原位，选中不跳")
	# 全空
	x = p.go_to(NATURE)
	flow.settings.p07_faith_runs = false
	if x != null:
		_leave(x, 0)
		Flow._gone(x)
	p.settle()
	t.eq([p.listed, p.selected, p.scroll.visible, p._empty.visible], [[] as Array[String], "", false, true], "六项全空：没有行，只有说明")
	t.check(p.back_key.visible and p.back_key.has_focus(), "只留【返回】，焦点在它上面")
	p.back_key.pressed.emit()
	Flow._gone(p)
	t.check(w.visible and w.practice == null, "回目录")
	flow.settings.p07_faith_runs = true
	flow.faith_defs = defs
	Picker._mute(root, false)
	Groups._done(d)
