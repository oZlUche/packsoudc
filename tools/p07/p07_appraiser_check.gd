## P07-L2-12 the appraiser's precheck-and-appraisal practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --a2
##                                                                                <- A2's tables (markdown) on stdout
## Samples: [P07AppraiserCheckPieces] (real item defs, affix values and the game's own affix check; the finds, the
## fixed slot, the processing marks and the places on the board are samples) and [P07AppraiserCheckFight] (a
## constructed appraiser on a real-bag board with the real affix compile, a constructed foe). Exit 0 = the tables were
## written and the item uid counter, the global random stream and every file under user:// (logs and caches left out)
## are as before.
extends CliTool

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const C := preload("res://core/run/faith/p07_appraiser_check_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")

const SEED := 20261217
const CAT_TEXT := {"numeric": "数值", "space": "空间"}
const AFF_TEXT := {"flat": "固定", "pct": "比例", "edge": "贴边", "room": "留白"}
const OUT_TEXT := {"rule": "规则不许", "orig": "原条", "present": "别的槽已有", "mutex": "互斥", "cap": "复杂条超限"}
const WHY_TEXT := {"": "可以", "gone": "不在手", "no_slot": "没有随机槽", "source": "不是本局搜得", "empty": "没有可看的槽",
	"fixed": "固定槽", "slot_empty": "没有合法替代", "bad_slot": "没有这个槽", "processed": "取得后加工过",
	"trunk": "放不进皮箱", "used": "本趟已用", "pending": "先定留哪条", "s1_cat": "该类没有候选", "s2_few": "不到两条",
	"not_held": "没有这张牌", "not_refused": "不在拒绝之后", "same": "同一件", "not_shown": "没有待定结果"}
const METRIC_TEXT := {"shield": "开场盾吸收", "slots": "一次看到的槽", "dealt": "武器直接伤害", "chance": "下一次普通搜索遇敌 %",
	"ranges": "给出的数值范围", "space_permille": "空间类抽中（千分）", "results": "一次给出的备选", "results_seen": "本趟看到的备选"}
const STATE_TEXT := {"": "未用", "shown": "结果待定", "refused": "已拒绝（可另看一件）", "done": "已结束"}


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table") and not opts.has("a2"):
		print("用法：--table 或 --a2")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table() if opts.has("table") else table_a2())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func affs(rolls: Array) -> String:
	var out: Array[String] = []
	for r in rolls:
		out.append("%s+%d%s" % [AFF_TEXT.get(String(r["id"]), r["id"]), int(r["value"]), "%" if String(r["id"]) == "pct" else ""])
	return "、".join(out) if not out.is_empty() else "—"


static func table() -> String:
	var parts: Array[String] = ["# P07-L2-12 鉴宝师预查演练 · A1 表", rules_table(), pieces_table(), slots_table(),
		range_table(), board_table(), p4_table(), fight_table(), three_table()]
	return "\n\n".join(parts)


static func rules_table() -> String:
	var rows: Array[String] = ["## 现有词条约束（data/authoring/balance/affix_rules.json）", "|候选|类别|复杂|互斥|",
		"|---|---|---|---|"]
	for aid in R.table():
		rows.append("|%s|%s|%s|%s|" % [AFF_TEXT.get(String(aid), aid), CAT_TEXT.get(R.cat_of(String(aid)), ""),
			"是" if R.complex(String(aid)) else "否", "、".join(R.excludes(String(aid)).map(func(x: Variant) -> String: return String(AFF_TEXT.get(String(x), x)))) if not R.excludes(String(aid)).is_empty() else "—"])
	rows.append("")
	rows.append("类别权重：%s。每件每种候选最多一次；复杂条（空间类）按稀有度封顶。" % JSON.stringify(ItemAffixes.rules().get("category_weights", {})))
	return "\n".join(rows)


