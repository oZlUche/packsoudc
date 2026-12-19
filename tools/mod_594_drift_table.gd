## MOD-594：普通选牌展示到确认之间的资格变化 —— 各用例一行（可达性、失效张与原因、再打开、复核、pick 实际、剩余合法操作），
## 另扫一遍种子：第一次摆牌里有要武器的牌的局数（扔掉武器就会失效的暴露面）。
## 用法：godot --headless --path . --script res://tools/mod_594_drift_table.gd -- [--seeds=40] [--out=路径.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_594_pick_drift.gd")
const D := preload("res://core/run/mod_594/mod594_pick_drift.gd")


func _initialize() -> void:
	var seeds := 40
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.substr(8))
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	var lines: Array[String] = []
	lines.append("## MOD-594 普通选牌：展示到确认之间的资格变化")
	lines.append("")
	lines.append("配置：自由模式，无信仰，质变位记成用完，经验给到 3 级（欠两次普通选牌）。「强制」= 直接改模块状态或牌表副本，不是玩家走得到的路。")
	lines.append("命令：`godot --headless --path . --script res://tools/mod_594_drift_table.gd -- --seeds=%d`" % seeds)
	lines.append("")
	lines.append("| 用例 | 可达 | 摆着的 | 失效（原因） | 再打开 | 复核 | pick 实际 | 拒绝后合法操作 | 变化 |")
	lines.append("|---|---|---|---|---|---|---|---|---|")
	for kind in ["valid", "requires", "max", "excludes", "removed", "empty", "all_removed", "convert"]:
		lines.append(_row(kind))
	lines.append("")
	lines.append("### 暴露面：种子 1–%d，棋盘上有武器时第一次摆牌含要武器的牌" % seeds)
	lines.append("")
	var hit := 0
	var total := 0
	var cards := {}
	for s in range(1, seeds + 1):
		var run := T.start(s)
		if run == null:
			continue
		if T.weapons_on_board(run).is_empty():
			var wd := T.weapon_def(run)
			if wd == null or not run.board.try_add(ItemInstance.create(wd, 0), true):
				run.dispose()
				continue
		total += 1
		var lv := LevelModule.of(run)
		var found := false
		for cid in lv.offer():
			if String(lv.rules().card(cid).get("requires", "")) == String(LevelRules.REQ_WEAPON):
				found = true
				cards[String(cid)] = int(cards.get(String(cid), 0)) + 1
		if found:
			hit += 1
		run.dispose()
	lines.append("%d 局里 %d 局第一批含要武器的牌（%s）。这些局摆出来以后扔掉全部武器，那张就失效但照摆、照拿。" % [total, hit, str(cards)])
	var text := "\n".join(lines) + "\n"
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写好了 ", out_path)
	quit()


func _row(kind: String) -> String:
	var reach := "强制"
	var run: RunState = null
	var target := 0
	var keep: LevelRules = null
	if kind == "requires":
		var d := T.with_weapon_card(1)
		if d.is_empty():
			return "| %s | 没测成 |  |  |  |  |  |  |  |" % kind
		run = d["run"]
		target = int(d["i"])
		reach = "真实可达（扔掉武器）"
	else:
		run = T.start(3 if kind != "convert" else 7)
		if kind == "valid":
			reach = "真实可达"
		elif kind == "convert":
			reach = "真实可达（改信）"
	var lv := LevelModule.of(run)
	var ids := lv.offer()
	var shown := lv.offer_ids.duplicate()
	match kind:
		"requires":
			for w in T.weapons_on_board(run):
				run.board.remove(w.uid)
		"max":
			keep = T._rules_with(String(ids[0]), "max", 1)
			lv.taken[String(ids[0])] = 1
		"excludes":
			keep = T._rules_with(String(ids[0]), "excludes", [String(ids[1])])
			lv.taken[String(ids[1])] = 1
		"removed":
			lv.removed.append(String(ids[0]))
		"all_removed":
			for cid in ids:
				lv.removed.append(String(cid))
		"empty":
			var defs := {}
			for cid in ids:
				defs[cid] = run.buff_defs[cid]
			run.buff_defs = defs
			lv.removals_used = -1
			lv.remove(ids.size() - 1)
			target = ids.size() - 1
		"convert":
			lv.convert_faith(&"", &"")
	var bad: Array[String] = []
	var a := D.audit(lv)
	for row in a["rows"]:
		if not bool(row["ok"]):
			bad.append("%s（%s）" % [row["id"], D.why_text(row["why"])])
	var d0 := lv.draws
	var reopened := lv.offer()
	var reopen := "同一批" if str(lv.offer_ids) == str(shown) else ("重抽 %s" % str(reopened) if lv.draws > d0 else "变了 %s" % str(lv.offer_ids))
	var c := D.confirm(lv, target)
	var trace := D.pick_trace(lv, target)
	var delta: Dictionary = trace["delta"]
	var change: Array[String] = []
	for k in ["picks_done", "pending", "draws", "pending_searches", "vitality_max"]:
		if delta.has(k):
			change.append("%s %s→%s" % [k, str(delta[k][0]), str(delta[k][1])])
	if keep != null:
		LevelRules._rules = keep
	run.dispose()
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [kind, reach, str(shown), "；".join(bad) if not bad.is_empty() else "无",
		reopen, ("接受 %s" % c["id"]) if bool(c["accept"]) else ("拒绝（%s）" % D.why_text(c["why"])),
		trace["got"] if String(trace["got"]) != "" else "什么也没拿", str(c["moves"]) if not (c["moves"] as Array).is_empty() else "无",
		"，".join(change) + ("，信号 %s" % str(trace["signals"]) if not (trace["signals"] as Array).is_empty() else "，无信号")]
