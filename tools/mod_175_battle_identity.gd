## MOD-175：独立进程两轮续玩。每条命令是一次单独开机；局档由原版存，候选账本另存一个文件。
##
##     godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --write      # 开局打一场
##     godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --read       # 新进程读回
##     godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --continue   # 读档续玩再打一场
##     godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --read
##
## 读进程退出码：0 = 序号连续、每场结算一次、旧收据无歧义无冲突；1 = 不符；2 = 没有账本。
extends CliTool

const T := preload("res://tests/run/test_mod_175_battle_identity.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const D := preload("res://core/run/mod_175/mod175_desk.gd")

const TAG := "proc"
const BOOK := "user://mod175_proc_book.json"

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


func _flow(c, keep: bool) -> GameFlow:
	var f := S.flow(c, T.PREFIX + TAG, 10000.0, null, keep)
	f.slots = SaveSlots.new(T.ROOT + "_" + TAG)
	f.slot = 1
	f.settings.battle_trace = false
	return f


func _write(again: bool) -> void:
	var c := GF._content()
	var f: GameFlow
	var desk: D
	if again:
		f = _flow(c, true)
		if not f.continue_run():
			print("续玩失败：读不到局档")
			code = 1
			return
		f.apply_battle_trace()
		desk = D.make(f)
		desk.load_into(JSON.parse_string(FileAccess.get_file_as_string(BOOK)) as Dictionary)
		desk.bind()
		var before := desk.order().seq
		var steps := 0
		while steps < 8 and desk.order().seq == before:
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
		if desk.order().seq == before:
			print("续玩：%d 步内没有再打一场" % steps)
			code = 1
			return
	else:
		T._wipe(TAG)
		f = _flow(c, false)
		var n := T._open(f, c)
		if n < 0:
			code = 1
			return
		desk = D.make(f)
		desk.bind()
		f.step_to(n)
		S.settle(f)
	var o := desk.order()
	for r in o.rows:
		desk.settle(int(r["seq"]))     # 已结算的同号返回 false，不重复
	f.save()
	var w := FileAccess.open(BOOK, FileAccess.WRITE)
	w.store_string(JSON.stringify(desk.save_of()))
	w.close()
	print("写进程 第 %d 轮：局 %s 场次 %d 收据 %d 胜负 %s 本局随机数 %s" % [2 if again else 1, o.run_id, o.seq, desk.receipts.seen.size(),
		o.rows.map(func(r): return r["won"]), JSON.stringify(f.run.rng.to_dict()).md5_text().left(8)])


func _read() -> int:
	if not FileAccess.file_exists(BOOK):
		print("读进程：没有账本")
		return 2
	var c := GF._content()
	var f := _flow(c, true)
	if not f.continue_run():
		print("读进程：读不到局档")
		return 1
	var desk := D.make(f)
	desk.load_into(JSON.parse_string(FileAccess.get_file_as_string(BOOK)) as Dictionary)
	var o := desk.order()
	var lg := o.legacy(f.run.mod09_ledger.seen)
	print("读进程：局 %s 场次 %d 收据 %d 本局随机数 %s" % [o.run_id, o.seq, desk.receipts.seen.size(), JSON.stringify(f.run.rng.to_dict()).md5_text().left(8)])
	for r in o.rows:
		print("  序号 %d：步 %d 点 %d 种子 %d 胜 %s" % [r["seq"], r["step"], r["node"], r["seed"], r["won"]])
	print("  旧收据：认领 %s 歧义 %d 冲突 %d 开账前 %d 未对应 %d" % [lg["claimed"], (lg["ambiguous"] as Array).size(), (lg["conflict"] as Array).size(),
		(lg["baseline"] as Array).size(), (lg["unmatched"] as Array).size()])
	var again := 0
	for r in o.rows:
		if desk.settle(int(r["seq"])):
			again += 1
	print("  读回后再结算成功 %d 次（应为 0）" % again)
	var seqs_ok := true
	for i in o.rows.size():
		seqs_ok = seqs_ok and int(o.rows[i]["seq"]) == i + 1
	var ok := seqs_ok and o.seq == o.rows.size() and desk.receipts.seen.size() == o.seq and again == 0 \
		and (lg["ambiguous"] as Array).is_empty() and (lg["conflict"] as Array).is_empty()
	return 0 if ok else 1
