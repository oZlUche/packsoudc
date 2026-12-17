## P07-T11 trial window ([P07TrialPackingWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## swap sample, trip 1's preparation page, goal folded, nothing confirmed; confirming with the goal folded lists only
## the comparison; [Try it] opens the goal and keeps the choice; hints one level per press, never a change; a swap is
## previewed first and only [OK] changes the board; picking a slot keeps the confirmed result, every change clears it;
## a refused swap names its reason and changes nothing; a stuck unload offers only [Cancel]; undo and start over; the
## trial trip on the copy (plan, set out, save and read back, extract with the number-by-number ledger, settle again
## and read back refused, next trip without a goal); back closes and gives the opener its focus back; opening twice
## starts fresh; a preview-only visit changes nothing; L2-18's own loan window still runs on its own; uid counter,
## global random stream and user:// untouched. Fit: zh / en x small / medium / large in nine states: keys not cut,
## everything inside the window and its column, title on one line, columns and key row apart, the board inside the
## right column, nothing scrolls sideways.
extends RefCounted

const W := preload("res://ui/game/p07_trial_packing_window.gd")
const P := preload("res://core/run/faith/p07_trial_packing.gd")
const PT := preload("res://core/run/faith/p07_trial_packing_trip.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")
const MW := preload("res://ui/game/p07_loan_layout_window.gd")
const MP := preload("res://core/run/faith/p07_loan_layout_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const OWN1 := 9001
const OWN2 := 9002
const BOUGHT := 9007


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _mute(root: Node, quiet: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _press(b: Button) -> bool:
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## Nothing confirmed, no hint, no preview
static func _clean(w: P07TrialPackingWindow) -> bool:
	return w.result.is_empty() and w.hint_level == 0 and w.hint_lines().is_empty() and w.pending.is_empty()


static func _start(w: P07TrialPackingWindow, sample: String = P.S_SWAP) -> bool:
	return P.same(w.state, P.fresh(sample))


## Pick [param slot] (unless picked), ask for own bag [param uid], [OK]
static func _swap(w: P07TrialPackingWindow, slot: String, uid: int) -> bool:
	if w.slot != slot and not _press(w.slot_keys.get(slot, null)):
		return false
	return _press(w.swap_keys.get(uid, null)) and _press(w.go_key)


static func _loans_to(w: P07TrialPackingWindow, b_to: String) -> String:
	var parts: Array = []
	for e in [["A", &"bag_leather", T.TO_RECOVER], ["B", &"bag_leather", b_to], ["C", &"bag_small", T.TO_RECOVER]]:
		parts.append(W.tx("x_loan_to") % [W.tx("x_off") % [w.item_name(e[1]), "t1:" + String(e[0])], L.LOAN_UID + {"A": 1, "B": 2, "C": 3}[e[0]],
			W.tx("to_" + String(e[2]))])
	return W.tx("x_semi").join(PackedStringArray(parts))


static func frame_trial_packing_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T11 · 换包挑战窗（中、英，按键）：标明演练；开局换包样本、第 1 趟准备页、目标收起、未确认；目标收起时确认只列对照；试一试展开目标不动选择；提示逐级、不改选择；换包先预览、按确定才换；选包不清确认，任何改动清掉确认和提示；被拒写明原因、盘面不变；放不下的卸包只给取消；撤销、重来；副本试走：出发清单、出发、存读、撤离逐号对账、再结算与读回被拒、下一趟不再判题；返回交回焦点；连开两次从头；只看不确认不改正式状态；L2-18 借包演练窗仍能单独运行")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	var opener := Button.new()
	opener.text = "opener"
	opener.focus_mode = Control.FOCUS_ALL
	root.add_child(opener)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7211)
		var r0 := randi()
		seed(7211)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialPackingWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		var bag := w.item_name(&"bag_leather")
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练、不计分不发奖不记发现、都是副本" % tag)
		t.check(_start(w) and w.phase() == T.PREP and PT.trip_no(w.state) == 1 and not w.goal_open and _clean(w),
			"%s：开局换包样本、第 1 趟准备页、目标收起、未确认" % tag)
		t.check(w.undo_key.disabled and w.hint_key.disabled and not w.confirm_key.disabled, "%s：开局撤销、提示灭，确认亮" % tag)
		t.check(w.gui_get_focus_owner() == w.confirm_key, "%s：打开后焦点在【确认对照】" % tag)
		t.check(w.list_text().contains(W.tx("f_made_swap") % [w.item_name(P.SWORD), P.SWORD_UID, w.item_name(P.SALVE), P.SALVE_UID]),
			"%s：写明为本题构造的短剑与药膏" % tag)
		t.check(w.report_text().contains(W.tx("l_rack") % (W.tx("x_rack") % [1, bag] + W.tx("x_and") + W.tx("x_rack") % [2, bag]))
			and w.report_text().contains(W.tx("l_room") % [18, 18]), "%s：包架两只自有皮革包、空格 18（真实棋盘 18）" % tag)
		t.eq(w.board_rows()[1], "AA***B*C.", "%s：棋盘：短剑压在 A、B 上" % tag)
		# 目标收起时确认
		t.check(_press(w.confirm_key) and w.verdict_line() == W.tx("v_free") and w.hint_key.disabled, "%s：目标收起时确认只列对照" % tag)
		t.check(w.report_text().contains(W.tx("c_same") % 2) and w.report_text().contains(W.tx("c_free") % [18, 18]), "%s：对照：同一批 2 件、空格 18 → 18" % tag)
		t.check(_press(w.try_key) and w.goal_open and w.list_text().contains(W.tx("goal") % 18) and not w.result.is_empty() and _start(w),
			"%s：试一试展开目标，不动选择和对照" % tag)
		t.eq(w.verdict_line(), W.tx("v_miss") % W.tx("gap_b_loan"), "%s：起点：B 还是借的" % tag)
		t.check(_press(w.hint_key) and w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_b_loan")], "%s：提示一级：看 B" % tag)
		t.check(_press(w.hint_key) and w.hint_lines().size() == 3 and w.hint_key.disabled and _start(w), "%s：提示二级：原位换与卸下对照，到顶，不改选择" % tag)
		# 选包、预览、确定
		t.check(_press(w.slot_keys["B"]) and not w.result.is_empty() and w.hint_level == 2 and w.board_rows()[1] == "AA###B*C.",
			"%s：选中 B：短剑亮起，确认和提示还在" % tag)
		t.check(_press(w.swap_keys[OWN1]) and _start(w) and w.preview_lines()[0].contains(W.tx("p_also") % "A") and w.go_key != null,
			"%s：换成自有 1 号先预览：短剑不动、A 也托着，盘面没变" % tag)
		t.check(_press(w.cancel_key) and w.pending.is_empty() and _start(w), "%s：取消预览：什么都没变" % tag)
		t.check(_press(w.swap_keys[OWN1]) and _press(w.go_key) and w.result.is_empty() and w.hint_level == 0 and not w.undo_key.disabled,
			"%s：按确定才换：确认和提示清掉，可撤销" % tag)
		t.check(_press(w.confirm_key) and bool(w.result["look"]["met"]) and w.verdict_line() == W.tx("v_met") % [1, 18] and w.hint_key.disabled,
			"%s：B 换成自有 1 号：达成，没有提示" % tag)
		t.check(w.report_text().contains(W.tx("c_back") % [bag, "t1:B"]) and w.report_text().contains(W.tx("c_own") % [1, bag, "B"]),
			"%s：对照：借用 B 回准备页（不是撤离收回），自有 1 号上盘" % tag)
		t.check(_press(w.undo_key) and _start(w) and w.result.is_empty() and w.undo_key.disabled, "%s：撤销回到起点" % tag)
		# 挪货、卸包、放回、恢复推荐、重来
		t.check(_press(w.good_keys[P.SWORD_UID]) and _press(w.nudge_keys["left"]) and _press(w.nudge_keys["left"])
			and w.board_rows()[1] == "###BBB*C.", "%s：短剑左移两格：只压在 A 上" % tag)
		t.check(_swap(w, "B", OWN2) and _press(w.confirm_key) and w.verdict_line() == W.tx("v_miss") % W.tx("gap_sword"), "%s：空 B 换自有 2 号：只差短剑" % tag)
		t.check(_press(w.nudge_keys["right"]) and _press(w.nudge_keys["right"]) and _press(w.confirm_key)
			and w.verdict_line() == W.tx("v_met") % [2, 18], "%s：短剑挪回横跨 A、B：用自有 2 号也达成" % tag)
		t.check(_press(w.restore_key) and P.sig(w.live()) == "A=loan B=loan C=loan sword=A+B free=18 b_loan" and w.result.is_empty()
			and PT.offered(w.state) == PT.offered(P.fresh()), "%s：恢复推荐：三只借包，两只自有包回到可换，货原地不动" % tag)
		t.check(_press(w.slot_keys["B"]) if w.slot != "B" else true, "%s：选中 B" % tag)
		t.check(_press(w.unload_key) and w.preview_lines()[0].contains(W.tx("p_move") % [w.item_name(P.SWORD), 0, 1]) and _press(w.go_key),
			"%s：卸下 B：预览短剑挪进 A，确定" % tag)
		t.check(w.put_key != null and w.report_text().contains(W.tx("l_off") % (W.tx("x_off") % [bag, "B"])), "%s：B 空着，借用 B 回准备页，可放回" % tag)
		t.check(_press(w.confirm_key) and w.report_text().contains(W.tx("c_lost") % ["B", 9, 9]), "%s：对照写明少 9 格是因为 B 自己的 9 格离开盘面" % tag)
		t.check(_press(w.put_key) and P.sig(w.live()) == "A=loan B=loan C=loan sword=A free=18 b_loan,sword", "%s：放回同一只借包，短剑留在 A" % tag)
		t.check(_press(w.reset_key) and _start(w) and _clean(w) and w.undo_key.disabled and w.slot == "" and w.good == 0, "%s：重来：回到样本起点" % tag)
		# 满盘：被拒、放不下
		t.check(_press(w.sample_keys[P.S_FULL]) and _start(w, P.S_FULL) and w.list_text().contains(W.tx("f_made_full") % [8, 4]),
			"%s：换到满盘样本：写明构造件数" % tag)
		t.check(_press(w.slot_keys["B"]) and _press(w.swap_keys[BOUGHT]) and w.notice == W.tx("n_refused") % L.text(L.WHY_OTHER_DEF, lang)
			and _start(w, P.S_FULL) and w.pending.is_empty(), "%s：B 换自购小包：当场被拒，写明原因，盘面不变" % tag)
		t.check(_press(w.slot_keys["C"]) and _press(w.unload_key) and w.go_key == null and w.cancel_key != null
			and w.preview_lines()[0].begins_with(W.tx("p_stuck").split("%")[0]) and _start(w, P.S_FULL), "%s：满盘卸 C：放不下，只给取消" % tag)
		t.check(_press(w.cancel_key) and _start(w, P.S_FULL) and w.pending.is_empty(), "%s：取消：不丢东西" % tag)
		t.check(_swap(w, "B", OWN1) and _press(w.confirm_key) and w.verdict_line() == W.tx("v_met") % [1, 0], "%s：满盘原位换 B：达成，空格 0 与起点相同" % tag)
		t.check(_press(w.sample_keys[P.S_SWAP]) and _start(w) and w.history.is_empty(), "%s：随时回到换包样本" % tag)
		# 副本试走
		t.check(_swap(w, "B", OWN1) and _press(w.trip_keys["depart"]) and w.phase() == T.PREP
			and w.report_text().contains(W.tx("p_left") % (W.tx("x_carry_loan") % ["B", bag]))
			and w.report_text().contains(W.tx("p_rack") % (W.tx("x_rack") % [2, bag])), "%s：出发前列明：借用 B 留在准备页，自有 2 号留在包架" % tag)
		t.check(_press(w.go_key) and w.phase() == T.RUN and w.confirm_key.disabled and w.undo_key.disabled and w.try_key == null,
			"%s：出发（副本）：不再确认、撤销、判题" % tag)
		t.check(_press(w.trip_keys["save"]) and w.report_text().contains(W.tx("t_saved")), "%s：存档读回：包和身份不变" % tag)
		t.check(_press(w.trip_keys["extract"]) and w.phase() == T.OVER and w.report_text().contains(W.tx("t_ok"))
			and w.report_text().contains(W.tx("to_left")) and PT.check_empty(PT.check(w.state)), "%s：撤离：逐号对账全部对上" % tag)
		t.check(w.report_text().contains(W.tx("t_start") % _loans_to(w, T.TO_RECOVER)) and w.report_text().contains(W.tx("t_chosen") % _loans_to(w, T.TO_LEFT)),
			"%s：原样与所选两条编号去向：原样 A、B、C 撤离时收回；所选 B 出发时没带当场归还" % tag)
		t.check(w.board == null, "%s：撤离后只列去向，不再画盘面" % tag)
		var was := w.state.duplicate(true)
		t.check(_press(w.trip_keys["again"]) and w.notice == W.tx("n_refused") % T.text(T.WHY_SETTLED, lang) and w.state == was,
			"%s：再结算被拒，账不变" % tag)
		t.check(_press(w.trip_keys["load"]) and w.notice == W.tx("n_refused") % T.text(T.WHY_SETTLED, lang) and w.state == was,
			"%s：结算后读回被拒，账不变" % tag)
		t.check(_press(w.trip_keys["next"]) and PT.trip_no(w.state) == 2 and w.report_text().contains("t2:A") and w.try_key == null
			and w.confirm_key.disabled, "%s：下一趟：新借包 t2，本题只看第 1 趟" % tag)
		t.check(_press(w.reset_key) and _start(w) and PT.trip_no(w.state) == 1 and not w.confirm_key.disabled, "%s：重来回到第 1 趟准备页" % tag)
		t.check(_press(w.back_key) and w.is_closed() and w.result.is_empty() and w.history.is_empty(), "%s：返回关窗，不留结果和撤销记录" % tag)
		t.check(opener.has_focus(), "%s：焦点交回打开它的键" % tag)
		_close(w)
		# 连开两次：第二次从头；只看不确认
		var w2: P07TrialPackingWindow = W.open(root)
		t.check(_start(w2) and _clean(w2) and not w2.goal_open and w2.history.is_empty(), "%s：再开一次从头开始" % tag)
		t.check(_press(w2.slot_keys["B"]) and _press(w2.swap_keys[OWN1]) and _start(w2) and w2.result.is_empty(), "%s：只看预览不确定" % tag)
		w2.close_window()
		_close(w2)
		t.check(opener.has_focus(), "%s：只看不确认也交回焦点" % tag)
		var w3: P07TrialPackingWindow = W.open(root, P.S_FULL)
		t.check(_start(w3, P.S_FULL) and _clean(w3), "%s：可直接从满盘样本打开" % tag)
		w3.close_window()
		_close(w3)
		t.eq(randi(), r0, "%s：全局随机流不动" % tag)
	# 原演练仍能单独运行
	UiText.lang = "zh"
	var mw: P07LoanLayoutWindow = MW.open(root, "brutus_prep")
	while mw.practice.next_id() != "":
		mw.practice.step_next()
	var alone := MP.open("brutus_prep", mw.practice.db)
	while alone.next_id() != "":
		alone.step_next()
	t.eq(mw.practice.acc, alone.acc, "L2-18 借包演练窗单独走完：与演练模块一致")
	_close(mw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")


static func _state(w: P07TrialPackingWindow, step: String) -> void:
	w.pick_sample(P.S_FULL if step == "full_stuck" else P.S_SWAP)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"preview":
			w.select_slot("B")
			w.ask_swap(OWN1)
		"met":
			w.select_slot("B")
			w.ask_swap(OWN1)
			w.go()
			w.confirm()
		"hints":
			w.confirm()
			w.hint()
			w.hint()
		"moved":
			w.select_slot("B")
			w.ask_unload()
			w.go()
			w.select_good(P.SWORD_UID)
			w.confirm()
			w.hint()
			w.hint()
		"full_stuck":
			w.select_slot("C")
			w.ask_unload()
		"depart_plan":
			w.select_slot("B")
			w.ask_swap(OWN1)
			w.go()
			w.ask_depart()
		"run", "over":
			w.select_slot("B")
			w.ask_swap(OWN1)
			w.go()
			w.ask_depart()
			w.go()
			w.save_load()
			if step == "over":
				w.extract()
		"next":
			w.select_slot("B")
			w.ask_swap(OWN1)
			w.go()
			w.ask_depart()
			w.go()
			w.extract()
			w.next_trip()


static func frame_trial_packing_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T11 · 换包挑战窗中英 × 小中大：开局、换包预览、达成、两级提示、卸包挪货、满盘放不下、出发清单、已出发、撤离对账、下一趟十个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行和棋盘在所在栏里；不横着滚")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialPackingWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "preview", "met", "hints", "moved", "full_stuck", "depart_plan", "run", "over", "next"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values() + w.slot_keys.values() + w.swap_keys.values() + w.good_keys.values() \
					+ w.nudge_keys.values() + w.trip_keys.values()
				for k in [w.try_key, w.unload_key, w.put_key, w.go_key, w.cancel_key, w.restore_key]:
					if k != null:
						list_keys.append(k)
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := W.scroll_of(w._list).get_global_rect()
				var right := W.scroll_of(w._right).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠" % [tag, step])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行放得下（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in list_keys:
					var kr := (k as Control).get_global_rect()
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var spill: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (list if w._list.is_ancestor_of(c) else right).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				if w.board != null:
					var g := w.board.get_global_rect()
					t.check(g.end.x <= right.end.x - W.PAD + 0.5 and g.position.x >= right.position.x - 0.5, "%s %s：棋盘在右栏里" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
