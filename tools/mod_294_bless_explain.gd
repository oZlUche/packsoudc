## MOD-294 赐福替换逐位对照表（真物品库 + 真信仰表）：
##     godot --headless --path . --script res://tools/mod_294_bless_explain.gd -- --table
## 退出 0 = 表写完了，每组和 Blessings.substitute 同种子结果、顺序、件数、之后的下一个随机值都一样，物品库件数没变，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_294/mod294_bless_explain.gd")
const T := preload("res://tests/run/test_mod_294_bless_explain.gd")
const SEED := 20262940

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原函数 %s" % ["不变" if same_rand else "有变",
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


static func _rows(name: String, list: Array[StringName], active: StringName, ch: float, sd: int) -> Array[String]:
	var fs := T.faiths()
	var c := Q.check(list, T.db(), active, fs, ch, ch, T.rng(sd))
	all_ok = all_ok and bool(c["ok"])
	var e := Q.preview(list, T.db(), active, fs, ch, ch, T.rng(sd))
	var out: Array[String] = []
	for r in e["rows"]:
		out.append("| %s | %s | %d | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [name, String(active) if active != &"" else "未奉",
			ch * 100.0, int(r["at"]), r["id"], String(r["why"]) if r["why"] != &"" else "可换", r["source"],
			",".join((r["cands"] as Array).map(func(x): return String(x))) if not (r["cands"] as Array).is_empty() else "—",
			"%.3f" % float(r["roll"]) if float(r["roll"]) >= 0.0 else "—",
			("中 → %s" % r["faith"]) if bool(r["hit"]) else "不换", r["out"], "是" if bool(c["ok"]) else "否"])
	return out


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var s := T.samples()
	var before := T.all_ids().size()
	var rows: Array[String] = ["| 组 | 信仰 | 概率% | 位 | 原物品 | 判断 | 来源 | 候选 | 掷值 | 结果 | 换后 | = 原函数 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var mixed: Array[StringName] = [s["multi"], s["single"], s["none"], s["blessed"], s["unique"], s["bag"], s["multi"], &"no_such_item_294"]
	var fs := T.faiths()
	rows.append_array(_rows("混合 · 未奉 · 必中", mixed, &"", 1.0, 1))
	rows.append_array(_rows("混合 · 未奉 · 一半", mixed, &"", 0.5, 2))
	rows.append_array(_rows("混合 · 未奉 · 不中", mixed, &"", 0.0, 3))
	var short: Array[StringName] = [s["multi"], s["single"], s["none"], s["multi"]]
	rows.append_array(_rows("短单 · 已奉 · 必中", short, fs[0], 1.0, 4))
	rows.append_array(_rows("短单 · 已奉 · 不中", short, fs[0], 0.0, 5))
	rows.append_array(_rows("短单 · 已奉末位 · 一半", short, fs[fs.size() - 1], 0.5, 6))
	all_ok = all_ok and T.all_ids().size() == before
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
