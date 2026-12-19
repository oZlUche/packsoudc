## MOD-362：短战斗场景按候选顺序复核（[Mod362ScenarioWalk]）。只读，不改 FeelScenarios。
##
##     godot --headless --path . --script res://tools/mod_362_scenario_table.gd -- [--out=目录]
## 有 --out 时写 `scenario_walk.md`、`scenario_walk.json`，并把选中那一场的诊断包（原始输入）存成 `<id>.diag.tres`
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var out_dir := String(opts.get("out", ""))
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var ctx := {"items": items, "enemies": enemies}
	var lines: Array[String] = ["## MOD-362 短战斗场景复核", "",
		"沿 FeelScenarios 的候选顺序（我方配装 → 敌人 → 种子 0..%d）逐场打，时限 %.0f 秒。「无命中」是本卡加的固定样例，目录里没有。" % [
			FeelScenarios.SEED_TRIES - 1, FeelScenarios.LIMIT], "",
		"| 场景 | 选中 | 第几场 | 配装 | 敌人 / 档 | 种子 | 胜方 | 时长 | 余血 我 / 敌 | 耐力见底 | 决定性窗口 | 第一次伤害 | 与 _search 一致 | 条件拆分一致 | 可复现 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	var dump := {}
	for id in Mod362ScenarioWalk.IDS + [Mod362ScenarioWalk.NO_HIT]:
		var row := Mod362ScenarioWalk.row_of(id)
		var w := Mod362ScenarioWalk.walk(row, ctx)
		var same := "—"
		if id != Mod362ScenarioWalk.NO_HIT:
			var theirs := FeelScenarios._search(row, ctx)
			same = "是" if _same(w, theirs) else "否"
		var h: Dictionary = w["hit"]
		var rp := Mod362ScenarioWalk.replay(h) if bool(w["found"]) else {}
		var f: Dictionary = h.get("facts", {})
		if bool(w["found"]):
			var dw: Dictionary = f["decisive_window"]
			lines.append("| %s | 是 | %d | %s %.0f | %s / %d | %d | %d | %.2f | %s / %s | %s | %s | %s | %s | %s | %s |" % [id, int(h["n"]) + 1,
				"+".join(h["mine"]), h["hp"], h["enemy"], h["tier"], h["seed"], rp["winner"], f["duration"], _p(f["hp_end"][0]), _p(f["hp_end"][1]),
				_s(f["stamina_empty_at"][0]), "—" if dw.is_empty() else "%.2f–%.2f（%s 挨 %s）" % [dw["start"], dw["end"], dw["side"], _p(dw["share"])],
				_s(f["first_interaction"]), same, "是" if w["agree"] else "否", "是" if rp["reproducible"] else "否"])
		else:
			lines.append("| %s | 否（%s） | — | — | — | — | — | — | — | — | — | — | %s | %s | — |" % [id, w.get("why", ""), same, "是" if w["agree"] else "否"])
		var tl := Mod362ScenarioWalk.tally(w["tried"])
		detail.append("### %s：前序 %d 场落选" % [id, (w["tried"] as Array).size() - (1 if bool(w["found"]) else 0)])
		detail.append("")
		detail.append("去向 %s；第一条没过的条件 %s" % [JSON.stringify(tl["status"]), JSON.stringify(tl["fail"])])
		var lows: Array = (w["tried"] as Array).map(func(x): return (x["facts"] as Dictionary).get("stamina_low")).filter(func(v): return v != null)
		if not lows.is_empty():
			detail.append("我方耐力最低：所有场里最低 %.4f（「耐力见底」要打到 0）" % float(lows.min()))
		detail.append("")
		detail.append("| 第几场 | 配装 | 敌人 / 档 | 种子 | 去向 | 落在 | 实测 | 临界 | 胜负 | 时长 | 余血 我 / 敌 | 我方耐力最低 |")
		detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		var tried: Array = w["tried"]
		for e in tried.slice(maxi(0, tried.size() - 12)):     # 只列最后 12 场（含选中），全量在 JSON
			var ff: Dictionary = e["fail"]
			var fx: Dictionary = e["facts"]
			detail.append("| %d | %s | %s / %d | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [int(e["n"]) + 1, "+".join(e["mine"]), e["enemy"], e["tier"],
				e["seed"], e["status"], "—" if ff.is_empty() else "%s %s" % [ff["name"], ff["op"]], "—" if ff.is_empty() else _v(ff["value"]),
				"—" if ff.is_empty() else _v(ff["limit"]), fx.get("outcome", "—"), "—" if fx.is_empty() else "%.2f" % float(fx["duration"]),
				"—" if fx.is_empty() else "%s / %s" % [_p(fx["hp_end"][0]), _p(fx["hp_end"][1])], _p(fx.get("stamina_low"))])
		detail.append("")
		var keep := w.duplicate(true)
		for e in keep["tried"]:
			(e as Dictionary).erase("clauses")     # 落选场只留第一条没过的（fail）；选中场的全部条件在 hit 里
			(e as Dictionary).erase("mine")
		if bool(w["found"]):
			keep["hit"].erase("pack")
			keep["hit"].erase("content")
			keep["replay"] = rp
			if out_dir != "":
				ResourceSaver.save(h["pack"], out_dir.path_join(id + BattleDiagPack.EXT))
		dump[id] = keep
	var md := "\n".join(lines) + "\n\n" + "\n".join(detail) + "\n"
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
		if not write_text(out_dir.path_join("scenario_walk.md"), md):
			return
		if not write_text(out_dir.path_join("scenario_walk.json"), JSON.stringify(JSON.from_native(dump), "", true)):
			return
		print("写好了 " + out_dir)
	else:
		print(md)
	finish(0)


static func _same(w: Dictionary, theirs: Dictionary) -> bool:
	if bool(w["found"]) != bool(theirs["found"]):
		return false
	if not bool(w["found"]):
		return true
	var h: Dictionary = w["hit"]
	return int(h["seed"]) == int(theirs["seed"]) and String(h["enemy"]) == String(theirs["enemy"]) and int(h["tier"]) == int(theirs["tier"]) \
		and h["mine"] == theirs["mine"] and JSON.stringify(JSON.from_native(h["facts_full"]), "", true) == JSON.stringify(JSON.from_native(theirs["facts"]), "", true)


static func _p(v: Variant) -> String:
	return "—" if v == null else "%.0f%%" % (float(v) * 100.0)


static func _s(v: Variant) -> String:
	return "—" if v == null else "%.2f" % float(v)


static func _v(v: Variant) -> String:
	return "—" if v == null else (str(v) if v is String else "%.3f" % float(v))
