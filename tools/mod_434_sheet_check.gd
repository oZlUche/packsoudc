## MOD-434 稀疏配置表对照表（临时工作簿写在系统临时目录、用完删；实表只读）：
##     godot --headless --path . --script res://tools/mod_434_sheet_check.gd -- --table
## 退出 0 = 实表逐格与表头映射一致、没被改动，样例的错位都落在已记的几处，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_434/mod434_sheet_check.gd")
## 样例里已记的错位（格位或首个问题），别的样例应当一致
const KNOWN := {"number_header": "header_not_text", "shared_inline": "B2", "bool_number": "C1", "no_ref": "A1"}

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264340)
	var want := randi()
	seed(20264340)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "符合" if all_ok else "不符"])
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


static func _first(r: Dictionary) -> String:
	var f: Dictionary = r.first
	if f.is_empty():
		return "—"
	return "%s %s：独立 `%s`，实际 `%s`（%s，%s）" % [f.get("sheet", "第 %s 行" % f.get("row", "")), f.get("addr", f.get("key", "")), str(f.want), str(f.got), f.why, f.where]


static func table() -> String:
	var lines: Array[String] = ["# MOD-434 稀疏配置表对照", "", "## 临时工作簿", "",
		"| 样例 | 有值格 | 逐格错位 | 首次错位（read） | 行 实际/独立 | 有键 / 空值 / 缺键 | 重名表头 | 首次错位（rows_as_dicts） |", "|---|---|---|---|---|---|---|---|"]
	for s in M.samples():
		var path := M.write_book(s[0], s[1], s[2])
		var r := M.compare_read(path)
		var d := M.compare_dicts(path, String(s[1][0][0]))
		M.drop(path)
		var key := String(r.first.get("addr", "")) if not (r.first as Dictionary).is_empty() else String(d.first.get("why", ""))
		if KNOWN.has(s[0]):
			all_ok = all_ok and key == KNOWN[s[0]]
		elif s[0] != "no_ref":
			all_ok = all_ok and r.bad.is_empty() and d.bad.is_empty()
		lines.append("| %s | %d | %d | %s | %d / %d | %d / %d / %d | %s | %s |" % [s[0], r.cells, r.bad.size(), _first(r), d.rows, d.own_rows,
			d.keys, d.nulls, d.missing, ", ".join(PackedStringArray(d.dups)) if not (d.dups as Array).is_empty() else "—", _first(d)])
	lines.append_array(["", "## JSON 格", "", "| 格子 | json_cell | 问题 | 独立 |", "|---|---|---|---|"])
	for v in M.JSON_CELLS:
		var p: Array[String] = []
		var got := XlsxReader.json_cell(v, "格", p)
		var own := M.own_json(v)
		all_ok = all_ok and got == own[0] and p.is_empty() == own[1]
		lines.append("| `%s` | `%s` | %s | `%s` %s |" % [JSON.stringify(v), JSON.stringify(got), "；".join(PackedStringArray(p)) if not p.is_empty() else "—", JSON.stringify(own[0]), "可用" if own[1] else "不可用"])
	lines.append_array(["", "## 格子转文字", "", "| 格子 | cell_text | 独立 |", "|---|---|---|"])
	for v in M.TEXT_CELLS:
		lines.append("| `%s` | `%s` | `%s` |" % [var_to_str(v), XlsxReader.cell_text(v), M.own_text(v)])
	lines.append_array(["", "## 通用实表（只读）", "", "| 文件 | 表 | 有值格 | 逐格错位 | 行 | 有键 / 空值 / 缺键 | 没改动 |", "|---|---|---|---|---|---|---|"])
	for pair in M.REAL:
		var r := M.real(pair[0], pair[1])
		all_ok = all_ok and r.read.bad.is_empty() and r.dicts.bad.is_empty() and r.untouched and r.dicts.rows > 0
		lines.append("| %s | %s | %d | %d | %d / %d | %d / %d / %d | %s |" % [pair[0], pair[1], r.read.cells, r.read.bad.size(), r.dicts.rows, r.dicts.own_rows,
			r.dicts.keys, r.dicts.nulls, r.dicts.missing, "是" if r.untouched else "否"])
	return "\n".join(lines)
