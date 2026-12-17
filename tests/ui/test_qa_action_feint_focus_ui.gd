## QA-Action-Feint「A2 范围通过，键盘可达性保留」（修复线，沿用 #1597 的签焦点框）：L2-13 演练窗能按的签拿键盘焦点、拿着画金框，
## 置灰的签不拿（Tab 走得到的 = 能提交的）。失手路线只剩开战与假退：两键都能 Tab 到；Tab 移焦点不选、不发、演练状态不变；
## 在假退上按回车 = 选它（出确认栏、还没发），列表重建后焦点留在假退上；别处新做的石片签照旧不拿焦点
extends RefCounted

const W := preload("res://ui/game/p07_action_choice_window.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const U := preload("res://tests/ui/test_p07_action_choice_ui.gd")


## Tab = ui_focus_next; Enter = ui_accept on the focused button
static func _tab(w: P07ActionChoiceWindow) -> void:
	var f := w.get_viewport().gui_get_focus_owner()
	var n := f.find_next_valid_focus() if f != null else null
	if n != null:
		n.grab_focus()


static func _enter(w: P07ActionChoiceWindow) -> void:
	var f := w.get_viewport().gui_get_focus_owner() as BaseButton
	if f != null and not f.disabled:
		f.pressed.emit()


static func _focus_name(w: P07ActionChoiceWindow) -> String:
	var f := w.get_viewport().gui_get_focus_owner()
	var chips := w.chips()
	for k in chips:
		if chips[k] == f:
			return String(k)
	return ""


static func frame_action_feint_focus(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Feint · L2-13 演练窗的签（中、英，小、大号）：能按的拿焦点画金框、置灰的不拿；失手路线开战与假退都能 Tab 到；Tab 不选不发；回车选假退出确认栏，焦点留在假退；别处石片签不变")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	U._mute(root, true)
	var plain := StoneChip.make("x", func() -> void: pass) as StoneChip
	t.eq([plain.focus_mode, plain.has_focus_ring()], [Control.FOCUS_NONE, false], "别处的石片签：不拿焦点、没有焦点框")
	plain.free()
	for size in ["small", "large"]:
		UiTheme.set_text_size(StringName(size))
		UiTheme.refresh()
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var tag := "%s %s" % [lang, size]
			var w: P07ActionChoiceWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开窗" % tag)
				continue
			var chips := w.chips()
			var bad: Array[String] = []
			for k in chips:
				var b := chips[k] as StoneChip
				var want := Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
				if b.focus_mode != want or b.has_focus_ring() == b.disabled:
					bad.append(String(k))
			t.check(chips.size() >= 10 and bad.is_empty(), "%s：初到 %d 个签，能按的拿焦点、灰的不拿（不符：%s）" % [tag, chips.size(), ", ".join(bad)])
			w.pick_route("caught")
			t.check(w.practice.stage() == R.ST_FORCED and U._on(w.act_keys, R.A_FIGHT) and U._on(w.act_keys, R.A_FEINT), "%s：失手路线，开战与假退可按" % tag)
			var acts := {}
			for k in w.act_keys:
				var b := w.act_keys[k] as StoneChip
				if is_instance_valid(b):
					acts[String(k)] = [b.disabled, b.focus_mode]
			t.check(acts.keys().all(func(k: String) -> bool: return (acts[k][1] == Control.FOCUS_ALL) == (not acts[k][0])), "%s：行动键可聚焦 = 可按（%s）" % [tag, str(acts)])
			var before := [String(w.st["sel"]), w.practice.to_dict()]
			(w.act_keys[R.A_FIGHT] as Control).grab_focus()
			var seen: Array[String] = [_focus_name(w)]
			for i in 12:
				_tab(w)
				seen.append(_focus_name(w))
			t.check(seen.has("a" + R.A_FEINT) and seen.has("a" + R.A_FIGHT), "%s：Tab 一路走得到开战与假退（%s）" % [tag, ", ".join(seen)])
			t.check(seen.all(func(n: String) -> bool: return n == "" or not (w.chips()[n] as Button).disabled), "%s：Tab 走到的签都能按" % tag)
			t.eq([String(w.st["sel"]), w.practice.to_dict()], before, "%s：移了 12 次焦点：没选、没发，演练状态不变" % tag)
			var old := w.act_keys[R.A_FEINT] as StoneChip
			old.grab_focus()
			_enter(w)
			var now := w.act_keys.get(R.A_FEINT, null) as StoneChip
			t.check(String(w.st["sel"]) == R.A_FEINT and not w.confirm_keys.is_empty() and now != null and now != old and now.has_focus() and now._state() == "on",
				"%s：在假退上按回车：选中、出确认栏，列表重建后焦点仍在假退（已选深石）" % tag)
			t.eq(w.practice.to_dict(), before[1], "%s：选中只是出确认栏，还没发出" % tag)
			U._close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	U._mute(root, false)
