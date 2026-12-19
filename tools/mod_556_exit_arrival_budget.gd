## MOD-556 证据：godot --headless --path . --script res://tools/mod_556_exit_arrival_budget.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_556/mod556_budget.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _stop(s: Dictionary) -> String:
	if s.is_empty():
		return "没拦"
	return "%d 处待打，去 %d 被拒" % [int(s["at"]), int(s["to"])] if String(s["why"]) == "pending" else "%d 处 %s" % [int(s["at"]), s["why"]]


static func _arr(rp: Dictionary) -> String:
	return "起 %d → 到 %d，剩 %d / 关门线 %d，费 %d / 余额 %d：%s%s；try_extract %s" % [int(rp["clock0"]), int(rp["arrive_total"]), int(rp["arrive_left"]), int(rp["closes_at"]),
		int(rp["fee"]), int(rp["funds"]), "已关" if bool(rp["closed"]) else "开着", "，付得起" if bool(rp["afford"]) else "，付不起", "成" if bool(rp["got"]) else "否"]


static func _steps(rp: Dictionary) -> String:
	return " ".join((rp["rows"] as Array).map(func(r: Dictionary) -> String: return "%d(+%d=%d,剩%d%s)" % [int(r["to"]), int(r["ap"]), int(r["total"]), int(r["left"]), ",关" if bool(r["closed"]) else ""]))


