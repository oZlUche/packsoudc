## QA-Faithless-Scout（修复线，裁定 2026-12-16）：探头的文字照裁定定稿（标题、「预计首次掉血」、「未知」）；随机挑选之后的行写
## 「未知」，先出手那行两边各写各的；倒下那行只在确定时写。演练窗里的签：选中用浅字、能拿键盘焦点并画框，
## 重建两栏后焦点留在同一个签上；未选、不可用的字色不动，别处的石片签照旧不拿焦点。
extends RefCounted

const W := preload("res://ui/game/p07_faithless_scout_window.gd")
const S := preload("res://core/run/faith/p07_faithless_scout.gd")
const TOOL := preload("res://tools/p07/p07_faithless_scout.gd")
const T := preload("res://tests/run/test_p07_faithless_scout.gd")
const T1 := preload("res://tests/ui/test_p07_faithless_choice.gd")
const Q := preload("res://tests/run/test_qa_faithless_scout.gd")


static func _take(w: P07FaithlessScoutWindow, cid: String) -> void:
	(w.card_keys[cid] as Button).pressed.emit()
	w.take_key.pressed.emit()


## The window at 12 with Peek taken, the marksman chosen
static func _ready_window(root: Window, src: RunState) -> P07FaithlessScoutWindow:
	var w := W.open_scout(root, src)
	if w == null:
		return null
	w.advance_key.pressed.emit()
	_take(w, S.HIDE)
	w.advance_key.pressed.emit()
	_take(w, S.SCOUT)
	return w


static func frame_peek_texts(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout · 探头文字（中、英）：标题与「预计首次掉血」照裁定；随机挑选之后的行写「未知 / Unknown」，你先出手照写、对手那边写未知；倒下那行不确定就不写；缺配置三行都写未知")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	T1._mute(root, true)
	var want := {"zh": ["按当前摆法估算开场 4 秒（不计随机效果）", "预计首次掉血：", "未知"],
		"en": ["Opening 4 seconds with this layout (random effects excluded)", "Estimated time to first Health loss: ", "Unknown"]}
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w := _ready_window(root, src)
		if w == null:
			t.check(false, "%s：开窗" % lang)
			continue
		var mark := TOOL.node_of(w.plan.run, "marksman")
		(w.target_keys[mark] as Button).pressed.emit()
		w.scout_key.pressed.emit()
		var real := w.peek_lines()
		t.check(real.has((want[lang] as Array)[0]) and real.any(func(l: String) -> bool: return l.begins_with((want[lang] as Array)[1] + "2.0")),
			"%s：神射手样例：标题「%s」，「%s2.0 …」（%s）" % [lang, want[lang][0], want[lang][1], " / ".join(real)])
		t.eq(W.stx("s_unknown"), (want[lang] as Array)[2], "%s：未知写「%s」" % [lang, want[lang][2]])
		var n := 4
		w.shown = {"try": Q._rows_try([0.9, 3], [1.5, 8], null, [1.5, 9], [1.2, 6], [3.0, 12])}
		var lines := w.peek_lines()
		var unk := W.stx("s_unknown")
		t.eq(lines.slice(0, 4), [W.stx("s_head") % n, W.stx("s_first_me") % ["", "0.9", unk], W.stx("s_short_none") % unk, W.stx("s_loss_none") % unk],
			"%s：1.2 秒随机挑选：你 0.9 秒先出手照写，对手、缺耐、掉血写未知" % lang)
		t.check(not lines.has(W.stx("s_ended") % "3.0") and lines.size() == 5, "%s：倒下在挑选之后：那行不写" % lang)
		w.shown = {"try": Q._rows_try([0.9, 3], [1.0, 5], null, [1.0, 6], null, [3.0, 12])}
		lines = w.peek_lines()
		t.eq([lines[1], lines[4]], [W.stx("s_first_me") % ["", "0.9", W.stx("s_at") % "1.0"], W.stx("s_ended") % "3.0"], "%s：没有挑选：对手 1.0 秒，3.0 秒倒下照写" % lang)
		w.shown = {"try": Q._rows_try([0.9, 3], [1.0, 5], null, [1.0, 6], null, null, 1)}
		lines = w.peek_lines()
		t.eq(lines.slice(1, 4), [W.stx("s_first_none") % unk, W.stx("s_short_none") % unk, W.stx("s_loss_none") % unk], "%s：对手有东西没摆上：三行都写未知" % lang)
		T1._close(w)
	T1._mute(root, false)
	UiText.lang = keep_lang
	src.dispose()


static func frame_chip_state(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout · 演练窗的签：选中用浅字（未选、悬停、不可用字色不动）；能拿键盘焦点、拿着画金框；点了之后两栏重建，焦点还在同一个签上；别处新做的石片签照旧不拿焦点")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	T1._mute(root, true)
	var plain := StoneChip.make("x", func() -> void: pass) as StoneChip
	t.eq([plain.focus_mode, plain.has_focus_ring(), plain._colors["on"]], [Control.FOCUS_NONE, false, Color("2e2219")], "别处的石片签：不拿焦点、选中仍是深字（不改全局）")
	plain.free()
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w := _ready_window(root, src)
		if w == null:
			t.check(false, "%s：开窗" % lang)
			continue
		var mark := TOOL.node_of(w.plan.run, "marksman")
		var chips := w.chips()
		t.check(chips.size() >= 2 and chips.values().all(func(b) -> bool: return (b as StoneChip).has_focus_ring() and (b as Control).focus_mode == Control.FOCUS_ALL),
			"%s：窗里的签（%d 个）都能拿焦点" % [lang, chips.size()])
		var key := w.target_keys[mark] as StoneChip
		key.grab_focus()
		t.check(key.has_focus(), "%s：键盘焦点落到神射手上" % lang)
		key.button_pressed = true
		key.pressed.emit()
		var now := w.target_keys[mark] as StoneChip
		t.check(now != key and now.button_pressed and now.has_focus(), "%s：选了神射手：两栏重建，新签选中、焦点还在它上面" % lang)
		t.eq([now._state(), now._colors["on"], now._colors["normal"], now._colors["hover"], now._colors["disabled"]],
			["on", P07FaithlessChoiceWindow.INK, Color("2e2219"), Color("16110d"), Color("8d8a84")], "%s：选中浅字，未选、悬停、不可用照旧" % lang)
		var other := -1
		for id in w.target_keys:
			if int(id) != mark:
				other = int(id)
		if other >= 0:
			t.check(not (w.target_keys[other] as StoneChip).button_pressed and (w.target_keys[other] as StoneChip)._state() != "on", "%s：没选的战点不是选中态" % lang)
		w.drop_key.pressed.emit()
		t.check(not (w.target_keys[mark] as StoneChip).button_pressed, "%s：取消：神射手回到没选" % lang)
		T1._close(w)
	T1._mute(root, false)
	UiText.lang = keep_lang
	src.dispose()
