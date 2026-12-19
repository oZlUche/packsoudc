## MOD-418 反应缩放往返对照表（只读反应数据，导入导出都在内存里，不注册反应、不写文件）：
##     godot --headless --path . --script res://tools/mod_418_reaction_scaling.gd -- --table
## 退出 0 = 样例与 10 份实数据：定位与独立一致、各层数实际值与独立一致、两轮往返一致，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_418/mod418_reaction_scaling.gd")
const T := preload("res://tests/run/test_mod_418_reaction_scaling.gd")
const DIR := "res://data/authoring/reactions"

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264180)
	var want := randi()
	seed(20264180)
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


static func _v(x: Variant) -> String:
	if x is float:
		return ("%.2f" % x).rstrip("0").rstrip(".")
	return str(x)


static func _values(title: String, data: Dictionary, strict: bool) -> Array[String]:
	var r := M.check(data)
	if strict:
		all_ok = all_ok and r.first.ok and r.mismatch.is_empty() and r.same_place and r.same_scaling and r.same_values and r.located == r.own_located
	var lines: Array[String] = ["", "## " + title, ""]
	lines.append("导入：%s；定位 %s；独立定位 %s；导出无 scaling 键 %s；第二轮导入 %s；两轮定位 %s、行 %s、数值 %s。" % ["通过" if r.first.ok else "拒绝 " + str(r.first.errors),
		str(r.located), "一致" if r.located == r.own_located else str(r.own_located), "是" if r.no_scaling_key else "否", "通过" if r.second.ok else "拒绝",
		"同" if r.same_place else "异", "同" if r.same_scaling else "异", "同" if r.same_values else "异"])
	if r.values.is_empty():
		return lines
	var header := "| 效果 | 字段 |"
	var sep := "|---:|---|"
	for n in M.NS:
		header += " N=%d |" % n
		sep += "---|"
	lines.append_array(["", header, sep])
	var by := {}
	for v in r.values:
		var k := "%d|%s" % [v.effect, v.field]
		by.get_or_add(k, []).append(v)
	for k in by:
		var parts := String(k).split("|")
		var line := "| %s | %s |" % [parts[0], parts[1]]
		for v in by[k]:
			line += " %s%s |" % [_v(v.got), "" if v.same else "（独立 %s）" % _v(v.want)]
		lines.append(line)
	lines.append("")
	lines.append("导出写回：`%s`" % JSON.stringify(r.dumped.get("effects", [])))
	return lines


static func table() -> String:
	var lines: Array[String] = ["# MOD-418 反应缩放往返"]
	lines.append_array(_values("通用样例（火冰，6 条效果）", M.sample(), true))
	lines.append_array(_values("通用样例 · 效果倒序", M.swapped(M.sample()), true))
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(f)))
		if data is Dictionary:
			lines.append_array(_values("实数据 · " + f, data, true))
	lines.append_array(_values("边界 · max 0（参数错配）", T._one({"type": "apply_status", "buff": "bleed", "stacks": {"stacks": "n", "max": 0}}), false))
	lines.append_array(_values("边界 · max 写成字串", T._one({"type": "apply_status", "buff": "bleed", "stacks": {"stacks": "n", "max": "abc"}}), false))
	lines.append_array(_values("边界 · per_stack 0", T._one({"type": "deal_damage", "damage_stat": "", "amount": {"per_stack": 0}}), false))
	lines.append_array(["", "## 预期拒绝", "", "| 写法 | 报错 |", "|---|---|"])
	for e in [{"type": "apply_status", "buff": "deflect", "duration_sec": {"seconds": "n"}}, {"type": "deal_damage", "damage_stat": "", "amount": {"per_stack": "x"}},
		{"type": "deal_damage", "damage_stat": "", "nope": {"per_stack": 1.0}}, {"type": "apply_status", "buff": "bleed", "duration_sec": {"seconds": "n", "max": 3.0}},
		{"type": "deal_damage", "damage_stat": "", "amount": {"stacks": "2n"}}]:
		var r := M.load_one(T._one(e))
		all_ok = all_ok and not r.ok
		var errs: Array[String] = []
		for x in r.errors:
			errs.append("%s：%s" % [x[0], x[1]])
		lines.append("| `%s` | %s |" % [JSON.stringify(e), "；".join(errs)])
	return "\n".join(lines)