static func pieces_table() -> String:
	var rows: Array[String] = ["## 样本件（真实物品与词条值，词条过游戏自己的合法检查）", "|编号|件|稀有度|词条|来源|能否预查|可看的槽|",
		"|---:|---|---:|---|---|---|---|"]
	for p in PC.start():
		var def := R.def_of(String(p["id"]))
		rows.append("|%d|%s|%d|%s|%s|%s|%s|" % [int(p["uid"]), R.name_of(String(p["id"])), def.rarity, affs(p["rolls"]),
			{"search": "本局搜得", "warehouse": "仓库带入"}.get(String(p["src"]), p["src"]), WHY_TEXT.get(R.piece_why(p), R.piece_why(p)),
			",".join(R.legal_slots(p).map(func(x: Variant) -> String: return str(int(x)))) if not R.legal_slots(p).is_empty() else "—"])
	rows.append("")
	rows.append("合法检查：%s" % ("全部合法" if PC.check_all().is_empty() else JSON.stringify(PC.check_all())))
	return "\n".join(rows)


static func slots_table() -> String:
	var rows: Array[String] = ["## 每个槽的合法替代（预查只给类别与数量）", "|件|槽|原条|数值|空间|排除|", "|---|---:|---|---:|---:|---|"]
	for p in PC.start():
		for i in (p["rolls"] as Array).size():
			var v := R.view(String(p["id"]), p["rolls"], i)
			var outs: Array[String] = []
			var o: Dictionary = R.options(String(p["id"]), p["rolls"], i)["out"]
			for aid in o:
				outs.append("%s（%s）" % [AFF_TEXT.get(String(aid), aid), OUT_TEXT.get(String(o[aid]), o[aid])])
			var why := R.slot_why(p, i)
			rows.append("|%s %d|%d|%s|%d|%d|%s%s|" % [R.name_of(String(p["id"])), int(p["uid"]), i,
				AFF_TEXT.get(String(p["rolls"][i]["id"]), ""), int(v["numeric"]), int(v["space"]), "、".join(outs),
				"；%s" % WHY_TEXT.get(why, why) if why != "" else ""])
	return "\n".join(rows)


static func range_table() -> String:
	var rows: Array[String] = ["## 08S4 看底价（按这件实际加多少；比例按本体主属性折算）", "|件|槽|类别|最低|最高|候选|",
		"|---|---:|---|---:|---:|---|"]
	for p in PC.start():
		for i in R.legal_slots(p):
			for c in R.cats_at(String(p["id"]), p["rolls"], i):
				var r := R.range_of(String(p["id"]), p["rolls"], i, c)
				rows.append("|%s %d|%d|%s|%s|%s|%s|" % [R.name_of(String(p["id"])), int(p["uid"]), i, CAT_TEXT[c], n(int(r["min"])),
					n(int(r["max"])), "、".join((r["ids"] as Array).map(func(x: Variant) -> String: return String(AFF_TEXT.get(String(x), x))))])
	return "\n".join(rows)


static func board_table() -> String:
	var rows: Array[String] = ["## 08P1 / 08P3 在装备区（8×6，真包；先查阔剑 A、B、锁子甲，第二章再查鸢盾、板甲）",
		"|布局|08P1 数值|08P1 空间|08P3|", "|---|---|---|---|"]
	for lay in PC.LAYOUT_KEYS:
		var cells: Array[String] = []
		for c in ["numeric", "space"]:
			var p := P.open(["08P1", "08P3"], {"cat": c})
			p.set_layout(lay)
			for k in ["sw_a", "sw_b", "mail"]:
				p.check(p.uid_of(k), [0])
			p.next_chapter()
			p.check(p.uid_of("kite"), [1])
			p.check(p.uid_of("plate"), [1])
			var pl := p.plan()
			cells.append("%d 件（多 %d）盾 %d" % [(pl["p1"]["rows"] as Array).size(), (pl["p1"]["over"] as Array).size(), int(pl["shield"])])
			if c == "numeric":
				cells.append("")
			else:
				cells[1] = cells[2]
				cells[2] = "%d 件 +%d%%" % [(pl["p3"]["rows"] as Array).size(), int(pl["pct"])]
		rows.append("|%s|%s|%s|%s|" % [lay, cells[0], cells[1], cells[2]])
	var s := P.open(["08P1", "08P3"], {"cat": "numeric"})
	for k in ["sw_a", "sw_b", "mail"]:
		s.check(s.uid_of(k), [0])
	var steps: Array[String] = ["", "同名换件、卸下与加工（数值类，第一章查 A、B、锁子甲）：", "|动作|08P1|08P3|", "|---|---:|---:|",
		"|三件都在|%d|+%d%%|" % [s.plan()["shield"], s.plan()["pct"]]]
	s.unequip(s.uid_of("sw_a"))
	steps.append("|卸下阔剑 A|%d|+%d%%|" % [s.plan()["shield"], s.plan()["pct"]])
	s.equip(s.uid_of("sw_c"))
	steps.append("|换上同名阔剑 C（未查）|%d|+%d%%|" % [s.plan()["shield"], s.plan()["pct"]])
	s.process(s.uid_of("mail"))
	steps.append("|锁子甲做一次加工（样本）|%d|+%d%%|" % [s.plan()["shield"], s.plan()["pct"]])
	return "\n".join(rows + steps)


