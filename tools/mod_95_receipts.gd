## MOD-95 进度提交回执前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_95_receipts.gd > table.md
## 开关清单与调用点；600 场后重发第 1 场、同号异参、旧版本、别的存档；70 趟后重发第 1 趟；旧档迁入；回执开 / 关对照。退出码 0。
extends SceneTree


func _writers(box: Dictionary) -> Dictionary:
	for k in ["replay", "stats", "xp"]:
		box[k] = 0
	return {"replay": func() -> void: box["replay"] = int(box["replay"]) + 1,
		"stats": func() -> void: box["stats"] = int(box["stats"]) + 1,
		"xp": func() -> void: box["xp"] = int(box["xp"]) + 1}


func _pay(i: int, xp: int = 3) -> Dictionary:
	return {"index": i, "enemy": "wolf", "won": true, "xp": xp}


func _result(run_id: String) -> RunResult:
	var r := RunResult.new()
	r.run_id = run_id
	r.outcome = &"extracted"
	r.battles_won = 1
	return r


func _why(s: String) -> String:
	return s if s != "" else "写入"


func _init() -> void:
	var out: Array[String] = ["# MOD-95 进度提交回执（MOD-09 原进度账之上）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod95Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append("| progress.* 七项 | MOD-09 | true | — | 交 Mod09Config | — |")
	out.append_array(["", "## 调用点", ""])
	for hp in Mod95Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	out.append_array(["", "## 战斗：连续 600 场后重发", "",
		"| 回执 | 重发第 1 场 | 写手增加（回放/统计/经验） | 同号异参 | 旧版本回写 | 别的存档 |", "|---|---|---|---|---|---|"])
	for on in [true, false]:
		var cfg := Mod95Config.from({"progress.receipts": on})
		var box := {}
		var w := _writers(box)
		var ledger := Mod09Ledger.new()
		var book := Mod95Receipts.new_book("s1")
		for i in range(1, 601):
			Mod95Receipts.commit_battle(book, ledger, cfg, "s1", "r1", i, _pay(i), w)
		var b0 := [int(box["replay"]), int(box["stats"]), int(box["xp"])]
		var again := Mod95Receipts.commit_battle(book, ledger, cfg, "s1", "r1", 1, _pay(1), w)
		var d := "%d/%d/%d" % [int(box["replay"]) - b0[0], int(box["stats"]) - b0[1], int(box["xp"]) - b0[2]]
		var mis := Mod95Receipts.commit_battle(book, ledger, cfg, "s1", "r1", 2, _pay(2, 9), w)
		var stale := Mod95Receipts.commit_battle(book, ledger, cfg, "s1", "r1", 601, _pay(601), w, {"ver": 0})
		var other := Mod95Receipts.commit_battle(book, ledger, cfg, "s2", "r1", 602, _pay(602), w)
		out.append("| %s | %s | %s | %s | %s | %s |" % ["开" if on else "关", _why(again["why"]), d, _why(mis["why"]), _why(stale["why"]), _why(other["why"])])
	out.append_array(["", "## 整趟：70 趟后（settled_runs 只留 64）重发第 1 趟", "",
		"| 回执 | settled_runs 还记得 run1 | 重发结果 | 结算次数 |", "|---|---|---|---|"])
	for on in [true, false]:
		var cfg := Mod95Config.from({"progress.receipts": on})
		var meta := MetaState.new()
		var ledger := Mod09Ledger.new()
		var book := Mod95Receipts.new_book("s1")
		for i in range(1, 71):
			Mod95Receipts.settle(book, ledger, cfg, meta, _result("run%d" % i), null, "s1")
		var late := Mod95Receipts.settle(book, ledger, cfg, meta, _result("run1"), null, "s1")
		out.append("| %s | %s | %s | %d |" % ["开" if on else "关", "是" if meta.settled_runs.has("run1") else "否", _why(late["why"]), meta.runs])
	out.append_array(["", "## 旧档迁入（旧账本 r1 的 1、2、4、5 场 + settled_runs old_run）", "",
		"| 交 | 结果 |", "|---|---|"])
	var lg := Mod09Ledger.new()
	for i in [1, 2, 4, 5]:
		lg.claim(Mod09Ledger.battle_id("r1", i))
	var meta2 := MetaState.new()
	meta2.settled_runs.append("old_run")
	var back := Mod95Run.restore({"ledger": lg.to_dict()}, "s1", meta2)
	var box2 := {}
	var w2 := _writers(box2)
	for i in [4, 3, 6]:
		out.append("| r1 第 %d 场 | %s |" % [i, _why(Mod95Receipts.commit_battle(back[2], back[0], back[1], "s1", "r1", i, _pay(i), w2)["why"])])
	out.append("| 结算 old_run | %s |" % _why(Mod95Receipts.settle(back[2], back[0], back[1], meta2, _result("old_run"), null, "s1")["why"]))
	print("\n".join(out))
	quit(0)
