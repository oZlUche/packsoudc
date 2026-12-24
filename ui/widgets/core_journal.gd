extends ScrollContainer


func setup(flow: GameFlow) -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 300
	var list := UiTheme.vbox(14)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(list)
	var rows := entries(flow)
	if rows.is_empty():
		rows.append(UiText.pick({"zh":"与核心交手并回营后，这里会留下见闻。", "en":"Face a core and return to camp to record an encounter."}))
	else:
		rows.push_front(UiText.pick({"zh":"以下是最近一次交手的观察，下次出征可能不同。", "en":"Last encounter only. Your next expedition may differ."}))
	for text in rows:
		var label := UiTheme.label(Label.new(), 19)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = text
		list.add_child(label)


static func entries(flow: GameFlow) -> Array[String]:
	var lines: Array[String] = []
	for key in flow.meta.core_journal:
		var chapter := flow.chapter_of(StringName(key))
		if chapter == null or flow.enemies == null:
			continue
		var records: Dictionary = flow.meta.core_journal[key]
		for id in records:
			var enemy := flow.enemies.enemy(StringName(id))
			if enemy == null:
				continue
			var record: Dictionary = records[id]
			var parts := PackedStringArray([Names.of(chapter), Names.of(enemy)])
			if record.has("poison"):
				parts.append(UiText.pick({"zh":"免疫中毒", "en":"Poison immunity"}))
			if record.has("bleed"):
				parts.append(UiText.pick({"zh":"免疫流血", "en":"Bleed immunity"}))
			if record.has("block"):
				parts.append(UiText.pick({"zh":"本场单次物理格挡最高 %s 点", "en":"Highest physical block observed: %s"}) % str(StatMath.to_float(record.block)))
			if flow.meta.core_clues.has(String(key) + "/" + String(id)):
				parts.append(CoreRewards.clue_text(StringName(id)))
			lines.append(" · ".join(parts))
	return lines
