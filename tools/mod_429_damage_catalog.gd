## MOD-429 证据表：逐 ID 查表结果、实际查表 vs 独立资源清单、仅内置 / 覆盖 / 重置 / 未知键 / 两轮顺序。
## godot --headless --path . --script res://tools/mod_429_damage_catalog.gd
extends SceneTree

const X := preload("res://core/run/mod_429/mod429_catalog.gd")


func _b(v: Variant) -> String:
	return "是" if bool(v) else "否"


func _line(r: Dictionary) -> String:
	var d: Dictionary = r["def"]
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["id"], r["source"], r["family_of"], r["nature_zh"] if r["nature_zh"] != "" else "—",
		r["name_zh"], r["name_en"], _b(d.get("armor")), _b(d.get("provokes")), _b(d.get("pure")), "有" if r["describe_zh"] != "" else "空", _b(r["packet_same"])]


const HEAD := "| id | 来源 | family_of | 性质 | 中文名 | 英文名 | 吃护甲 | 招致反应 | 真实 | 中文说明 | 伤害包现查同一份 |"
const SEP := "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"


func _init() -> void:
	var out: Array[String] = ["# MOD-429 伤害类型的内置回退与内容覆盖", "", "## 正式表（原入口逐 ID）", "", HEAD, SEP]
	for r: Dictionary in X.table():
		out.append(_line(r))
	out.append("")
	out.append("## 实际查表 vs 独立资源清单（忽略缓存重装）")
	out.append("")
	out.append("| id | 内置有 | 内容有 | 实际与清单不同的字段 | 内容与内置不同的字段 |")
	out.append("| --- | --- | --- | --- | --- |")
	for r: Dictionary in X.compare()["rows"]:
		out.append("| %s | %s | %s | %s | %s |" % [r["id"], _b(r["in_builtin"]), _b(r["in_content"]), "、".join(r["diff"]) if not (r["diff"] as Array).is_empty() else "—", "、".join(r["content_vs_builtin"]) if not (r["content_vs_builtin"] as Array).is_empty() else "—"])
	var c := X.cases()
	out.append("")
	out.append("## 仅内置（不装内容）")
	out.append("")
	out.append(HEAD)
	out.append(SEP)
	for k in ["fire", "poison", "bleed"]:
		out.append(_line(c["builtin_only"][k]))
	var o: Dictionary = c["overlay"]
	out.append("")
	out.append("## 同 id 覆盖与仅内容（临时目录两份：fire 不吃护甲、不招致反应、无说明；新类型 mod429_frost 归冰霜）")
	out.append("")
	out.append(HEAD)
	out.append(SEP)
	out.append(_line(o["before"]))
	out.append(_line(o["fire"]))
	out.append(_line(o["frost"]))
	out.append("")
	out.append("- 原 load_dir 装了 %d 份；原 register 同 id %s、新 id %s" % [int(o["loaded"]), "收" if bool(o["register_fire"]) else "拒", "收" if bool(o["register_new"]) else "拒"])
	out.append("- 覆盖前取到的 fire 对象：吃护甲 %s，是不是当前那份 %s；同一伤害包覆盖后 def() 吃护甲 %s" % [_b(o["held_old"]["armor"]), _b(o["held_is_current"]), _b(o["packet_now"]["armor"])])
	out.append("- 清单：%s" % ", ".join(o["ids"]))
	var r: Dictionary = c["reset"]
	var ca: Dictionary = c["cache"]
	out.append("")
	out.append("## 重置后再装")
	out.append("")
	out.append("- 原 reset_to_builtins 后：mod429_frost 有 %s，运行时登记 mod429_reg 有 %s，fire 来源 %s，共 %d 种" % [_b(r["frost"]["has"]), _b(r["reg"]["has"]), r["fire"]["source"], (r["ids"] as Array).size()])
	out.append("- 改内容里 fire 的中文名再重置：同一个对象 %s，重置后名字「%s」，文件里「%s」（之后改回）" % [_b(ca["same_object"]), ca["name_after_reset"], ca["fresh_file_name"]])
	out.append("")
	out.append("## 未知键（原入口给共用回退并告警）")
	out.append("")
	out.append("| 键 | 登记 | 会告警 | family_of | 名字 | 回退 id | 回退 family_of | 回退吃护甲 / 招致反应 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for k: String in c["unknown"]:
		var u: Dictionary = c["unknown"][k]
		out.append("| `%s` | %s | %s | `%s` | `%s` | %s | %s | %s / %s |" % [k, _b(u["has"]), _b(u["would_warn"]), u["family_of"], u["name_zh"], u["fallback"]["id"], u["fallback_family_of"], _b(u["fallback"]["armor"]), _b(u["fallback"]["provokes"])])
	out.append("")
	out.append("两个不同未知键拿到同一份回退：%s。" % _b(c["unknown_same_fallback"]))
	out.append("")
	out.append("## 两轮顺序")
	out.append("")
	out.append("- 第一轮 %s；重置后第二轮 %s；字母序 %s；场景结束原表恢复 %s" % [", ".join(c["order"]["round1"]), ", ".join(c["order"]["round2"]), _b(c["order"]["alphabetical"]), _b(c["restored"])])
	var dir := "res://docs/collaboration/推进/工作中/claude-4/MOD-429-evidence"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("catalog.md"), FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("\n".join(out))
	quit()