static func p4_table() -> String:
	var rows: Array[String] = ["## 08P4 行家（真实标准搜索遇敌曲线 %s%%）" % ",".join(R.curve().map(func(x: Variant) -> String: return str(int(x)))),
		"|本章预查|第 1 / 2 / 3 次普通搜索遇敌 %|", "|---|---|"]
	var p := P.open(["08P4"])
	rows.append("|无|%s|" % _ch(p))
	p.check(p.uid_of("sw_a"), [0])
	rows.append("|阔剑 A|%s|" % _ch(p))
	p.check(p.uid_of("sw_a"), [0])
	rows.append("|阔剑 A 再看（不花）|%s|" % _ch(p))
	p.check(p.uid_of("sw_b"), [0])
	p.check(p.uid_of("mail"), [0])
	rows.append("|再加 B、锁子甲|%s|" % _ch(p))
	p.next_chapter()
	rows.append("|第二章|%s|" % _ch(p))
	return "\n".join(rows)


static func _ch(p: P07AppraiserCheckPractice) -> String:
	return " / ".join([p.chance(0), p.chance(1), p.chance(2)].map(func(x: Variant) -> String: return str(int(x))))


static func fight_table() -> String:
	var rows: Array[String] = ["## A1 战斗（构造的 185 生命鉴宝师，真包真词条；构造对手每 1.5 秒 150）",
		"|持牌|预查|开场盾|吸收|武器加成|武器直接伤害|结束生命|", "|---|---|---:|---:|---:|---:|---:|"]
	for row in [[[], false], [["08P1", "08P3"], false], [[], true], [["08P1", "08P3"], true]]:
		var p := P.open(row[0], {"cat": "numeric"})
		if bool(row[1]):
			for k in ["sw_a", "sw_b", "mail"]:
				p.check(p.uid_of(k), [0])
		var f: Dictionary = p.fight()["out"]
		rows.append("|%s|%s|%d|%s|+%d%%|%s|%s|" % ["+".join(row[0]) if not (row[0] as Array).is_empty() else "—",
			"三件" if bool(row[1]) else "无", int(f["plan"]["shield"]), n(int(f["shield"])), int(f["plan"]["pct"]), n(int(f["dealt"])),
			n(int(f["my_hp"]))])
	return "\n".join(rows)


static func three_table() -> String:
	var e := C.eight_ids()
	var rows: Array[String] = ["## A1 五张：无牌 / 持牌未用 / 使用", "|牌|指标|未用场景 无牌|持牌未用|使用场景 无牌|使用|",
		"|---|---|---:|---:|---:|---:|"]
	for r in e["rows"]:
		var m := String(r["metric"])
		var f := func(v: int) -> String: return n(v) if m == "shield" or m == "dealt" else str(v)
		rows.append("|%s|%s|%s|%s|%s|%s|" % [r["card"], METRIC_TEXT[m], f.call(int(r["none_unused"])), f.call(int(r["held_unused"])),
			f.call(int(r["none_used"])), f.call(int(r["used"]))])
	rows.append("")
	rows.append("应测 %s · 实测 %s · 差集 %s" % [",".join(e["expected"]), ",".join(e["tested"]), "空" if (e["diff"] as Array).is_empty() else ",".join(e["diff"])])
	return "\n".join(rows)


