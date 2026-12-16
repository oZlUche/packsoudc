## QA-Faithless-Scout（修复线，裁定 2026-12-16）：安德烈乌斯先手与假退演练窗的签：选中用浅字（未选、悬停、不可用字色不动），
## 能拿键盘焦点、拿着画金框；点了之后左栏重建，焦点留在同一个签上；别处新做的石片签照旧不拿焦点（不改全局）。
extends RefCounted

const W := preload("res://ui/game/p07_andreus_opener_window.gd")
const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")
const T := preload("res://tests/ui/test_p07_andreus_opener.gd")


static func frame_chip_state(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout · 先手与假退演练窗的签（中、英）：选中浅字，未选、悬停、不可用照旧；都能拿焦点、拿着画金框；选样本、换组后焦点还在同一个签上；别处的石片签不变")
	var keep_lang := UiText.lang
	T._mute(root, true)
	var plain := StoneChip.make("x", func() -> void: pass) as StoneChip
	t.eq([plain.focus_mode, plain.has_focus_ring(), plain._colors["on"]], [Control.FOCUS_NONE, false, Color("2e2219")], "别处的石片签：不拿焦点、选中仍是深字")
	plain.free()
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w: P07AndreusOpenerWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开窗" % lang)
			continue
		var chips := w.chips()
		t.check(chips.size() >= 9 and chips.values().all(func(b) -> bool: return (b as StoneChip).has_focus_ring() and (b as Control).focus_mode == Control.FOCUS_ALL),
			"%s：组、样本、做法的签（%d 个）都能拿焦点" % [lang, chips.size()])
		var on := w.scene_keys["a1_side"] as StoneChip
		t.eq([on._state(), on._colors["on"], on._colors["normal"], on._colors["hover"], on._colors["disabled"]],
			["on", W.INK, Color("2e2219"), Color("16110d"), Color("8d8a84")], "%s：选中的样本浅字，未选、悬停、不可用照旧" % lang)
		var next: String = P.A1_SCENES[0] if String(P.A1_SCENES[0]) != "a1_side" else P.A1_SCENES[1]
		var key := w.scene_keys[next] as StoneChip
		t.check(key._state() != "on", "%s：没选的样本不是选中态" % lang)
		key.grab_focus()
		key.button_pressed = true
		key.pressed.emit()
		var now := w.scene_keys[next] as StoneChip
		t.check(now != key and now.button_pressed and now.has_focus() and w.scene == next, "%s：选样本 %s：左栏重建，新签选中、焦点还在它上面" % [lang, next])
		var grp := w.group_keys[W.GROUP_MAP] as StoneChip
		grp.grab_focus()
		grp.button_pressed = true
		grp.pressed.emit()
		t.check((w.group_keys[W.GROUP_MAP] as Control).has_focus() and w.group == W.GROUP_MAP, "%s：换到暗记路线组：焦点还在组签上" % lang)
		T._close(w)
	T._mute(root, false)
	UiText.lang = keep_lang
