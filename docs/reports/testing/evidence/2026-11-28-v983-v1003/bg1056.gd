extends SceneTree
## v9.88（PR #1056，报告 410）包的战斗效果一行：五个有效果的包，中英各取 bag_effect_line 和完整悬浮窗里的那一行
func _init() -> void:
	var db := ItemDatabase.new(); db.load_dir()
	for id in ["quiver", "herb_pouch", "studded_satchel", "tool_roll", "fanny_pack", "bag_leather"]:
		var def := db.get_def(StringName(id))
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var line := ItemTooltip.bag_effect_line(def)
			var full := ItemTooltip.describe_full(ItemInstance.create(def), null)
			var all := ""
			for k in full: all += " " + Glossary.strip_bbcode(str(full[k]))
			print("BG1056 %s %s：「%s」；完整悬浮窗里有这一行 %s" % [id, lang, Glossary.strip_bbcode(line), str(line == "" or all.contains(Glossary.strip_bbcode(line)))])
	UiText.lang = "zh"
	quit(0)