#region A2
static func table_a2() -> String:
	var parts: Array[String] = ["# P07-L2-12 鉴宝师鉴定演练 · A2 表", who_table(), odds_table(), card_sample(),
		draw_table(), identity_table(), flow_table(), a1_link_table(), old_table(), three_table_a2()]
	return "\n\n".join(parts)


static func _name(p: Dictionary) -> String:
	return "%s %d" % [R.name_of(String(p["id"])), int(p["uid"])]


static func _pc(v: float) -> String:
	return ("%.1f" % (v * 100.0)) + "%"


static func who_table() -> String:
	var p := P.open([])
	var rows: Array[String] = ["## 哪些件能鉴定（皮箱 3×2，鉴定镜占 1 格；本局搜得、有随机槽、取得后未加工、非固定槽）",
		"|件|格数|放得进皮箱|来源|加工|结果|", "|---|---:|---|---|---:|---|"]
	for raw in p.pieces:
		var pc: Dictionary = raw
		rows.append("|%s|%d|%s|%s|%d|%s|" % [_name(pc), R.def_of(String(pc["id"])).cell_count(),
			"是" if A.fits_trunk(String(pc["id"])) else "否", "本局搜得" if String(pc["src"]) == R.SRC_SEARCH else "仓库带入",
			int(pc["proc"]), WHY_TEXT.get(A.piece_why(pc), A.piece_why(pc))])
	return "\n".join(rows)


static func odds_table() -> String:
	var p := P.open(["08S1", "08S2"])
	var rows: Array[String] = ["## 候选与概率（原合法权重：数值 40、空间 25，在有候选的类别间按权重，再类内平分）",
		"|件|槽|原条|候选|原权重|原概率|08S1 数值|08S1 空间|08S2 两条里有它|", "|---|---:|---|---|---:|---:|---:|---:|---:|"]
	for spot in [["sw_a", 0], ["sw_b", 0], ["sw_b", 1], ["sw_c", 0]]:
		var u := p.uid_of(String(spot[0]))
		var slot := int(spot[1])
		var pc := p.piece(u)
		var plain: Array = p.appraise_look(u, slot)["rows"]
		var num: Dictionary = p.appraise_look(u, slot, {"s1": "numeric"})
		var spc: Dictionary = p.appraise_look(u, slot, {"s1": "space"})
		var two: Dictionary = p.appraise_look(u, slot, {"s2": true})
		for k in plain.size():
			var row: Dictionary = plain[k]
			rows.append("|%s|%d|%s|%s|%s|%s|%s|%s|%s|" % [_name(pc), slot,
				AFF_TEXT[String(pc["rolls"][slot]["id"])], AFF_TEXT[String(row["id"])], ("%.1f" % float(row["w"])).trim_suffix(".0"),
				_pc(float(row["p"])),
				_pc(float(num["rows"][k]["p"])) if String(num["why"]) == "" else WHY_TEXT[String(num["why"])],
				_pc(float(spc["rows"][k]["p"])) if String(spc["why"]) == "" else WHY_TEXT[String(spc["why"])],
				_pc(float(two["rows"][k]["two"])) if String(two["why"]) == "" else WHY_TEXT[String(two["why"])]])
	return "\n".join(rows)


static func card_sample() -> String:
	var made := [{"id": "a1", "cat": "A"}, {"id": "b1", "cat": "B"}, {"id": "b2", "cat": "B"}]
	var base := A.chances(made, {"A": 2, "B": 2})
	var up := A.chances(made, {"A": 2, "B": 2}, "A", 2.0)
	var rows: Array[String] = ["## 卡面样例（构造：首类一条、次类两条，原权重 2、1、1）", "|候选|原权重|原概率|首类加倍后权重|加倍后概率|",
		"|---|---:|---:|---:|---:|"]
	for k in made.size():
		rows.append("|%s|%d|%s|%d|%s|" % [made[k]["id"], int(base[k]["w"]), "%d/4" % int(base[k]["w"]), int(up[k]["w"]),
			"%d/6" % int(up[k]["w"])])
	return "\n".join(rows)


