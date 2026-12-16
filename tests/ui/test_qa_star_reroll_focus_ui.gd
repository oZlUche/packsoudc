## QA-Star-Reroll「L2-07 演练键盘焦点」（修复线，沿用 #1577 的签焦点框）：改星演练窗的石签能拿键盘焦点、拿着画金框；
## 已选 = 深石浅字、悬停 = 悬停石片、焦点 = 金框，三者分得开；Tab 移焦点不改选、不扣次；回车选中后列表重建，焦点留在同一个签上；
## 别处新做的石片签照旧不拿焦点（不改全局）
extends RefCounted

const W := preload("res://ui/game/p07_star_reroll_window.gd")
const T := preload("res://tests/ui/test_p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")


## Keyboard, by focus: Tab moves the focus to the next control that takes it (as ui_focus_next does); Enter presses the one
## that has it (as ui_accept does on a button). The chips live in the window's own viewport
static func _tab(w: P07StarRerollWindow) -> void:
	var f := w.get_viewport().gui_get_focus_owner()
	var n := f.find_next_valid_focus() if f != null else null
	if n != null:
		n.grab_focus()


static func _enter(w: P07StarRerollWindow) -> void:
	var f := w.get_viewport().gui_get_focus_owner() as BaseButton
	if f != null and not f.disabled:
		f.pressed.emit()


static func _focus_name(w: P07StarRerollWindow) -> String:
	var f := w.get_viewport().gui_get_focus_owner()
	var chips := w.chips()
	for k in chips:
		if chips[k] == f:
			return String(k)
	return ""


static func frame_star_reroll_focus(t: TestCase, root: Window) -> void:
	t.begin("QA-Star-Reroll · 改星演练窗的签（中、英，小、大号）：都能拿焦点、拿着画金框；已选深石浅字；Tab 移焦点不改选、不扣次；回车选中后焦点留在同一个签上；别处的石片签不变")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	T._mute(root, true)
	var plain := StoneChip.make("x", func() -> void: pass) as StoneChip
	t.eq([plain.focus_mode, plain.has_focus_ring()], [Control.FOCUS_NONE, false], "别处的石片签：不拿焦点、没有焦点框")
	plain.free()
	for size in ["small", "large"]:
		UiTheme.set_text_size(StringName(size))
		UiTheme.refresh()
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var tag := "%s %s" % [lang, size]
			var w: P07StarRerollWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开窗" % tag)
				continue
			var chips := w.chips()
			t.check(chips.size() >= 10 and chips.values().all(func(b) -> bool: return (b as StoneChip).has_focus_ring() and (b as Control).focus_mode == Control.FOCUS_ALL),
				"%s：样图、质变位、能改的点、走一步、下一章的签（%d 个）都能拿焦点" % [tag, chips.size()])
			t.check(T._press(w, w.target_keys, 1), "%s：点 1 号" % tag)
			var on := w.target_keys[1] as StoneChip
			var off := w.target_keys[5] as StoneChip
			t.eq([on._state(), on._colors["on"], off._state() != "on"], ["on", W.INK, true], "%s：1 号已选（深石浅字），5 号没选" % tag)
			var before := [w.target, w.sample, w.practice.left(), w.practice.to_dict()]
			off.grab_focus()
			t.check(off.has_focus() and (w.target_keys[1] as StoneChip)._state() == "on", "%s：焦点到 5 号：金框在 5 号，1 号仍是已选" % tag)
			var moved: Array[String] = []
			for i in 3:
				_tab(w)
				moved.append(_focus_name(w))
			t.check(moved[0] != "t5" and moved.all(func(n: String) -> bool: return n != ""), "%s：Tab 往下移焦点，一路在签上（%s）" % [tag, ", ".join(moved)])
			t.eq([w.target, w.sample, w.practice.left(), w.practice.to_dict(), (w.target_keys[1] as StoneChip)._state()], before + ["on"],
				"%s：移了三次焦点：没改选、没扣次、演练状态不变，1 号仍是已选" % tag)
			off.grab_focus()
			_enter(w)
			var now := w.target_keys.get(5, null) as StoneChip
			t.check(w.target == 5 and now != null and now != off and now.has_focus() and now._state() == "on" and (w.target_keys[1] as StoneChip)._state() != "on",
				"%s：在 5 号上按回车：选 5 号，列表重建，焦点还在 5 号签上，1 号不再是已选" % tag)
			t.eq(w.practice.left(), before[2], "%s：选点只是看，不扣次" % tag)
			var sample := w.sample_keys[M.BATTLE_ONLY] as StoneChip
			sample.grab_focus()
			_enter(w)
			t.check(w.sample == M.BATTLE_ONLY and _focus_name(w) == "s" + String(M.BATTLE_ONLY), "%s：在样图签上按回车：换样图，焦点留在这个样图签" % tag)
			T._close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	T._mute(root, false)
