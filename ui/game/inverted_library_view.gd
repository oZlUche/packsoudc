extends RefCounted


static func label(state: Dictionary, id: int, detail := false) -> String:
	if state.is_empty():
		return ""
	var slot: int = state.nodes.find(id)
	if slot == 0 and state.stage == 0:
		return UiText.pick({"zh":"✦ 断墙 · 完成此处寻找书库入口" if detail else "✦ 断墙线索",
			"en":"✦ Broken wall · Finish here to locate the library" if detail else "✦ Wall clue"})
	if slot == 1 and state.stage == 1:
		return UiText.pick({"zh":"✦ 倒置书库 · 完成此处揭示两座书架" if detail else "✦ 书库入口",
			"en":"✦ Inverted Library · Finish to reveal both shelves" if detail else "✦ Library"})
	if state.stage >= 2 and slot == 4:
		return UiText.pick({"zh":"✦ 回程合流", "en":"✦ Return path"})
	if state.stage == 2 and slot in [2, 3]:
		var item := UiText.pick(DisasterEve.MATERIALS[state.items[slot - 2]])
		var shelf := UiText.pick({"zh":"左架", "en":"Left"}) if slot == 2 else UiText.pick({"zh":"右架", "en":"Right"})
		var text := "✦ %s · %s" % [shelf, item]
		if detail:
			text += UiText.pick({"zh":"\n先完成的一侧生效，放弃拾取也不能改选。", "en":"\nFirst shelf completed wins, even if you discard the loot."})
		return text
	return ""


static func journal() -> String:
	return UiText.pick({"zh":"倒置书库 · 魔法废墟的断墙留有星痕。再次遇到时，可直接认出 ✦ 入口。两架只能取先完成的一侧。",
		"en":"Inverted Library · Star marks on broken walls reveal the ✦ entrance in future ruins. Only the first shelf completed grants loot."})
