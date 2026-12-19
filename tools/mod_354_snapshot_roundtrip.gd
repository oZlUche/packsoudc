## MOD-354 探索快照往返对照表（通用开局走五步，中途转一件、拿掉一件；写失败；空棋盘；旧行；摆不回原位）：
##     godot --headless --path . --script res://tools/mod_354_snapshot_roundtrip.gd -- --table
## 文件只写 user://test_mod354/（跑完删掉）。退出 0 = 每步读回一致、写失败如实报、源棋盘不变，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_354/mod354_snapshot_roundtrip.gd")
const T := preload("res://tests/run/test_mod_354_snapshot_roundtrip.gd")
const SEED := 20263540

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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 各行结论 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "合预期" if all_ok else "不合预期"])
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


static func _yes(b: bool) -> String:
	return "是" if b else "否"


static func table() -> String:
	var keep_uid := ItemInstance._next_uid
	T.wipe()
	var got := T.start()
	var live_run: RunState = got[1]
	var lines: Array[String] = ["## 逐步往返（同一对手：皮包 + 棍子；种子 %s）" % str(T.SEEDS), ""]
	lines.append("| 步 | 动作 | 件数 | 写成 | 落盘 | 如实 | 源棋盘不变 | 物品/朝向/位置 | 基线 | 参战顺序 | 同种子结果 |")
	lines.append("|---:|---|---:|---|---|---|---|---|---|---|---|")
	if live_run == null:
		all_ok = false
		return "\n".join(lines)
	var items := T.fresh_items()
	var foe := T.foe(items)
	var rec := CalibrationRecorder.new(T.DIR.path_join("snapshots.jsonl"), T.DIR.path_join("runs.jsonl"))
	var step := 0
	var act := "开局"
	for i in 6:
		if i > 0:
			var moves := live_run.travel.available_moves()
			if live_run.is_over() or moves.is_empty() or not live_run.step_to(moves[0]):
				break
			live_run.close_sessions()
			step += 1
			act = "走一步"
			if i == 2:
				act += "，转一件" if T.turn_one(live_run) else "，没转成"
			if i == 4:
				var taken := T.take_one(live_run)
				act += "，拿掉 %s" % taken if taken != "" else "，没拿成"
		var w := Q.write(live_run, rec)
		var c := Q.compare(live_run, w["row"], items, foe, T.SEEDS)
		var fights := (c["fights"] as Array).map(func(f): return "%d:%s" % [f["seed"], "同" if f["same"] else "异"])
		all_ok = all_ok and bool(w["landed"]) and bool(w["honest"]) and bool(w["board_same"]) and bool(c["same"])
		lines.append("| %d | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [step, act, (w["row"]["layout"] as Array).size(), _yes(w["ok"]), _yes(w["landed"]),
			_yes(w["honest"]), _yes(w["board_same"]), _yes(c["items"]), _yes(c["baseline"]), _yes(c["order"]), " ".join(fights)])
	lines.append("")
	lines.append("## 其他情形")
	lines.append("")
	lines.append("| 情形 | 结果 |")
	lines.append("|---|---|")
	var held := T.DIR.path_join("blocked.jsonl")
	DirAccess.make_dir_recursive_absolute(held)
	var bad := CalibrationRecorder.new(held, T.DIR.path_join("runs.jsonl"))
	var wf := Q.write(live_run, bad)
	all_ok = all_ok and not bool(wf["ok"]) and bool(wf["honest"]) and bool(wf["board_same"])
	lines.append("| 文件位置被目录占住 | 原 record 返回 %s，行数 %d → %d，计数 %d → %d，如实 %s，源棋盘不变 %s |" % [str(wf["ok"]), wf["lines_before"], wf["lines_after"],
		wf["written_before"], wf["written_after"], _yes(wf["honest"]), _yes(wf["board_same"])])
	var old := Q.reread({"version": "old", "steps": 3}, items)
	lines.append("| 旧行只有 version、steps | 缺 %s；读回 %d 件，参战 %d 件，生命 %d（默认基线） |" % [", ".join((old["missing"] as Dictionary).keys()), (old["placed"] as Array).size(), (old["order"] as Array).size(), StatMath.to_int(int(old["max_hp"]))])
	var row := CalibrationRecorder.snapshot(live_run)
	var lay: Array = row["layout"]
	lay.append((lay[lay.size() - 1] as Dictionary).duplicate(true))
	lay.append({"id": "no_such_item", "origin": [0, 0], "rot": 0})
	var bk := Q.reread(row, items)
	lines.append("| 末件重复一份 + 一件认不得 | 原读回不报；这里记挪了 %d、丢了 %d、认不得 %d；比对 %s |" % [bk["moved"], bk["dropped"], bk["unknown"], ", ".join(Q.compare(live_run, row, items)["diff"])])
	T.wipe()
	ItemInstance._next_uid = keep_uid
	return "\n".join(lines)
