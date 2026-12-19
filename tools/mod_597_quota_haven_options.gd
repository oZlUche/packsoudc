## MOD-597 工具：配额改型时休息与商店覆盖选择如何丢失。冻结拓扑后逐次记改型、首次丢覆盖、独立副本替换重走、四类拒因。
## godot --headless --path . --script res://tools/mod_597_quota_haven_options.gd -- --out <文件> [--large N] [--small N] [--budget N]
extends SceneTree

var out_path := ""
var large_n := 40
var small_n := 200
var budget := 4000
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if i + 1 >= args.size():
			continue
		match args[i]:
			"--out": out_path = args[i + 1]
			"--large": large_n = int(args[i + 1])
			"--small": small_n = int(args[i + 1])
			"--budget": budget = int(args[i + 1])
	_go.call_deferred()


func w(s: String = "") -> void:
	md.append(s)


func _go() -> void:
	var t0 := Time.get_ticks_msec()
	w("# MOD-597 配额改型时休息与商店覆盖选择如何丢失")
	w()
	w("自由模式配置副本。冻结拓扑（_fix_crossings 之后的图与随机状态），在独立副本上照宿主重放类型分配；配额那一步逐次记改型，配额前与每次改型后问一次「休息与商店能不能同时满足覆盖」（完整搜索，每问至多 %d 个节点，超了列未知）。" % budget)
	w("首次从能变不能的那次改型，在副本里只把它换成那一次的其他合法候选（随机数照抽），后续配额、覆盖、相邻、撤离、材料、校准、传送点、整套校验全照宿主。")
	var medium := Mod597Loss.config("medium")
	var large := Mod597Loss.config("large")
	w()
	w("## medium 5349（对照）")
	_root_block(medium, 5349, true)
	w()
	w("## large 5301 起 %d 根种子：覆盖被拒的尝试" % large_n)
	var tally := {}
	var roots: Array = []
	for sd in range(5301, 5301 + large_n):
		var rr := Mod597Loss.run_root(large, sd, budget)
		roots.append(rr)
		for row: Dictionary in rr["rows"]:
			if bool(row["ok_orig"]):
				continue
			var k := String(row["kind"])
			tally[k] = int(tally.get(k, 0)) + 1
			if k == Mod597Loss.QUOTA:
				var b := "配额选点影响 → " + (String(row["swap_best"]) if row["swap_best"] != "" else "无替换候选")
				tally[b] = int(tally.get(b, 0)) + 1
			if bool(row["late"]):
				tally["其中覆盖后被改掉"] = int(tally.get("其中覆盖后被改掉", 0)) + 1
	_tally(tally, roots)
	_why_tally(roots)
	w()
	w("### 逐条（覆盖被拒的尝试）")
	w()
	w("| 种子 | 次 | 对齐 | 分类 | 可行性（配额前 → 每次改型后） | 首次丢 | 那一次 | 冲突（卡死的超距点） | 替换候选 → 结果 | 全树（叶 / 覆盖可行 / 校验通过 / 超预算） | 耗时 ms |")
	w("|---|---|---|---|---|---|---|---|---|---|---|")
	for rr: Dictionary in roots:
		for row: Dictionary in rr["rows"]:
			if bool(row["ok_orig"]):
				continue
			w(_row(row))
	w()
	w("### 同种子成图变化（替换救回的尝试早于原成图那一次）")
	w()
	for rr: Dictionary in roots:
		if bool(rr["map_changes"]):
			w("- 种子 %d：原第 %d 次成图 → 替换后第 %d 次就成（成图会变）" % [int(rr["seed"]), int(rr["orig_at"]) + 1, int(rr["rescue_at"]) + 1])
	w()
	w("### large 成功样本（对照：同样逐次记，看配额有没有让覆盖变紧）")
	var shown := 0
	for rr: Dictionary in roots:
		for row: Dictionary in rr["rows"]:
			if bool(row["ok_orig"]) and shown < 6:
				shown += 1
				w("- 种子 %d 第 %d 次：对齐 %s；可行性 %s；改型 %d 次；耗时 %.1f ms" % [int(row["seed"]), int(row["i"]) + 1, _yn(bool(row["aligned"])), " ".join(row["trace"]),
					(row["orig"]["changes"] as Array).size(), float(row["us"]) / 1000.0])
	w()
	w("## 构造：真实 large 拓扑上让休息超配额（单列）")
	w()
	w("取上面成图的尝试（覆盖原本可行），配额前在已有一个休息的环里再放一个休息（id 最小、不挨休息的非固定战斗点），配额必须随机降掉一个。")
	w()
	w("| 种子 | 次 | 对齐 | 分类 | 可行性（配额前 → 每次改型后） | 首次丢 | 那一次 | 冲突（卡死的超距点） | 替换候选 → 结果 | 全树（叶 / 覆盖可行 / 校验通过 / 超预算） | 耗时 ms |")
	w("|---|---|---|---|---|---|---|---|---|---|---|")
	var built := 0
	var built_rows: Array = []
	for rr: Dictionary in roots:
		if built >= 20 or int(rr["orig_at"]) < 0:
			continue
		var att: Dictionary = rr["tries"][int(rr["orig_at"])]
		var a2 := Mod597Loss.with_extra_rest(large, att)
		if a2.is_empty():
			continue
		built += 1
		var row := Mod597Loss.study(large, a2, budget)
		row["i"] = int(rr["orig_at"])
		row["seed"] = int(rr["seed"])
		row["att_seed"] = int(att["seed"])
		row["ok_orig"] = false
		built_rows.append(row)
		w(_row(row) + "（加休息：点 %s，第 %d 环，原休息%s固定点）" % [str((a2["inject"] as Dictionary).keys()), int(a2["inject_ring"]), "不是" if bool(a2["inject_loose"]) else "是"])
	for row: Dictionary in built_rows:
		_changes(row)
	w()
	w("## 小图遍举（%d 张）" % small_n)
	var sm := Mod597Small.batch(large, 1, small_n)
	var s: Dictionary = sm["sum"]
	w()
	w("- 有改型的 %d 张；配额结束时可行 %d、不可行 %d；完整搜索与子集暴力不一致 %d（暴力超项数跳过 %d）；全树超上限 %d" % [int(s["with_changes"]), int(s["end_found"]), int(s["end_none"]),
		int(s["disagree"]), int(s["skipped"]), int(s["cut"])])
	w("- 不可行的 %d 张里：进配额前已无解 %d；配额里丢的 %d（只换首次那一次就救回 %d、要换别的次数才救回 %d、全树都救不回 %d）；全树有可行选法的合计 %d" % [int(s["end_none"]),
		int(s["entry_none"]), int(s["quota_lost"]), int(s["single_rescue"]), int(s["tree_only"]), int(s["tree_none"]), int(s["tree_any_when_end_none"])])
	w()
	w("总耗时 %.1f 秒。" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func _root_block(cfg: RingMapConfig, sd: int, all: bool) -> void:
	var rr := Mod597Loss.run_root(cfg, sd, budget, not all)
	w()
	w("- 原生成与子类生成一致：%s；共 %d 次尝试，原第 %d 次成图" % [_yn(bool(rr["same"])), int(rr["attempts"]), int(rr["orig_at"]) + 1])
	w()
	w("| 种子 | 次 | 对齐 | 分类 | 可行性（配额前 → 每次改型后） | 首次丢 | 那一次 | 冲突（卡死的超距点） | 替换候选 → 结果 | 全树（叶 / 覆盖可行 / 校验通过 / 超预算） | 耗时 ms |")
	w("|---|---|---|---|---|---|---|---|---|---|---|")
	for row: Dictionary in rr["rows"]:
		w(_row(row))
	for row: Dictionary in rr["rows"]:
		_changes(row)


func _changes(row: Dictionary) -> void:
	w()
	w("第 %d 次（尝试种子 %d，拒因 %s）的改型：" % [int(row["i"]) + 1, int(row["att_seed"]), ", ".join(row["rules"]) if not (row["rules"] as Array).is_empty() else "无"])
	for c: Dictionary in row["orig"]["changes"]:
		w("- #%d %s 第 %d 环 %s：点 %d %s → %s；候选 %s；随机 %d → %d；之后覆盖 %s" % [int(c["i"]), c["phase"], int(c["ring"]), c["t"], int(c["id"]), c["from"], c["to"],
			str(c["cands"]), int(c["state_before"]), int(c["state_after"]), c["feas"]["res"]])


func _row(row: Dictionary) -> String:
	var loss := "—"
	if not (row["loss"] as Dictionary).is_empty():
		var l: Dictionary = row["loss"]
		loss = "#%d 第 %d 环 %s 点 %d（%s→%s，候选 %s）" % [int(l["i"]), int(l["ring"]), l["t"], int(l["id"]), l["from"], l["to"], str(l["cands"])]
	var conf: Array[String] = []
	for c: Dictionary in row["conflict"]:
		conf.append("%s:%d" % [c["t"], int(c["u"])])
	var sw: Array[String] = []
	for s: Dictionary in row["swaps"]:
		sw.append("%d→%s%s（差 %d 点，首差点 %d）" % [int(s["to"]), s["outcome"], "" if s["outcome"] != Mod597Loss.OTHER_RULE else "：" + ", ".join(s["rules"]), int(s["diff"]["n"]), int(s["diff"]["first"])])
	var kind := String(row["kind"]) + ("（覆盖后被改掉）" if bool(row["late"]) else "")
	var tr_: Dictionary = row["tree"]
	var tree := "%d / %d / %d / %d%s" % [int(tr_["leaves"]), int(tr_["found"]), int(tr_["rescued"]), int(tr_["budget"]), "（超上限）" if bool(tr_["cut"]) else ""]
	return "| %d | %d | %s | %s | %s | %s | %s | %s | %s | %s | %.1f |" % [int(row["seed"]), int(row["i"]) + 1, _yn(bool(row["aligned"])), kind if not bool(row["ok_orig"]) else "通过",
		" ".join(row["trace"]), str(int(row["first_loss"])) if int(row["first_loss"]) >= 0 else "—", loss, " ".join(conf) if not conf.is_empty() else "—",
		"；".join(sw) if not sw.is_empty() else "—", tree, float(row["us"]) / 1000.0]


func _tally(t: Dictionary, roots: Array) -> void:
	w()
	var same := 0
	var aligned := 0
	var n := 0
	for rr: Dictionary in roots:
		if bool(rr["same"]):
			same += 1
		for row: Dictionary in rr["rows"]:
			if not bool(row["ok_orig"]):
				n += 1
				if bool(row["aligned"]):
					aligned += 1
	w("- 原生成与子类生成一致 %d / %d 根；覆盖被拒的尝试 %d 次，副本重放与原图对齐 %d 次" % [same, roots.size(), n, aligned])
	var ks: Array = t.keys()
	ks.sort()
	for k in ks:
		w("- %s：%d" % [k, int(t[k])])


## 配额前已无解的尝试：卡死的超距点周围每个点不能改成喘气处的原因；以及配额里的改型都改了什么
func _why_tally(roots: Array) -> void:
	var why := {}
	var stuck_n := 0
	var by_t := {}
	var ch_n := 0
	var att_with := 0
	var budget_n := 0
	for rr: Dictionary in roots:
		for row: Dictionary in rr["rows"]:
			if bool(row["unknown"]):
				budget_n += 1
			var chs: Array = row["orig"]["changes"]
			ch_n += chs.size()
			if not chs.is_empty():
				att_with += 1
			for c: Dictionary in chs:
				var k := "%s %s→%s" % [c["phase"], c["from"], c["to"]]
				by_t[k] = int(by_t.get(k, 0)) + 1
			if bool(row["ok_orig"]) or String(row["kind"]) != Mod597Loss.BEFORE:
				continue
			for st: Dictionary in row["entry_why"]:
				stuck_n += 1
				for k in st["why"]:
					var key := "%s：%s" % [st["t"], k]
					why[key] = int(why.get(key, 0)) + int(st["why"][k])
	w("- 全部记下的尝试（被拒 + 通过）：配额改型 %d 次，落在 %d 次尝试里；问可行性时超预算（未知）的尝试 %d 次" % [ch_n, att_with, budget_n])
	var ks: Array = by_t.keys()
	ks.sort()
	for k in ks:
		w("  - 改型 %s：%d" % [k, int(by_t[k])])
	w("- 配额前已无解：卡死的超距点 %d 个；它们 k 步之内的点不能改成喘气处的原因（点次）：" % stuck_n)
	ks = why.keys()
	ks.sort_custom(func(a, b) -> bool: return int(why[a]) > int(why[b]))
	for k in ks:
		w("  - %s：%d" % [k, int(why[k])])


static func _yn(b: bool) -> String:
	return "是" if b else "否"
