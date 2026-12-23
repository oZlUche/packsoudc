## P07-1V Hiding Place and Peek practice window ([P07FaithlessScoutWindow]), zh and en: the four playable cards on the
## level 6 slot; click Hiding Place: what the bag does now and next; take it, the right column says the gap works;
## take Peek at 12; the fights next to you as keys (elite as a dim line); choose the marksman: Peek's price before
## paying; Cancel spends nothing; Peek: the countdown paid, first strike / stamina / first Health lost, no ambush;
## the practice fight start: Hiding Place takes the first hit; fill the gap: it stops working; look again: free, the
## bag has changed; put it back; save and load; next chapter; the pit viper; back; the sample, uid counter and
## random stream untouched. Fit: zh / en x small / medium / large in three states, keys not cut and inside the window.
extends RefCounted

const W := preload("res://ui/game/p07_faithless_scout_window.gd")
const S := preload("res://core/run/faith/p07_faithless_scout.gd")
const TOOL := preload("res://tools/p07/p07_faithless_scout.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T1 := preload("res://tests/ui/test_p07_faithless_choice.gd")


static func _has(text: String, key: String) -> bool:
	var best := ""
	for piece in W.stx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return text.contains(best)


static func _take(w: P07FaithlessScoutWindow, cid: String) -> void:
	(w.card_keys[cid] as Button).pressed.emit()
	w.take_key.pressed.emit()


static func frame_scout_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1V · 藏身与探头演练窗（中、英）：6 级位四张能选；点藏身看现在和下次；拿了右栏写空位生效；12 级拿探头；身边战点是键、精英写只对普通；付钱前写倒计时；取消不花；探头扣 1、写先出手、缺耐、掉血；开战演练藏身挡第一下；填空位不生效；再看免费、说背包变了；存读、换章；毒蛇；返回；样例、编号、随机流不动")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var sig := TOOL.sample_sig(src)
	var uid0 := ItemInstance._next_uid
	T1._mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7373)
		var r0 := randi()
		seed(7373)
		var w := W.open_scout(root, src)
		t.check(w != null and w.is_inside_tree() and w.title == W.stx("title"), "%s：开出演练窗" % lang)
		if w == null:
			continue
		var mark0 := TOOL.node_of(w.plan.run, "marksman")
		(w.target_keys[mark0] as Button).pressed.emit()
		t.check(w.report_text().contains(W.stx("h_not_held")) and w.scout_key.disabled and not w.fight_key.disabled and w.quote_lines().is_empty(),
			"%s：右栏写藏身没拿；没拿探头：身边战点能演开战，探头键灰，不报代价" % lang)
		w.drop_key.pressed.emit()
		w.advance_key.pressed.emit()
		t.eq(w.card_keys.keys(), ["01P2", "01P3", "01S2", "01S3"], "%s：6 级位四个牌键" % lang)
		(w.card_keys[S.HIDE] as Button).pressed.emit()
		var text := w.list_text()
		t.check(text.contains(W.tx("v_head") % w.card_name(S.HIDE)) and text.contains(W.stx("v_now_hide") % W.stx("n_ready")) and text.contains(W.stx("v_next_hide")),
			"%s：点藏身：写现在包里留着 2×2、下次每场开战看一次最多抵 18" % lang)
		t.check(T1._clean(text), "%s：点藏身：字里没有双括号、双百分号" % lang)
		w.cancel_key.pressed.emit()
		t.check(w.plan.record.slots.is_empty(), "%s：取消不占位" % lang)
		_take(w, S.HIDE)
		t.check(w.report_text().contains(W.stx("h_ready") + W.stx("h_many") % 2), "%s：拿了藏身：右栏写空位生效（2 处，只算一次）" % lang)
		w.advance_key.pressed.emit()
		(w.card_keys[S.SCOUT] as Button).pressed.emit()
		t.check(w.list_text().contains(W.stx("v_now_scout") % 2) and w.list_text().contains(W.stx("v_next_scout")), "%s：点探头：身边能探的普通战点 2 个" % lang)
		w.take_key.pressed.emit()
		var mark := TOOL.node_of(w.plan.run, "marksman")
		var viper := TOOL.node_of(w.plan.run, "pit_viper")
		var wolf := TOOL.node_of(w.plan.run, "flame_wolf")
		text = w.report_text()
		t.check(w.target_keys.keys() == [mark, viper] and text.contains(W.stx("t_head")) and text.contains(W.stx("t_not_normal") % w.foe_name(wolf)),
			"%s：身边战点：神射手、毒蛇是键，烈焰狼写只对普通战点" % lang)
		var cd := CountdownModule.of(w.plan.run)
		var left := cd.left()
		var clock := w.plan.run.travel.clock.total
		(w.target_keys[mark] as Button).pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.stx("q_cost") % [left, left - 1]) and w.scout_key.text == W.stx("k_scout") and w.fight_key != null and w.drop_key != null,
			"%s：选神射手：付钱前写倒计时 %d → %d；探头、开战（演练）、取消" % [lang, left, left - 1])
		w.drop_key.pressed.emit()
		t.check(w.target < 0 and w.scout_key == null and w.plan.run.travel.clock.total == clock and w.sp().scouts.is_empty(), "%s：取消：不花时间、没探" % lang)
		(w.target_keys[mark] as Button).pressed.emit()
		var u0 := w.sp().untouched_sig()
		w.scout_key.pressed.emit()
		text = w.report_text()
		var me := w.shown["try"]["me_first"] as Dictionary
		t.check(w.plan.run.travel.clock.total == clock + 1 and cd.left() == left - 1 and text.contains(W.stx("l_scout") % [w.foe_name(mark), 1]),
			"%s：探头：倒计时 -1，记一行" % lang)
		t.check(text.contains(W.stx("s_head") % 4) and text.contains(W.stx("s_first_me") % [w.try_item(w.shown["try"], int(me["uid"])), "0.9", W.stx("s_at") % "1.0"])
			and text.contains(W.stx("s_short_none") % (W.stx("s_unseen") % 4)) and text.contains(W.stx("s_loss") % ["2.0", w.try_item(w.shown["try"], int(w.shown["try"]["loss"]["uid"]))]),
			"%s：探头写：估算开场 4 秒；你 0.9 秒先出手；缺耐 4 秒内未见；藏身挡下第一下，预计 2.0 秒掉血（QA-Faithless-Scout）" % lang)
		t.check(text.contains(W.stx("s_still")) and w.sp().untouched_sig() == u0 and w.scout_key.text == W.stx("k_again"), "%s：写不花偷袭、不加护盾；键变「再看一眼」" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.stx("f_head") % [w.foe_name(mark), W.stx("f_on")]) and _has(text, "f_cut") and text.contains(W.stx("f_whole"))
			and text.contains(W.stx("f_loss") % [W.stx("s_at") % "2.0", W.stx("s_at") % "1.0"]), "%s：开战演练：藏身生效，第一下全挡，首次实际掉血 2.0（不算藏身 1.0）" % lang)
		t.check(w.plan.run.travel.clock.total == clock + 1 and w.sp().ambush_left() == 3, "%s：开战演练不花时间、不花偷袭" % lang)
		var band := w.sp().filler()
		w.fill_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.stx("h_cross_only")) and text.contains(W.stx("l_fill") % w.item_name(band)) and w.fill_key.text == W.stx("k_unfill"), "%s：填空位：写两包拼的不算，记一行" % lang)
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.stx("f_head") % [w.foe_name(mark), W.stx("f_off")]) and not _has(w.report_text(), "f_cut"), "%s：填上后开战：藏身不生效" % lang)
		w.scout_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.stx("s_changed")) and text.contains(W.stx("l_again") % w.foe_name(mark)) and w.plan.run.travel.clock.total == clock + 1,
			"%s：再看一眼：免费，说背包和当时不一样，仍是当时的估算" % lang)
		w.fill_key.pressed.emit()
		t.check(w.report_text().contains(W.stx("h_ready") + W.stx("h_many") % 2) and w.fill_key.text == W.stx("k_fill"), "%s：放回原处：空位又生效" % lang)
		w.reload_key.pressed.emit()
		t.check(w.target < 0 and w.sp().scouts.size() == 1 and w.plan.run.travel.clock.total == clock + 1, "%s：存档再读：探过的记录、地图时间都在" % lang)
		t.check(w.report_text().contains(w.foe_name(mark) + W.stx("t_scouted")), "%s：神射手键写本章探过" % lang)
		(w.target_keys[mark] as Button).pressed.emit()
		t.check(w.report_text().contains(W.stx("q_again")), "%s：读档后选神射手：写再看不花时间" % lang)
		w.scout_key.pressed.emit()
		t.check(w.report_text().contains(W.stx("s_same")) and w.plan.run.travel.clock.total == clock + 1, "%s：读档后再看：免费，背包和当时一样" % lang)
		w.chapter_key.pressed.emit()
		t.check(w.target < 0 and not w.report_text().contains(W.stx("t_scouted")), "%s：下一章：神射手又能探" % lang)
		(w.target_keys[viper] as Button).pressed.emit()
		w.scout_key.pressed.emit()
		t.check(w.report_text().contains(W.stx("s_loss") % ["1.6", w.try_item(w.shown["try"], int(w.shown["try"]["loss"]["uid"]))]) and w.plan.run.travel.clock.total == clock + 2,
			"%s：探毒蛇：再付 1，1.6 秒掉血" % lang)
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.stx("f_whole")) and w.report_text().contains(W.stx("f_loss") % [W.stx("s_at") % "1.6", W.stx("s_at") % "1.6"]),
			"%s：毒蛇开战：第一颗毒牙全挡，同一刻第二颗照扣，首次实际掉血 1.6" % lang)
		t.check(T1._clean(w.report_text()) and T1._clean(w.list_text()), "%s：两栏字里没有双括号、双百分号" % lang)
		w.restart_key.pressed.emit()
		t.check(w.plan.record.chosen.is_empty() and w.sp().scouts.is_empty() and w.target < 0 and w.report_text().contains(W.stx("h_not_held")), "%s：重新开始：牌和探过的都清掉" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.plan.is_closed(), "%s：返回：窗口和演练都丢掉" % lang)
		T1._close(w)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
	t.eq(TOOL.sample_sig(src), sig, "样例局不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	T1._mute(root, false)
	UiText.lang = keep_lang
	src.dispose()


static func frame_scout_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1V · 演练窗中英 × 小中大：点藏身、付钱前、探头加开战三个状态下，键都不截字、都在窗口里；两栏、按键行互不重叠；目标键和探头键不伸出右栏")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	T1._mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w := W.open_scout(root, src)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["preview", "quote", "peek_fight"]:
				match step:
					"preview":
						w.advance_key.pressed.emit()
						(w.card_keys[S.HIDE] as Button).pressed.emit()
					"quote":
						w.take_key.pressed.emit()
						w.advance_key.pressed.emit()
						_take(w, S.SCOUT)
						(w.target_keys[TOOL.node_of(w.plan.run, "marksman")] as Button).pressed.emit()
					"peek_fight":
						w.scout_key.pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.card_keys.values() + w.generic_keys
				for k in [w.take_key, w.cancel_key]:
					if k != null:
						list_keys.append(k)
				var right_keys: Array = w.target_keys.values()
				for k in [w.scout_key, w.fight_key, w.drop_key, w.fill_key]:
					if k != null:
						right_keys.append(k)
				T0._fit(t, row_keys + list_keys + right_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row), "%s %s：两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row), "%s %s：两栏、按键行互不重叠（左 %s，右 %s，按键行 %s）" % [tag, step, list, right, row])
				var wide: Array = []
				for k in list_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < list.position.x - 0.5 or g.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				for k in right_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：牌键、目标键、探头键不伸出各自的栏" % [tag, step])
			T1._close(w)
	T1._mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	src.dispose()
