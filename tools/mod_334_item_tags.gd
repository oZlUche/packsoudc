## MOD-334：全部实物逐件看标签（原标签、直接父类、隐藏项、各类别代表与依据、可见不列的），与原 first_per_category 比；
## 再列隔离定义各例。只读，不改注册表、词条或图标。
##
##     godot --headless --path . --script res://tools/mod_334_item_tags.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_334_tags.gd")


static func _j(a: Variant) -> String:
	var parts: PackedStringArray = []
	if a is Dictionary:
		for k in a:
			parts.append("%s=%s" % [k, a[k]])
	else:
		for x in a:
			parts.append(String(x))
	return "、".join(parts) if not parts.is_empty() else "—"


static func _row(name: String, r: Dictionary) -> String:
	return "| %s | %s | %s | %s | %s | %s | %s | %s |" % [name, _j(r["orig"]), _j(r["implied"]), _j(r["hidden"]), _j(r["picked"]), _j(r["why"]), _j(r["dropped"]),
		"无差" if r["same"] and r["order_ok"] and r["untouched"] else "差"]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var head := "| 物品 / 例 | 原标签 | 直接父类 | 隐藏 | 代表（悬浮窗） | 依据 | 可见不列 | 对照 |"
	var sep := "| --- | --- | --- | --- | --- | --- | --- | --- |"
	var db := T._db()
	var s := Mod334Tags.scan(db)
	var rows: Array = s["items"]
	var multi := 0
	var with_implied := 0
	var with_hidden := 0
	for r in rows:
		multi += int(not (r["dropped"] as Dictionary).is_empty())
		with_implied += int(not (r["implied"] as Array).is_empty())
		with_hidden += int(not (r["hidden"] as Array).is_empty())
	var lines: PackedStringArray = ["# MOD-334 物品标签的父类推导与展示取舍", "",
		"工具：`tools/mod_334_item_tags.gd`。逻辑对照：原 TagRegistry.implied / shown / first_per_category 与按同一规则独立再取的代表逐类比。", "",
		"## 全部实物汇总", "",
		"| 项 | 值 |", "| --- | --- |",
		"| 实物 | %d |" % rows.size(), "| 代表不一致 / 顺序错 | %s |" % _j(s["mismatch"]), "| 缺上级 | %s |" % _j(s["missing_parents"]),
		"| has_tag 不认上级 | %s |" % _j(s["filter_gap"]), "| 看后有变 | %s |" % _j(s["changed"]),
		"| 有直接父类 | %d |" % with_implied, "| 有隐藏项 | %d |" % with_hidden, "| 可见但悬浮窗不列 | %d |" % multi, "",
		"## 有父类或可见不列的实物", "", head, sep]
	for r in rows:
		if not (r["implied"] as Array).is_empty() or not (r["dropped"] as Dictionary).is_empty():
			lines.append(_row(String(r["id"]), r))
	lines.append_array(["", "## 隔离定义", "", head, sep])
	var cases := {"多子共父": [&"mod334_child", &"mod334_child2", &"mod334_pa", &"mod334_pb"], "重复": [&"weapon", &"weapon", &"fire"],
		"未知": [&"weapon", &"mod334_ghost"], "内部（类别标签带内部旗）": [&"mod334_secret", &"shield"], "同类：武器先": [&"weapon", &"shield"],
		"同类：盾先": [&"shield", &"weapon"], "素材先食材后": [&"material", &"ingredient"], "食材先素材后": [&"ingredient", &"material"],
		"归属与信仰": [&"beast_part", &"faith:hunt"], "两位神": [&"faith:hunt", &"faith:skill"], "两位神交换": [&"faith:skill", &"faith:hunt"]}
	var out: Array = Mod334Tags.with_defs(T._iso(), func() -> Array:
		var acc: Array = []
		for k in cases:
			acc.append(_row(k, Mod334Tags.look(cases[k])))
		return acc)
	for l in out:
		lines.append(String(l))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
