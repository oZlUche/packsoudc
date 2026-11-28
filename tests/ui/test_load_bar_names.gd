## 报告 PR #1080：英文大字号下，负重条下三段的名字挤成一串（「BurdenedOverloaded」）—— 每段名字要写在本段宽里、互不重叠
extends RefCounted


static func frame_names_fit(t: TestCase, root: Window) -> void:
	t.begin("负重条：段名在各种字号、中英文下都写在本段里，互不重叠")
	var rules := EncumbranceRules.standard()
	t.not_null(rules, "有标准负重规则")
	if rules == null:
		return
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in UiTheme.TEXT_SCALES.keys():
			UiTheme.set_text_size(tier)
			var bar := LoadBar.new()
			root.add_child(bar)
			bar.show_load(62, 48, rules)
			var font := bar.get_theme_font("font", "Label")
			var lay := bar.name_layout(font)
			t.eq(lay.size(), 3, "%s / %s：三段名字" % [lang, tier])
			var ok := true
			for i in lay.size():
				var rect: Rect2 = lay[i]["rect"]
				var seg_l := LoadBar.BAR.x * bar._bounds[i]
				var seg_r := LoadBar.BAR.x * bar._bounds[i + 1]
				if rect.position.x < seg_l - 0.5 or rect.end.x > seg_r + 0.5:
					ok = false
				if i > 0 and rect.position.x < (lay[i - 1]["rect"] as Rect2).end.x:
					ok = false
			t.check(ok, "%s / %s：各写在本段里、不重叠（%s）" % [lang, tier, lay.map(func(n): return "%s@%d" % [n["text"], n["size"]])])
			bar.free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
