## MOD-532 证据：godot --headless --path . --script res://tools/mod_532_haven_coverage.gd -- --out <md> [--span N]
extends SceneTree

const X := preload("res://core/run/mod_532/mod532_cover.gd")
const REAL := [[5321, ""], [5322, "small"], [5323, "medium"], [5324, "large"]]


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _refused(a: Array) -> String:
	return _list(a.map(func(f: Dictionary) -> String: return "%d:%d(%s)" % [int(f["id"]), int(f["gain"]), f["why"]]))


static func _rounds(rows: Array, ends: Array) -> String:
	var out: Array = []
	for r: Dictionary in rows:
		out.append("%s K%d 超距 %s；并列最高 %s（记分 %d）；拒 %s → 改 **%d**（实际增量 %d，最多 %d@%d）" % [r["type"], int(r["k"]), _list(r["unc"]), _list(r["ties"]), int(r["gain"]),
			_refused(r["refused"]), int(r["host"]), int(r["real_pick"]), int(r["real_best_gain"]), int(r["real_best"])])
	for e: Dictionary in ends:
		out.append("%s 收尾 超距 %s%s" % [e["type"], _list(e["unc"]), "" if (e["unc"] as Array).is_empty() else "；拒 %s → 停" % _refused(e["refused"])])
	return "<br>".join(out)


static func _final(f: Dictionary) -> String:
	var out: Array = []
	for t: String in f:
		out.append("%s 超距 %s 免算 %s" % [t, _list(f[t]["unc"]), _list(f[t]["exempt"])])
	return "<br>".join(out)


static func _tail(a: Array) -> String:
	return _list(a.map(func(x: Dictionary) -> String: return "%d %s→%s（%s）" % [int(x["id"]), x["from"], x["to"], x["stage"]]))


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %d" % [k, int(d[k])]))


func _init() -> void:
	var out := ""
	var span := 80
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--span" and i + 1 < args.size():
			span = int(args[i + 1])
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-532 环图休息与商店的步数覆盖补位（工具 tools/mod_532_haven_coverage.gd 生成）")
	L.append("")
	L.append("「独立」自己按可走方向 BFS 量每个覆盖类型的超距点（超 K 且 danger ≤ 门槛；高危区记免算），照原记分法（从超距点出发走 K 步沿途各记一分）算分，自己判能不能改型（固定、已是必须型、环配额、高危区、吸收路线点、路线占比、禁止相邻），按编号升序取分数严格最高的点；与原 _enforce_coverage 每轮实际改的点逐项比，并与 _can_become 逐点比结论。「实际增量」= 从该点出发走 K 步能盖住几个超距点。合成图直接调原 _enforce_coverage（「后续相邻修正丢失」再调原 _enforce_adjacency），成图交原 validate。")
	L.append("")
	L.append("| 情形 | 覆盖 | 逐轮 | 成图类型 | 覆盖后被改掉的喘气处 | 成图超距 | 归类 | 原校验 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var types: Dictionary = r["types"]
		var ts: Array = []
		for id in types:
			ts.append("%d:%s" % [int(id), types[id]])
		L.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"], _dict(r["cov"]), _rounds(r["rounds"], r["ends"]), _list(ts), _tail(r["tail"]),
			_final(r["final"]), r["kind"], _list(r["fails"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 实图（free_mode 四档，记录用生成器抓未分配类型的整图与随机状态，记录用分配器重放后与原分配逐点比类型）")
	L.append("")
	L.append("| 种子 / 规模 | 出图 | 第几次分配 | 逐轮 | 覆盖后被改掉的喘气处 | 成图超距 | 归类 | 原校验（覆盖 / 高危） | 其他拒图规则 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for p: Array in REAL:
		var r := X.real(int(p[0]), String(p[1]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var i := 0
		for c: Dictionary in r["rows"]:
			i += 1
			L.append("| %s | %s | %d | %s | %s | %s | %s | %s | %s | %s |" % ["%d %s" % [int(p[0]), p[1] if String(p[1]) != "" else "章节原配置"] if i == 1 else "",
				("是" if r["made"] else "否") if i == 1 else "", int(c["try"]), _rounds(c["rounds"], c["ends"]), _tail(c["tail"]), _final(c["final"]), c["kind"],
				_list(c["fails"]), _list(c["others"]), ("一致" if ok else "**不一致** %s" % [r["bad"]]) if i == 1 else ""])
	L.append("")
	L.append("扫描（每档 %d 个种子 5301 起；「分配」= 走到类型分配的次数，整图重试一次算一次）：" % span)
	L.append("")
	L.append("| 规模 | 出图 | 分配 | 补位轮 | 并列 | 更高分的点被拒 | 实际增量低于最佳 | 被拒原因 | 无需补位 | 补齐 | 本步未覆盖（例） | 后续再次丢失（例） | 覆盖后被改掉的喘气处 | 覆盖拒图（例） | 高危拒图 | 其他拒图 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in X.SCALES:
		var s := X.scan(sc, 5301, span)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %d | %d | %d | %s | %d | %d | %d（%s） | %d（%s） | %s | %d（%s） | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["made"]), int(s["tries"]),
			int(s["rounds"]), int(s["ties"]), int(s["above"]), int(s["real_less"]), _dict(s["why"]), int(s["none"]), int(s["filled"]), int(s["step_left"]),
			str(s["eg_left"]) if int(s["eg_left"]) >= 0 else "—", int(s["lost"]), str(s["eg_lost"]) if int(s["eg_lost"]) >= 0 else "—", _dict(s["lost_by"]),
			int(s["rej_cov"]), str(s["eg_rej"]) if int(s["eg_rej"]) >= 0 else "—", int(s["rej_haven"]), int(s["rej_other"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 记分方向：原记分从超距点出发走 K 步，覆盖却从喘气处出发量；双向边下两者相同（实图「实际增量低于最佳」全为 0），单向边时分数偏到下游（单向边记分反向例：原改 5、4、3 三个点，只改 3 一个就够）。环图实图都是双向边。")
	L.append("- 等分取编号最小（严格大于才换）：超一步例 1～5 都记 1 分，原改离原休息区最近的 1，刚好盖住超距点。")
	L.append("- 按键名排序先补 rest 再补 shop：rest 占掉的点 shop 不能再改（已是必须型），shop 只能用次高分的点（目标类型互相挤占例）。")
	L.append("- 没有可改的点就停、交校验：实图里「本步未覆盖」与「覆盖拒图」逐次对应，large 档 273 次分配里 188 次因此拒图、整图换种子；挡住更高分点的原因以本环 rest 配额已满为主。")
	L.append("- 覆盖之后的相邻修正可以改掉商店 / 休息区（合成例：两商店相邻，改掉一个后下游点超距、校验拒图）；四档实图扫描没出现。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
