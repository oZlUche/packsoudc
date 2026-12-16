## P07-L2-12 the appraiser's precheck-and-appraisal practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --table
##                                                                                <- the tables (markdown) on stdout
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

const SEED := 20261217
const CAT_TEXT := {"numeric": "数值", "space": "空间"}
const AFF_TEXT := {"flat": "固定", "pct": "比例", "edge": "贴边", "room": "留白"}
const OUT_TEXT := {"rule": "规则不许", "orig": "原条", "present": "别的槽已有", "mutex": "互斥", "cap": "复杂条超限"}
const WHY_TEXT := {"": "可以", "gone": "不在手", "no_slot": "没有随机槽", "source": "不是本局搜得", "empty": "没有可看的槽",
	"fixed": "固定槽", "slot_empty": "没有合法替代", "bad_slot": "没有这个槽"}
const METRIC_TEXT := {"shield": "开场盾吸收", "slots": "一次看到的槽", "dealt": "武器直接伤害", "chance": "下一次普通搜索遇敌 %",
	"ranges": "给出的数值范围"}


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
	if not opts.has("table"):
		print("用法：--table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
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
