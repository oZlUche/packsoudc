## MOD-416 证据表：各抽象基类的可选类型（独立合表 vs 原顺序）、造不出 / 不是该基类 / 反查有歧义的登记项、类型化数组与默认值隔离汇总。
## godot --headless --path . --script res://tools/mod_416_schema_types.gd
extends SceneTree

const X := preload("res://core/run/mod_416/mod416_types.gd")


func _init() -> void:
	var a := X.audit()
	var out: Array[String] = ["# MOD-416 通用构件注册类型与实例反查", "", "登记 %d 项；无基类指向的表：%s" % [int(a["n"]), _l(a["orphan_kinds"])], "", "## 可选类型", ""]
	out.append("| 基类 | 表 | 数量 | 同一批 | 原顺序 = 字母序 | 重名 | 原顺序前 4 个 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for c in a["choices"]:
		out.append("| %s | %s | %d | %s | %s | %s | %s |" % [c["root"], ", ".join((X.roots()[c["root"]] as Array).map(func(k) -> String: return String(k))), (c["mine"] as Array).size(),
			_yn(c["same_set"]), _yn(c["same"]), _l(c["dup"]), ", ".join((c["host"] as Array).slice(0, 4))])
	out.append("")
	out.append("## 逐项问题")
	out.append("")
	out.append("- 原 make 造出来不是该基类：%s" % _l(a["bad_make"]))
	out.append("- 反查写回名回不去：%s" % _l(a["no_trip"]))
	out.append("- 同一脚本登记在多张表（反查歧义）：%s" % _l(a["ambiguous"]))
	out.append("- 默认值共用 / 串改：%s" % _l(a["shared"]))
	out.append("")
	out.append("## 边界")
	out.append("")
	out.append("| 调用 | 结果 |")
	out.append("| --- | --- |")
	for row in [["make(Effect, rarity_bias)", ContentSchema.make(&"Effect", &"rarity_bias")], ["make(CombatEffect, rarity_bias)", ContentSchema.make(&"CombatEffect", &"rarity_bias")],
			["make(Trigger, cycle)", ContentSchema.make(&"Trigger", &"cycle")], ["make(Trigger, \"\")", ContentSchema.make(&"Trigger", &"")],
			["make(Trigger, mod416_none)", ContentSchema.make(&"Trigger", &"mod416_none")], ["make(ItemDef, mod416_any)", ContentSchema.make(&"ItemDef", &"mod416_any")],
			["make(RunMechanic, safe)", ContentSchema.make(&"RunMechanic", &"safe")]]:
		var o: Object = row[1]
		out.append("| `%s` | %s |" % [row[0], "（空）" if o == null else "%s（基类链 %s）" % [o.get_script().get_global_name(), " → ".join(X.chain(o.get_script()).filter(func(s: String) -> bool: return s != ""))]])
	out.append("| `registry_name_of(ItemDef.new())` | %s |" % ContentSchema.registry_name_of(ItemDef.new()))
	out.append("| `registry_name_of(null)` | （%s） |" % ContentSchema.registry_name_of(null))
	out.append("")
	out.append("## 类型化数组（原 empty_like 重建）")
	out.append("")
	var seen := {}
	for t in a["arrays"]:
		var k := "%s → %s" % [t["prop"], t["elem"]]
		if not seen.has(k):
			seen[k] = bool(t["same_script"]) and t["elem"] == t["rebuilt_elem"]
	for k in seen:
		out.append("- %s：%s" % [k, "重建一致" if seen[k] else "不一致"])
	print("\n".join(out))
	quit(0)


func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"


func _l(a: Array) -> String:
	return "无" if a.is_empty() else ", ".join(a.map(func(x) -> String: return String(x)))
