extends SceneTree
## MOD-517 独立对照：godot --headless --path . -s res://tools/mod_517_prev_report.gd -- --main=KIND --prev=KIND [--no-report] [--off]
## KIND = good / trunc / nochap / missing；主档用 A 局（111、1 件），上一份用 B 局（222、2 件）。隔离目录 user://mod517/tool/，止于读取。
## 打印一行 M517 {...}：宿主采用的局、资金、物品、来源、内容标记、打捞，独立账，读后原文件是否未变；坏参数退出 2。

const B := preload("res://core/run/mod_517/mod517_bench.gd")
const KINDS := ["good", "trunc", "nochap", "missing"]


func _init() -> void:
	var m := ""
	var p := ""
	var rep := true
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--main="):
			m = x.substr(7)
		elif x.begins_with("--prev="):
			p = x.substr(7)
		elif x == "--no-report":
			rep = false
		elif x == "--off":
			raw = {Mod517Keys.KEY: false}
		else:
			ok = false
	if not ok or not KINDS.has(m) or not KINDS.has(p):
		print("M517 bad_arg")
		quit(2)
		return
	var b := B.make(raw)
	b.lay("tool", ["A", m], ["B", p])
	var f0 := b.files()
	var h := b.read(rep)
	print("M517 ", JSON.stringify({"host": h, "own": b.own(["A", m], ["B", p]), "files_same": b.files() == f0}))
	quit(0)
