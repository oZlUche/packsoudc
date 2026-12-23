## P07-L2-12 the appraiser's precheck-and-appraisal practice window ([P07AppraiserCheckWindow]), zh and en, pressed
## through its keys: marked as practice; the look half: broadsword 2's two slots with a floor price previewed (nothing
## spent), cancelled, then confirmed; the brought-along buckler and the slotless shortsword refused; a look again for
## free; the mail; a fight with 08P1's shield; broadsword 1 off and the same-named 8 on; the mail processed; a layout;
## the next chapter; save, a precheck, read back as saved; undo. The appraisal half: a sample route (refused, another
## piece), taking its result; the options with 08S1 and 08S2, cancelled before the reveal (nothing spent); the reveal,
## the next chapter waiting, a refusal, 08S3 on broadsword 8, taking it (same uid, one more processing, a line of
## history, the same-named others untouched), nothing given back; a sixth card refused; the eight ids; start over;
## back; the uid counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in seven states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_appraiser_check_window.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%") and not text.contains("%s") and not text.contains("%d")


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


## Press a piece so that it is the selected one (pressing the selected piece again lets go of it)
static func _sel(w: P07AppraiserCheckWindow, uid: int) -> bool:
	if int(w.st["sel"]) == uid:
		return true
	return _press(w.piece_keys, uid)


