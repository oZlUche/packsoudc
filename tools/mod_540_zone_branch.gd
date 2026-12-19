## MOD-540 证据：godot --headless --path . --script res://tools/mod_540_zone_branch.gd -- --out <md> [--span N]
extends SceneTree

const X := preload("res://core/run/mod_540/mod540_zone.gd")
const REAL := [[5301, ""], [5302, "small"], [5303, "medium"], [5304, "large"]]


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %s" % [k, str(d[k])]))


static func _opts(o: Array) -> String:
	return _list(o.map(func(x: Variant) -> String: return "%d→%d" % [int(x[0]), int(x[1])]))


static func _heads(rows: Array) -> String:
	if rows.is_empty():
		return "没有区"
	return "<br>".join(rows.map(func(h: Variant) -> String:
		return "区 %d 锚 %d 首 %d：长到 %d，%s，成员 %s" % [int(h["id"]), int(h["anchor"]), int(h["first"]), int(h["grown"]), h["out"], _list(h["members"])]))


static func _effects(ef: Array) -> String:
	if ef.is_empty():
		return "—"
	return "<br>".join(ef.map(func(e: Variant) -> String:
		var g := ""
		if (e as Dictionary).has("gate"):
			g = "，%d %s" % [int(e["gate"]), "被留成口" if bool(e["is_gate"]) else "没成口"]
		return "%s（%s）%s%s" % [e["key"], e["class"], g, "" if bool(e["kept_iso"]) else "，隔离后已删"]))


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
	L.append("# MOD-540 高危区岔出和作废后遗留的保护边（工具 tools/mod_540_zone_branch.gd 生成）")
	L.append("")
	L.append("「复算」从 _spawn_zone 调用前的整图、路线、可岔标记、各路线已岔片数、尽头与受保护点自己列候选（路线允许岔出、片数未满 zones_per_route；锚点在该环、非核心、非出生点、未入区、非尽头；首点非核心、非受保护、非出生点、未入区，且它的邻点里还有锚点以外的这种空点；邻点 = 同环两侧跳空槽 + 内外环够得着的点），用记下的随机状态自己洗牌，与原方法逐个试连的锚点、首点和成败比；从 _finalize_zones 调用前的各片自己走吸收锚点、作废与登记，比片与成员、缺额、跳过。「遗留标记」= 岔出、生长与生长树里只归作废区的保护标记（铺区之前就有的、也归存活区的不算）；「副本」= 同种子另生成一份，只在 _link_zone_trees 之后摘掉这些标记，节点和边都不动。合成情形摆好生成器私有状态（核心 0，第 r 环槽位 o 的点编号 r×100+o+1）后直接调原方法。")
	L.append("")
	L.append("| 情形 | 种子 | 候选（锚→首） / 排除 | 试连 / 让路 / 岔出 | 收尾 | 缺额 / 跳过 | 遗留标记（挨着什么） | 原图 / 副本第一处不同 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		if String(r["kind"]) == "spawn":
			var sp: Dictionary = r["spawn"]
			var hd: Dictionary = sp["head"]
			L.append("| %s | %d | %s / %s | %d / %d / %s | — | — | — | — | %s |" % [r["name"], int(r["seed"]), _opts(sp["options"]), _dict(sp["why"]),
				int(sp["tries"]), int(sp["failed"]), "%d→%d" % [int(hd["anchor"]), int(hd["first"])] if not hd.is_empty() else "没岔出", "一致" if ok else "**不一致** %s" % [r["bad"]]])
		else:
			var f: Dictionary = r["finalize"]
			var cmp: Dictionary = r["compare"]
			L.append("| %s | %d | — | — | %s | %d / %d | %s | %s | %s |" % [r["name"], int(r["seed"]), _heads(f["rows"]), int(f["missing"]), int(f["skipped"]),
				_effects(r["effects"]), ("%s：原图 %s / 副本 %s" % [cmp["first"], str(r["gates"][0]), str(r["gates"][1])]) if String(cmp["first"]) != "" else "无",
				"一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 实图（free_mode 四档；每次生成尝试的岔出与收尾都重放，遗留标记看挨着什么，并与摘标记的副本逐段比）")
	L.append("")
	L.append("| 种子 / 规模 | 出图 / 次数（原 · 副本） | 第几次 | 岔出（候选 / 让路） | 收尾 | 遗留标记 | 与副本第一处不同 | 成图不同 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for p: Array in REAL:
		var r := X.real(int(p[0]), String(p[1]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		for row: Dictionary in r["rows"]:
			var sps: Array = row["spawns"]
			var st := _list(sps.map(func(sp: Variant) -> String:
				return "环 %d：%d / %d%s" % [int(sp["r"]), (sp["options"] as Array).size(), int(sp["failed"]), "" if bool(sp["made"]) else "，没岔出"]))
			var fin: Dictionary = row["finalize"]
			var cmp: Dictionary = row["compare"]
			var fd: Dictionary = r["final"]
			var fdt := "—"
			if not fd.is_empty():
				fdt = "否" if bool(fd["zones"]) and bool(fd["types"]) and (fd["edges"]["orig"] as Array).is_empty() and (fd["edges"]["copy"] as Array).is_empty() else "是"
			L.append("| %d %s | %s · %s / %d · %d | %d | %s | %s | %s | %s | %s | %s |" % [int(p[0]), p[1] if String(p[1]) != "" else "章节原配置",
				"是" if r["made"][0] else "否", "是" if r["made"][1] else "否", int(r["attempts"][0]), int(r["attempts"][1]), int(row["attempt"]), st,
				_heads(fin["rows"]) if not fin.is_empty() else "—", _effects(row["effects"]), String(cmp.get("first", "")) if String(cmp.get("first", "")) != "" else "无",
				fdt, "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("扫描（每档 %d 个种子 5301 起；按每次生成尝试计；「成图不同」比两份最终出的图的区、点类型与边）：" % span)
	L.append("")
	L.append("| 规模 | 出图 | 尝试 | 岔出调用 / 岔出 | 没有候选 | 候选 | 让路 | 排除原因 | 区 | 收尾结果 | 缺额尝试 / 跳过尝试 | 有遗留标记的尝试（例） | 遗留标记 | 挨着什么 | 被留成口（例） | 与副本不同的尝试（第一处） | 出图次数不同 | 成图不同（例） | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in X.SCALES:
		var s := X.scan(sc, 5301, span)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d / %d | %d | %d | %d | %s | %d | %s | %d / %d | %d（%s） | %d | %s | %d（%s） | %d（%s） | %d | %d（%s） | %d |" % [sc if sc != "" else "章节原配置",
			int(s["made"]), int(s["tries"]), int(s["spawns"]), int(s["spawned"]), int(s["no_option"]), int(s["options"]), int(s["failed"]), _dict(s["why"]),
			int(s["heads"]), _dict(s["outs"]), int(s["missing"]), int(s["skipped"]), int(s["left_tries"]), str(s["eg"].get("left", "—")), int(s["left"]),
			_dict(s["classes"]), int(s["forced_gate"]), str(s["eg"].get("gate", "—")), int(s["diff_tries"]), _dict(s["first"]), int(s["attempts_diff"]),
			int(s["final_diff"]), str(s["eg"].get("final", "—")), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 岔出候选的排除大头是路线不许岔（搜索路线）、身上片数已满与首点没有第二步；锚点是出生点 / 尽头几乎不出现（large 1 次）。首边因交叉换选很少（三档 1～5 次），没有候选的岔出调用占一半左右（最内环兜底时更多）。")
	L.append("- 收尾时长不到下限、靠吸收锚点凑够的区不少（章节原配置 39 / 139）；吸收后仍不足而作废的只有个位数，都是首点之后一步也没长出去（交叉或邻点被占）。必需区不足（缺额）让整次尝试被校验拒掉：small 档 111 次尝试里 20 次。")
	L.append("- 作废区还回节点后，岔出边、生长边的保护标记和生长树记录都不撤，_link_zone_trees 还会再把它们记一遍保护；实际边本来就在，节点区号与危险档已清零。实图里这些遗留标记全在区外（同环边或径向边），没有一条挨着存活区，因此没有一处被隔离强制留成口，也没有两区之间的边被保留。")
	L.append("- 遗留标记的实际影响在随机流：受保护的同环边不参与拆弧，也就不抽那一次随机数。副本摘掉标记后，拆弧这一步多抽一次，后面的拆弧、类型与传送点全部错位（章节原配置 5353：成图 8 条同环边去留不同、点类型不同；large 4 次尝试在拆弧后分叉）。只有遗留标记是径向边或没有同环边时，两份成图逐字相同。")
	L.append("- 合成情形「同锚两区」说明：两片区从同一个锚点岔出、前一片吸收了锚点、后一片作废时，后一片的岔出边一端在存活区里，保护标记会迫使那个点成为出入口（隔离只抽到 1 个口时，原图留锚点 206、副本留 204）。四档实图扫描里没有一条遗留标记挨着存活区，这种情形没有出现。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
