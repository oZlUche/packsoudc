## P07-L2-02 sun carry-the-light practice window ([P07SunCarryWindow]), zh and en: marked as practice; two groups (one
## weapon day to night, two weapons in turn) and their samples; the receiver (the pair: either weapon, the heavier one
## first); this fight's choice (keep as is, or give up the day bonus once); Fight both shows the same fight as is and
## carried side by side (the borrowed 40 / 80: 46 / 40 by day, 80 / 86 at night), then by time what was given, passed,
## taken or lost and why, the sum, how the fight ended, the same strikes and draws, the finding; any change of choice
## clears the fight; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the
## side-by-side table's cells inside the right column and not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_sun_carry_window.gd")
const C := preload("res://core/run/faith/p07_sun_carry.gd")
const P := preload("res://core/run/faith/p07_sun_carry_practice.gd")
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


## [param base] with the basic day bonus on top
static func _day(base: float) -> int:
	return StatMath.mul(_fp(base), StatMath.ONE + StatMath.from_percent(int(roundf(C.basic()))))


static func _row(w: P07SunCarryWindow, key: String) -> Array:
	for row in w.table_rows():
		if String(row[0]) == W.tx(key):
			return [String(row[1]), String(row[2])]
	return []


static func _net(w: P07SunCarryWindow) -> int:
	var acc: Dictionary = w.result["carry"]["account"]
	return int(acc["gain"]) + int(acc["loss"])