static func _check(w: P07AppraiserCheckWindow, uid: int, slots: Array) -> void:
	_sel(w, uid)
	for i in slots:
		_press(w.slot_keys, i)
	_press(w.do_keys, "check")
	_press(w.confirm_keys, "yes")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_appraiser_check_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-12 · 鉴宝师预查与鉴定演练窗（中、英，按键操作）：标明演练；阔剑 2 两槽加看底价预览不花、取消、确认；仓库小盾与无槽短剑拒绝；再看不花；锁子甲；开战开场盾；卸下阔剑 1 换上同名 8；加工；布局；下一章；存档、预查、读回一致；撤回；鉴定：样本路线取结果；定向与并排的概率、揭晓前取消不扣；揭晓、待定时换章不行、拒绝、另看阔剑 8、采用（同编号、加工 +1、一行历史、同名另几件不动）、不重送；第六张不收；八张差集；重新开始；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7212)
		var r0 := randi()
		seed(7212)
		var w: P07AppraiserCheckWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.check(w.half == W.LOOK and w.practice.held().size() == 5 and w.practice.left() == 3, "%s：先是预查这半，五张预查牌，本章 3 次" % lang)
		_sel(w, 2)
		_press(w.slot_keys, 0)
		_press(w.slot_keys, 1)
		_press(w.s4_keys, "0:space")
		_press(w.do_keys, "check")
		t.check(bool(w.st["pend"]) and w.practice.left() == 3 and w.report_text().contains(W.tx("pv_cost") % [3, 2]) and w.report_text().contains(W.tx("pv_s4") % [W.card_name("08S4"), W.cat_name("space"), "2", "2"]), "%s：阔剑 2 两槽加看底价预览：花 1 次、空间 2 到 2，还没花" % lang)
		_press(w.confirm_keys, "no")
		t.check(not bool(w.st["pend"]) and w.practice.left() == 3 and w.message == W.tx("m_cancel"), "%s：取消，什么都没变" % lang)
		_check(w, 2, [0, 1])
		t.eq([w.practice.left(), R.seen_slots(w.practice.record, 2)], [2, [0, 1]], "%s：确认：花 1 次，两槽都看过" % lang)
		_sel(w, 6)
		_press(w.slot_keys, 1)
		_press(w.do_keys, "check")
		t.check(w.message == W.why_text(R.X_SOURCE) and w.practice.left() == 2, "%s：仓库带入的反击小盾不能预查" % lang)
		_sel(w, 7)
		t.check(w.slot_keys.is_empty() and w.list_text().contains(W.tx("no_slot_here")), "%s：短剑没有能看的槽" % lang)
		_sel(w, 2)
		_press(w.slot_keys, 0)
		_press(w.do_keys, "check")
		t.check(w.report_text().contains(W.tx("pv_again")), "%s：再看已看过的槽，写明不花" % lang)
		_press(w.confirm_keys, "yes")
		t.eq(w.practice.left(), 2, "%s：再看不花次数" % lang)
		_check(w, 4, [0])
		var plan := w.practice.plan()
		t.eq([int(plan["shield"]), int(plan["pct"]), int(w.practice.chance(0))], [6, 4, 8], "%s：锁子甲：专看一类 6 盾、惜物 +4%%、行家 8%%" % lang)
		_press(w.act_keys, "fight")
		t.check(int(w.last_fight["plan"]["shield"]) == 6 and w.report_text().contains(W.tx("g_fight")), "%s：开战，开场盾 6 写在报告里" % lang)
		_sel(w, 1)
		_press(w.do_keys, "unequip")
		_sel(w, 8)
		_press(w.do_keys, "equip")
		t.check(not bool(w.practice.piece(1)["on"]) and bool(w.practice.piece(8)["on"]) and int(w.practice.plan()["shield"]) == 6, "%s：卸下阔剑 1、换上同名阔剑 8：都没查过，盾仍 6" % lang)
		_sel(w, 4)
		_press(w.do_keys, "process")
		t.eq(int(w.practice.plan()["pct"]), 2, "%s：锁子甲加工一次（样本）：惜物只剩 +2%%" % lang)
		_press(w.layout_keys, "inner")
		t.eq(w.practice.layout(), "inner", "%s：换布局" % lang)
		_press(w.act_keys, "next")
		t.eq([w.practice.chapter(), w.practice.left(), int(w.practice.chance(0))], [2, 3, 10], "%s：下一章：3 次、遇敌回到 10%%" % lang)
		_press(w.act_keys, "save")
		_check(w, 1, [0])
		t.eq(w.practice.left(), 2, "%s：第二章预查一次" % lang)
		_press(w.act_keys, "load")
		t.check(w.message == W.tx("m_loaded") and w.practice.left() == 3 and w.practice.chapter() == 2, "%s：读回与存档一致" % lang)
		_press(w.act_keys, "undo")
		t.eq([w.practice.chapter(), w.practice.left()], [1, 1], "%s：撤回到第一章" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：预查这半文字里没有占位符或重括号" % lang)
		# the appraisal half
		_press(w.half_keys, "appraise")
		_press(w.route_keys, "a2")
		t.check(w.practice.appraise_state() == A.ST_SHOWN and int(A.current(w.practice.record)["uid"]) == 8 and w.result_keys.size() == 2, "%s：样本路线：拒绝后另看阔剑 8，一条待定" % lang)
		_press(w.result_keys, 0)
		t.check(w.practice.appraise_state() == A.ST_DONE and int(w.practice.piece(8)["proc"]) == 1, "%s：取下这条" % lang)
		w.fresh(["08S1", "08S2", "08S3"])
		t.eq(w.a_piece_keys.keys(), [1, 2, 8], "%s：能鉴定的只有三把阔剑" % lang)
		_press(w.a_piece_keys, 1)
		_press(w.a_slot_keys, 0)
		_press(w.s1_keys, "space")
		_press(w.s2_keys, "two")
		t.check(w.report_text().contains(W.pc(40.0 / 65.0)) and w.report_text().contains(W.pc(25.0 / 90.0)) and w.report_text().contains(W.tx("odd_shows") % 2), "%s：原 61.5%%，指定空间后贴边 27.8%%，并排给两条" % lang)
		_press(w.reveal_keys, "no")
		t.check(w.practice.appraise_state() == A.ST_IDLE and w.message == W.tx("m_cancel"), "%s：揭晓前取消：不扣" % lang)
		_press(w.a_slot_keys, 0)
		_press(w.s1_keys, "space")
		_press(w.s2_keys, "two")
		_press(w.reveal_keys, "yes")
		var shown := A.shown(w.practice.record)
		t.check(w.practice.appraise_state() == A.ST_SHOWN and shown.size() == 2 and w.result_keys.size() == 3, "%s：揭晓：两条待定，留原条或取一条" % lang)
		_press(w.act_keys, "next")
		t.check(w.message == W.why_text(A.X_PENDING) and w.practice.chapter() == 1, "%s：结果待定时不能换章" % lang)
		_press(w.result_keys, -1)
		t.check(w.practice.appraise_state() == A.ST_REFUSED and w.other_keys.has("p2") and w.other_keys.has("p8"), "%s：拒绝，可另看阔剑 2 或 8" % lang)
		_press(w.other_keys, "p8")
		_press(w.other_keys, "s0")
		_press(w.other_keys, "go")
		t.check(A.shown(w.practice.record).size() == 1 and w.report_text().contains(W.tx("gave_up") % W.rolls_text(shown)), "%s：另看阔剑 8：一条，前两条写明放弃" % lang)
		var before1: Dictionary = A.identity(w.practice.piece(1))
		var before2: Dictionary = A.identity(w.practice.piece(2))
		_press(w.result_keys, 0)
		var c := w.practice.piece(8)
		t.check(w.practice.appraise_state() == A.ST_DONE and int(c["uid"]) == 8 and int(c["proc"]) == 1 and (c["hist"] as Array).size() == 1, "%s：采用：同一编号，加工 +1，一行历史" % lang)
		t.check(A.identity(w.practice.piece(1)) == before1 and A.identity(w.practice.piece(2)) == before2, "%s：同名阔剑 1、2 不动" % lang)
		t.check(w.report_text().contains(W.tx("then")) and w.report_text().contains(W.tx("now")), "%s：前后对照写出来" % lang)
		_press(w.act_keys, "next")
		t.check(w.practice.chapter() == 2 and String(w.practice.appraise_look(2, 0)["why"]) == A.X_USED and w.a_piece_keys.is_empty(), "%s：换章也不重送" % lang)
		for k in ["08P1", "08P2", "08P3"]:
			_press(w.card_keys, k)
		t.eq(w.message, W.tx("m_full"), "%s：第六张不收" % lang)
		t.check(w.report_text().contains(W.tx("eight_diff") % [8, W.tx("none")]), "%s：八张应测实测差集为空" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：鉴定这半文字里没有占位符或重括号" % lang)
		w.restart_key.pressed.emit()
		t.check(w.half == W.LOOK and (w.st["acts"] as Array).is_empty(), "%s：重新开始回到预查，什么都没做" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "道具编号计数不动")
	t.eq(_user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	_mute(root, false)


static func _state(w: P07AppraiserCheckWindow, step: String) -> void:
	match step:
		"pend":
			w.select(2)
			w.toggle_slot(0)
			w.toggle_slot(1)
			w.toggle_s4(0, "space")
			w.ask_check()
		"fight":
			w.pick_route("a1")
		"odds":
			w.pick_half(W.APPRAISE)
			w.fresh(["08S1", "08S2", "08S3"])
			w.pick_a(1)
			w.pick_a_slot(0)
			w.toggle_s1("space")
			w.toggle_s2()
		"shown":
			w.reveal()
		"refused":
			w.take_result(-1)
			w.pick_other(8)
			w.pick_other_slot(0)
		"done":
			w.pick_route("a2_take")


static func frame_appraiser_check_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-12 · 鉴宝师预查与鉴定演练窗中英 × 小中大：开场、预查预览、样本战斗、鉴定概率、揭晓待定、拒绝后另看、采用后七个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07AppraiserCheckWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "pend", "fight", "odds", "shown", "refused", "done"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = []
				for k in w.chips().values():
					list_keys.append(k)
				t.check(list_keys.size() > 0, "%s %s：左栏有键" % [tag, step])
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠（标题 %s，左 %s，右 %s，按键行 %s）" % [tag, step, badge, list, right, row])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行放得下（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in list_keys:
					var kr := (k as Control).get_global_rect()
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					if cr.end.x > (list.end.x if w._list.is_ancestor_of(c) else right.end.x) + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：每行不伸出栏外" % [tag, step])
				var sc := w._right.get_parent() as ScrollContainer
				var last := w._right.get_child(w._right.get_child_count() - 1) as Control
				var bottom := last.position.y + last.size.y
				var reach := maxf(sc.size.y, float(sc.get_v_scroll_bar().max_value))
				t.check(bottom <= reach + 0.5 and bottom <= w._right.size.y + 0.5, "%s %s：右栏最后一行能滚到（%.0f ≤ %.0f）" % [tag, step, bottom, reach])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
