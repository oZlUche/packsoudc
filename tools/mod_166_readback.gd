## MOD-166：独立进程读回。写进程打真实战斗并留档；读进程是另一次开机，只凭档里的回放簿和统计核对。
##
##     godot --headless --path . --script res://tools/mod_166_readback.gd -- --write     # 第一轮：开局打一场
##     godot --headless --path . --script res://tools/mod_166_readback.gd -- --read      # 新进程读回
##     godot --headless --path . --script res://tools/mod_166_readback.gd -- --continue  # 第二轮：读档续玩再打一场
##     godot --headless --path . --script res://tools/mod_166_readback.gd -- --read
##
## 读进程退出码：0 = 整局可还原且统计文件未被读改；1 = 不可还原或文件被动过；2 = 没有写进程留下的清单。
extends CliTool

const T := preload("res://tests/run/test_mod_166_replay_source.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_166/mod166_source.gd")

const TAG := "rb"
const NOTE := "user://mod166_readback.json"

var code := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--write"):
		_write(false)
	elif args.has("--continue"):
		_write(true)
	elif args.has("--read"):
		code = _read()
	finish(code)


static func _slot_dir() -> String:
	return "%s_%s/1" % [T.ROOT, TAG]


func _write(again: bool) -> void:
	var c := GF._content()
	var f: GameFlow = null
	if again:
		f = S.flow(c, T.PREFIX + TAG, 10000.0, null, true)
		f.slots = SaveSlots.new(T.ROOT + "_" + TAG)
		f.slot = 1
		if not f.continue_run():
			print("续玩失败：读不到局档")
			code = 1
			return
		var before := RunReplays.count(M.paths(_slot_dir(), f.run.run_id)["replays"])
		var steps := 0
		while steps < 8 and RunReplays.count(M.paths(_slot_dir(), f.run.run_id)["replays"]) == before:
			steps += 1
			var pick := -1
			for n in f.run.map.neighbors(f.run.current_node().id):
				var node := f.run.map.get_node(n)
				if node.is_visited():
					continue
				if node.type == &"battle" or node.type == &"elite":
					pick = n
					break
				if pick < 0:
					pick = n
			if pick < 0:
				break
			f.step_to(pick)
			S.settle(f)
			print("续玩走到 %d（%s）" % [pick, f.run.map.get_node(pick).type])
		if RunReplays.count(M.paths(_slot_dir(), f.run.run_id)["replays"]) == before:
			print("续玩：%d 步内没有再打一场" % steps)
			code = 1
			return
	else:
		T._wipe(T.ROOT + "_" + TAG)
		f = T._fought(TestCase.new(), c, TAG)
		if f == null:
			code = 1
			return
	var p := M.paths(_slot_dir(), f.run.run_id)
	var note := {
		"run_id": f.run.run_id,
		"round": 2 if again else 1,
		"replays": RunReplays.count(p["replays"]),
		"stats_md5": FileAccess.get_md5(p["stats"]),
	}
	var w := FileAccess.open(NOTE, FileAccess.WRITE)
	w.store_string(JSON.stringify(note))
	w.close()
	print("写进程 第 %d 轮：%s" % [note["round"], JSON.stringify(note)])


func _read() -> int:
	if not FileAccess.file_exists(NOTE):
		print("读进程：没有清单")
		return 2
	var note: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NOTE))
	var run_id := str(note["run_id"])
	var c := GF._content()
	var p := M.paths(_slot_dir(), run_id)
	var res := M.check(_slot_dir(), run_id, c.buffs)
	var after := FileAccess.get_md5(p["stats"])
	print("读进程 第 %d 轮：run=%s 可还原=%s 原因=%s 回放=%d 统计=%d 写时回放=%d" % [int(note["round"]), run_id, res["ok"], res["why"], res["replays"], res["stats"], int(note["replays"])])
	for b in res["battles"]:
		print("  第 %d 场：eligible=%s why=%s diff=%s missing=%s" % [b["index"], b["eligible"], b.get("why", ""), b["diff"], b["missing"]])
	print("  统计文件 md5 读前=%s 读后=%s" % [note["stats_md5"], after])
	var same := after == str(note["stats_md5"]) and int(res["replays"]) == int(note["replays"])
	return 0 if bool(res["ok"]) and same else 1
