## P07-T05 skill trial window ([P07TrialSkillWindow]), zh and en, pressed through its keys: marked as practice; opens on
## the rack's start (knife first, sword taking over, stamina 7) with nothing fought and the goal folded; the start facts
## come from the practice; [Try it] opens and folds the goal and keeps the choice and the comparison; a fight shows the
## instant judged, the goal's verdict on top, the two firing orders with next ready times, stamina, combo, strikes, what
## changed and the cost; hints go one level per press and never change a choice; every change (stamina, who goes first,
## who takes over, the sample) clears the result and the hints; again repeats the same fights; undo and reset; the late
## sample writes 1.0000 / 1.0001; the crowd names the third; the second instant says already given way; back closes and
## gives the opener its focus back; opening twice starts fresh; a preview-only visit and an early exit change nothing;
## the original practice still runs on its own; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its column, title
## on one line, columns and key row apart, the table inside the right column, nothing scrolls sideways.
extends RefCounted

const W := preload("res://ui/game/p07_trial_skill_window.gd")
const T := preload("res://core/run/faith/p07_trial_skill.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const YW := preload("res://ui/game/p07_skill_yield_window.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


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


## Nothing fought and no hint shown
static func _clean(w: P07TrialSkillWindow) -> bool:
	return w.result.is_empty() and w.hint_level == 0 and w.hint_lines().is_empty() and w.report_text().contains(W.tx("e_none")) and w.hint_key.disabled


static func _chosen(w: P07TrialSkillWindow, s: String, a: String, b: String, st: int) -> bool:
	return w.sample == s and w.first == a and w.second == b and w.stamina == st


static func frame_trial_skill_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T05 · 技巧挑战窗（中、英，按键）：标明演练；开局货架匕首先、短剑接、耐力 7，未打、目标收起；试一试展开收起不动选择；打一场给判定时刻、结论、两条出手顺序与下次就绪、耐力、连击、出手数、改变与代价；提示逐级、不改选择；任何改动清掉结果和提示；重试、撤销、重置；晚一步写到调度步长；三件同带点名第三件；同场第二次写已让过；返回交回焦点；连开两次从头；只看不打、提前退出都不改正式状态；原演练仍能单独运行")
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
		seed(7205)
		var r0 := randi()
		seed(7205)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialSkillWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		var kn := W.weapon("knife")
		var sw := W.weapon("sword")
		var dg := W.weapon("third")
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练、不计分不发奖不记发现" % tag)
		t.check(_chosen(w, T.S_RACK, "knife", "sword", 7) and not w.goal_open and _clean(w), "%s：开局货架、匕首先、短剑接、耐力 7，未打，目标收起" % tag)
		t.check(w.again_key.disabled and w.undo_key.disabled and w.hint_key.disabled, "%s：开局重试、撤销、提示都灭" % tag)
		t.check(w.list_text().contains(W.tx("f_weapon") % [kn, "2", "1.00"]) and w.list_text().contains(W.tx("f_weapon") % [sw, "5", "1.00"])
			and w.list_text().contains(W.tx("f_weapon") % [dg, "3", "1.00"]), "%s：起点写三件的耗耐与就绪" % tag)
		t.eq([w.sample_keys.size(), w.first_keys.size(), w.second_keys.size()], [4, 3, 3], "%s：四个样本、两排各三件" % tag)
		t.check(w.gui_get_focus_owner() == w.fight_key, "%s：打开后焦点在【打一场对照】" % tag)
		# 收起目标时也能打对照：只给对照、不给结论
		t.check(_press(w.fight_key) and not w.result.is_empty() and w.verdict_line() == W.tx("v_folded") and w.hint_key.disabled, "%s：目标收起时打一场只看对照" % tag)
		var sig := String(w.result["trial"]["sig"])
		t.check(_press(w.try_key) and w.goal_open and w.list_text().contains(W.tx("goal") % W.combo()), "%s：试一试展开目标" % tag)
		t.check(String(w.result["trial"]["sig"]) == sig and _chosen(w, T.S_RACK, "knife", "sword", 7), "%s：展开目标不动选择和对照" % tag)
		t.eq(w.verdict_line(), W.tx("v_miss") % (W.tx("g_both_afford") % "7"), "%s：耐力 7 不达标：两件都付得起" % tag)
		t.check(_press(w.hint_key) and w.hint_level == 1 and String(w.hint_lines()[0]).contains(W.tx("h_together") % ["7", kn, "2", sw, "5", "7", W.tx("h_pays")]),
			"%s：提示一级：合计付得清" % tag)
		t.check(_press(w.hint_key) and w.hint_level == 2 and String(w.hint_lines()[1]).contains(W.tx("h_vary_stamina")) and w.hint_key.disabled,
			"%s：提示二级：点出起始耐力，到顶键灭" % tag)
		t.check(_chosen(w, T.S_RACK, "knife", "sword", 7), "%s：提示不改选择" % tag)
		t.check(_press(w.less_key) and _clean(w) and _chosen(w, T.S_RACK, "knife", "sword", 6), "%s：耐力 −1：结果和提示清掉" % tag)
		t.check(_press(w.less_key) and _press(w.fight_key) and bool(w.result["met"]), "%s：耐力 5 达标" % tag)
		var rows := w.table_rows()
		t.eq(String(rows[0][1]), "\n".join([W.tx("t_fired") % [kn, "2", "2.00"], W.tx("t_skipped") % [sw, "1.99"]]), "%s：原样：匕首付 2 下次 2.00，短剑缺耐下次 1.99" % tag)
		t.eq(String(rows[0][2]), "\n".join([W.tx("t_yield") % [kn, "2.00"], W.tx("t_fired") % [sw, "5", "2.00"]]), "%s：所选：匕首让出下次 2.00，短剑付 5" % tag)
		t.eq([rows[1], rows[3]], [[W.tx("row_left"), "3", "0"], [W.tx("row_fires"), W.tx("c_times") % 1, W.tx("c_times") % 1]], "%s：剩耐力 3 / 0，出手 1 / 1" % tag)
		t.eq(rows[2], [W.combo(), W.tx("c_layers") % 0 + W.tx("c_break") % 1, W.tx("c_layers") % 1], "%s：连击 0 断连清 1 层 / 1 层" % tag)
		t.eq(w.verdict_line(), W.tx("v_met") % ["1.00", kn, sw, sw, "5", W.combo()], "%s：达成" % tag)
		var labels: Array = w._right.get_children().filter(func(c) -> bool: return c is Label)
		t.eq((labels[1] as Label).text, w.verdict_line(), "%s：结论排在判定时刻下面第一行" % tag)
		sig = String(w.result["trial"]["sig"])
		t.check(_press(w.again_key) and String(w.result["trial"]["sig"]) == sig and bool(w.result["met"]), "%s：原条件重试：同样两场、同样结论" % tag)
		t.check(_press(w.first_keys["sword"]) and _chosen(w, T.S_RACK, "sword", "knife", 5) and _clean(w), "%s：先手点短剑：两件对调，结果清掉" % tag)
		t.check(_press(w.fight_key) and bool(w.result["met"]) and w.table_rows()[1] == [W.tx("row_left"), "0", "3"], "%s：短剑让给匕首也达标，剩 3" % tag)
		t.check(_press(w.undo_key) and _chosen(w, T.S_RACK, "knife", "sword", 5) and _clean(w), "%s：撤销回到匕首先" % tag)
		t.check(_press(w.second_keys["third"]) and _chosen(w, T.S_RACK, "knife", "third", 5) and _press(w.fight_key), "%s：换淬火匕首接手" % tag)
		t.eq(w.verdict_line(), W.tx("v_miss") % (W.tx("g_both_afford") % "5"), "%s：匕首 + 淬火匕首 耐力 5：两件都付得起" % tag)
		t.check(_press(w.second_keys["knife"]) and _chosen(w, T.S_RACK, "third", "knife", 5), "%s：接手点先手那件：两件对调" % tag)
		for _i in 10:
			w.step_stamina(1)
		t.check(w.stamina == T.STAMINA_MAX and w.more_key.disabled and not w.less_key.disabled, "%s：耐力到 9 为止，+1 键灭" % tag)
		t.check(_press(w.reset_key) and _chosen(w, T.S_RACK, "knife", "sword", 7) and _clean(w) and w.undo_key.disabled, "%s：重置回到样本起点，没有可撤销" % tag)
		# 边界样本
		t.check(_press(w.sample_keys[T.S_LATE]) and _clean(w) and w.list_text().contains(W.tx("f_weapon") % [sw, "5", "1.0001"])
			and w.list_text().contains(W.tx("f_weapon") % [kn, "2", "1.0000"]), "%s：晚一步：就绪写到调度步长" % tag)
		t.check(_press(w.fight_key) and w.at_line() == W.tx("a_apart") % [kn, "1.0000", sw, "1.0001"] and w.table_rows().is_empty(), "%s：不同一刻：写两件的调度时刻，没有对照表" % tag)
		t.check(_press(w.hint_key) and String(w.hint_lines()[0]).contains(W.tx("h_times") % [kn, "1.0000", sw, "1.0001"]), "%s：提示一级：调度时刻" % tag)
		t.check(_press(w.sample_keys[T.S_CROWD]) and _clean(w) and _press(w.fight_key), "%s：换样本清掉旧结果与提示" % tag)
		t.eq(w.verdict_line(), W.tx("v_miss") % (W.tx("g_third") % dg), "%s：三件同带：淬火匕首也要耐力" % tag)
		t.check(_press(w.sample_keys[T.S_AGAIN]) and _press(w.fight_key) and bool(w.result["met"]) and w.later_lines() == [W.tx("x_later") % ["2.00", W.tx("g_used")]],
			"%s：回耐：1 秒达标，2 秒写已让过" % tag)
		t.check(_press(w.try_key) and not w.goal_open and not w.result.is_empty() and w.verdict_line() == W.tx("v_folded"), "%s：收起目标：留对照、不给结论" % tag)
		# 提前退出：打过、开着提示时返回
		t.check(_press(w.try_key) and _press(w.sample_keys[T.S_RACK]) and _press(w.fight_key) and _press(w.hint_key), "%s：打过、开着提示" % tag)
		t.check(_press(w.back_key) and w.is_closed() and w.result.is_empty() and w.history.is_empty(), "%s：返回关窗，不留结果和撤销记录" % tag)
		t.check(opener.has_focus(), "%s：焦点交回打开它的键" % tag)
		_close(w)
		# 连开两次：第二次从头
		var w2: P07TrialSkillWindow = W.open(root)
		t.check(_chosen(w2, T.S_RACK, "knife", "sword", 7) and _clean(w2) and not w2.goal_open and w2.history.is_empty(), "%s：再开一次从头开始" % tag)
		# 只看不打
		t.check(_press(w2.sample_keys[T.S_LATE]) and _press(w2.less_key) and w2.result.is_empty(), "%s：只改选择不打" % tag)
		w2.close_window()
		_close(w2)
		t.check(opener.has_focus(), "%s：只看不打也交回焦点" % tag)
		t.eq(randi(), r0, "%s：全局随机流不动" % tag)
	# 原演练仍能单独运行
	UiText.lang = "zh"
	var yw: P07SkillYieldWindow = YW.open(root, "a1_five")
	var res: Dictionary = yw.fight()
	t.eq(String(res["yield"]["sig"]), String(P.play("a1_five")["yield"]["sig"]), "原让手演练窗单独打一场：与演练模块一致")
	t.eq(int(res["yield"]["account"]["yield_at"]), StatMath.from_float(1.0), "原演练仍在 1 秒让手")
	_close(yw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")


static func _state(w: P07TrialSkillWindow, step: String) -> void:
	w.reset()
	if not w.goal_open:
		w.toggle_goal()
	match step:
		"start":
			w.toggle_goal()
		"met":
			w.step_stamina(-2)
			w.fight()
		"hints":
			w.step_stamina(-4)
			w.fight()
			w.hint()
			w.hint()
		"late":
			w.pick_sample(T.S_LATE)
			w.fight()
			w.hint()
			w.hint()
		"crowd":
			w.pick_sample(T.S_CROWD)
			w.fight()
			w.hint()
		"again":
			w.pick_sample(T.S_AGAIN)
			w.fight()


static func frame_trial_skill_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T05 · 挑战窗中英 × 小中大：开局、达标、两级提示、晚一步、三件同带、回耐六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行和对照表在所在栏里；不横着滚")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialSkillWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "met", "hints", "late", "crowd", "again"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values() + w.first_keys.values() + w.second_keys.values() + [w.try_key, w.less_key, w.more_key]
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
				if w._grid != null:
					var g := w._grid.get_global_rect()
					var cells_out: Array = []
					for c in w._grid.get_children():
						if (c as Control).get_global_rect().end.x > g.end.x + 0.5:
							cells_out.append((c as Label).text)
					t.check(g.end.x <= right.end.x - W.PAD + 0.5 and cells_out.is_empty(), "%s %s：对照表与格子在右栏里" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
