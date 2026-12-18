## MOD-155 局终日志与正式存档失败恢复的对照表（真 GameFlow、隔离存档、真记录器写到测试路径；跑完删掉）：
##     godot --headless --path . --script res://tools/mod_155_settle_order.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_155/mod155_settle_order.gd")
const T := preload("res://tests/run/test_mod_155_settle_order.gd")
const SEED := 20261855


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


static func _line(tag: String, f: GameFlow, c: TestSupport.Content, id: String, stage: String) -> String:
	var disk := T._disk(f, c)
	return "| %s | %s | %s | %d | %d | %d |" % [tag, stage, "在" if RunSave.exists(f.save_path) else "无",
		disk.settled_runs.count(id) if disk != null else 0, Q.log_rows(T._runs("tb"), id), disk.funds if disk != null else 0]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var rows: Array[String] = ["| 情形 | 判断 | 局档 | 正式存档记这一局 | 日志行数 | 正式存档的钱 |", "|---|---|---|---|---|---|"]
	for end in ["extract", "defeat"]:
		var f := T._flow(c, "tb")
		var s := T._play(f, c, end)
		var r := Q.new(f).settle()
		rows.append(_line("撤离" if end == "extract" else "战败", f, c, s.run_id, String(r["stage"])))
		T._clean("tb")
	var n := T._flow(c, "tb", false, false)
	var s1 := T._play(n, c, "extract")
	rows.append(_line("无记录器", n, c, s1.run_id, String(Q.new(n).settle()["stage"])))
	T._clean("tb")
	var o := T._flow(c, "tb")
	o.module_switches = {"progress.stats": false}
	var s2 := T._play(o, c, "extract")
	rows.append(_line("关日志", o, c, s2.run_id, String(Q.new(o).settle()["stage"])))
	T._clean("tb")
	var l := T._flow(c, "tb")
	var s3 := T._play(l, c, "extract")
	var la := T._block(T._runs("tb"))
	var lr := Q.new(l).settle()
	T._unblock(la)
	rows.append(_line("日志写失败", l, c, s3.run_id, String(lr["stage"])))
	T._clean("tb")
	var w := T._flow(c, "tb")
	var s4 := T._play(w, c, "extract")
	var wa := T._block(w.meta_path)
	var g := Q.new(w)
	var wr := g.settle()
	T._unblock(wa)
	rows.append(_line("正式存档写失败", w, c, s4.run_id, String(wr["stage"])))
	rows.append(_line("同次登录重写", w, c, s4.run_id, String(g.retry_write()["stage"])))
	T._clean("tb")
	var x := T._flow(c, "tb")
	var s5 := T._play(x, c, "extract")
	var xa := T._block(x.meta_path)
	Q.new(x).settle()
	T._unblock(xa)
	var h := T._flow(c, "tb", true)
	var gh := Q.new(h)
	var rec := gh.recover()
	rows.append(_line("写失败后重启（接着玩）", h, c, s5.run_id, String(rec["stage"])))
	h.run.force_extract()
	rows.append(_line("重启后再撤离", h, c, s5.run_id, String(gh.settle()["stage"])))
	var k := T._flow(c, "tb", true)
	rows.append(_line("二次登录", k, c, s5.run_id, String(Q.new(k).judge(s5.run_id)["stage"])))
	T._clean("tb")
	var y := T._flow(c, "tb")
	var s6 := T._play(y, c, "extract")
	var copy := FileAccess.get_file_as_string(y.save_path)
	Q.new(y).settle()
	var fw := FileAccess.open(y.save_path, FileAccess.WRITE)
	fw.store_string(copy)
	fw.close()
	var m := T._flow(c, "tb", true)
	var gm := Q.new(m)
	rows.append(_line("写成未删局档", m, c, s6.run_id, String(gm.judge()["stage"])))
	rows.append(_line("恢复后", m, c, s6.run_id, String(gm.recover()["after"])))
	T._clean("tb")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
