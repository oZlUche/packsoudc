## MOD-397 证据表：仓内冻结快照对现内容的逐件分类、原检查对照、别名与退役换件落点，以及自造链式 / 悬空别名的对照。
## godot --headless --path . --script res://tools/mod_397_snapshot_changes.gd
extends SceneTree

const X := preload("res://core/run/mod_397/mod397_diff.gd")


func _init() -> void:
	var old := ContentSnapshot.load_frozen()
	var now := ContentSnapshot.capture()
	var r := X.compare(old, now)
	var out: Array[String] = ["# MOD-397 内容快照差异明细", "", "## 仓内冻结快照（tests/fixtures/content_snapshot.json）对现内容", ""]
	out.append("冻结 %d 件，现表 %d 件；两边报的一样：%s；原检查 %d 条" % [(old.get("items", {}) as Dictionary).size(), (now["items"] as Dictionary).size(), "是" if bool(r["same"]) else "否", (r["problems"] as Array).size()])
	out.append("")
	out.append("| 分类 | 件数 |")
	out.append("| --- | --- |")
	var keys: Array = (r["count"] as Dictionary).keys()
	keys.sort()
	for k in keys:
		out.append("| %s | %d |" % [k, int(r["count"][k])])
	out.append("")
	out.append("未落到现物：%s" % str(r["not_landed"]))
	out.append("")
	out.append("## 非「不变」、非新增的件")
	out.append("")
	out.append("| id | 分类 | 登记 | 落地 | 变化 | 备注 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	var reg_kept: Array = []
	var added: Array = []
	for row in r["rows"]:
		if row["kind"] == "added":
			added.append(row["id"])
			continue
		if row["kind"] == "kept":
			if String(row["note"]) != "":
				reg_kept.append(row["id"])
			continue
		var ch: Variant = row.get("change")
		var chs := ""
		if ch is Dictionary:
			chs = ",".join(["shape" if ch["shape"] else "", "size" if ch["size"] else "", "bag" if ch["bag"] else ""].filter(func(x): return x != ""))
		out.append("| %s | %s | %s | %s | %s | %s |" % [row["id"], row["kind"], ",".join(row["registered"]), "是" if bool(row["lands"]) else "否", chs, row["note"]])
	out.append("")
	out.append("新增（冻结快照里没有，%d 件；以后改它们的形状原检查不会报）：%s" % [added.size(), ", ".join(added)])
	out.append("")
	out.append("登记了变形、冻结与现表之间没变（%d 件）：%s" % [reg_kept.size(), ", ".join(reg_kept)])
	out.append("")
	out.append("## 退役换件目标")
	out.append("")
	for k in IdAliases.RETIRED_ITEMS:
		var how: Dictionary = IdAliases.RETIRED_ITEMS[k]
		if how.has("replace"):
			out.append("- %s → %s：%s" % [k, how["replace"], "在现表" if (now["items"] as Dictionary).has(String(how["replace"])) else "不在现表"])
	out.append("")
	out.append("## 改名表自查（标签 / 信仰 / 章节）")
	out.append("")
	for kind in ContentSnapshot.ALIAS_TABLES:
		var ids_now: Array = (now.get(kind, []) as Array).map(func(x): return String(x))
		for a in X.alias_audit(ContentSnapshot.ALIAS_TABLES[kind], func(x: String) -> bool: return x in ids_now):
			out.append("- %s：%s ← %s；在现表 %s；链 %s" % [kind, a["target"], ",".join(a["olds"]), a["exists"], a["chain"]])
	out.append("")
	out.append("## 自造：链式、悬空、多旧名、改名又退役")
	out.append("")
	var t_old := {"items": {}}
	for id in ["a", "b", "c", "d", "e"]:
		t_old["items"][id] = {"cells": 1, "size": [1, 1], "shape": [[0, 0]], "bag": false}
	var t_now := {"items": {"t": {"cells": 1, "size": [1, 1], "shape": [[0, 0]], "bag": false}, "c2": {"cells": 1, "size": [1, 1], "shape": [[0, 0]], "bag": false}}}
	var tb := {"items": {&"a": &"t", &"b": &"t", &"c": &"c1", &"c1": &"c2", &"d": &"ghost", &"e": &"t"}, "retired_items": {&"e": {"refund": true}}, "reshaped": {},
		"retired": {"tags": [], "faiths": [], "chapters": [], "enemies": []}, "alias_tables": {"tags": {}, "faiths": {}, "chapters": {}}}
	var r2 := X.compare(t_old, t_now, tb)
	out.append("原检查：%d 条" % (r2["problems"] as Array).size())
	out.append("")
	out.append("| id | 一跳 | 一跳落地 | 链 | 走到底 | 走到底落地 | 备注 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for row in r2["rows"]:
		if row.has("follow"):
			var f: Dictionary = row["follow"]
			out.append("| %s | %s | %s | %s | %s | %s | %s |" % [row["id"], f["target"], f["lands"], f["chain"], " → ".join(f["path"]), f["end_lands"], row["note"]])
	print("\n".join(out))
	quit(0)
