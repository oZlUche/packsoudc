## P07-L2-04 held-rage practice window ([P07BruteDelayWindow]), zh and en: marked as practice; two groups (rhythm, edge
## cases) and their samples; in the rhythm group fast / slow striking and a full / early end; the real rage and boons by
## name; this fight's choice (keep as is, or hold half); Fight both shows every own hit as is and held side by side
## (stacks, held back, damage, change: 2 / 4 / 6 s 8 / 8 / 0 → 4 / 8 / 4, -0.8 / 0 / +0.8), the as-is fade before the
## next hit, then by time what was gained, split, brought in, faded or lost, the sum, the same gains / strikes / draws and
## the finding; no damage change claimed without a per-stack source; boons that change the clock close it; any change of
## choice clears the fight; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the
## per-hit table's cells inside the right column and not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_brute_delay_window.gd")
const E := preload("res://core/run/faith/p07_brute_delay_effect.gd")
const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## No doubled brackets and no literal doubled percent sign
static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%")


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _stacks(w: P07BruteDelayWindow, side: String) -> Array:
	return (w.result[side]["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["stacks"]))


static func _col(w: P07BruteDelayWindow, i: int) -> Array:
	return w.table_rows().map(func(r: Array) -> String: return String(r[i]))


static func frame_brute_delay_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-04 · 压怒演练窗（中、英）：标明演练；两组样本；节奏组可选快慢手与提前结束；真实怒气与恩赐名；保持原样或压一半；打一场对照逐击并排原样与压怒（2、4、6 秒 8、8、0 → 4、8、4，增量 -0.8、0、+0.8），原样散时下一击未到，按时间写得层、压下、进入、散去、作废，合计、得层出手抽取一样、发现；无增伤来源不写伤害变化；改计时的恩赐不开放；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5252)
		var r0 := randi()
		seed(5252)
		var w: P07BruteDelayWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.group, w.scene, w.rhythm, w.length, w.choice, w.result], [P.GROUP_A1, "a1_fast", P.RHYTHM_FAST, P.LENGTH_FULL, W.HOLD, {}],
			"%s：节奏组、8 层、快手、打满、压一半，还没打" % lang)
		t.eq([w.group_keys.size(), w.scene_keys.size(), w.rhythm_keys.size(), w.length_keys.size(), w.choice_keys.size()], [2, 3, 2, 2, 2],
			"%s：两组、三个样本、两种出手、两种时长、两种做法" % lang)
		t.check((w.group_keys[P.GROUP_A1] as Button).button_pressed and (w.rhythm_keys[P.RHYTHM_FAST] as Button).button_pressed
			and (w.length_keys[P.LENGTH_FULL] as Button).button_pressed and (w.choice_keys[W.HOLD] as Button).button_pressed, "%s：选中的键按下" % lang)
		var list := w.list_text()
		t.check(list.contains(W.tx("f_rage") % ["2", "4"]) and list.contains(W.tx("f_per") % "0.5") and list.contains(W.tx("f_cards") % W.card("temper")),
			"%s：真实怒气每 2 点生命 1 层、4 秒、每层 +0.5%%，恩赐 %s" % [lang, W.card("temper")])
		t.check(list.contains(W.tx("r_1") % "2") and list.contains(W.tx("r_3") % W.card("blood")) and w.report_text().contains(W.tx("e_none")),
			"%s：左栏三行规则，右栏提示怎么打" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result.has("base") and w.result.has("held"), "%s：两场都打了" % lang)
		if not w.result.has("held"):
			_close(w)
			continue
		t.eq([_stacks(w, "base").slice(0, 3), _stacks(w, "held").slice(0, 3)], [[8, 8, 0], [4, 8, 4]], "%s：2、4、6 秒 8、8、0 → 4、8、4" % lang)
		t.eq(_col(w, 3).slice(0, 3), ["-0.8", "0", "+0.8"], "%s：逐击增量 -0.8、0、+0.8" % lang)
		t.eq(_col(w, 2)[0], W.tx("c_hit") % ["4", "40.8"] + W.tx("c_wait") % "4", "%s：2 秒那下写出生效 4 层、暂存 4 层" % lang)
		var lines := P.lines(w.result["held"], E.A_HIT)
		var changes: Array = w.hit_rows().map(func(r: Dictionary) -> int: return int(r["change"]))
		t.eq(changes, lines.map(func(l: Dictionary) -> int: return int(l["delta"])), "%s：两场实测的差就是压怒自己算的增量" % lang)
		var text := w.report_text()
		t.check(text.contains(W.tx("l_split") % ["1.0", "4", "5.0", "4", "3.0"]) and text.contains(W.tx("l_enter") % ["3.0", "4", "7.0"])
			and text.contains(W.tx("l_now_end") % "5.0") and text.contains(W.tx("l_held_end") % "7.0"), "%s：按时间写压下、进入、两段各自散去" % lang)
		t.check(text.contains(W.tx("l_plain") % ["5.0", "6.0"]), "%s：原样怒气 5 秒散时，下一击 6 秒还没到" % lang)
		t.check(text.contains(W.tx("v_found") % ["6.0", W.really({"lost": _fp(0.8)})]) and text.contains(W.tx("sum") % ["0.8", "0.8", W.tx("n_even")]), "%s：6 秒那一击多打 0.8：发现；合计打平" % lang)
		t.check(text.contains(w.check_line()) and w.check_line() == W.tx("chk_ok"), "%s：得层、出手、随机一样" % lang)
		t.check(text.contains(W.tx("h_mine") % W.tx("h_held")) and not text.contains(W.tx("h_mine") % W.tx("h_keep")), "%s：压怒一栏标为你的选择" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有重复括号或双百分号" % lang)
		(w.rhythm_keys[P.RHYTHM_SLOW] as Button).pressed.emit()
		t.eq([w.rhythm, w.result], [P.RHYTHM_SLOW, {}], "%s：改慢手，结果清掉" % lang)
		t.check(w.list_text().contains(W.tx("f_weapon").split("%")[0]) and w.list_text().contains("2.6"), "%s：武器写成每 2.6 秒" % lang)
		w.fight_key.pressed.emit()
		t.eq([_stacks(w, "base"), _stacks(w, "held")], [[8, 0, 0], [4, 4, 0]], "%s：慢手 8、0 → 4、4" % lang)
		t.check(w.report_text().contains(W.tx("v_found") % ["5.2", W.really({"lost": _fp(0.8)})]), "%s：慢手 5.2 秒发现" % lang)
		(w.length_keys[P.LENGTH_EARLY] as Button).pressed.emit()
		t.eq([w.rhythm, w.length, w.result], [P.RHYTHM_SLOW, P.LENGTH_EARLY, {}], "%s：改提前结束，出手不变，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(_stacks(w, "held") == [4] and text.contains(W.tx("v_no_hit")) and text.contains(W.tx("n_down") % "0.8"), "%s：慢手又提前结束：只出手一次，如实写净少 0.8" % lang)
		t.eq(_col(w, 1)[-1], W.tx("c_full") % "4.5", "%s：结局写所选的 4.5 秒" % lang)
		(w.scene_keys["a1_odd"] as Button).pressed.emit()
		t.eq([w.scene, w.rhythm, w.length, w.choice, w.result], ["a1_odd", P.RHYTHM_FAST, P.LENGTH_FULL, W.HOLD, {}], "%s：换样本：快手、打满、压一半，结果清掉" % lang)
		(w.length_keys[P.LENGTH_EARLY] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_split") % ["1.0", "3", "5.0", "2", "3.0"]) and _stacks(w, "held") == [3, 5] and text.contains(W.tx("n_down") % "0.4"),
			"%s：奇数 5 层即用 3、暂存 2，来不及出手：净少 0.4" % lang)
		(w.scene_keys["a1_bare"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("f_no_cards")), "%s：没有恩赐写明" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.eq(_col(w, 3).slice(0, 3), [W.tx("c_none"), W.tx("c_none"), W.tx("c_none")], "%s：无增伤来源：增量一栏不写数" % lang)
		t.check(_stacks(w, "held").slice(0, 3) == [4, 8, 4] and text.contains(W.tx("v_bare")) and not text.contains(W.tx("sum").split("%")[1].substr(1)),
			"%s：层数照样 4、8、4；没有合计，说明没有按怒气增伤的效果" % lang)
		(w.scene_keys["a1_fast"] as Button).pressed.emit()
		(w.choice_keys[W.KEEP] as Button).pressed.emit()
		t.eq([w.choice, w.result], [W.KEEP, {}], "%s：改成保持原样，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("v_keep")) and text.contains(W.tx("h_mine") % W.tx("h_keep")) and not text.contains(W.tx("h_mine") % W.tx("h_held")),
			"%s：保持原样：说明这一战不压，原样一栏标为你的选择" % lang)
		(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
		t.eq([w.group, w.scene, w.scene_keys.size(), w.rhythm_keys.size(), w.length_keys.size()], [P.GROUP_A2, "a2_block", P.A2_SCENES.size(), 0, 0],
			"%s：边界组：十个样本，没有节奏选项" % lang)
		t.check(w.list_text().contains(W.sample_name("a2_blood")) and W.sample_name("a2_blood").contains(W.card("blood")), "%s：样本用真实恩赐名" % lang)
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("l_split") % ["1.4", "5", "5.4", "5", "3.4"]) and w.result["held"]["gains"] == [[_fp(1.4), 10]],
			"%s：第一下全挡不算；1.4 秒得 10 层，压 5 / 5" % lang)
		(w.scene_keys["a2_second"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_skip_one") % ["1.0", "1"]) and text.contains(W.tx("l_split") % ["1.4", "3", "5.4", "3", "3.4"]), "%s：只一层不压，第二笔才压" % lang)
		(w.scene_keys["a2_overlap"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("l_gain") % ["2.0", "4"]) and _stacks(w, "held") == [4, 12, 8, 0], "%s：两笔重叠，后一笔走自己的时钟" % lang)
		(w.scene_keys["a2_dead"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_lapse_dead") % ["2.4", "4"]) and text.contains(W.tx("c_me_down") % "2.4") and text.contains(W.tx("v_not_in")), "%s：进入前倒下：作废" % lang)
		(w.scene_keys["a2_end"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_lapse_end") % ["2.0", "4"]) and text.contains(W.tx("v_not_in")), "%s：提前打完：没进入，不带到下一战" % lang)
		(w.scene_keys["a2_blood"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("chk_strikes") % [W.card("blood"), "1"]), "%s：以血还血两场都出手一次" % lang)
		(w.scene_keys["a2_lasting"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_closed") % (W.tx("x_refresh") % W.card("lasting"))) and text.contains(W.tx("chk_same")) and w.verdict_line() == "",
			"%s：%s改计时：不开放，两场一模一样" % [lang, W.card("lasting")])
		(w.scene_keys["a2_linger"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("l_closed") % (W.tx("x_linger") % W.card("linger"))), "%s：%s到期再生：不开放" % [lang, W.card("linger")])
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.choice, w.result], ["a2_linger", W.HOLD, {}], "%s：重新开始：同一样本，做法回到压一半" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_brute_delay_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-04 · 压怒演练窗中英 × 小中大：开场、快手打完、边界恰逢到期打完、怒意延绵打完四个状态下，键都不截字、都在窗口和所在栏里；逐击表每格在右栏里、同一行的格互不重叠、不截字；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07BruteDelayWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "fast", "edge", "lasting"]:
				match step:
					"fast":
						w.fight_key.pressed.emit()
					"edge":
						(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
						(w.scene_keys["a2_edge"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"lasting":
						(w.scene_keys["a2_lasting"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.group_keys.values() + w.scene_keys.values() + w.rhythm_keys.values() + w.length_keys.values() + w.choice_keys.values()
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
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
				t.eq(wide, [], "%s %s：左栏的键不伸出栏外" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children():
					var g := (c as Control).get_global_rect()
					if g.end.x > right.end.x + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：右栏每行不伸出栏外" % [tag, step])
				if step != "start":
					var want := 4 * (1 + w.table_rows().size())
					t.check(w._grid != null and w._grid.get_child_count() == want, "%s %s：逐击表四列 %d 格" % [tag, step, want])
					if w._grid == null:
						continue
					var bad: Array = []
					var cells := w._grid.get_children()
					for i in cells.size():
						var g := (cells[i] as Control).get_global_rect()
						if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
							bad.append((cells[i] as Label).text)
						if i % 4 > 0 and g.position.x < (cells[i - 1] as Control).get_global_rect().end.x - 0.5:
							bad.append("%s / %s" % [(cells[i - 1] as Label).text, (cells[i] as Label).text])
						var lb := cells[i] as Label
						if lb.get_line_count() > 0 and lb.get_minimum_size().y > g.size.y + 0.5:
							bad.append("cut: " + lb.text)
					t.eq(bad, [], "%s %s：逐击表每格在右栏里、同一行互不重叠、不截字" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
