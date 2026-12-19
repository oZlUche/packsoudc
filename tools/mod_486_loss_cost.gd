## MOD-486 战败代价对照表（通用上下文：合成小图 + 仓库真数据，只在内存里打；不走求饶、猎手、逃跑）：
##     godot --headless --path . --script res://tools/mod_486_loss_cost.gd -- --table
## 退出 0 = 每场的代价、扣费、已免次数、终局原因与独立复算一致，立即与暂存后开战结果一样，
## 且全局随机流、user:// 顶层文件都和之前一样（真打会占物品编号，不核这一项）。
extends CliTool

const M := preload("res://core/run/mod_486/mod486_loss_cost.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264860)
	var want := randi()
	seed(20264860)
	print(table())
	var same_rand := randi() == want
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


const WHY := {"charged": "扣", "forgiven": "免罚", "none": "无代价", "death": "必死", "won": "赢了"}


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-486 普通节点战败代价取值和免罚扣减", ""]
	lines.append("组的参数见 `Mod486LossCost.cases()`：体力上限、配额（free_losses）、减免（loss_discount）、有无规则表。")
	var now := M.all_rows("now")
	var later := M.all_rows("pending")
	for pair in [["立即开战", now], ["停在战前准备后开战", later]]:
		lines.append("")
		lines.append("## " + pair[0])
		lines.append("")
		lines.append("| 组 | 类型 | 来源 | 代价 | 暂存参数 | 赢 | 体力 | 扣 | 独立扣 | 已免 | 独立已免 | 原因 | 终局 | 独立终局 | 一致 |")
		lines.append("|---|---|---|---:|---:|---|---|---:|---:|---:|---:|---|---|---|---|")
		for r in pair[1]:
			all_ok = all_ok and r.match
			lines.append("| %s | %s | %s | %d | %s | %s | %d → %d | %d | %d | %d | %d | %s | %s | %s | %s |" % [r.case, r.type, r.from, r.cost,
				"—" if r.stored_cost == null else str(r.stored_cost), "是" if r.won else "否", r.v_before, r.v_after, r.spent, r.own_charge,
				r.forgiven, r.own_forgiven, WHY.get(r.why, r.why), ", ".join(PackedStringArray(r.ends)), r.own_end, "是" if r.match else "否"])
	var same := M.same_both(now, later)
	all_ok = all_ok and same
	lines.append("")
	lines.append("立即与暂存后开战逐场一样：%s。" % ("是" if same else "否"))
	var change := M.pending_rule_change()
	lines.append("")
	lines.append("暂存后改表：暂存时普通战代价 %d，暂存里记的参数 %d；开战前把表改成 4，实际扣 %d。" % [change.at_store, change.stored, change.spent])
	return "\n".join(lines)
