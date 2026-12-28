## MOD-02 bag plan panel ([P07BagPlanWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## Sun with nothing chosen, focus on [Meet the foe]; a sword chosen by the keyboard; three fights set up once (the bag,
## a change for fight 2 only, fight 3 falls back) with one confirm each; a same-named swap is not taken; clear and
## undo; faith change keeps the other plan; the Hunt's preferences in order, another foe drops the old change; save and
## read back changes nothing; back (key or pad) closes and gives the opener its focus back; opening twice starts fresh;
## uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways.
extends RefCounted

const W := preload("res://ui/game/p07_bag_plan_window.gd")
const B := preload("res://core/run/p07/p07_bag_plan.gd")
const R := preload("res://core/run/p07/p07_bag_plan_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const S1 := R.UID_FIRST + 1
const S2 := R.UID_FIRST + 2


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


static func _press(w: P07BagPlanWindow, nm: String) -> bool:
	var b := w.find_key(nm)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## QA-Trial-Viewport MOD-02 (local copy of the shared rule, 推进/验证方式.md#window-input): under --headless the
## engine leaves a popup_centered sub-window at 1x1, so the scaled content transform is singular and push_input
## reports det == 0. Only headless and only a degenerate window gets the size open() asked for; a real size is kept.
static func _fit(w: Window) -> void:
	if _keys_ok(w) or DisplayServer.get_name() != "headless":
		return
	var avail := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	w.position = Vector2i((avail - Vector2(w.size)) * 0.5)


## Keys only go in through a real-sized window with an invertible transform
static func _keys_ok(w: Window) -> bool:
	return w.size.x > 1 and w.size.y > 1 and w.get_final_transform().determinant() != 0.0


static func _key(w: Window, action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		w.push_input(ev)


static func _focus(w: P07BagPlanWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _row(w: P07BagPlanWindow, a: String) -> Dictionary:
	return B.row_of(R.resolved(w.state), a)


static func frame_bag_plan_flow(t: TestCase, root: Window) -> void:
	t.begin("MOD-02 · 背包预设面板（中、英，按键）：标明演练；开局日神未指定、焦点在遇敌；键盘指定 2 号短剑；三场只配一次（背包 / 第二场本场改 / 第三场退回原规则），每场确认一次；换同名不沿用；清空与撤销；改信保留另一神的预设；狩猎偏好按先后，换对手后本场改动作废；存档读回不变；返回与手柄返回交回焦点；两次打开都是新起点")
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
		seed(7302)
		var r0 := randi()
		seed(7302)
		var tag: String = lang
		for n in 2:
			opener.grab_focus()
			var w: P07BagPlanWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出面板" % tag)
				continue
			_fit(w)
			t.check(_keys_ok(w), "%s 第 %d 次打开：送键前窗口有实际尺寸、变换可逆（%s，%s）" % [tag, n + 1, w.size, w.get_final_transform()])
			t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.state == R.fresh() and w.refused == "",
				"%s 第 %d 次打开：标明演练，新起点" % [tag, n + 1])
			t.eq([_row(w, B.SUN)["why"], _focus(w)], [B.W_NO_BATTLE, "meet"], "%s：未遇敌只记预设，焦点在遇敌" % tag)
			if n == 1:
				_key(w, "ui_cancel")
				t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
				_close(w)
				continue
			w.find_key("choose:%d" % S2).grab_focus()
			_key(w, "ui_accept")
			t.eq([int(w.state["intents"]["sun"]["uid"]), _focus(w)], [S2, "choose:%d" % S2], "%s：键盘指定 2 号，焦点不动" % tag)
			_press(w, "meet")
			t.check(_row(w, B.SUN)["source"] == B.SRC_BAG and _focus(w) == "start", "%s：第一场用背包预设，焦点到开战" % tag)
			_press(w, "start")
			_press(w, "meet")
			_press(w, "use:%d" % S1)
			t.eq([int(_row(w, B.SUN)["value"]["uid"]), _row(w, B.SUN)["source"]], [S1, B.SRC_OVERRIDE], "%s：第二场本场改用 1 号" % tag)
			_press(w, "start")
			_press(w, "meet")
			t.eq([_row(w, B.SUN)["use"], _row(w, B.SUN)["why"]], [false, "always_day"], "%s：第三场黑夜不会来，退回原规则并说明" % tag)
			_press(w, "start")
			var log_: Array = w.state["log"]
			t.eq(log_.map(func(e): return [B.row_of(e["rows"], B.SUN)["source"], e["clicks"]]),
				[[B.SRC_BAG, 1], [B.SRC_OVERRIDE, 1], [B.SRC_RULE, 1]], "%s：三场只配一次，每场确认一次" % tag)
			t.check(w.report_text().contains(W.tx("g_log")), "%s：右栏列出三场" % tag)
			w.reset()
			_press(w, "choose:%d" % S2)
			_press(w, "swap:%d" % S2)
			_press(w, "meet")
			t.eq(_row(w, B.SUN)["why"], B.W_GONE, "%s：换成同名另一把不沿用" % tag)
			_press(w, "start")
			_press(w, "choose:%d" % S1)
			_press(w, "clear")
			_press(w, "undo")
			t.eq(int(w.state["intents"]["sun"]["uid"]), S1, "%s：清空后撤销回来" % tag)
			_press(w, "faith:hunt")
			t.eq(_row(w, B.SUN)["why"], B.W_LOCKED, "%s：改信狩猎，日神预设保留不用" % tag)
			w.reset()
			_press(w, "faith:hunt")
			_press(w, "main:regen")
			_press(w, "second:armor")
			_press(w, "second:tempo")
			t.check(w.find_key("second:armor").text == W.tx("order") % [W.mark_text("armor"), 1], "%s：偏好键标出先后" % tag)
			_press(w, "meet")
			t.eq(_row(w, B.HUNT)["value"], {"main": "regen", "second": "armor"}, "%s：狩猎第一场按偏好" % tag)
			_press(w, "start")
			_press(w, "meet")
			_press(w, "split:armor:tempo")
			_press(w, "alt")
			t.check(_row(w, B.HUNT)["value"] == {"main": "regen", "second": "tempo"} and _row(w, B.HUNT)["source"] == B.SRC_BAG,
				"%s：换了对手，本场改动作废，按背包偏好重验" % tag)
			var before: Dictionary = w.state.duplicate(true)
			_press(w, "save")
			t.eq(w.state, before, "%s：存档读回不变" % tag)
			w.close_window()
			t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
			_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07BagPlanWindow, step: String) -> void:
	w.reset()
	if step.begins_with("hunt"):
		w.faith(R.HUNT)
		w.mark("regen", false)
		w.mark("armor", true)
	else:
		w.choose(S2)
	match step:
		"sun_fight", "hunt_fight":
			w.meet()
		"sun_change":
			w.meet()
			w.change(R.SUN, {"uid": S1})
		"sun_done":
			for _k in 3:
				w.meet()
				w.begin_fight()
		"hunt_alt":
			w.meet()
			w.begin_fight()
			w.meet()
			w.other_foe()


static func frame_bag_plan_fit(t: TestCase, root: Window) -> void:
	t.begin("MOD-02 · 背包预设面板中英 × 小中大：开局、日神遇敌、本场改动、三场打完、狩猎遇敌、狩猎换对手六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07BagPlanWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "sun_fight", "sun_change", "sun_done", "hunt_fight", "hunt_alt"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.keys.values()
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
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x - W.PAD + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var spill: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (right if w._right.is_ancestor_of(c) else list).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
