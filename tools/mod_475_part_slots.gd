## MOD-475 规则构件四槽对照表（样本只在内存与临时导入上下文；正式资产与词表只读）：
##     godot --headless --path . --script res://tools/mod_475_part_slots.gd -- --table
## 退出 0 = 每行 part / root / filled / 预览与独立一致，真实构件全部合法，且物品编号计数、全局随机流、user:// 顶层文件不变。
extends CliTool

const M := preload("res://core/run/mod_475/mod475_part_slots.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264750)
	var want := randi()
	seed(20264750)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _j(a: Array) -> String:
	return ", ".join(PackedStringArray(a.map(func(x) -> String: return str(x))))


static func _yn(b: bool) -> String:
	return "是" if b else "否"


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-475 规则构件四槽、合法性与编辑预览", ""]
	lines.append("## 导入样本（键序 = 赋值次序）")
	lines.append("")
	lines.append("| 样本 | 键序 | 已填（固定槽序） | 类型 | filled | 首项 | root | 预览 | 只留首项的预览 | 一致 | 导入 | 登记 | 预览非空但不合法 |")
	lines.append("|---|---|---|---|---:|---|---|---|---|---|---|---|---|")
	for r in M.import_rows():
		all_ok = all_ok and r.match
		lines.append("| %s | %s | %s | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r.label, _j(r["keys"]), _j(r.slots), _j(r.types),
			r.filled, r.part_slot, r.root, r.preview, r.first_preview, _yn(r.match), "通过" if r.import_ok else "报错",
			_yn(r.registered), "**是**" if M.shown_but_illegal(r) else ""])
	lines.append("")
	lines.append("诊断：")
	for r in M.import_rows():
		if not r.errors.is_empty():
			lines.append("- %s：%s" % [r.label, "；".join(PackedStringArray(r.errors))])
	lines.append("")
	lines.append("## 内存赋值次序")
	lines.append("")
	lines.append("| 赋值次序 | 已填（固定槽序） | 首项 | root | 预览 | 一致 |")
	lines.append("|---|---|---|---|---|---|")
	for r in M.memory_rows():
		all_ok = all_ok and r.match
		lines.append("| %s | %s | %s | %s | %s | %s |" % [_j(r["keys"]), _j(r.slots), r.part_slot, r.root, r.preview, _yn(r.match)])
	lines.append("")
	lines.append("## 引用两槽构件 `@two`（节奏 + 扳机，导入报错但已登记）")
	lines.append("")
	for r in M.ref_rows():
		lines.append("- 放进 %s：%s%s" % [r.slot, "通过，得到 " + r.got if r.ok else "报错", "（" + "；".join(PackedStringArray(r.errors)) + "）" if not r.errors.is_empty() else ""])
	lines.append("")
	lines.append("## 预览相同、数据不同")
	lines.append("")
	for c in M.collision_rows():
		lines.append("- %s：「%s」/「%s」，都合法 %s" % [c.label, c.a, c.b, _yn(c.ok)])
	lines.append("")
	lines.append("## 真实构件库（data/rule_parts，只读）")
	lines.append("")
	lines.append("| id | 槽 | 类型 | 预览 | 一致 | 合法 |")
	lines.append("|---|---|---|---|---|---|")
	var real := M.real_rows()
	for r in real:
		all_ok = all_ok and r.match and r.own_legal
		lines.append("| %s | %s | %s | %s | %s | %s |" % [r.label, _j(r.slots), _j(r.types), r.preview, _yn(r.match), _yn(r.own_legal)])
	var ids_ok := M.real_ids_match()
	all_ok = all_ok and ids_ok
	lines.append("")
	lines.append("共 %d 份；与作者数据 id 一一对应：%s。" % [real.size(), _yn(ids_ok)])
	lines.append("")
	lines.append("编辑器下拉 `parts_for` 的顺序（注释说按 id 排）：")
	for o in M.order_rows():
		lines.append("- %s：%s（字面序 %s）" % [o.root, _j(o.got), "一致" if o.same else "不一致：" + _j(o.sorted)])
	return "\n".join(lines)
