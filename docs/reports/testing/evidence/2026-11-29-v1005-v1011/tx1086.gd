extends SceneTree
## v10.09（PR #1086）序章二持符者的文字：地图浮窗、战前事件、小结，中英各渲染一遍
const T2 := preload("res://tests/run/test_tutorial2.gd")
func _init() -> void:
	var c: TestSupport.Content = T2._content()
	var node: MapNode = c.graph.get_node(5)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		print("TX1086 [%s] 浮窗：%s" % [lang, TextTemplate.strip_bbcode(NodeTooltip.text_for(null, c.prologue2 if c.prologue2 != null else c.chapter, node)).replace("\n", " | ")])
		for id in ["tut2_battle_ward", "tut2_lesson"]:
			var ev = c.events.get(StringName(id), c.events.get(id))
			var raw: String = ev.text_for(lang) if ev != null and ev.has_method("text_for") else (ev.text if ev != null else "?")
			if lang == "en" and ev != null and "texts" in ev and (ev.texts as Dictionary).has("en"): raw = ev.texts["en"]
			print("TX1086 [%s] %s：%s" % [lang, id, TextTemplate.strip_bbcode(TextTemplate.render(raw, TextTemplate.context_for(null, node))).replace("\n", " | ")])
	UiText.lang = "zh"
	quit(0)
