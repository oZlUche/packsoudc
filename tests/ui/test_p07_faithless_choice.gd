## P07-1T faithless character cards practice window ([P07FaithlessChoiceWindow]), zh and en: marked as practice; the
## opening slot as usual; Next qual slot stops on level 6 with the two playable cards as keys and six rules-only rows;
## click a card: what it gives now and next, Take it / Cancel (cancel spends nothing); a ransom shows the real total,
## purse and ambush uses, the bag goods as tray keys and the four ways; tray on / off, Haggle on / off / Pay / Refuse
## (12-16 revision); save and load, next chapter, the level 18 slot generic only; start over;
## not declared / another character keep the original path; back; the sample, uid counter, random stream untouched.
## Fit: zh / en x small / medium / large in three states, keys not cut and inside the window, columns and keys apart.
extends RefCounted

const W := preload("res://ui/game/p07_faithless_choice_window.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const TOOL := preload("res://tools/p07/p07_faithless_choice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.plan.close()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The text holds this template's longest fixed piece
static func _has(text: String, key: String) -> bool:
	var best := ""
	for piece in W.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return text.contains(best)


## No doubled brackets and no literal doubled percent sign
static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%")


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _take(w: P07FaithlessChoiceWindow, cid: String) -> void:
	(w.card_keys[cid] as Button).pressed.emit()
	w.take_key.pressed.emit()


static func frame_choice_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1T · 专属质变牌演练窗（中、英）：标明演练；开局照原样；6 级位两张能选、六张只看规则；点牌看现在和下次、取消不占位；选了只占这一位；求饶看原总报价、托盘和四种用法；放上拿回、讨个价开关、付钱、不求饶；存读、换章；18 级只给通用；重练；没明确选和别的角色照原样；返回；样例、编号、随机流不动")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var sig := TOOL.sample_sig(src)
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7272)
		var r0 := randi()
		seed(7272)
		var w: P07FaithlessChoiceWindow = W.open(root, src)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出演练窗" % lang)
		if w == null:
			continue
		t.eq(w._badge.text, W.tx("badge"), "%s：标明仅演练" % lang)
		var text := w.list_text()
		t.check(text.contains(W.tx("f_ok")) and text.contains(W.tx("p_opening")) and w.card_keys.is_empty() and w.generic_keys.size() == 3,
			"%s：写明确无信；开局质变位照原样，只有三张通用牌" % lang)
		t.check(not w.advance_key.disabled and not w.event_key.disabled and _has(w.report_text(), "e_none"), "%s：能往下走、能来一次求饶；右栏写还没有求饶" % lang)
		w.advance_key.pressed.emit()
		text = w.list_text()
		t.eq(w.card_keys.keys(), ["01P2", "01S2"], "%s：6 级位：谈判、讨个价两个牌键" % lang)
		t.check(text.contains(W.tx("p_slot") % 6) and _has(text, "g_passive") and _has(text, "g_special") and _has(text, "g_generic") and w.generic_keys.size() == 3,
			"%s：写 6 级质变位，被动、事件牌、通用牌分开" % lang)
		var rules_rows := 0
		for cid in ["01P1", "01P3", "01P4", "01S1", "01S3", "01S4"]:
			if text.contains("%s · %s" % [w.card_name(cid), W.tx("s_rules")]) and text.contains(W.tx("r_" + cid)):
				rules_rows += 1
		t.eq(rules_rows, 6, "%s：六张写「仅看规则」和规则原文" % lang)
		t.check(not text.contains("【【") and not text.contains("】】"), "%s：牌名不重括号" % lang)
		t.check(w.advance_key.disabled and w.take_key == null, "%s：在质变位上不能跳过；没点牌没有确认键" % lang)
		(w.card_keys["01P2"] as Button).pressed.emit()
		text = w.list_text()
		t.check(text.contains(W.tx("v_head") % w.card_name("01P2")) and _has(text, "v_now_neg") and _has(text, "v_next_neg") and _has(text, "v_cost"),
			"%s：点谈判：写现在不用花、下次起每次求饶自动、只占这一位" % lang)
		t.check(_clean(text), "%s：点谈判：字里没有双括号、双百分号" % lang)
		t.check(w.take_key != null and w.cancel_key != null and w.plan.record.chosen.is_empty(), "%s：有「就选它」「取消」，还没选" % lang)
		w.cancel_key.pressed.emit()
		t.check(w.selected == "" and w.take_key == null and w.card_keys.size() == 2 and w.plan.record.slots.is_empty(), "%s：取消：不占位，牌键还在" % lang)
		(w.card_keys["01S2"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("v_now_haggle") % 3) and _has(w.list_text(), "v_next_haggle"), "%s：点讨个价：写偷袭还剩 3 次、成交才扣" % lang)
		w.cancel_key.pressed.emit()
		_take(w, "01P2")
		t.check(w.plan.record.chosen == (["01P2"] as Array[String]) and w.card_keys.is_empty() and w.report_text().contains(W.tx("l_took") % [6, w.card_name("01P2")]),
			"%s：选了谈判：只占 6 级这一位，记一行" % lang)
		w.advance_key.pressed.emit()
		w.event_key.pressed.emit()
		var base := int(w.plan.event["base"])
		text = w.report_text()
		t.check(text.contains(W.tx("e_head") % base) and text.contains(W.tx("e_purse") % [w.plan.run.wallet.balance, 3]) and text.contains(W.tx("e_way") % [W.tx("w_none"), base]),
			"%s：求饶：写原总报价 %d、钱包、偷袭、不用牌补多少" % [lang, base])
		var cv := w.plan.run.events.ransom_value_of(w.plan.run.board.get_item(TOOL.good_uid(w.plan.run, TOOL.GOODS[0][0])))     # 估价随主线价目
		var cq := F.offer_quote(base, [cv], true, false)
		t.check(_has(text, "e_tray") and w.tray_keys.size() == 3 and text.contains(W.tx("e_item") % [w.item_name(TOOL.good_uid(w.plan.run, TOOL.GOODS[0][0])), cv]),
			"%s：托盘：包里三件货是键，写名字和估价（碎水晶 %d）" % [lang, cv])
		t.check(text.contains(W.tx("h_not_held")) and w.haggle_key.disabled and not w.pay_key.disabled, "%s：没有讨个价：键灰" % lang)
		t.check(w.event_key.disabled and w.advance_key.disabled and w.chapter_key.disabled, "%s：等着答复时不能再开、往下走、换章" % lang)
		var crystal := TOOL.good_uid(w.plan.run, TOOL.GOODS[0][0])
		(w.tray_keys[crystal] as Button).pressed.emit()
		var q := w.plan.current_quote()
		text = w.report_text()
		t.check(w.plan.tray == [crystal] and (w.tray_keys[crystal] as Button).button_pressed and text.contains(W.tx("e_now") % [cv, int(cq["neg_extra"]), 0, int(cq["due"])]) and _has(text, "e_neg_item"),
			"%s：碎水晶放上：托盘 %d + 谈判多抵 %d，补 %d 金，写谈判算的是哪件" % [lang, cv, int(cq["neg_extra"]), int(cq["due"])])
		(w.tray_keys[crystal] as Button).pressed.emit()
		t.check(w.plan.tray.is_empty() and not (w.tray_keys[crystal] as Button).button_pressed, "%s：再点：拿回来" % lang)
		(w.tray_keys[crystal] as Button).pressed.emit()
		var coins := w.plan.run.wallet.balance
		w.pay_key.pressed.emit()
		t.check(w.plan.run.wallet.balance == coins - int(q["due"]) and w.report_text().contains(W.tx("l_paid") % [1, int(q["due"]), base, w._used(q)]) and w.pay_key == null
			and w.plan.run.board.get_item(crystal) == null, "%s：成交：交出水晶、补 %d 金，记一行" % [lang, int(q["due"])])
		w.advance_key.pressed.emit()
		t.eq(w.card_keys.keys(), ["01S2"], "%s：12 级位：只剩讨个价能选" % lang)
		t.check(w.list_text().contains("%s · %s" % [w.card_name("01P2"), W.tx("s_taken")]), "%s：谈判写已选" % lang)
		_take(w, "01S2")
		w.event_key.pressed.emit()
		t.check(not w.haggle_key.disabled and _has(w.report_text(), "e_haggle_off") and w.tray_keys.size() == 2, "%s：有讨个价：键能按，这一次还没用；托盘键剩两件" % lang)
		(w.tray_keys[TOOL.good_uid(w.plan.run, TOOL.GOODS[1][0])] as Button).pressed.emit()
		t.check(_has(w.report_text(), "e_neg_cap"), "%s：陶俑放上：谈判到了 25%% 的上限" % lang)
		t.check(_clean(w.report_text()) and _clean(w.list_text()), "%s：陶俑放上：两栏字里没有双括号、双百分号" % lang)
		w.haggle_key.pressed.emit()
		q = w.plan.current_quote()
		text = w.report_text()
		t.check(w.plan.haggle_on and _has(text, "e_haggle_on") and text.contains(W.tx("e_now") % [int(q["items"]), int(q["neg_extra"]), int(q["haggle_off"]), 0])
			and text.contains(W.tx("e_over") % int(q["over"])) and text.contains(W.tx("e_next") % [w.plan.run.wallet.balance, 2]),
			"%s：开讨个价：写补 0、多出 %d 不找零、成交后偷袭剩 2" % [lang, int(q["over"])])
		w.haggle_key.pressed.emit()
		t.check(not w.plan.haggle_on and w.plan.ambush_left() == 3 and _has(w.report_text(), "e_haggle_off"), "%s：撤回讨个价：不扣" % lang)
		w.haggle_key.pressed.emit()
		w.pay_key.pressed.emit()
		t.check(w.plan.record.haggled.size() == 1 and w.plan.ambush_left() == 2 and w.report_text().contains(W.tx("l_paid") % [1, 0, base, w._used(q)]),
			"%s：成交：交 1 次偷袭，记一行" % lang)
		w.reload_key.pressed.emit()
		t.check(w.flash == W.tx("x_reloaded") and w.plan.record.chosen.size() == 2 and w.plan.record.paid.size() == 2 and w.plan.ambush_left() == 2, "%s：存档再读：牌、记录、偷袭都在" % lang)
		w.chapter_key.pressed.emit()
		t.check(w.flash == W.tx("x_chapter") and w.list_text().contains(W.tx("f_char") % [Names.of(w.plan.run.character), w.plan.practice_level().level(), 2]),
			"%s：下一章：写第 2 章" % lang)
		w.advance_key.pressed.emit()
		text = w.list_text()
		t.check(text.contains(W.tx("p_slot_closed") % [18, W.tx("p_all_taken")]) and w.card_keys.is_empty() and w.generic_keys.size() == 3,
			"%s：18 级位：能演练的都选了，只给通用牌" % lang)
		w.generic_keys[0].pressed.emit()
		t.check(_has(w.list_text(), "v_generic") and w.take_key != null, "%s：点通用牌：写通用牌照原样" % lang)
		w.take_key.pressed.emit()
		t.check(w.plan.record.slots.size() == 3 and not bool(w.plan.record.slots[2]["card"]), "%s：18 级拿了通用牌" % lang)
		w.event_key.pressed.emit()
		var fur := TOOL.good_uid(w.plan.run, TOOL.GOODS[2][0])
		(w.tray_keys[fur] as Button).pressed.emit()
		w.haggle_key.pressed.emit()
		var vit := w.plan.run.vitality.current
		w.refuse_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("l_refused")) and w.plan.record.paid.size() == 2 and w.plan.run.vitality.current <= vit and w.plan.ambush_left() == 2
			and w.plan.run.board.get_item(fur) != null, "%s：不求饶：毛皮回包里、偷袭不扣、不算成交" % lang)
		w.restart_key.pressed.emit()
		t.check(w.plan.record.chosen.is_empty() and w.log_lines.is_empty() and w.list_text().contains(W.tx("p_opening")), "%s：重新开始：回到开局" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.is_queued_for_deletion() and w.plan.is_closed(), "%s：返回：窗口和演练都丢掉" % lang)
		_close(w)
		var u: P07FaithlessChoiceWindow = W.open(root, src, false)
		u.advance_key.pressed.emit()
		text = u.list_text()
		t.check(text.contains(W.tx("f_undeclared")) and text.contains(W.tx("p_slot_closed") % [6, W.tx("f_undeclared")]) and u.card_keys.is_empty(),
			"%s：没明确选无信：6 级位照原样，只给通用" % lang)
		_close(u)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
	var m := TOOL.make_sample(&"marcus")
	if m != null:
		var o: P07FaithlessChoiceWindow = W.open(root, m)
		o.advance_key.pressed.emit()
		var text := o.list_text()
		t.check(text.contains(W.tx("f_other_character")) and o.card_keys.is_empty() and not text.contains(W.tx("c_01P2")) and not _has(text, "g_passive"),
			"马库斯：写没有这组牌，八张都不列")
		_close(o)
		m.dispose()
	t.eq(TOOL.sample_sig(src), sig, "样例局不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	_mute(root, false)
	UiText.lang = keep_lang
	src.dispose()


static func frame_choice_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1T · 演练窗中英 × 小中大：选牌预览、求饶、18 级位三个状态下，键都不截字、都在窗口里；标题、两栏、按键行互不重叠；牌键不伸出左栏")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07FaithlessChoiceWindow = W.open(root, src)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["preview", "ransom", "slot_18"]:
				match step:
					"preview":
						w.advance_key.pressed.emit()
						(w.card_keys["01P2"] as Button).pressed.emit()
					"ransom":
						w.take_key.pressed.emit()
						w.advance_key.pressed.emit()
						_take(w, "01S2")
						w.event_key.pressed.emit()
						(w.tray_keys[TOOL.good_uid(w.plan.run, TOOL.GOODS[1][0])] as Button).pressed.emit()
						w.haggle_key.pressed.emit()
					"slot_18":
						w.pay_key.pressed.emit()
						w.advance_key.pressed.emit()
						w.generic_keys[0].pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.card_keys.values() + w.generic_keys
				for k in [w.take_key, w.cancel_key]:
					if k != null:
						list_keys.append(k)
				var right_keys: Array = w.tray_keys.values()
				for k in [w.haggle_key, w.pay_key, w.refuse_key]:
					if k != null:
						right_keys.append(k)
				T0._fit(t, row_keys + list_keys + right_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				badge.size.y = maxf(badge.size.y, w._badge.get_minimum_size().y)
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠（标题 %s，左 %s，右 %s，按键行 %s）" % [tag, step, badge, list, right, row])
				var wide: Array = []
				for k in list_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < list.position.x - 0.5 or g.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				for k in right_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：牌键、托盘键、付钱键不伸出各自的栏" % [tag, step])
			_close(w)
	_mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	src.dispose()
