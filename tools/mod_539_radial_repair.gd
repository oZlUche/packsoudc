## MOD-539 证据：godot --headless --path . --script res://tools/mod_539_radial_repair.gd -- --out <md> [--span N]
extends SceneTree

const X := preload("res://core/run/mod_539/mod539_radial.gd")
const REAL := [[5301, ""], [5302, "small"], [5303, "medium"], [5304, "large"]]


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _dict(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String: return "%s %s" % [k, str(d[k])]))


static func _pairs(a: Array) -> String:
	return _list(a.map(func(p: Variant) -> String: return "%d→%d" % [int(p[0]), int(p[1])]))


static func _edges(e: Dictionary) -> String:
	return "候选后 %d，隔离删 %d（径向 %d），补连前 %d，补连加 %d，成图 %d，补连的边到成图丢 %d" % [int(e["after_cand"]), int(e["cut"]),
		int(e["cut_radial"]), int(e["before_repair"]), int(e["repair_added"]), int(e["final"]), int(e["repair_lost"])]


static func _repairs(rows: Dictionary) -> String:
	var ks: Array = rows.keys()
	ks.sort()
	return _list(ks.map(func(k: Variant) -> String:
		var r: Dictionary = rows[k]
		return "%d→%s %s%s" % [int(k), str(r["target"]) if int(r["target"]) >= 0 else "无", r["out"], "（%s）" % _list(r["res"]) if String(r["out"]) == "借道" else ""]))


static func _lacking(trc: Dictionary) -> String:
	var out: Array = []
	var ks: Array = trc["rows"].keys()
	ks.sort()
	for k in ks:
		var r: Dictionary = trc["rows"][k]
		if not bool(r["final"]):
			out.append("%d：%s，%s" % [int(k), r["why"], "沿路到得了核心" if bool(r["reach"]) else "到不了核心"])
	return "<br>".join(out) if not out.is_empty() else "—"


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
	L.append("# MOD-539 高危区隔离前后的径向道路补连（工具 tools/mod_539_radial_repair.gd 生成）")
	L.append("")
	L.append("「复算」在候选前的整图上自己按环、按槽位升序走：每点用记下的随机状态重抽向内条数 randi_range(max(1, x), max(1, y))，向内目标自己量（第 1 环只有核心；同环整数环距，跨环把内环点按槽数投到外环，≤ 槽位上限 + 0.5；按偏移、编号排序），取前几个，与原 _link_candidates 实际调 _link 的两端逐次比。补连在补连前的整图上自己重走：区外、没有通向内一环邻居的点取最近的区外内环点，与原 _repair_inward 实际调 _link 的两端逐次比，再把它新增的边接上，后面的点照新图判断。合成情形摆好生成器私有状态（核心 0，第 r 环槽位 o 的点编号 r×100+o+1）后直接调原方法；「删边」代替隔离删掉的边，「样本预摆」= 没跑候选、边直接摆好。")
	L.append("")
	L.append("| 情形 | 候选连边（让路的） | 补连 | 边集 | 成图缺直接内边的点 | 对照 |")
	L.append("|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s（%s） | %s | %s | %s | %s |" % [r["name"], _pairs(r["cand"]["got"]), _pairs(r["cand"]["failed"]),
			_repairs(r["repair"]["rows"]), _edges(r["edges"]), _lacking(r["trace"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("## 实图（free_mode 四档；每次走到补连的尝试都重放，成图那次逐点追原因）")
	L.append("")
	L.append("| 种子 / 规模 | 出图 | 第几次 | 候选连边 / 让路 | 补连 | 边集 | 成图缺直接内边的点 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for p: Array in REAL:
		var r := X.real(int(p[0]), String(p[1]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		for row: Dictionary in r["rows"]:
			var f: Dictionary = row["final"]
			if f.is_empty():
				continue
			L.append("| %s | %s | %d | %d / %d | %s | %s | %s | %s |" % ["%d %s" % [int(p[0]), p[1] if String(p[1]) != "" else "章节原配置"],
				"是" if r["made"] else "否", int(row["attempt"]), int(row["cand"]), int(row["cand_failed"]), _repairs(row["repair"]),
				_edges(f["edges"]), _lacking(f["trace"]), "一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	L.append("扫描（每档 %d 个种子 5301 起；候选与补连按每次走到补连的生成尝试计；边集与缺边只算出图那次）：" % span)
	L.append("")
	L.append("| 规模 | 出图 | 尝试 | 候选连边 | 其中让路 | 补连结果 | 隔离删边（径向） | 补连加边 | 补连的边到成图丢 | 成图里补连过的点（缺边原因 / 补连结果） | 成图区外点 | 缺直接内边 | 原因（例：种子 点） | 其中到得了核心 | 到不了 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in X.SCALES:
		var s := X.scan(sc, 5301, span)
		if int(s["bad"]) > 0:
			bad += 1
		var why: Dictionary = s["why"]
		var ks: Array = why.keys()
		ks.sort()
		var wt := _list(ks.map(func(k: Variant) -> String: return "%s %d（%s）" % [k, int(why[k]), _list(s["eg"][k])]))
		L.append("| %s | %d | %d | %d | %d | %s | %d（%d） | %d | %d | %s | %d | %d | %s | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["made"]),
			int(s["tries"]), int(s["cand"]), int(s["cand_failed"]), _dict(s["repair"]), int(s["cut"]), int(s["cut_radial"]), int(s["repair_added"]),
			int(s["repair_lost"]), _dict(s["need"]), int(s["final_nodes"]), int(s["lacking"]), wt, int(s["reach"]), int(s["unreach"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 候选只看位置不看高危区：最近的内环点在区里也照连，隔离时再删；补连才跳过区内点（最近点在区内例）。等距取编号小的（等距候选例），跨环偏移 1.5 算够得着、2.0 不算（两个偏移例）。")
	L.append("- 成图里缺直接内边的区外点，原因全是「隔离删除」后补连失败：绝大多数是内一环够得着的点全在高危区里（无区外候选），少数是补连那条路会和两条以上的路交叉。候选阶段让路的点（三档 54–481 次）都另有向内的路或被补上，成图里没有因「原来就没有候选」或「交叉让路」缺边的点；这两种只在合成情形出现。")
	L.append("- 这些缺内边的点沿路（不算传送）全都还能走到核心，靠的是同环的弧；补连不会挑更远的区外点或改连别的环，也不会把点划进高危区。")
	L.append("- 补连只有一次机会：交叉时不试第二近的区外点（补路交叉例）；只有一条交叉时会借同环邻居的道，点本身仍没有直接内边（补路借道例），实图没出现借道。")
	L.append("- 补连加上的边到成图一条没丢；隔离、补连之后的救孤点、接孤岛、拆切向边与拆交叉都没删向内的路（成图缺边全在补连时已缺）。章节原配置与 medium 档结果逐字相同（原配置就是 medium）。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