static func draw_table() -> String:
	var rows: Array[String] = ["## 实际抽取（本趟种子 %d；同样选择得同样结果）" % P.SEED, "|持牌|鉴定|结果|", "|---|---|---|"]
	for row in [[[], {}], [["08S1"], {"s1": "space"}], [["08S2"], {"s2": true}], [["08S1", "08S2"], {"s1": "space", "s2": true}]]:
		var p := P.open(row[0])
		var u := p.uid_of("sw_a")
		p.appraise(u, 0, row[1])
		rows.append("|%s|阔剑 1 的固定槽%s|%s|" % ["+".join(row[0]) if not (row[0] as Array).is_empty() else "—",
			_opts_text(row[1]), affs(A.shown(p.record))])
	var q := P.open(["08S1", "08S2", "08S3"])
	q.appraise(q.uid_of("sw_a"), 0, {"s1": "space", "s2": true})
	var first := affs(A.shown(q.record))
	q.appraise_take(-1)
	q.appraise_other(q.uid_of("sw_c"), 0)
	rows.append("|08S1+08S2+08S3|阔剑 1 先看（%s），拒绝后另看阔剑 8 的比例槽（原权重）|%s|" % [first, affs(A.shown(q.record))])
	return "\n".join(rows)


static func _opts_text(o: Dictionary) -> String:
	var parts: Array[String] = []
	if String(o.get("s1", "")) != "":
		parts.append("指定%s" % CAT_TEXT[String(o["s1"])])
	if bool(o.get("s2", false)):
		parts.append("并排两条")
	return "" if parts.is_empty() else "，" + "，".join(parts)


static func _ident(p: Dictionary) -> String:
	var hist: Array[String] = []
	for h in p.get("hist", []):
		var line: Dictionary = h
		if String(line["kind"]) == "refresh":
			hist.append("第%d章鉴定：槽%d %s→%s" % [int(line["ch"]), int(line["slot"]), AFF_TEXT[String(line["from"])],
				AFF_TEXT[String(line["to"])]])
		else:
			hist.append("第%d章加工（样本）" % int(line["ch"]))
	return "%d|%s|%s|%d|%s" % [int(p["uid"]), R.name_of(String(p["id"])), affs(p["rolls"]), int(p["proc"]),
		"；".join(hist) if not hist.is_empty() else "—"]


static func identity_table() -> String:
	var p := P.open(["08S2"])
	var a := p.uid_of("sw_a")
	var c := p.uid_of("sw_c")
	var rows: Array[String] = ["## 应用前后身份与加工历史（两件同名阔剑 + 一件不可加工的短剑）",
		"|时点|编号|件|词条|加工次数|加工历史|", "|---|---:|---|---|---:|---|"]
	rows.append("|鉴定前 · 阔剑 1|%s|" % _ident(p.piece(a)))
	rows.append("|鉴定前 · 阔剑 8|%s|" % _ident(p.piece(c)))
	rows.append("|短剑 7 鉴定：%s，不扣|%s|" % [WHY_TEXT[p.appraise(p.uid_of("short"), 0)], _ident(p.piece(p.uid_of("short")))])
	p.appraise(a, 0, {"s2": true})
	var shown := affs(A.shown(p.record))
	p.appraise_take(1)
	rows.append("|并排给出 %s，取第二条 · 阔剑 1|%s|" % [shown, _ident(p.piece(a))])
	rows.append("|同时 · 阔剑 8|%s|" % _ident(p.piece(c)))
	var back := p.round_trip()
	rows.append("|存档读回 · 阔剑 1|%s|" % _ident(back.piece(a)))
	return "\n".join(rows)


