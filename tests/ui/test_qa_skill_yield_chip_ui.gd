## QA-Skill-Yield（修复线，沿用 QA-Faithless-Scout 裁定 2026-12-16 的局部选中态）：技巧让手演练窗的签：选中用浅字（未选、悬停、
## 不可用字色不动），能拿键盘焦点、拿着画金框；点了之后左栏重建，焦点留在同一个签上；别处新做的石片签照旧不拿焦点（不改全局）
extends RefCounted

const W := preload("res://ui/game/p07_skill_yield_window.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const T := preload("res://tests/ui/test_p07_skill_yield.gd")


static func frame_skill_yield_chip_state(t: TestCase, root: Window) -> void:
	t.begin("QA-Skill-Yield · 让手演练窗的签（中、英，小、大号）：选中浅字，未选、悬停、不可用照旧；都能拿焦点、拿着画金框；换样本、摆放、让手方、牌后焦点还在同一个签上；别处的石片签不变")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	T._mute(root, true)
	var plain := StoneChip.make("x", func() -> void: pass) as StoneChip
	t.eq([plain.focus_mode, plain.has_focus_ring(), plain._colors["on"]], [Control.FOCUS_NONE, false, Color("2e2219")], "别处的石片签：不拿焦点、选中仍是深字")
	plain.free()
	for size in ["small", "large"]:
		UiTheme.set_text_size(StringName(size))
		UiTheme.refresh()
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var tag := "%s %s" % [lang, size]
			var w: P07SkillYieldWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开窗" % tag)
				continue
			var chips := w.chips()
			t.check(chips.size() >= 12 and chips.values().all(func(b) -> bool: return (b as StoneChip).has_focus_ring() and (b as Control).focus_mode == Control.FOCUS_ALL),
				"%s：组、样本、摆放、让手方、牌的签（%d 个）都能拿焦点" % [tag, chips.size()])
			var on := w.scene_keys[w.scene] as StoneChip
			t.eq([on._state(), on._colors["on"], on._colors["normal"], on._colors["hover"], on._colors["disabled"]],
				["on", W.INK, Color("2e2219"), Color("16110d"), Color("8d8a84")], "%s：选中的样本浅字，未选、悬停、不可用照旧" % tag)
			var chosen: Array = chips.values().filter(func(b) -> bool: return (b as StoneChip)._state() == "on")
			t.check(chosen.size() == 5 and chosen.all(func(b) -> bool: return (b as StoneChip)._colors["on"] == W.INK),
				"%s：组、样本、摆放、让手方、牌各有一个选中，都是浅字（%d 个）" % [tag, chosen.size()])
			var next := ""
			for s in P.scenes_of(w.group):
				if String(s) != w.scene:
					next = String(s)
					break
			var key := w.scene_keys[next] as StoneChip
			t.check(key._state() != "on", "%s：没选的样本不是选中态" % tag)
			key.grab_focus()
			key.button_pressed = true
			key.pressed.emit()
			var now := w.scene_keys[next] as StoneChip
			t.check(now != key and now.button_pressed and now.has_focus() and w.scene == next and now._state() == "on",
				"%s：选样本 %s：左栏重建，新签选中、浅字、焦点还在它上面" % [tag, next])
			for pair in [[w.order_keys, P.ORDER_SWORD, "o"], [w.pair_keys, "sword", "p"], [w.card_keys, "zanshin", "c"]]:
				var keys: Dictionary = pair[0]
				if not keys.has(pair[1]):
					t.check(false, "%s：有 %s 这个签" % [tag, pair[1]])
					continue
				var k := keys[pair[1]] as StoneChip
				k.grab_focus()
				k.button_pressed = true
				k.pressed.emit()
				var again := w.chips().get(String(pair[2]) + String(pair[1]), null) as StoneChip
				t.check(again != null and again.has_focus() and again._state() == "on", "%s：选 %s：焦点还在这个签上，选中浅字" % [tag, pair[1]])
			T._close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	T._mute(root, false)
