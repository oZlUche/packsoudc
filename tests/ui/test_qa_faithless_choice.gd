## QA-Faithless-Choice（P07-1T 演练窗）：按真实按键走一遍讨个价，每一按前后对照钱包、物品、偷袭余次和这一场的身份；
## 陶俑上托盘：讨个价能按、写「少付 5 金」；开了再加毛皮：足额，自动关并提示、键灰、不扣；拿回毛皮不自动开；
## 再开、付钱：只扣 1 次偷袭；成交后旧付钱键再按不动账；中英大号下付钱那一行滚进右栏可见处；已选的托盘件、牌签用浅字；
## 选牌：牌名、预览和「就选它 / 取消」一起滚进左栏可见处，不自动确认；取消回原牌原位置；换选另一张同样。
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
		t.check(not w.plan.haggle_on and w.haggle_key.disabled and not w.haggle_key.button_pressed and w.flash == ""
			and w.report_text().count(W.tx("h_covered")) == 1 and not w.report_text().contains(W.tx("e_haggle_save") % 0),
			"%s：再放毛皮：已抵足，讨个价自动关、键灰不按下；原因「%s」只在状态行写一次" % [lang, W.tx("h_covered")])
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
				t.check(w._keys_frames == W.KEYS_FRAMES and w.get_tree().process_frame.is_connected(w._settle_frame), "%s %s：刷新后接下来几帧把按键行滚进来" % [tag, step])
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


## 左栏一起露出：带牌名那一行、「就选它」「取消」
static func _confirm_shown(w: P07FaithlessChoiceWindow) -> bool:
	var view := (w._list.get_parent() as Control).get_global_rect()
	return (w._confirm_head != null and w.take_key != null and w.cancel_key != null and view.encloses(w._confirm_head.get_global_rect())
		and view.encloses(w.take_key.get_global_rect()) and view.encloses(w.cancel_key.get_global_rect()))


## 摆好（多遍）、按刚才那一下把左栏滚好、再摆一遍
static func _settle(w: P07FaithlessChoiceWindow, stone: Control) -> void:
	for _i in 6:
		T0._lay_out(stone)
	w.list_into_view()
	T0._lay_out(stone)


static func frame_qa_card_confirm(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 中英 × 中大号：点牌后牌名、预览、「就选它 / 取消」一起滚进左栏可见处，不自动确认；取消回到原牌、原滚动位置；换选另一张再取消回那一张")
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
			var sc := w._list.get_parent() as ScrollContainer
			t.check(sc.follow_focus, "%s：左栏跟随焦点" % tag)
			w.advance_key.pressed.emit()
			_settle(w, stone)
			var rec := JSON.stringify(w.plan.record.to_dict())
			for cid in [F.NEG, F.HAGGLE]:
				sc.ensure_control_visible(w.card_keys[cid])     # the player scrolls to the card first
				T0._lay_out(stone)
				var at := sc.scroll_vertical
				var spot := (w.card_keys[cid] as Control).get_global_rect()
				(w.card_keys[cid] as Button).pressed.emit()
				t.check(w._keys_frames == W.KEYS_FRAMES and w.get_tree().process_frame.is_connected(w._settle_frame), "%s %s：点牌后接下来几帧把确认区滚进来" % [tag, cid])
				_settle(w, stone)
				t.check(_confirm_shown(w) and w._confirm_head.text == W.tx("v_head") % w.card_name(cid),
					"%s %s：「%s」、预览、就选它、取消一起在左栏可见处（滚 %d）" % [tag, cid, w.card_name(cid), sc.scroll_vertical])
				t.eq(JSON.stringify(w.plan.record.to_dict()), rec, "%s %s：只是露出来，没有自动选" % [tag, cid])
				w.cancel_key.pressed.emit()
				_settle(w, stone)
				t.check(w.selected == "" and w.take_key == null and sc.scroll_vertical == at and (w.card_keys[cid] as Control).get_global_rect() == spot,
					"%s %s：取消：回到原滚动位置（%d → %d），这张牌在原处" % [tag, cid, at, sc.scroll_vertical])
			# 换选：先点谈判，再滚回去点讨个价，取消回到讨个价那里
			(w.card_keys[F.NEG] as Button).pressed.emit()
			_settle(w, stone)
			sc.ensure_control_visible(w.card_keys[F.HAGGLE])
			T0._lay_out(stone)
			var at2 := sc.scroll_vertical
			(w.card_keys[F.HAGGLE] as Button).pressed.emit()
			_settle(w, stone)
			t.check(_confirm_shown(w) and w._confirm_head.text == W.tx("v_head") % w.card_name(F.HAGGLE), "%s：换选讨个价：确认区换成讨个价、一起可见" % tag)
			w.cancel_key.pressed.emit()
			_settle(w, stone)
			t.check(sc.scroll_vertical == at2 and sc.get_global_rect().encloses((w.card_keys[F.HAGGLE] as Control).get_global_rect()),
				"%s：换选后取消：回到点讨个价时的位置" % tag)
			t.eq(JSON.stringify(w.plan.record.to_dict()), rec, "%s：一路没有选牌" % tag)
			U._close(w)
	U._mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	src.dispose()
