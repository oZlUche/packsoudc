## P07-1H earth card pool preview window ([P07EarthPoolPreviewWindow]), zh and en: marked "preview
## only"; options are real card names (never ids); click previews, again cancels, another replaces;
## protected / not-drawable rows explain why (compress vs refine); restore default; sample tabs
## re-validate the draft; closing destroys it; samples, random streams and the BAN scope untouched.
## Fit: zh / en x small / medium / large, every key inside the window and not cut, columns apart.
extends RefCounted

const W := preload("res://ui/game/p07_earth_pool_preview_window.gd")
const S := preload("res://core/run/faith/p07_earth_pool_preview.gd")
const TOOL := preload("res://tools/p07/earth_pool_preview.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const COMPRESS := &"god_earth_compress"
const REFINE := &"god_earth_refine"


## Close and free at once (exclusive windows cannot stack; QA-Earth-Window)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.close_preview()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The report holds this template's longest fixed piece
static func _has(text: String, key: String) -> bool:
	var best := ""
	for piece in W.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return text.contains(best)


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func frame_preview_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1H · 预览窗（中、英）：标明仅预览；可排除的牌用真名；点一下预览、再点取消、点另一张替换；压缩 / 提炼说清为什么；恢复默认；换样例重新校验；关窗销毁；样例与随机流不动")
	var keep_lang := UiText.lang
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	t.eq(samples.size(), 3, "三份样例：刚开局、前置已拿、质变拿完")
	var snap := TOOL.snapshot(runs)
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(9090)
		var r0 := randi()
		seed(9090)
		var w: P07EarthPoolPreviewWindow = W.open(root, samples)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出预览窗" % lang)
		if w == null:
			continue
		var d := w.draft
		t.eq([w._badge.text, w.at, d.ban], [W.tx("badge"), 0, &""], "%s：写着「%s」，刚开局样例，没有草稿" % [lang, W.tx("badge")])
		t.check(_has(w._report.text, "r_no_draft") and w.restore_key.disabled, "%s：右栏写没有排除，恢复默认键灰着" % lang)
		var options: Array = d.info["options"]
		t.eq(w.option_keys.keys(), options, "%s：左栏每张可排除的牌一颗键" % lang)
		var ids_shown: Array = []
		for cid in w.option_keys:
			var text := (w.option_keys[cid] as Button).text
			if text.contains("god_earth") or text == "" or not text.contains(Names.of(w.lv().card_def(cid))):
				ids_shown.append(cid)
		t.eq(ids_shown, [], "%s：键上写真名，不写编号" % lang)
		t.check(not w.option_keys.has(COMPRESS) and w.list_text().contains(w.card_name(COMPRESS)) and w.list_text().contains(w.card_name(REFINE)),
			"%s：压缩不是可排除的键，但左栏写着它和提炼" % lang)
		t.check(w.list_text().contains(W.tx("p_prereq") % w.card_name(REFINE)) and w.list_text().contains(W.tx("u_after") % w.card_name(COMPRESS)),
			"%s：压缩写「提炼还要先拿到它」，提炼写「要先拿到压缩」" % lang)
		var a: StringName = options[0]
		var b: StringName = options[1]
		var before: Array = d.result()["before"]
		(w.option_keys[a] as Button).pressed.emit()
		var res := d.result()
		t.check(d.ban == a and res["gone"] == [a] and (res["after"] as Array).size() == before.size() - 1 and (w.option_keys[a] as Button).button_pressed,
			"%s：点 %s：只少它一张，键按下" % [lang, a])
		t.check(w._report.text.contains(w.effect_of(a)) and w.effect_of(a) != "" and not w._report.text.contains("[") , "%s：右栏写它的真实效果（不带标记）" % lang)
		t.check(w._report.text.contains(W.tx("r_shown") % [int(res["shown_before"]), int(res["shown_after"])]) and not w.restore_key.disabled,
			"%s：写每次摆出的张数不变，恢复默认键亮" % lang)
		t.check(_has(w._report.text, "r_note"), "%s：写明只对照范围、不代表下一次会抽到哪张" % lang)
		(w.option_keys[a] as Button).pressed.emit()
		t.check(d.ban == &"" and d.result()["after"] == before and _has(w._report.text, "f_cancel"), "%s：再点一次取消，回到默认" % lang)
		(w.option_keys[a] as Button).pressed.emit()
		(w.option_keys[b] as Button).pressed.emit()
		t.check(d.ban == b and not (w.option_keys[a] as Button).button_pressed and (w.option_keys[b] as Button).button_pressed, "%s：点另一张替换，只按下 %s" % [lang, b])
		w.pick(COMPRESS)
		t.check(d.ban == b and w.flash == W.tx("f_protected") % [w.card_name(COMPRESS), W.tx("p_prereq") % w.card_name(REFINE)], "%s：点压缩：受保护、说明原因，草稿不变" % lang)
		w.restore_key.pressed.emit()
		t.check(d.ban == &"" and d.result()["after"] == before and w.restore_key.disabled, "%s：恢复默认，得到同一份" % lang)
		(w.option_keys[b] as Button).pressed.emit()
		w.tab_keys[1].pressed.emit()
		t.check(w.at == 1 and d.ban == b and w.tab_keys[1].button_pressed and not w.tab_keys[0].button_pressed, "%s：换到前置已拿，%s 仍可排除，保留" % [lang, b])
		t.check(w.option_keys.has(REFINE), "%s：前置已拿时提炼成了可排除的键" % lang)
		(w.option_keys[REFINE] as Button).pressed.emit()
		w.tab_keys[2].pressed.emit()
		t.check(w.at == 2 and d.ban == &"" and w.flash == W.tx("f_dropped") % w.card_name(REFINE), "%s：换到质变拿完，提炼抽不到，草稿丢掉并说明" % lang)
		t.check(_has(w._report.text, "r_qual_generic"), "%s：质变拿完写质变位改出通用牌" % lang)
		w.pick(&"god_earth_retired")
		t.check(d.ban == &"" and w.flash == W.tx("f_unknown"), "%s：旧编号：找不到，草稿不变" % lang)
		w.pick(&"card_hp_flat")
		t.check(d.ban == &"" and w.flash == W.tx("f_generic") % w.card_name(&"card_hp_flat"), "%s：通用牌不在可排除范围" % lang)
		(w.option_keys[w.option_keys.keys()[0]] as Button).pressed.emit()
		w.back_key.pressed.emit()
		t.check(w.is_closed() and d.is_closed() and d.ban == &"" and d.lv == null, "%s：返回 = 关窗，草稿销毁" % lang)
		_close(w)
		t.eq(randi(), r0, "%s：全局随机流没动" % lang)
		t.eq(TOOL.snapshot(runs), snap, "%s：三份样例的选牌状态与随机流没动" % lang)
		var again: P07EarthPoolPreviewWindow = W.open(root, samples)
		t.check(again != null and again.draft.ban == &"" and again.at == 0 and again.draft != d, "%s：重开是新草稿，从默认开始" % lang)
		_close(again)
	_mute(root, false)
	t.check(EarthPool.BAN_SCOPE.is_empty(), "出征前 BAN 可写范围仍为空")
	for one in runs:
		one.dispose()
	UiText.lang = keep_lang


static func frame_preview_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1H · 预览窗中英 × 小中大：样例键、可排除的键、恢复 / 返回都不截字、都在窗口里；左右两栏和按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthPoolPreviewWindow = W.open(root, samples)
			if w == null:
				t.check(false, "%s：开出预览窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for i in [0, 1]:
				w.select_sample(i)
				(w.option_keys[w.option_keys.keys()[0]] as Button).pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var keys: Array = []
				keys.append_array(w.controls.get_children())
				keys.append_array(w.tab_keys)
				var chips: Array = w.option_keys.values()
				T0._fit(t, keys + chips, "%s #%d" % [tag, i])
				var frame := stone.get_global_rect()
				var bad: Array = []
				for k in keys:
					if not frame.encloses((k as Control).get_global_rect()):
						bad.append((k as Button).text)
				t.eq(bad, [], "%s #%d：样例键、恢复默认、返回都在窗口里" % [tag, i])
				var left := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._report.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				t.check(frame.encloses(left) and frame.encloses(right), "%s #%d：两栏在窗口里" % [tag, i])
				t.check(not left.intersects(right) and not left.intersects(row) and not right.intersects(row), "%s #%d：两栏和按键行互不重叠" % [tag, i])
				var wide: Array = []
				for c in chips:
					if (c as Control).get_global_rect().end.x > left.end.x + 0.5:
						wide.append((c as Button).text)
				t.eq(wide, [], "%s #%d：可排除的键不伸出左栏" % [tag, i])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	for one in runs:
		one.dispose()
