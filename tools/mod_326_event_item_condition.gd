## MOD-326：真实一局（free_mode，出生点旁事件点）挂起临时条件选项与真实祭坛 / 药摊 / 难民织工，逐条列位置、件数（原件 / 赐福家族）、
## 各过滤排除的件数、可按 id 扣的件数、需要几件、判定、首个禁用原因与核对。
##
##     godot --headless --path . --script res://tools/mod_326_event_item_condition.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_326_cond.gd")
const WHERE := ["棋盘", "地上", "两处"]


func _row(lines: PackedStringArray, label: String, o: Dictionary) -> void:
	if (o["conds"] as Array).is_empty():
		lines.append("| %s | （无道具条件） | | | | | %s | %s | %s |" % [label, "能选" if bool(o["selectable"]) else "禁", String(o["locked"]) if String(o["locked"]) != "" else "—",
			"无差" if (o["diff"] as Array).is_empty() else str(o["diff"])])
		return
	for j in o["conds"]:
		if String(j["kind"]) != "has_item":
			lines.append("| %s | %s | | | | | %s | %s | %s |" % [label, String(j["kind"]), str(j["passed"]), String(o["first"]), ""])
			continue
		var by: Dictionary = j["by_filter"]
		var what := "%s%s%s%s%s" % [String(j["item"]) if String(j["item"]) != "" else "（任意）", " #" + String(j["tag"]) if String(j["tag"]) != "" else "",
			" 可取" if bool(j["takeable"]) else "", " 家族" if bool(j["family"]) else "", " 反选" if bool(j["missing"]) else ""]
		lines.append("| %s | %s · %s · count %d → 需 %d | %d（原件 %d / 家族 %d） | 位置 %d / id %d / 标签 %d / 可取 %d | %d | %s | %s | %s | %s |" % [label, what,
			WHERE[int(j["where"])], int(j["count"]), int(j["need"]), int(j["n"]), int(j["exact_n"]), int(j["family_n"]), int(by["where"]), int(by["id"]),
			int(by["tag"]), int(by["takeable"]), int(j["lose_n"]), "过" if bool(j["passed"]) else "不过", "能选" if bool(o["selectable"]) else "禁",
			String(o["first"]) if String(o["first"]) != "" else "—", "无差" if (o["diff"] as Array).is_empty() else str(o["diff"])])


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var bl := T._blessed(c)
	var uq := T._unique(c)
	var lines: PackedStringArray = ["# MOD-326 事件道具条件与选项禁用原因", "",
		"free_mode 开局，出生点旁的事件点挂起。持有：起手（皮包、短剑、小刀）+ 棋盘加小刀 1 把、锁定小刀 1 把，地上小刀 1 把、独一物 `%s`、赐福版 `%s`（原件 `%s`）。工具：`tools/mod_326_event_item_condition.gd`。" % [String(uq), String(bl.id) if bl != null else "—", String(bl.blessed_of) if bl != null else "—"], "",
		"| 选项 | 条件 | 算进的件数 | 各过滤排除 | 可按 id 扣 | 判定 | 选项 | 首个禁用原因 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var B := HasItem.Where.BOARD
	var G := HasItem.Where.STORAGE
	var A := HasItem.Where.BOTH
	var base: StringName = bl.blessed_of if bl != null else &"knife"
	var sets := [[T._hi(&"knife", 2, B, true)], [T._hi(&"knife", 3, B, true)], [T._hi(&"knife", 3, B, false)], [T._hi(&"knife", 1, G, true)],
		[T._hi(&"knife", 3, A, true)], [T._hi(&"knife", 4, A, true)], [T._hi(&"knife", 0, G, true)], [T._hi(&"knife", 5, A, true, true)],
		[T._hi(&"knife", 1, A, true, true)], [T._hi(&"", 1, B, false, false, &"weapon")], [T._hi(&"", 1, A, true)], [T._hi(uq, 1, A, true)], [T._hi(uq, 1, A, false)],
		[T._hi(base, 1, A, false, false, &"", true)], [T._hi(base, 1, A, false)], [T._hi(base, 1, A, true, false, &"", true)],
		[T._hi(&"t326_none", 1, A), T._hi(&"knife", 9, A)]]
	var st := T._at(c, T._def(&"t326_tool", sets))
	if not st.is_empty():
		var s: RunState = st["run"]
		T._add(s, "board", &"knife")
		var lk := T._add(s, "board", &"knife")
		lk.state[ItemInstance.LOCKED_KEY] = true
		T._add(s, "ground", &"knife")
		if uq != &"":
			T._add(s, "ground", uq)
		if bl != null:
			T._add(s, "ground", bl.id)
		for i in sets.size():
			_row(lines, "t326 · %d" % i, Mod326Cond.option(s.events, i))
	lines.append_array(["", "## 真实事件（起手持有）", "", "| 选项 | 条件 | 算进的件数 | 各过滤排除 | 可按 id 扣 | 判定 | 选项 | 首个禁用原因 | 核对 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	for eid in [&"event_altar", &"event_herbalist", &"event_refugee_weaver"]:
		var def: EventDef = c.events.get(eid, null)
		if def == null:
			continue
		var st2 := T._at(c, def)
		if st2.is_empty():
			continue
		var s2: RunState = st2["run"]
		for i in def.options.size():
			_row(lines, "%s · %d" % [String(eid), i], Mod326Cond.option(s2.events, i))
		if eid == &"event_herbalist":
			T._add(s2, "board", &"dried_herbs")
			_row(lines, "%s · 1（药材 1）" % String(eid), Mod326Cond.option(s2.events, 1))
			T._add(s2, "ground", &"dried_herbs")
			_row(lines, "%s · 1（药材 棋盘 1 + 地上 1）" % String(eid), Mod326Cond.option(s2.events, 1))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	print(text)
	quit()
