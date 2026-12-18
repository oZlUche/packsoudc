## MOD-324 事件旗标对照表（真一局 free_mode，独立的测试存档路径，用完删掉）：
##     godot --headless --path . --script res://tools/mod_324_flags.gd -- --table
## 退出 0 = 表写完了，每一选的内存值 = 推演值，能写时落盘读回一样、写不进时如实报没存上，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_324/mod324_flags.gd")
const T := preload("res://tests/run/test_mod_324_flags.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SEED := 20263240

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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 推演与落盘 %s" % ["不变" if same_rand else "有变",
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


static func _row(name: String, r: Dictionary, want_ok: bool, want_persist: bool) -> String:
	var ok := bool(r["ok"]) == want_ok and bool(r["persisted"]) == want_persist and (not bool(r["ok"]) or bool(r["matches_plan"]) or bool(r["replayed"]))
	all_ok = all_ok and ok
	var nx: Array = r["next"]
	return "| %s | %d | %d | %d | %s | %s | %s | %s | %s |" % [name, Q.value_of(r["before"], T.F), Q.value_of(r["planned"], T.F) if bool(r["ok"]) else Q.value_of(r["before"], T.F),
		Q.value_of(r["after"], T.F), (str(Q.value_of(r["disk"], T.F)) if r["disk"] != null else "无文件"), "是" if bool(r["persisted"]) else "否",
		String(r["code"]) if r["code"] != &"" else "—", ("E %s / G %s" % ["开" if bool(nx[4]["flag_ok"]) else "禁", "开" if bool(nx[5]["flag_ok"]) else "禁"]) if not nx.is_empty() else "—",
		"是" if ok else "否"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 选项 | 之前 | 推演 | 内存 | 盘上 | 存上 | 码 | 下一选项 | 对 |", "|---|---|---|---|---|---|---|---|---|"]
	var f := T.setup(T.branch())
	var m := Q.make(f)
	rows.append(_row("A 立 1 再 +2", m.choose(0, "a"), true, true))
	rows.append(_row("A 同一请求号再交", m.choose(0, "a"), true, true))
	for pack in [[4, "E 要还没立（禁）", false, false], [1, "B −5", true, true], [2, "C 先拔再 +4", true, true], [3, "D 空键", true, true], [5, "G 要至少 3，+1", true, true]]:
		T.hang(f, T.branch())
		rows.append(_row(pack[1], m.choose(pack[0], String(pack[1])), pack[2], pack[3]))
	T.hang(f, T.branch())
	f.newer_slot = 1
	rows.append(_row("A（存档只读）", m.choose(0, "ro"), true, false))
	f.newer_slot = 0
	f.save_meta()
	var g := T.setup(T.branch(), true)
	rows.append("")
	rows.append("下一局（同一位读回）旗标 = %d。" % Q.value_of(g.meta.flags, T.F))
	all_ok = all_ok and Q.value_of(g.meta.flags, T.F) == Q.value_of(f.meta.flags, T.F)
	var ev := load("res://data/events/tut_elite.tres") as EventDef
	var p := Q.plan((ev.options[2] as EventOption).outcomes, {})
	rows.append("真实事件 tut_elite：补领前补领一项旗标条件 %s；补领后 tut_knife_given = %d，该项 %s。" % [
		"过" if bool(Q.options_view(ev, {})[2]["flag_ok"]) else "不过", Q.value_of(p["flags"], &"tut_knife_given"),
		"禁" if not bool(Q.options_view(ev, p["flags"])[2]["flag_ok"]) else "开"])
	Support.cleanup(T.PREFIX)
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
