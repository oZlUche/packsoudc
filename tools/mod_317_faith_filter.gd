## MOD-317 信仰关闭时掉落与精英宝箱的过滤对照表（真一局 free_mode，同种子开两局：一局关信仰、一局开）：
##     godot --headless --path . --script res://tools/mod_317_faith_filter.gd -- --table
## 退出 0 = 表写完了，过滤与 NodeEvents._strip_faith / _faith_ok 一致、开箱关的只少归神那几件，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_317/mod317_faith_filter.gd")
const T := preload("res://tests/run/test_mod_317_faith_filter.gd")
const SEED := 20263170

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


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var off := T.start_run(false)
	var on := T.start_run(true)
	var rows: Array[String] = ["| 处 | 位 | 物品 | 有定义 | 归神 | 赐福版 | 关信仰去向 | 落位 | 开信仰 |", "|---|---|---|---|---|---|---|---|---|"]
	var r := Q.strip(T.rolled(), off.items, false)
	all_ok = all_ok and bool(Q.check_strip(off.events, T.rolled())["ok"]) and bool(Q.check_strip(on.events, T.rolled())["ok"])
	for x in r["rows"]:
		rows.append("| %s | %d | %s | %s | %s | %s | %s | %s | 留 |" % [x["key"], int(x["at"]), x["id"], "是" if bool(x["found"]) else "否",
			("是（%s）" % x["tag"]) if bool(x["faith"]) else "否", "是" if bool(x["blessed"]) else "否", x["fate"], str(x["to"]) if int(x["to"]) >= 0 else "—"])
	var node := off.map.get_node(off.travel.current_id)
	var content := {"board": [6, 5], "items": []}
	rows.append("")
	rows.append("尸体（直接掉落的实际去向）：关信仰 %s；开信仰 %s。" % [Q.corpse_ids(off.events, node, content, T.rolled()),
		Q.corpse_ids(on.events, on.map.get_node(on.travel.current_id), content, T.rolled())])
	rows.append("")
	rows.append("| 宝箱两件 | 关信仰 | 开信仰 | = 原函数 |")
	rows.append("|---|---|---|---|")
	for pair in [[&"thorn_seed", &"shortsword_brute"], [&"knife", &"tibia_violence"], [&"blessed_longbow", &""], [T.MISSING, &"knife"]]:
		var co := Q.chest(pair[0], pair[1], off.items, false)
		var cn := Q.chest(pair[0], pair[1], on.items, true)
		var ok := bool(Q.check_chest(off.events, pair[0], pair[1])["ok"]) and bool(Q.check_chest(on.events, pair[0], pair[1])["ok"])
		all_ok = all_ok and ok
		rows.append("| %s / %s | %s / %s | %s / %s | %s |" % [pair[0], pair[1] if pair[1] != &"" else "—", co["prize"] if co["prize"] != &"" else "空",
			co["bonus"] if co["bonus"] != &"" else "空", cn["prize"], cn["bonus"] if cn["bonus"] != &"" else "—", "是" if ok else "否"])
	var finds := {}
	for pack in [[off, false], [on, true]]:
		var s: RunState = pack[0]
		var n := T._elite_node(s)
		var cc := Q.chest(&"thorn_seed", &"shortsword_brute", s.items, bool(pack[1]))
		ChestPlacer.place_elite(n, 2, &"ruins", cc["prize"], cc["bonus"])
		s.travel.current_id = n.id
		s.events.open_chest(n)
		finds[pack[1]] = s.events.current_search.found.duplicate()
		s.events.current_search.leave()
	var f_on: Array = finds[true]
	var rest: Array = f_on.filter(func(x): return x != &"thorn_seed" and x != &"shortsword_brute")
	all_ok = all_ok and finds[false] == rest
	rows.append("")
	rows.append("开箱（必出 thorn_seed、多给 shortsword_brute）：关信仰 %s；开信仰 %s；随机那几件一样：%s。" % [finds[false], f_on, "是" if finds[false] == rest else "否"])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
