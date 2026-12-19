## MOD-500 删点重连对照表（独立小图，只在内存里改；不碰正式地图）：
##     godot --headless --path . --script res://tools/mod_500_graph_edit.gd -- --table
## 退出 0 = 每步的关联边、可走邻居、出入口、区域与独立表一致、没碰到的点不变、存读后导出相同，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_500/mod500_graph_edit.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20265000)
	var want := randi()
	seed(20265000)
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


static func _z(z: Dictionary) -> String:
	var keys: Array = z.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for k in keys:
		parts.append("%d：成员 [%s] 门 [%s]" % [k, _j(z[k].members), _j(z[k].gates)])
	return "；".join(parts) if not parts.is_empty() else "（空）"


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-500 删点重连后的邻接索引、区域和路线引用", ""]
	lines.append("图：1 出生 — 2 — 3（出生点兼区 1 门点）— 4 — 6（终点，区 2 唯一成员兼门点）；2→5 单向，另有 2—5 双向（平行）；5 — 6。")
	lines.append("路线 0：入口 1，[1, 2, 3, 4, 6]，止于 6；路线 1：入口 3，[3, 4, 6]，止于 6。引用写作「路线:点」。")
	lines.append("")
	lines.append("| 步 | 结果 | 应为 | version | 边数 | 出生点 | 终点 | 区域 | 不一致 | 未触及不变 | 残留引用 | 重新指向 | 一致 |")
	lines.append("|---|---|---|---|---:|---|---|---|---|---|---|---|---|")
	var rows := M.steps()
	for r in rows:
		all_ok = all_ok and r.match
		lines.append("| %s | %s | %s | %d → %d | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r.label, r.ok, r.want, r.v0, r.v1, r.edges,
			_j(r.entries), _j(r.goals), _z(r.zones), _j(r.bad) if not r.bad.is_empty() else "—", "是" if r.untouched_same else "否",
			_j(r.missing) if not r.missing.is_empty() else "—", _j(r.repointed) if not r.repointed.is_empty() else "—", "是" if r.match else "否"])
	var last: Dictionary = rows[rows.size() - 1]
	all_ok = all_ok and bool(last.get("same_bytes", false))
	lines.append("")
	lines.append("存读重建后导出逐字节相同：%s；version 存前 %d、读回 %d（不进存档，读回按加点加边重新数）。" % ["是" if last.same_bytes else "否", last.v0, last.v1])
	var dup := M.dup_member()
	lines.append("")
	lines.append("区成员重复写同一点 [2, 2]、门 [2, 2]，删点 2 后：区还在 %s，成员 %s，门 %s。" % ["是" if dup.zone_kept else "否", str(dup.members), str(dup.gates)])
	return "\n".join(lines)