func _table(L: PackedStringArray, title: String, r: Dictionary, raw: bool) -> int:
	var bad := 0
	L.append("### %s" % title)
	L.append("")
	L.append("出口 %s，费 %s，关门线 %s，倒计时 %d，开局余额 %d，撤离带 %s。" % [str(r["exits"]), str(r["fees"]), str(r["closes"]), int(r["limit"]), int(r["funds"]), str(r["band"])])
	L.append("")
	L.append("| 路线对 | 两侧都能用 |")
	L.append("|---|---|")
	for pr: Dictionary in r["pairs"]:
		L.append("| %s | %s |" % [str(pr["pair"]), _list(pr["both"])])
	L.append("")
	L.append("| 路线（首点） | 出口 | 最少步数（行动点） | 最少行动点（步数） | 路径 | 抵达账（净回放） | 逐步 | 原样回放拦截 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	var seen := {}
	for pr: Dictionary in r["pairs"]:
		for s: Dictionary in pr["sides"]:
			if seen.has(s["route"]):
				continue
			seen[s["route"]] = true
			for ex in s["per"]:
				var p: Dictionary = s["per"][ex]
				if not bool(p["reach"]):
					L.append("| %d（%d） | %d | 到不了 ||||||| " % [int(s["route"]), int(s["head"]), int(ex)])
					continue
				var rp: Dictionary = p["replay"]
				var ok := (rp["bad"] as Array).is_empty()
				if not ok:
					bad += 1
				L.append("| %d（%d） | %d | %d（%d） | %d（%d） | %s | %s | %s | %s | %s |" % [int(s["route"]), int(s["head"]), int(ex), int(p["steps"]), int(p["steps_ap"]),
					int(p["ap"]), int(p["ap_steps"]), "-".join((p["path"] as Array).map(func(x: Variant) -> String: return str(x))), _arr(rp), _steps(rp),
					_stop(p.get("raw_stop", {})) if raw else "—", "一致" if ok else "**不一致** %s" % [rp["bad"]]])
	L.append("")
	return bad


func _initialize() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var c := X.content()
	var L: PackedStringArray = []
	var bad := 0
	var g5 := X.ring5_seed4()
	var s5 := {"seed": 4, "graph": g5}
	L.append("# MOD-556 共用撤离点的行动预算与到达时限（工具 tools/mod_556_exit_arrival_budget.gd 生成）")
	L.append("")
	L.append("每对相邻路线两侧各用一份独立局面：原 RunState.start → pick_spawn（路线入口）→ travel.start_at（撤离带首点）→ 沿路径 step_to → try_extract。自算最少步数与最少行动点路径、逐步累计行动点与倒计时剩余、到达时是否关门与能否付费，与宿主逐步比。净回放把路径中间的点预先标成走过（不触发点上事件）；原样回放不标、开打前停（与正式游戏同），被拦下的单列。正式口径：章节原配置，开局余额，时钟 = 入口沿路线走到首点的行动点。")
	L.append("")
	L.append("## 正式配置")
	L.append("")
	bad += _table(L, "5 环种子 4（原生成器出图，按预设载入）", c.pairs(s5), true)
	for sd: int in [1, 2, 3, 4, 5, 6]:
		bad += _table(L, "章节原配置 根种子 %d（带收费与限时出口）" % sd, c.pairs({"seed": sd}), true)
	L.append("## 预算样例（与正式分开；5 环种子 4，出口 22 收费 50、出口 25 剩 30 关）")
	L.append("")
	L.append("| 样例 | 给定 | 路线对 [0, 1] 两侧都能用 | 说明 |")
	L.append("|---|---|---|---|")
	for row: Array in [["钱差一枚", {"funds": 49}], ["钱刚好", {"funds": 50}], ["只一侧超时", {"clock": 29, "funds": 50}], ["无共同出口", {"clock": 29, "funds": 0}]]:
		var r := c.pairs(s5, row[1], false)
		var b := X.bad_of(r)
		if not b.is_empty():
			bad += 1
		var notes: Array = []
		for s: Dictionary in r["pairs"][0]["sides"]:
			for ex in s["per"]:
				var rp: Dictionary = s["per"][ex]["replay"]
				notes.append("路线 %d→%d：%s" % [int(s["route"]), int(ex), _arr(rp)])
		L.append("| %s | %s | %s | %s%s |" % [row[0], str(row[1]), _list(r["pairs"][0]["both"]), "<br>".join(notes), "" if b.is_empty() else " **不一致** %s" % [b]])
	L.append("")
	L.append("到达恰关门（路线 0 去 25，最少行动点路径，两步）：")
	L.append("")
	L.append("| 起始时钟 | 逐步 | 抵达账 | 对照 |")
	L.append("|---|---|---|---|")
	var p0 := X.best_path(g5, X.band_head(g5, g5.routes[0]), 25, 1, true)
	for ck: int in [27, 28]:
		var rp := c.replay(s5, 0, 25, p0["path"], {"clock": ck}, true)
		if not (rp["bad"] as Array).is_empty():
			bad += 1
		L.append("| %d | %s | %s | %s |" % [ck, _steps(rp), _arr(rp), "一致" if (rp["bad"] as Array).is_empty() else "**不一致** %s" % [rp["bad"]]])
	L.append("")
	var cs := X.costly_shortcut(g5)
	if not cs.is_empty():
		var sc := {"seed": 4, "graph": cs["graph"]}
		L.append("近路贵（手改：边 %s 的 action_cost 改 5；路线 %d 去 %d）：" % [str(cs["edge"]), int(cs["route"]), int(cs["exit"])])
		L.append("")
		L.append("| 走法 | 路径 | 步数 / 行动点 | 逐步 | 抵达账 | 对照 |")
		L.append("|---|---|---|---|---|---|")
		for row: Array in [["最少步数", cs["steps_path"]], ["最少行动点", cs["ap_path"]]]:
			var pp: Dictionary = row[1]
			var rp := c.replay(sc, int(cs["route"]), int(cs["exit"]), pp["path"], {"funds": 50}, true)
			if not (rp["bad"] as Array).is_empty():
				bad += 1
			L.append("| %s | %s | %d / %d | %s | %s | %s |" % [row[0], "-".join((pp["path"] as Array).map(func(x: Variant) -> String: return str(x))), int(pp["steps"]), int(pp["ap"]),
				_steps(rp), _arr(rp), "一致" if (rp["bad"] as Array).is_empty() else "**不一致** %s" % [rp["bad"]]])
		L.append("")
	var d := c.detour(s5, 0, 25)
	if not d.is_empty():
		L.append("途中拦截（路线 0 绕经战斗点 %d 再去 25，路径 %s）：原样回放 %s，已走 %s；净回放 %s。" % [int(d["via"]), "-".join((d["path"] as Array).map(func(x: Variant) -> String: return str(x))),
			_stop(d["raw"]["stop"]), _steps(d["raw"]), _arr(d["clean"])])
		if not (d["raw"]["bad"] as Array).is_empty() or not (d["clean"]["bad"] as Array).is_empty():
			bad += 1
		L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 正式配置下开局余额 0，收费出口（50）两侧都付不起，两侧都能用的只剩免费的那一个；它带「倒计时剩 30 关」，按正式口径（时钟 = 入口走到首点的行动点）两侧到达时累计 3 到 10 点、剩 50 以上，离关门线差 20 点以上。")
	L.append("- 关门判定是「剩余 不超过 关门线」就关：恰好剩 30 时已关，剩 31 才进得去；step_to 不拦已关的撤离点，走到了 try_extract 才拒，点数照扣。")
	L.append("- 正式游戏开打前先停（pause_before_battle），途中第一次踩上的战斗点会把人拦下（待打不能再走）；7 张图 43 条（路线, 出口）里 14 条的最少行动点路径会被这样拦下，表里「原样回放拦截」一栏单列，不计入两侧可用集合。")
	L.append("- 熟门熟路的免费步与负重倍数在正式开局都是关的（free_step_every 0、倍数 1），本表行动点 = 边的 action_cost。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
