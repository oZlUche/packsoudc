extends SceneTree
## MOD-519 独立对照：godot --headless --path . -s res://tools/mod_519_repair_notice.gd -- --steps=SEQ [--off]
## SEQ 各步之间用 , 隔开：a / b / retype / empty / bad（主文件写坏）/ block（下一次写失败）/ read / consume。隔离目录 user://mod519/tool/。
## 打印一行 M519 {...}：每一步的返回、宿主读到的样子、独立账与三个文件在不在；坏参数退出 2。

const B := preload("res://core/run/mod_519/mod519_bench.gd")
const STEPS := ["a", "b", "retype", "empty", "bad", "block", "read", "consume"]


func _init() -> void:
	var seq: Array = []
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--steps="):
			seq = Array(x.substr(8).split(","))
		elif x == "--off":
			raw = {Mod519Keys.KEY: false}
		else:
			ok = false
	for s in seq:
		if not STEPS.has(s):
			ok = false
	if not ok or seq.is_empty():
		print("M519 bad_arg")
		quit(2)
		return
	var b := B.make("tool", raw)
	var rows: Array = []
	var blocked := false
	for s in seq:
		var row := {"step": s}
		match s:
			"a", "b", "retype", "empty":
				var r: SaveReport = SaveReport.new()
				if s == "a":
					r = B.rep_a()
				elif s == "b":
					r = B.rep_b()
				elif s == "retype":
					r = B.rep_retype_only()
				row.err = b.append(r)
				if blocked:
					b.unblock_tmp()
					blocked = false
			"bad":
				b.write_raw(b.path, "{not json")
			"block":
				b.block_tmp()
				blocked = true
			"read":
				row.host = B.shape(SaveReport.read(b.path))
			"consume":
				row.host = B.shape(b.consume())
		var f := b.files()
		f.erase("text")
		row.files = f
		row.own = b.own()
		rows.append(row)
	if blocked:
		b.unblock_tmp()
	print("M519 ", JSON.stringify(rows))
	AtomicFile.remove(b.path)
	quit(0)
