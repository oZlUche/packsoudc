## MOD-506 生成图公共校验对照表（样本图只在内存里造）：
##     godot --headless --path . --script res://tools/mod_506_common_check.gd -- --table
## 退出 0 = 每个样本的规则名、条数、漏点样例、可达集合都与独立一致，且物品编号计数、全局随机流、user:// 顶层文件不变。
extends CliTool

const M := preload("res://core/run/mod_506/mod506_common_check.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20265060)
	var want := randi()
	seed(20265060)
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


static func _t(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in d:
		parts.append("%s ×%d" % [k, d[k]])
	return ", ".join(parts) if not parts.is_empty() else "—"


static func _j(a: Array) -> String:
	return ", ".join(PackedStringArray(a.map(func(x) -> String: return str(x)))) if not a.is_empty() else "—"


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-506 生成图的公共校验与多入口覆盖", ""]
	lines.append("| 样本 | 通过 | 规则与条数 | 独立 | 可达（reachable_from） | 可达里不存在的点 | 构造时被拦 | 一致 |")
	lines.append("|---|---|---|---|---|---|---|---|")
	var rows := M.samples()
	for r in rows:
		all_ok = all_ok and r.match
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % [r.label, "是" if r.ok else "否", _t(r.tally), _t(r.own_tally),
			_j(r.reach), _j(r.ghosts), _j(r.refused), "是" if r.match else "否"])
	lines.append("")
	lines.append("## 诊断原文")
	lines.append("")
	for r in rows:
		if not r.messages.is_empty():
			lines.append("- %s：%s" % [r.label, "；".join(PackedStringArray(r.messages))])
	return "\n".join(lines)
