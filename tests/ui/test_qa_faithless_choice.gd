## QA-Faithless-Choice（P07-1T 演练窗）：按真实按键走一遍讨个价，每一按前后对照钱包、物品、偷袭余次和这一场的身份；
## 陶俑上托盘：讨个价能按、写「少付 5 金」；开了再加毛皮：足额，自动关并提示、键灰、不扣；拿回毛皮不自动开；
## 再开、付钱：只扣 1 次偷袭；成交后旧付钱键再按不动账；中英大号下付钱那一行滚进右栏可见处；已选的托盘件、牌签用浅字。
extends RefCounted

const W := preload("res://ui/game/p07_faithless_choice_window.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const TOOL := preload("res://tools/p07/p07_faithless_choice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const U := preload("res://tests/ui/test_p07_faithless_choice.gd")


static func _uid(w: P07FaithlessChoiceWindow, i: int) -> int:
	return TOOL.good_uid(w.plan.run, TOOL.GOODS[i][0])


## 这一刻的账：钱包、偷袭余次、三件货在不在包里、这一场的身份、成交和讨过价的场次
static func _books(w: P07FaithlessChoiceWindow) -> Dictionary:
	var s := w.plan
	var goods: Array = []
	for i in TOOL.GOODS.size():
		goods.append(s.run.board.get_item(_uid(w, i)) != null)
	return {"coins": s.run.wallet.balance, "ambush": s.ambush_left(), "goods": goods, "event": String(s.event.get("id", "")),
		"paid": s.record.paid.size(), "haggled": s.record.haggled.size()}


## 6 级拿谈判、12 级拿讨个价，开一场求饶（原价 30）
static func _to_ransom(w: P07FaithlessChoiceWindow) -> void:
	w.advance_key.pressed.emit()
	U._take(w, F.NEG)
	w.advance_key.pressed.emit()
	U._take(w, F.HAGGLE)
	w.event_key.pressed.emit()


static func frame_qa_haggle_keys(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 演练窗实按：陶俑上托盘能讨价、写少付 5；加毛皮足额自动关、提示、键灰、不扣；拿回不自动开；再开付钱只扣 1 次；旧付钱键不动账；已选托盘件浅字")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	U._mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w: P07FaithlessChoiceWindow = W.open(root, src)
		_to_ransom(w)
		var b := _books(w)
		t.eq([int(w.plan.event["base"]), b["goods"], b["ambush"]], [30, [true, true, true], 3], "%s：求饶开了：原价 30，三件货在包里，偷袭 3 次" % lang)
		var figure := _uid(w, 1)
		var fur := _uid(w, 2)
		(w.tray_keys[figure] as Button).pressed.emit()
		t.check(not w.haggle_key.disabled and w.report_text().contains(W.tx("e_haggle_save") % 5) and int(w.plan.current_quote()["due"]) == 5,
			"%s：陶俑上托盘：应付 5，讨个价键能按，写「%s」" % [lang, W.tx("e_haggle_save") % 5])
		t.eq(_books(w), b, "%s：放上托盘不动账" % lang)
		t.eq((w.tray_keys[figure] as StoneChip)._colors["on"], W.INK, "%s：已选的托盘件用浅字" % lang)
		w.haggle_key.pressed.emit()
		t.check(w.plan.haggle_on and int(w.plan.current_quote()["due"]) == 0, "%s：开讨个价：应付 0" % lang)
		t.eq(_books(w), b, "%s：开讨个价不动账" % lang)
		(w.tray_keys[fur] as Button).pressed.emit()
		t.check(not w.plan.haggle_on and w.haggle_key.disabled and w.flash == W.tx("h_covered") and w.report_text().contains(W.tx("h_covered"))
			and not w.report_text().contains(W.tx("e_haggle_save") % 0),
			"%s：再放毛皮：已抵足，讨个价自动关、键灰、提示「%s」" % [lang, W.tx("h_covered")])
		t.eq(_books(w), b, "%s：足额自动关不动账" % lang)
		(w.tray_keys[fur] as Button).pressed.emit()
		t.check(not w.plan.haggle_on and not w.haggle_key.disabled and w.flash == "" and w.report_text().contains(W.tx("e_haggle_save") % 5),
			"%s：拿回毛皮：讨个价不自动开，键又能按" % lang)
		t.eq(_books(w), b, "%s：拿回不动账" % lang)
		w.haggle_key.pressed.emit()
		var old_pay := w.pay_key
		var q := w.plan.current_quote()
		w.pay_key.pressed.emit()
		var a := _books(w)
		t.eq([a["coins"], a["ambush"], a["goods"], a["event"], a["paid"], a["haggled"]], [b["coins"], int(b["ambush"]) - 1, [true, false, true], "", int(b["paid"]) + 1, int(b["haggled"]) + 1],
			"%s：付钱：不补金，只扣 1 次偷袭，交出陶俑、毛皮留下，这一场关掉、记一次成交一次讨价" % lang)
		t.check(w.pay_key == null and w.report_text().contains(W.tx("l_paid") % [1, 0, 30, w._used(q)]), "%s：成交后付钱键收起，记一行" % lang)
		if is_instance_valid(old_pay):
			old_pay.pressed.emit()
		w.pay()
		t.eq(_books(w), a, "%s：成交后旧付钱键再按、再调一次付钱：不动账" % lang)
		U._close(w)
	U._mute(root, false)
	UiText.lang = keep_lang
	src.dispose()


static func frame_qa_pay_row_shown(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 中英 × 中大号：讨个价开着、足额自动关两个状态下，讨个价 / 付钱 / 不求饶那一行整行滚进右栏可见处；之后几帧继续对齐；右栏跟随焦点")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	U._mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07FaithlessChoiceWindow = W.open(root, src)
			var stone := w.get_child(0) as Control
			var sc := w._right.get_parent() as ScrollContainer
			t.check(sc.follow_focus, "%s：右栏跟随焦点" % tag)
			_to_ransom(w)
			(w.tray_keys[_uid(w, 1)] as Button).pressed.emit()
			for step in ["haggle_on", "covered"]:
				if step == "haggle_on":
					w.haggle_key.pressed.emit()
				else:
					(w.tray_keys[_uid(w, 2)] as Button).pressed.emit()
				t.check(w.is_processing() and w._keys_frames == W.KEYS_FRAMES, "%s %s：刷新后接下来几帧把按键行滚进来" % [tag, step])
				for _i in 6:
					T0._lay_out(stone)
				w.keys_into_view()
				T0._lay_out(stone)
				var view := sc.get_global_rect()
				var whole := true
				for k in [w.haggle_key, w.pay_key, w.refuse_key]:
					whole = whole and view.encloses((k as Control).get_global_rect())
				t.check(whole, "%s %s：按键行整行在右栏可见处（栏 %s，付钱 %s，滚 %d）" % [tag, step, view, w.pay_key.get_global_rect(), sc.scroll_vertical])
			U._close(w)
	U._mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	src.dispose()