static func frame_sun_carry_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-02 · 借明演练窗（中、英）：标明演练；两组样本；接收者（两件时默认重的那件）；保持原样或让出一次；打一场对照并排列原样与借明（借样日 46 / 40、夜 80 / 86），按时间写让出、放过、拿到、作废及原因，合计、结局、出手与随机不变、发现；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5252)
		var r0 := randi()
		seed(5252)
		var w: P07SunCarryWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.group, w.scene, w.recv, w.choice, w.result], [P.GROUP_SINGLE, "s_even", "a", W.CARRY, {}], "%s：单件、常规对手、唯一的接收者、让出，还没打" % lang)
		t.eq([w.group_keys.size(), w.scene_keys.size(), w.recv_keys.size(), w.choice_keys.size()], [2, P.SINGLE_SCENES.size(), 1, 2], "%s：两组、单件四个样本、一个接收者、两种做法" % lang)
		t.check((w.group_keys[P.GROUP_SINGLE] as Button).button_pressed and (w.choice_keys[W.CARRY] as Button).button_pressed and (w.recv_keys["a"] as Button).button_pressed,
			"%s：选中的键按下" % lang)
		var basic := W.num(_fp(C.basic()))
		t.check(w.report_text().contains(W.tx("e_none")) and w.list_text().contains(W.tx("r_1") % basic) and w.list_text().contains(W.tx("r_3")),
			"%s：右栏提示怎么打，左栏三行规则（基础 %s%%）" % [lang, basic])
		(w.group_keys[P.GROUP_PAIR] as Button).pressed.emit()
		t.eq([w.group, w.scene, w.recv, w.result], [P.GROUP_PAIR, "p_a1", "b", {}], "%s：两件交替：借样开场，接收者默认重的那件" % lang)
		t.eq([w.scene_keys.size(), w.recv_keys.size()], [P.PAIR_SCENES.size(), 2], "%s：两件五个样本、两个接收者" % lang)
		t.check(w.list_text().contains(W.tx("f_borrowed")), "%s：借样标明借来的数字" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result.has("keep") and w.result.has("carry"), "%s：两场都打了" % lang)
		if not w.result.has("carry"):
			_close(w)
			continue
		t.eq(_row(w, "row_day"), [W.num(_day(40.0)), W.num(_fp(40.0))], "%s：白昼第一下 原样 %s、借明 %s" % [lang, W.num(_day(40.0)), W.num(_fp(40.0))])
		t.eq(_row(w, "row_night"), [W.num(_fp(80.0)), W.num(_fp(80.0) + _day(40.0) - _fp(40.0))], "%s：接收者夜里第一下 原样 80、借明 86" % lang)
		t.eq(_row(w, "row_dealt")[0], _row(w, "row_dealt")[1], "%s：防御相同：共打出一样，不加码" % lang)
		var text := w.report_text()
		var first_give: Dictionary = (w.result["carry"]["account"]["gives"] as Array)[0]
		var give_line := W.tx("l_give") % [W.secs(int(first_give["t"])), w.weapon_name("a"), W.num(_day(40.0) - _fp(40.0)), W.num(_day(40.0)), W.num(_fp(40.0))]
		t.check(text.contains(give_line), "%s：按时间写白昼让出：%s" % [lang, give_line])
		t.check(text.contains(W.tx("n_even")) and text.contains(W.tx("v_found") % W.num(int(w.result["carry"]["account"]["gain"]))), "%s：合计打平，夜里真的多打：发现" % lang)
		t.check(text.contains(w.check_line()) and w.check_line() != W.tx("chk_bad"), "%s：两场出手和随机一样，黑夜急速没变" % lang)
		t.check(text.contains(W.tx("h_mine") % W.tx("h_carry")) and not text.contains(W.tx("h_mine") % W.tx("h_keep")), "%s：借明一栏标为你的选择" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有重复括号或双百分号" % lang)
		(w.recv_keys["a"] as Button).pressed.emit()
		t.eq([w.recv, w.result], ["a", {}], "%s：改接收者，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_pass") % [W.secs(_fp(7.0)), w.weapon_name("b")]), "%s：别的件夜里先打中：放过，不截走" % lang)
		t.eq(_row(w, "row_night"), [W.num(_fp(40.0)), W.num(_day(40.0))], "%s：轻的那件夜里拿到：40 → 46" % lang)
		(w.choice_keys[W.KEEP] as Button).pressed.emit()
		t.eq([w.choice, w.result], [W.KEEP, {}], "%s：改成保持原样，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("v_keep")) and text.contains(W.tx("h_mine") % W.tx("h_keep")) and not text.contains(W.tx("h_mine") % W.tx("h_carry")),
			"%s：保持原样：说明这一战不让出，原样一栏标为你的选择" % lang)
		(w.scene_keys["p_short"] as Button).pressed.emit()
		t.eq([w.scene, w.recv, w.choice, w.result], ["p_short", "b", W.CARRY, {}], "%s：换样本：接收者和做法回到首选，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		var keep_at := int(w.result["keep"]["dead_at"])
		var carry_at := int(w.result["carry"]["dead_at"])
		t.check(keep_at >= 0 and carry_at > keep_at and text.contains(W.tx("o_later") % W.secs(carry_at - keep_at)), "%s：白昼就打完：借明让对手晚倒下" % lang)
		t.check(text.contains(W.tx("l_lapse_end").split("%")[1].substr(1)) and text.contains(W.tx("v_lost")), "%s：让出的到战斗结束没用上：作废，不算发现" % lang)
		(w.scene_keys["p_guard"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(_net(w) < 0 and text.contains(W.tx("n_down") % W.num(-_net(w))), "%s：夜里格挡更高：如实写净少 %s" % [lang, W.num(-_net(w))])
		t.check(text.contains(W.tx("l_same")), "%s：被挡下的那一下写明" % lang)
		var acc: Dictionary = w.result["carry"]["account"]
		var sum := W.tx("sum") % [W.num(-int(acc["loss"])), W.num(int(acc["gain"])), W.tx("n_down") % W.num(-_net(w))]
		t.check(int(acc["gain"]) != -int(acc["loss"]) and text.contains(sum), "%s：合计先写白昼少打、再写夜里多打：%s" % [lang, sum])
		(w.group_keys[P.GROUP_SINGLE] as Button).pressed.emit()
		(w.scene_keys["s_short"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_over")) and not text.contains(W.tx("l_same")) and text.contains(W.tx("v_over")), "%s：那一下对手照样倒下：不写成被挡" % lang)
		(w.scene_keys["s_guard"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_same")) and not text.contains(W.tx("l_over")) and text.contains(W.tx("v_zero")), "%s：拿到了可被挡下：不算发现" % lang)
		(w.scene_keys["s_drained"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("f_stamina").split("%")[0]), "%s：耐力见底：写出你的耐力" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_idle")) and text.contains(W.tx("v_lost")), "%s：夜里一直停手，又到白昼作废" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.recv, w.choice, w.result], ["s_drained", "a", W.CARRY, {}], "%s：重新开始：同一样本，选择回到首选" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_sun_carry_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-02 · 借明演练窗中英 × 小中大：开场、借样打完、保持原样打完、单件格挡打完四个状态下，键都不截字、都在窗口和所在栏里；对照表每格在右栏里、同一行的格互不重叠；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07SunCarryWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "borrowed", "keep", "guard"]:
				match step:
					"borrowed":
						(w.group_keys[P.GROUP_PAIR] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"keep":
						(w.choice_keys[W.KEEP] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"guard":
						(w.group_keys[P.GROUP_SINGLE] as Button).pressed.emit()
						(w.scene_keys["s_guard"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.group_keys.values() + w.scene_keys.values() + w.recv_keys.values() + w.choice_keys.values()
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
					t.check(w._grid != null and w._grid.get_child_count() == 15, "%s %s：对照表三列五行" % [tag, step])
					if w._grid == null:
						continue
					var bad: Array = []
					var cells := w._grid.get_children()
					for i in cells.size():
						var g := (cells[i] as Control).get_global_rect()
						if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
							bad.append((cells[i] as Label).text)
						if i % 3 > 0 and g.position.x < (cells[i - 1] as Control).get_global_rect().end.x - 0.5:
							bad.append("%s / %s" % [(cells[i - 1] as Label).text, (cells[i] as Label).text])
						var lb := cells[i] as Label
						if lb.get_line_count() > 0 and lb.get_minimum_size().y > g.size.y + 0.5:
							bad.append("cut: " + lb.text)
					t.eq(bad, [], "%s %s：对照表每格在右栏里、同一行互不重叠、不截字" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