static func flow_table() -> String:
	var rows: Array[String] = ["## 取消、拒绝、重入与跨章（持 08S1、08S2、08S3）", "|动作|结果|状态|再鉴定阔剑 2|",
		"|---|---|---|---|"]
	var p := P.open(["08S1", "08S2", "08S3"])
	var a := p.uid_of("sw_a")
	var b := p.uid_of("sw_b")
	var add := func(what: String, got: String) -> void:
		rows.append("|%s|%s|%s|%s|" % [what, WHY_TEXT.get(got, got), STATE_TEXT[p.appraise_state()],
			WHY_TEXT.get(String(p.appraise_look(b, 0)["why"]), "")])
	var before := p.to_dict()
	p.appraise_look(a, 0, {"s1": "space", "s2": true})
	add.call("只看阔剑 1 的候选与概率（揭晓前取消）", "" if p.to_dict() == before else "有变")
	add.call("鉴定锁子甲", p.appraise(p.uid_of("mail"), 0))
	add.call("揭晓阔剑 1（指定空间，并排两条）", p.appraise(a, 0, {"s1": "space", "s2": true}))
	add.call("结果待定时换章", p.next_chapter())
	add.call("存档读回", "" if A.shown(p.round_trip().record) == A.shown(p.record) else "有变")
	add.call("拒绝（留原条）", p.appraise_take(-1))
	add.call("另看阔剑 8（08S3）", p.appraise_other(p.uid_of("sw_c"), 0))
	add.call("再拒绝", p.appraise_take(-1))
	add.call("换章", p.next_chapter())
	add.call("存档读回后再鉴定", p.round_trip().appraise(b, 0))
	return "\n".join(rows)


static func a1_link_table() -> String:
	var p := P.open(["08P3", "08S1"])
	var u := p.uid_of("sw_a")
	p.check(u, [0])
	var rows: Array[String] = ["## 与 A1 的关系（阔剑 1 已预查、在装备区）", "|时点|08P3 计入|已预查|", "|---|---|---|"]
	rows.append("|鉴定前|%s|%s|" % ["是" if (p.plan()["p3"]["rows"] as Array).has(u) else "否", "是" if R.checked(p.record, u) else "否"])
	p.appraise(u, 0)
	p.appraise_take(0)
	rows.append("|采用新条后（算一次加工）|%s|%s|" % ["是" if (p.plan()["p3"]["rows"] as Array).has(u) else "否", "是" if R.checked(p.record, u) else "否"])
	return "\n".join(rows)


static func old_table() -> String:
	var def := R.def_of("bone_broadsword")
	var numeric := 0
	var count := 0
	for k in 2000:
		var got := ItemAffixes.roll(def, 1000 + k, "search")
		if (got.get("rolls", []) as Array).is_empty():
			continue
		count += 1
		if R.cat_of(String(got["rolls"][0]["id"])) == "numeric":
			numeric += 1
	var p := P.open([])
	var plain: Array = p.appraise_look(p.uid_of("sw_c"), 0)["rows"]
	var rows: Array[String] = ["## 旧路径对照（游戏自己的词条生成，只读）", "|来源|数值类先出|", "|---|---:|"]
	rows.append("|游戏生成骨柄阔剑第一条，种子 1000 至 2999（%d 件有词条）|%s|" % [count, _pc(float(numeric) / float(maxi(1, count)))])
	rows.append("|无牌鉴定阔剑 8 的比例槽，数值类（固定）原概率|%s|" % _pc(float(plain[0]["p"])))
	return "\n".join(rows)


static func three_table_a2() -> String:
	var e := C.eight_ids(C.A2_IDS)
	var rows: Array[String] = ["## A2 三张：无牌 / 持牌未用 / 使用", "|牌|指标|未用场景 无牌|持牌未用|使用场景 无牌|使用|",
		"|---|---|---:|---:|---:|---:|"]
	for r in e["rows"]:
		rows.append("|%s|%s|%d|%d|%d|%d|" % [r["card"], METRIC_TEXT[String(r["metric"])], int(r["none_unused"]),
			int(r["held_unused"]), int(r["none_used"]), int(r["used"])])
	var all := C.eight_ids(C.ALL_IDS)
	rows.append("")
	rows.append("八个 ID：应测 %s · 实测 %s · 差集 %s" % [",".join(all["expected"]), ",".join(all["tested"]),
		"空" if (all["diff"] as Array).is_empty() else ",".join(all["diff"])])
	return "\n".join(rows)
#endregion
