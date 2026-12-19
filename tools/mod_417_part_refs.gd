## MOD-417 证据表：库里每件构件的两份实例隔离、改一份后导出写什么与读回值、缺引用 / 错类别 / 空库 / 重载、真实道具往返。
## godot --headless --path . --script res://tools/mod_417_part_refs.gd
extends SceneTree

const X := preload("res://core/run/mod_417/mod417_parts.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-417 规则构件引用还原与复制隔离", "", "## 库里每一件（改一份实例的第一个数值字段后导出）", ""]
	out.append("| id | 基类 | 类 | 两份 / 库共用 | 子资源 | 改的字段 | 导出 | 读回值 | 改动丢失 | 另一份 / 库不变 | 去标记后导出 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for r in X.lib_rows():
		var id := StringName(r["id"])
		var tw := X.look(id)
		var e := X.edit_case(id)
		var ch: Dictionary = e["changed"]
		out.append("| %s | %s | %s | %s | %d | %s | `%s` | %s | %s | %s | `%s` |" % [r["id"], r["root"], r["cls"],
			"有" if bool(tw["same_ab"]) or bool(tw["same_src"]) or not (tw["shared"] as Array).is_empty() else "无", int(tw["subs"]),
			"%s %s→%s" % [ch["prop"], str(ch["old"]), str(ch["new"])] if not ch.is_empty() else "（无数值字段）", str(e["enc"]),
			str(e["back_value"]) if not ch.is_empty() else "—", "是" if bool(e["lost_edit"]) else "否",
			"是" if bool(e["b_same"]) and bool(e["lib_same"]) else "否", JSON.stringify(e["cut_enc"]).replace("|", "\\|")])
	out.append("")
	out.append("## 边界")
	out.append("")
	var miss: Resource = ContentLibrary.instance_of(ContentLibrary.part(&"cooldown_1s"))
	miss.set_meta(&"part_ref", &"mod417_none")
	var eff: Resource = ContentLibrary.instance_of(ContentLibrary.part(&"apply_status_bleed"))
	var empty := X.empty_case(ContentLibrary.instance_of(ContentLibrary.part(&"cooldown_1s")), &"Cadence")
	var rl := X.reload_case(&"cooldown_1s")
	out.append("- 标记指向库里没有的件：导出 `%s`" % JSON.stringify(X.encode(miss, &"Cadence")))
	out.append("- 效果实例放进扳机位：导出 `%s`；读回按扳机要 → 原导入器拒绝（错类别）" % str(X.encode(eff, &"Trigger")))
	out.append("- 空库：parts_for(Cadence) %d 件、查标记 %s、导出 `%s`；reset 后库 %d 件" % [int(empty["parts_for"]), "有" if empty["part"] else "无", JSON.stringify(empty["enc"]), int(empty["restored"])])
	out.append("- reset 重读：%s；实例导出 `%s`，值与库一致 %s" % ["换了新对象" if rl["new_def"] else "引擎资源缓存给回同一个对象", str(rl["enc"]), "是" if rl["inst_vs_lib"] else "否"])
	out.append("- 按类别查询顺序：Cadence → %s（不是字母序）；Effect / 空名 → %d / %d 件" % [", ".join(ContentLibrary.parts_for(&"Cadence").map(func(p: RulePartDef) -> String: return String(p.id))),
		ContentLibrary.parts_for(&"Effect").size(), ContentLibrary.parts_for(&"").size()])
	out.append("")
	out.append("## 真实道具往返")
	out.append("")
	for id in ["hand_axe", "bonecrusher_maul"]:
		var r := X.item_trip(id)
		out.append("- %s：读入 %s；带标记 %s；原文引用 %s → 导出 %s；再读一致 %s" % [id, "无错" if r["ok"] else "有错", ", ".join(r["marked"]), ", ".join(r["refs_raw"]), ", ".join(r["refs_out"]), "是" if r["same_dump"] else "否"])
	print("\n".join(out))
	quit(0)
