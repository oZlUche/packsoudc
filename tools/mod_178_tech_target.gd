## MOD-178 科技目标追踪与结算提示分离对照表（真 GameFlow，隔离局外档；真科技表）：
##     godot --headless --path . --script res://tools/mod_178_tech_target.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_178/mod178_tech_target.gd")
const T := preload("res://tests/run/test_mod_178_tech_target.gd")
const S := preload("res://tests/run/flow_support.gd")
const SEED := 20261878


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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _row(name: String, how: String, c: TestSupport.Content, f: GameFlow, n: Array, r: Dictionary) -> String:
	var v := Q.view(f, bool(r.get("hint", true)))
	var short: Dictionary = v["short"]
	var gap := ""
	if not short.is_empty():
		var parts: Array[String] = []
		for k in short.get("items", {}):
			parts.append("%s×%d" % [k, int(short["items"][k])])
		if int(short.get("insight", 0)) > 0:
			parts.append("见识×%d" % int(short["insight"]))
		gap = " ".join(parts)
	return "| %s | %s | %s | %s | %s | %d | %s | %s |" % [name, how, String(r.get("why", "")), String(f.meta.tracked_tech),
		String(T.disk(c, f)), n[0], gap, "有" if String(v["line"]) != "" else "无"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var rows: Array[String] = ["| 情形 | 走法 | 拒绝 | 内存 | 盘上 | changed | 还差 | 那一行 |", "|---|---|---|---|---|---|---|---|"]
	var f := T.flow(c, "tool")
	var n := T.count(f)
	rows.append(_row("设为不屈", "MOD-178", c, f, n, Q.choose(f, &"undaunted", Q.SET)))
	rows.append(_row("同项再设", "MOD-178", c, f, n, Q.choose(f, &"undaunted", Q.SET)))
	rows.append(_row("换侦察", "MOD-178", c, f, n, Q.choose(f, &"scouting", Q.TOGGLE)))
	rows.append(_row("同项再点", "MOD-178", c, f, n, Q.choose(f, &"scouting", Q.TOGGLE)))
	rows.append(_row("无效项", "MOD-178", c, f, n, Q.choose(f, &"no_such_tech", Q.SET)))
	Q.choose(f, &"undaunted", Q.SET)
	var held := T.block(f.meta_path)
	rows.append(_row("写盘失败", "MOD-178", c, f, n, Q.choose(f, &"scouting", Q.SET)))
	T.unblock(held)
	rows.append(_row("重试", "MOD-178", c, f, n, Q.choose(f, &"scouting", Q.SET)))
	Q.choose(f, &"undaunted", Q.SET)
	T.T110._add(f.meta, f.items, &"steel_ingot")
	rows.append(_row("缺材料（有 1 钢锭）", "查", c, f, n, {}))
	rows.append(_row("缺材料，提示关", "查", c, f, n, {"hint": false}))
	f.meta.tech_levels["undaunted"] = TechService.find(f.tech_defs, &"undaunted").max_level()
	rows.append(_row("满级", "查", c, f, n, {}))
	S.cleanup(T.PREFIX + "tool")
	var g := T.flow(c, "tool_orig")
	var m := T.count(g)
	g.track_tech(&"undaunted")
	held = T.block(g.meta_path)
	g.track_tech(&"scouting")
	T.unblock(held)
	rows.append(_row("写盘失败", "原 track_tech", c, g, m, {}))
	S.cleanup(T.PREFIX + "tool_orig")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
