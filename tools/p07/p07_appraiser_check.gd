## P07-L2-12 the appraiser's precheck-and-appraisal practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_appraiser_check.gd                <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --replay [--lang=zh|en]
##                                                                                <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_appraiser_check.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --a2
##                                                                                <- A2's tables (markdown) on stdout
## Samples: [P07AppraiserCheckPieces] (real item defs, affix values and the game's own affix check; the finds, the
## fixed slot, the processing marks and the places on the board are samples) and [P07AppraiserCheckFight] (a
## constructed appraiser on a real-bag board with the real affix compile, a constructed foe). Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every replay step matched, and the item uid
## counter, the global random stream and every file under user:// (logs and caches left out) are as before.
extends CliTool

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const C := preload("res://core/run/faith/p07_appraiser_check_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const W := preload("res://ui/game/p07_appraiser_check_window.gd")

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


const STEPS: Array[String] = ["start", "a1_select", "a1_slots", "a1_floor", "a1_preview", "a1_confirm", "a1_again",
	"a1_mail", "a1_fight", "a1_swap", "a1_process", "a1_layout", "a1_next", "a1_save", "a1_check_ch2", "a1_load", "a1_undo",
	"a2_half", "a2_fresh", "a2_pick", "a2_s1", "a2_s2", "a2_cancel", "a2_reveal", "a2_pending", "a2_save", "a2_refuse",
	"a2_other_pick", "a2_other", "a2_take", "a2_used", "a2_load", "a2_route", "eight", "restart", "close_window"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07AppraiserCheckWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
var _mem := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table") and not opts.has("a2"):
		_window(opts)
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


#region the window: by hand, replay and shots
func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07AppraiserCheckWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_l212_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _sel(uid: int) -> void:
	if int(_w.st["sel"]) != uid:
		_w.select(uid)


func _do(step: String) -> void:
	var w := _w
	var p := w.practice
	print("%02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
			_expect("the look half, five look cards, three prechecks, the real 10%", w.half == W.LOOK and p.held().size() == 5 and p.left() == 3 and int(p.chance(0)) == 10)
		"a1_select":
			w.select(2)
			_expect("broadsword 2 selected: its two slots", w.slot_keys.size() == 2)
		"a1_slots":
			w.toggle_slot(0)
			w.toggle_slot(1)
			_expect("two slots pressed (two samples)", w.st["slots"] == [0, 1])
		"a1_floor":
			w.toggle_s4(0, "space")
			_expect("floor price on slot 0, space", w.st["s4"] == {"slot": 0, "cat": "space"})
		"a1_preview":
			w.ask_check()
			_expect("previewed: two slots, the range 2 to 2, costs 1, nothing spent", bool(w.st["pend"]) and w.preview_lines().size() >= 4 and w.practice.left() == 3 and w.report_text().contains(W.tx("pv_cost") % [3, 2]))
		"a1_confirm":
			w.confirm()
			_expect("one precheck spent, two slots seen", w.practice.left() == 2 and R.seen_slots(w.practice.record, 2) == [0, 1])
		"a1_again":
			w.toggle_slot(0)
			w.ask_check()
			var free := w.report_text().contains(W.tx("pv_again"))
			w.confirm()
			_expect("a look again: free, shown so", free and w.practice.left() == 2)
		"a1_mail":
			_sel(4)
			w.toggle_slot(0)
			w.ask_check()
			w.confirm()
			var plan := w.practice.plan()
			_expect("the mail prechecked: 08P1 6 (two numeric in force), 08P3 +4%, 08P4 8%", w.practice.left() == 1 and int(plan["shield"]) == 6 and int(plan["pct"]) == 4 and int(w.practice.chance(0)) == 8)
		"a1_fight":
			w.fight_now()
			_expect("a fight: 6 opening shield taken, +4%", int(w.last_fight["plan"]["shield"]) == 6 and int(w.last_fight["shield"]) == StatMath.from_float(6.0))
		"a1_swap":
			_sel(1)
			w.do_sel("unequip")
			_sel(8)
			w.do_sel("equip")
			_expect("broadsword 1 off, the same-named 8 on: neither prechecked, 6 and +4% stay", not bool(w.practice.piece(1)["on"]) and bool(w.practice.piece(8)["on"]) and int(w.practice.plan()["shield"]) == 6)
		"a1_process":
			_sel(4)
			w.do_sel("process")
			_expect("the mail processed (sample): 08P3 +2%, 08P1 still 6", int(w.practice.plan()["pct"]) == 2 and int(w.practice.plan()["shield"]) == 6)
		"a1_layout":
			w.set_layout("inner")
			_expect("layout: broadsword 2 moved in", w.practice.layout() == "inner")
		"a1_next":
			w.next_now()
			_expect("chapter 2: three prechecks, 10% again", w.practice.chapter() == 2 and w.practice.left() == 3 and int(w.practice.chance(0)) == 10)
		"a1_save":
			w.save_now()
			_mem["left"] = w.practice.left()
			_expect("saved", not w.saved.is_empty())
		"a1_check_ch2":
			_sel(1)
			w.toggle_slot(0)
			w.ask_check()
			w.confirm()
			_expect("a precheck in chapter 2", w.practice.left() == 2)
		"a1_load":
			w.load_saved()
			_expect("read back as saved", w.message == W.tx("m_loaded") and w.practice.left() == int(_mem["left"]) and w.practice.chapter() == 2)
		"a1_undo":
			w.undo()
			_expect("undo: back in chapter 1", w.practice.chapter() == 1 and w.practice.left() == 1)
		"a2_half":
			w.pick_half(W.APPRAISE)
			_expect("the appraisal half: not used", w.half == W.APPRAISE and w.practice.appraise_state() == A.ST_IDLE)
		"a2_fresh":
			w.fresh(["08S1", "08S2", "08S3"])
			_expect("the appraise cards held, three broadswords can take it", w.a_piece_keys.size() == 3)
		"a2_pick":
			w.pick_a(1)
			w.pick_a_slot(0)
			_expect("broadsword 1's flat slot: three options, 61.5% / 19.2% / 19.2%", w.odds_lines().size() == 4 and w.report_text().contains(W.pc(40.0 / 65.0)))
		"a2_s1":
			w.toggle_s1("space")
			_expect("08S1 space: edge 27.8%", w.report_text().contains(W.pc(25.0 / 90.0)))
		"a2_s2":
			w.toggle_s2()
			_expect("08S2: two side by side", w.report_text().contains(W.tx("odd_shows") % 2))
		"a2_cancel":
			w.cancel()
			_expect("cancelled before the reveal: nothing spent", w.practice.appraise_state() == A.ST_IDLE and int(w.st["a_slot"]) == -1)
		"a2_reveal":
			w.pick_a_slot(0)
			w.toggle_s1("space")
			w.toggle_s2()
			w.reveal()
			_mem["shown"] = A.shown(w.practice.record)
			_expect("revealed: two results, the trip's one spent", w.practice.appraise_state() == A.ST_SHOWN and (_mem["shown"] as Array).size() == 2 and w.result_keys.size() == 3)
		"a2_pending":
			w.next_now()
			_expect("the next chapter waits for the results", w.message == W.why_text(A.X_PENDING) and w.practice.chapter() == 1)
		"a2_save":
			w.save_now()
			_expect("saved with the results waiting", not w.saved.is_empty())
		"a2_refuse":
			w.take_result(-1)
			_expect("refused: another piece may be looked at", w.practice.appraise_state() == A.ST_REFUSED and w.other_keys.has("p2") and w.other_keys.has("p8"))
		"a2_other_pick":
			w.pick_other(8)
			w.pick_other_slot(0)
			_expect("broadsword 8's pct slot", int(w.st["o_sel"]) == 8 and int(w.st["o_slot"]) == 0)
		"a2_other":
			w.look_other()
			_expect("one result on broadsword 8, the first two given up", A.shown(w.practice.record).size() == 1 and (w.practice.record["appraise"]["gave_up"] as Array).size() == 2)
		"a2_take":
			w.take_result(0)
			var c := w.practice.piece(8)
			_expect("taken on broadsword 8: same uid, one more processing, a line of history; 1 and 2 untouched", w.practice.appraise_state() == A.ST_DONE and int(c["proc"]) == 1 and (c["hist"] as Array).size() == 1 and int(w.practice.piece(1)["proc"]) == 0 and int(w.practice.piece(2)["proc"]) == 0)
		"a2_used":
			w.next_now()
			_expect("the next chapter gives nothing back", w.practice.chapter() == 2 and String(w.practice.appraise_look(2, 0)["why"]) == A.X_USED)
		"a2_load":
			w.load_saved()
			_expect("read back: the same two results waiting", w.practice.appraise_state() == A.ST_SHOWN and A.shown(w.practice.record) == _mem["shown"])
		"a2_route":
			w.pick_route("a2_take")
			_expect("sample route: side by side, the second taken", w.practice.appraise_state() == A.ST_DONE and int(w.practice.piece(1)["proc"]) == 1)
		"eight":
			_expect("the eight ids: tested 8, diff empty", w.report_text().contains(W.tx("eight_diff") % [8, W.tx("none")]))
		"restart":
			w.restart()
			_expect("start over: the look half, nothing done", w.half == W.LOOK and (w.st["acts"] as Array).is_empty())
		"close_window":
			w.close_window()
			_expect("closed", w.is_closed())
#endregion
