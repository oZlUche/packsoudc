## P07-0 大地免费试摆 · 界面（程序驱动，中英文）：
## E2 入口只在试验开关开着时出现；拖着悬停写「这一处 → 候选处」的得失，放下才算一步；非法落点写原因不动；重置、撤销、示例牌开关、
## 展开才给示例格；【返回】关窗。E3 开窗、摆、关窗后存档与真实编号一样。E4 中英 × 小中大：按键不截字、都在窗口里
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")


static func _panel(f: GameFlow, root: Window) -> Control:
	f.faith_defs = FaithDef.load_all()
	var p = PantheonPanelScript.new()
	p.setup(f, PantheonPanelScript.VIEW)
	root.add_child(p)
	return p


## 第 (x, y) 格中心在窗口里的位置
static func _at(w: EarthTrialWindow, c: Vector2i) -> Vector2:
	return w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * w.grid.cell_px


static func frame_trial_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-0 · 万神院免费试摆（中、英）：开关关着没入口；开着点开；悬停写得失、放下才记一步；非法落点不动；重置、示例牌、示例格；返回；存档和编号不动")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var f := W178._flow()
		var p := _panel(f, root)
		f.settings.earth_trial = false
		p.refresh()
		t.check(p.find_child("EarthTrial", true, false) == null, "%s：开关关着，没有入口" % lang)
		f.settings.earth_trial = true
		p.refresh()
		var key := p.find_child("EarthTrial", true, false) as Button
		t.check(key != null and key.text == UiText.t("earth_trial.open"), "%s：开关开着，万神院有「免费试摆」" % lang)
		var meta_before := JSON.stringify(f.meta.to_dict())
		var uid_before := ItemInstance._next_uid
		var w: EarthTrialWindow = p.open_trial()
		t.check(w != null and w.is_inside_tree() and w.title == UiText.t("earth_trial.title"), "%s：开出试摆窗" % lang)
		if w == null:
			continue
		var shield := w.earth().shield_uid()
		var name := Names.of_item(w.earth().item(shield))
		t.check(w._report.text.contains(UiText.t("earth_trial.role") % [name, UiText.t("tip.role_ground")]), "%s：借来就是大地" % lang)
		t.check(w._report.text.contains(UiText.t("earth_trial.gap_ground") % 1), "%s：写差距：再往里 1 格离开边界" % lang)
		t.check(not w._report.text.contains(UiText.t("earth_trial.examples").left(6)), "%s：没展开不给示例格" % lang)
		# 拖着悬停：只看不动
		w._begin(shield, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, Vector2i(1, 1)))
		var text := w._report.text
		t.check(text.contains(UiText.t("earth_trial.role_move") % [name, UiText.t("tip.role_ground"), UiText.t("tip.role_pillar")]), "%s：悬停写 大地 → 支柱" % lang)
		t.check(text.contains(UiText.t("earth_trial.armor") % Names.of(w.earth().level().card_def(EarthHeavenPerk.ROCK)) + "   " + EarthTrialWindow.arrow(32, 0)), "%s：磐石护甲 32 ↓ 0" % lang)
		t.check(w.earth().board.get_item(shield).origin == Vector2i(0, 1) and not w.earth().can_undo(), "%s：悬停不动、不记撤销" % lang)
		w._drop(_at(w, Vector2i(1, 1)))
		t.eq([w.earth().board.get_item(shield).origin, w.earth().can_undo()], [Vector2i(1, 1), true], "%s：放下才移到 (1,1)、记一步" % lang)
		# 非法落点：拖到 (6,6) 出界
		w._begin(shield, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, Vector2i(6, 6)))
		w._drop(_at(w, Vector2i(6, 6)))
		t.eq([w.earth().board.get_item(shield).origin, w._hint.text], [Vector2i(1, 1), UiText.t("trial.invalid")], "%s：出界不动、写原因" % lang)
		# 示例牌开关：关掉支柱，区域照样认得出、写缺牌
		(w.card_keys[EarthHeavenPerk.PILLAR] as Button).pressed.emit()
		t.check(not w.earth().has_card(EarthHeavenPerk.PILLAR) and not (w.card_keys[EarthHeavenPerk.PILLAR] as Button).button_pressed, "%s：关掉支柱" % lang)
		t.check(w._report.text.contains(UiText.t("earth_trial.missing") % [Names.of(w.earth().level().card_def(EarthHeavenPerk.PILLAR)), UiText.t("tip.role_pillar")]), "%s：写没带支柱" % lang)
		w._toggle()
		t.check(w._report.text.contains(UiText.t("earth_trial.examples") % ["(0, 1)", "(1, 1)", "(2, 2)"]), "%s：展开才给示例格" % lang)
		w.reset()
		t.eq([w.earth().board.get_item(shield).origin, w.earth().can_undo(), w.reset_key.disabled], [Vector2i(0, 1), false, true], "%s：重置回 (0,1)、撤销清空、重置键灰" % lang)
		t.eq([JSON.stringify(f.meta.to_dict()) == meta_before, ItemInstance._next_uid], [true, uid_before], "%s：存档、真实编号都没动" % lang)
		var back := _key(w, UiText.t("earth_trial.back"))
		t.check(back != null, "%s：有【返回】" % lang)
		if back != null:
			back.pressed.emit()
		t.check(w.is_queued_for_deletion() or not w.is_inside_tree(), "%s：返回关窗" % lang)
		t.check(p.is_inside_tree() and p.find_child("EarthTrial", true, false) != null, "%s：万神院页还在、入口还在" % lang)
		_close(w)
		p.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang


static func _key(w: EarthTrialWindow, text: String) -> Button:
	for c in w.controls.get_children():
		if c is Button and (c as Button).text == text:
			return c as Button
	return null


static func frame_trial_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-0 · 试摆窗中英 × 小中大：撤销、重置、展开、返回、三张示例牌按键不截字，都在窗口里；右栏在窗口里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			var tag := "%s %s" % [lang, tier]
			var f := W178._flow()
			f.settings.earth_trial = true
			var p := _panel(f, root)
			var w: EarthTrialWindow = p.open_trial()
			if w == null:
				t.check(false, "%s：开出试摆窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for _i in 6:
				_lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			for k in w.card_keys.values():
				keys.append(k)
			_fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in keys:
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里 %s ⊂ %s" % [tag, (k as Button).text, (k as Control).get_global_rect(), frame])
			t.check(frame.encloses((w._report.get_parent() as Control).get_global_rect()), "%s：右栏在窗口里" % tag)
			w.hide()     # 同一帧里连开六扇：不先收起，下一扇独占时引擎报错
			_close(w)     # 独占窗口不能同时有两扇：下一组开窗前这一扇先出树
			p.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)


## 手动排版：自动换行的字按眼下的宽度重算高度，容器重新摆
static func _lay_out(n: Node) -> void:
	if n is Label:
		(n as Label).update_minimum_size()
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		_lay_out(c)


static func _fit(t: TestCase, keys: Array, tag: String) -> void:
	for raw in keys:
		var key := raw as Button
		var fnt := key.get_theme_font("font")
		var w := fnt.get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x
		t.check(key.size.x > 0.0 and w <= key.size.x + 0.5, "%s「%s」：字宽 %.0f ≤ 键宽 %.0f" % [tag, key.text, w, key.size.x])


## 当场关掉试摆窗，不等帧末
static func _close(w: Window) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()
