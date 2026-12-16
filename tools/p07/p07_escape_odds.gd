## P07-L2-16 Vanish in the Fuss odds (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_escape_odds.gd                  <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_escape_odds.gd -- --replay [--lang=zh|en]
##                                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_escape_odds.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                             <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_escape_odds.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_escape_odds.gd -- --a2
##                                                                             <- A2's 0-99 samples, route and ransom table on stdout
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## A1 rows are pure calls on the chapter's load levels (the standard rules, or a hand-made one for "another chapter").
## Exit 0 = the tables were written (or the replay matched) and the item uid counter, the global random stream and every
## file under user:// (logs and caches left out) are as before.
extends CliTool

const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const R := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const W := preload("res://ui/game/p07_escape_odds_window.gd")

const SEED := 20261216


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


static func q(cells: int, weight: int, capacity: int = 48, rules: EncumbranceRules = null, probe: int = 0, std := true) -> Dictionary:
	return {"cells": cells, "weight": weight, "capacity": capacity, "rules": EncumbranceRules.standard() if std and rules == null else rules,
		"probe": probe}


static func pct(cells: int, weight: int, capacity: int = 48, probe: int = 0) -> int:
	return int(O.odds(q(cells, weight, capacity, null, probe))["pct"])


## The weight ranges of each row for [param capacity]: "≤57", "58～76", "77～105", "≥106"
static func ranges(capacity: int, rules: EncumbranceRules) -> Array[String]:
	var starts := O.level_starts(capacity, rules)
	var out: Array[String] = []
	var lo := 0
	for i in starts.size():
		out.append(("≤%d" % (starts[i] - 1)) if i == 0 else ("%d～%d" % [lo, starts[i] - 1]))
		lo = starts[i]
	out.append("≥%d" % lo)
	return out


static func level_label(rules: EncumbranceRules, level: int) -> String:
	if level <= 0:
		return O.text(O.LOAD_LIGHT)
	return Names.of(rules.row(level), "zh")


static func table() -> String:
	var std := EncumbranceRules.standard()
	var out := PackedStringArray()
	out.append("# P07-L2-16 趁乱脱身 · A1 表")
	out.append("")
	out.append("## 标准上限 48（章节档位 standard，分界 = 上限 × %s 后取整加一）" % " / ".join(PackedStringArray(std.levels.map(func(lv): return String.num(lv.over, 2)))))
	out.append("|负重|档位|行|单格|2～3 格|4 格以上|单格 + 探头|2～3 格 + 探头|4 格以上 + 探头|")
	out.append("|---|---|---|---:|---:|---:|---:|---:|---:|")
	var rs := ranges(48, std)
	var probe_w := [0] + Array(O.level_starts(48, std))
	for i in rs.size():
		var w: int = probe_w[i]
		var r := O.odds(q(1, w))
		out.append("|%s|%s|%s|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|" % [rs[i], level_label(std, i), O.text(String(r["row"])),
			pct(1, w), pct(2, w), pct(4, w), pct(1, w, 48, 1), pct(2, w, 48, 1), pct(4, w, 48, 1)])
	for why in [O.LOAD_OFF, O.LOAD_NO_CAP]:
		var qq := q(1, 200, 0 if why == O.LOAD_NO_CAP else 48, null, 0, why != O.LOAD_OFF)
		var row := []
		for c in [1, 2, 4]:
			for p in [0, 1]:
				var x := qq.duplicate()
				x["cells"] = c
				x["probe"] = p
				row.append(int(O.odds(x)["pct"]))
		out.append("|任意|%s|%s|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|" % [O.text(why), O.text(String(O.odds(qq)["row"])), row[0], row[2], row[4], row[1], row[3], row[5]])
	out.append("")
	out.append("## 分界对照（单格、无探头）")
	out.append("|负重|档位|概率|")
	out.append("|---:|---|---:|")
	for w in [57, 58, 76, 77, 105, 106]:
		var r := O.odds(q(1, w))
		out.append("|%d|%s|%d%%|" % [w, O.load_name(r, std, "zh"), int(r["pct"])])
	out.append("")
	out.append("## 两格、三格、四格（各档位分界两侧）")
	out.append("|负重|1 格|2 格|3 格|4 格|5 格|")
	out.append("|---:|---:|---:|---:|---:|---:|")
	for w in [57, 58, 76, 77, 105, 106]:
		out.append("|%d|%d%%|%d%%|%d%%|%d%%|%d%%|" % [w, pct(1, w), pct(2, w), pct(3, w), pct(4, w), pct(5, w)])
	out.append("")
	out.append("## 修正")
	out.append("|情形|概率|")
	out.append("|---|---:|")
	out.append("|轻装单格（57），无探头|%d%%|" % pct(1, 57))
	for p in [1, 2, 3]:
		out.append("|轻装单格（57），探头付 %d 点|%d%%|" % [p, pct(1, 57, 48, p)])
	out.append("|轻装单格（57），暗记 2 处、踩点 3 份、无探头|%d%%|" % int(O.odds({"cells": 1, "weight": 57, "capacity": 48, "rules": std, "marks": 2, "case": 3})["pct"]))
	out.append("|重载四格（106），无探头|%d%%|" % pct(4, 106))
	out.append("|重载四格（106），探头|%d%%|" % pct(4, 106, 48, 1))
	out.append("|两件单格（累计 2 格）轻装，探头|%d%%|" % pct(2, 30, 48, 1))
	out.append("|两件单格（累计 2 格）轻装，无探头|%d%%|" % pct(2, 30))
	out.append("")
	out.append("## 其他上限与其他章节档位（分界都由档位算出）")
	out.append("|上限|档位|各行负重|单格依次|")
	out.append("|---:|---|---|---|")
	var custom := EncumbranceRules.new()
	for over in [1.0, 1.5]:
		var lv := EncumbranceLevel.new()
		lv.over = over
		custom.levels.append(lv)
	for pair in [[30, std, "standard"], [60, std, "standard"], [48, custom, "自造 1.0 / 1.5"]]:
		var cap: int = pair[0]
		var rules: EncumbranceRules = pair[1]
		var cells_row: Array[String] = []
		var starts := [0] + Array(O.level_starts(cap, rules))
		for w in starts:
			cells_row.append("%d%%" % int(O.odds(q(1, w, cap, rules))["pct"]))
		out.append("|%d|%s|%s|%s|" % [cap, pair[2], "、".join(PackedStringArray(ranges(cap, rules))), " → ".join(PackedStringArray(cells_row))])
	out.append("")
	out.append("## 累计原始实格（L2-15 拿走记录，按身份只算一次）")
	var taken := [
		{"key": "s1:R1:m1:E1:loot#11", "hand": 1, "enc": 1, "cells": 3, "weight": 9, "count": 1},
		{"key": "s1:R1:m1:E1:loot#13", "hand": 2, "enc": 1, "cells": 1, "weight": 1, "count": 1, "dropped": true},
		{"key": "s1:R1:m1:E1:loot#12", "hand": 3, "enc": 2, "cells": 3, "weight": 9, "count": 1},
	]
	out.append("|记录|第 1 次遭遇|第 2 次遭遇|全部|")
	out.append("|---|---:|---:|---:|")
	out.append("|短剑 #11（3 格）、伤药 #13（1 格，已丢掉）；再入后短剑 #12（3 格）|%d|%d|%d|" % [O.stolen_cells(taken, 1), O.stolen_cells(taken, 2), O.stolen_cells(taken)])
	out.append("|同上，#11 重复列两次|%d|%d|%d|" % [O.stolen_cells(taken + [taken[0]], 1), O.stolen_cells(taken + [taken[0]], 2), O.stolen_cells(taken + [taken[0]])])
	out.append("")
	out.append("## 候选预计与整理后")
	var base_q := q(1, 50)
	var est := O.estimate(base_q, {"cells": 3, "weight": 9})
	var real := O.after_tidy(q(4, 59))
	var lighter := O.after_tidy(q(4, 55))
	out.append("|时机|累计格|负重|概率|一行|")
	out.append("|---|---:|---:|---:|---|")
	out.append("|候选中（已有 1 格，负重 50；候选 3 格重 9）|%d|%d|%d%%|%s|" % [int(est["cells"]), int(est["weight"]), int(est["pct"]), O.line(est, std, "zh")])
	out.append("|拿下并整理回原页（这件已在包里）|%d|%d|%d%%|%s|" % [int(real["cells"]), int(real["weight"]), int(real["pct"]), O.line(real, std, "zh")])
	out.append("|整理时另丢掉一件重 4 的东西|%d|%d|%d%%|%s|" % [int(lighter["cells"]), int(lighter["weight"]), int(lighter["pct"]), O.line(lighter, std, "en")])
	return "\n".join(out)


#region A2
const K13 := "s1:R1:m1:E1:loot#13"
const K14 := "s1:R1:m1:E1:loot#14"
const K11 := "s1:R1:m1:E1:loot#11"
const ROUTE: Array = [
	["start", []],
	["face1", [["face", []]]],
	["save0", [["save_now", []]]],
	["steal13", [["steal", [K13]]]],
	["take13", [["take", []]]],
	["two_singles", [["steal", [K14]], ["take", []]]],
	["zero", [["zero", []]]],
	["block_on", [["toggle", ["block"]]]],
	["chaos_blocked", [["chaos", []]]],
	["block_off", [["toggle", ["block"]]]],
	["chaos1", [["chaos", []]]],
	["same", [["resend_same", []]]],
	["again", [["face", []]]],
	["refill", [["refill", []]]],
	["steal11", [["steal", [K11]]]],
	["take11", [["take", []]]],
	["heavier", [["toggle", ["heavier"]]]],
	["drop11", [["drop", [K11]]]],
	["chaos2", [["chaos", []]]],
	["same2", [["resend_same", []]]],
	["lose", [["lose", []]]],
	["put40", [["put", ["t40"]]]],
	["neg_on", [["toggle", ["neg"]]]],
	["haggle_card", [["toggle", ["haggle"]]]],
	["haggle_on", [["haggle_on", []]]],
	["deal", [["deal", []]]],
	["load", [["load_now", []]]],
	["probe2", [["probe", [2]]]],
	["probe_again", [["probe", [3]]]],
	["steal13b", [["steal", [K13]], ["take", []]]],
	["miss", [["miss", []]]],
	["lose2", [["lose", []]]],
	["put70", [["put", ["t70"]], ["toggle", ["neg"]]]],
	["haggle_card2", [["toggle", ["haggle"]]]],
	["deal2", [["deal", []]]],
	["close_window", []],
]
## After each step: [Wits, stage, cells stolen this encounter, percent on the page (-1 = no rate shown)]
const EXPECT := {
	"start": [3, "none", 0, -1], "face1": [3, "page", 0, -1], "save0": [3, "page", 0, -1], "steal13": [2, "picking", 0, 75],
	"take13": [2, "page", 1, 75], "two_singles": [1, "page", 2, 60], "zero": [0, "page", 2, 60], "block_on": [0, "page", 2, -1],
	"chaos_blocked": [0, "page", 2, -1], "block_off": [0, "page", 2, 60], "chaos1": [0, "escaped", 2, -1], "same": [0, "escaped", 2, -1],
	"again": [0, "page", 0, -1], "refill": [3, "page", 0, -1], "steal11": [2, "picking", 0, 60], "take11": [2, "page", 3, 60],
	"heavier": [2, "page", 3, 50], "drop11": [2, "page", 3, 50], "chaos2": [2, "fight", 3, -1], "same2": [2, "fight", 3, -1],
	"lose": [2, "ransom", 3, -1], "put40": [2, "ransom", 3, -1], "neg_on": [2, "ransom", 3, -1], "haggle_card": [2, "ransom", 3, -1],
	"haggle_on": [2, "ransom", 3, -1], "deal": [1, "paid", 3, -1], "load": [3, "page", 0, -1], "probe2": [3, "page", 0, -1],
	"probe_again": [3, "page", 0, -1], "steal13b": [2, "page", 1, 85], "miss": [1, "forced", 1, -1], "lose2": [1, "ransom", 1, -1],
	"put70": [1, "ransom", 1, -1], "haggle_card2": [1, "ransom", 1, -1], "deal2": [1, "paid", 1, -1],
}
const STEP_ZH := {
	"start": "开始", "face1": "面对 E1", "save0": "存档（未动手）", "steal13": "偷到伤药 #13（候选）", "take13": "拿下并整理",
	"two_singles": "再偷纱布 #14 并整理", "zero": "次数清零（样本）", "block_on": "开战受阻（样本）", "chaos_blocked": "趁乱脱身（受阻）",
	"block_off": "解除受阻", "chaos1": "趁乱脱身", "same": "同一请求再发", "again": "再次挑战 E1", "refill": "次数补满（样本）",
	"steal11": "偷到短剑 #11（候选）", "take11": "拿下并整理", "heavier": "加重 20（样本）", "drop11": "丢掉短剑 #11", "chaos2": "趁乱脱身",
	"same2": "同一请求再发", "lose": "打输（样本）", "put40": "放上估价 40 的铜锭", "neg_on": "持谈判", "haggle_card": "持讨个价",
	"haggle_on": "讨个价", "deal": "成交", "load": "读档（回到未动手）", "probe2": "付探头 2 点", "probe_again": "再付探头 3 点",
	"steal13b": "偷到伤药 #13 并整理", "miss": "偷取失手（样本）", "lose2": "打输（样本）", "put70": "放上估价 70 的望远镜，持谈判",
	"haggle_card2": "持讨个价", "deal2": "成交（实物足额）",
}
const WIN2PRAC := {"face": "face", "save_now": "save", "steal": "steal", "take": "take", "zero": "zero", "chaos": "chaos",
	"resend_same": "resend_same", "refill": "refill", "drop": "drop", "lose": "lose", "put": "put", "haggle_on": "toggle_haggle_on",
	"deal": "deal", "load_now": "load_saved", "probe": "pay_probe", "miss": "miss", "toggle": "toggle"}


## The rate the window would show now (-1 = none): the practice's odds when Vanish in the Fuss can be tried or is
## being estimated while picking
static func shown_pct(p: P07EscapeOddsPractice) -> int:
	if not p.card or not p.stage in ["page", "picking"]:
		return -1
	var why := T.why_not(p.try_state, p.ctx())
	if why != T.X_OK and why != T.X_BUSY:
		return -1
	return int(p.odds_now()["pct"])


static func run_prac(p: P07EscapeOddsPractice, calls: Array) -> Array:
	var res: Array = []
	for c in calls:
		var m := String(c[0])
		res.append(p.callv(String(WIN2PRAC[m]), c[1]))
	return res


static func result_zh(p: P07EscapeOddsPractice, rs: Array) -> String:
	var bits := PackedStringArray()
	for r in rs:
		if not (r is Dictionary):
			continue
		var d := r as Dictionary
		var res: Dictionary = d.get("res", {})
		if bool(res.get("replay", false)):
			bits.append("同一请求，回原结果")
		elif not bool(d.get("ok", false)):
			var why := String(d.get("why", ""))
			bits.append("未执行：" + (M.text(M.X_SHORT, "zh") % (int(res.get("coins", 0)) - p.coins) if why == M.X_SHORT else _why_zh(why)))
		elif res.has("roll"):
			bits.append("%d%%，取样 %d：%s" % [int(res["pct"]), int(res["roll"]), T.text(String(res["go"]), "zh")])
		elif res.has("given"):
			bits.append("成交：付 %d 金，用 %d 次随机应变" % [int(res["coins"]), int(res["use"])])
	return "；".join(bits) if not bits.is_empty() else "完成"


static func _why_zh(why: String) -> String:
	if W.TEXT.has("x_" + why):
		return String(W.TEXT["x_" + why]["zh"])
	if why == T.X_BLOCK:
		return T.text(T.X_BLOCK, "zh") % String(W.TEXT["block_reason"]["zh"])
	return T.text(why, "zh")


static func table_a2() -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-16 趁乱脱身与败后求饶 · A2 表")
	out.append("")
	out.append("## 0～99 取样（低于概率为成功）")
	out.append("|概率|成功的最大取样|失败的最小取样|0～99 中成功个数|")
	out.append("|---:|---|---|---:|")
	for pct_v in [85, 75, 60, 50, 20]:
		var n := 0
		for roll in 100:
			if T.lands(pct_v, roll):
				n += 1
		out.append("|%d%%|%d 成|%d 败|%d|" % [pct_v, pct_v - 1, pct_v, n])
	var p := R.open()
	out.append("")
	out.append("## 演练路线（E1 一个敌人，样本种子 %d；遭遇 1 取样 %d，遭遇 2 取样 %d）" % [p.seed_value, T.roll_of(p.try_state, 1), T.roll_of(p.try_state, 2)])
	out.append("|步|操作|结果|随机应变|金币|阶段|本次格数|负重|页面概率|")
	out.append("|---:|---|---|---:|---:|---|---:|---:|---:|")
	var snap := ""
	for i in ROUTE.size():
		var step := String(ROUTE[i][0])
		if step == "close_window":
			continue
		var rs := run_prac(p, ROUTE[i][1])
		if step == "deal":
			snap = _snap_line(p)
		var shown := shown_pct(p)
		out.append("|%d|%s|%s|%d|%d|%s|%d|%d|%s|" % [i + 1, STEP_ZH[step], result_zh(p, rs), p.left, p.coins, String(W.TEXT["stage_" + p.stage]["zh"]),
			p.cells_now(), p.weight(), ("%d%%" % shown) if shown >= 0 else "—"])
	out.append("")
	out.append("## 求饶账目（原报价按基础钱 × 3；谈判多抵一半、无额外上限；讨个价抵 40%，省金才扣 1 次）")
	out.append("|报价|托盘估价|牌|讨价|谈判多抵|讨价抵|要付金币|用几次|讨个价那一行|不找零|")
	out.append("|---:|---|---|---|---:|---:|---:|---:|---|---:|")
	var cases := [
		[100, [40], true, true, true, 1], [100, [40], true, false, false, 1], [100, [40], false, true, true, 1],
		[100, [70], true, false, false, 1], [100, [70], true, true, true, 1], [100, [60, 50], true, true, true, 1],
		[30, [18], true, true, true, 1], [30, [18, 18], true, true, true, 1], [100, [40], true, true, true, 0], [2, [], true, true, true, 1],
	]
	for c in cases:
		var tray_rows: Array = []
		for i in (c[1] as Array).size():
			tray_rows.append({"key": "i%d" % i, "value": int(c[1][i])})
		var pl := M.plan(int(c[0]), tray_rows, {"neg": bool(c[2]), "haggle": bool(c[3])}, bool(c[4]), int(c[5]), 999)
		var cards := PackedStringArray()
		if bool(c[2]):
			cards.append("谈判")
		if bool(c[3]):
			cards.append("讨个价")
		out.append("|%d|%s|%s|%s|%d|%d|%d|%d|%s|%d|" % [int(c[0]), "、".join(PackedStringArray((c[1] as Array).map(func(v): return str(v)))) if not (c[1] as Array).is_empty() else "无",
			"、".join(cards) if not cards.is_empty() else "无", "开（余 %d）" % int(c[5]) if bool(c[4]) else "关", int(pl["neg_extra"]), int(pl["haggle"]),
			int(pl["coins"]), int(pl["use"]), M.haggle_line(pl, "zh") if bool(c[3]) else "—", int(pl["waste"])])
	out.append("")
	out.append("## 交接")
	out.append("- 给 L1-18：`P07EscapeOddsTry.request(状态, ctx, {req, enc})` 的结果 = 遭遇号、概率、取样、成败、去向（stay / fight）、当时格数与负重、pay 0；`snapshot(状态)` 列每次遭遇的判定。本路线读档前：%s" % snap)
	out.append("- 给 L1-18：`P07EscapeOddsRansom.plan(报价, 托盘, 牌, 讨价, 余量, 金币)` 与 `deal(状态, {req, ...})`；成交一次、同号回原结果")
	return "\n".join(out)


static func _snap_line(p: P07EscapeOddsPractice) -> String:
	var bits := PackedStringArray()
	for row in T.snapshot(p.try_state)["tries"]:
		bits.append("遭遇 %d：%d%%，取样 %d，%s" % [int(row["enc"]), int(row["pct"]), int(row["roll"]), "留点" if String(row["go"]) == T.GO_STAY else "开战"])
	return "；".join(bits) if not bits.is_empty() else "（读档后本存档里还没有判定）"
#endregion


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07EscapeOddsWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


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
	_w = P07EscapeOddsWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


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
		if _i >= ROUTE.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(ROUTE[_i][0]) == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < ROUTE.size():
		var path := "%s/p07_l216_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(ROUTE[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", ROUTE.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _key_on(keys: Dictionary, k: String) -> bool:
	var b: Variant = keys.get(k, null)
	return b != null and is_instance_valid(b) and not (b as Button).disabled


func _do(i: int) -> void:
	var w := _w
	var step := String(ROUTE[i][0])
	print("%02d %s" % [i + 1, step])
	if step == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		return
	var tries_before := (w.practice.try_state["tries"] as Dictionary).size()
	var last: Variant = null
	for c in ROUTE[i][1]:
		last = w.callv(String(c[0]), c[1])
	var p := w.practice
	var want: Array = EXPECT[step]
	var shown := shown_pct(p)
	_expect("Wits %d, stage %s, %d cells this encounter, the page shows %s" % [want[0], want[1], want[2], ("%d%%" % want[3]) if int(want[3]) >= 0 else "no rate"],
		p.left == int(want[0]) and p.stage == String(want[1]) and p.cells_now() == int(want[2]) and shown == int(want[3]))
	var lt := w.list_text()
	var rt := w.report_text()
	var res: Dictionary = (last as Dictionary).get("res", {}) if last is Dictionary else {}
	var lg := W.lang()
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
		"face1":
			_expect("greyed before anything is stolen, no rate", lt.contains(T.text(T.X_NONE, lg)) and not _key_on(w.chaos_keys, "chaos"))
		"steal13", "steal11":
			_expect("while picking: an estimate, the key waits for the tidy", lt.contains(O.line(p.odds_now(), p.rules(), lg)) and bool(p.odds_now()["estimate"]) and not _key_on(w.chaos_keys, "chaos"))
		"take13", "two_singles", "take11", "heavier", "drop11", "steal13b":
			_expect("after tidying: the real rate, the key on", lt.contains(O.line(p.odds_now(), p.rules(), lg)) and not bool(p.odds_now()["estimate"]) and _key_on(w.chaos_keys, "chaos"))
			if step == "drop11":
				_expect("dropping keeps the 3 cells, only the load goes down (62)", p.weight() == 62 and rt.contains(W.tx("dropped").strip_edges()))
			if step == "steal13b":
				_expect("light, one cell, a probe: 85% (the cap)", rt.contains(W.tx("cells_now") % 1) and int(p.odds_now()["bonus"]) == 10)
		"zero":
			_expect("no Wits left: still allowed", _key_on(w.chaos_keys, "chaos"))
		"block_on":
			_expect("a blocked fight: the caller's reason, the key off", lt.contains(T.text(T.X_BLOCK, lg) % W.tx("block_reason")) and not _key_on(w.chaos_keys, "chaos"))
		"chaos_blocked":
			_expect("refused, not rolled", w.message == W.tx("m_no") % (T.text(T.X_BLOCK, lg) % W.tx("block_reason")) and tries_before == 0 and (p.try_state["tries"] as Dictionary).is_empty())
		"chaos1":
			_expect("got away at 60%: stays, keeps both items, no Wits spent", bool(res.get("ok", false)) and int(res["pct"]) == 60 and p.bag.size() == 2 and rt.contains(T.text(T.GO_STAY, lg)))
		"same", "same2":
			_expect("the same request: the first result, nothing new", w.message == W.tx("m_replay") and (p.try_state["tries"] as Dictionary).size() == tries_before)
		"again":
			_expect("a new encounter: nothing stolen yet; the old items still weigh (42)", lt.contains(T.text(T.X_NONE, lg)) and p.weight() == 42 and p.enc_no == 2)
		"chaos2":
			_expect("not away at 50%: the fight starts, no second try", not bool(res.get("ok", true)) and int(res["pct"]) == 50 and not w.chaos_keys.has("chaos") and w.enc_keys.has("lose"))
		"lose":
			_expect("the ransom scale opens at 100", lt.contains(W.tx("g_ransom")) and rt.contains(M.text("price", lg) % 100))
		"put40":
			_expect("a 40 item alone: 60 to pay, more than the 30 gold", lt.contains(M.text("pay", lg) % 60) and not bool(p.plan_now()["ok"]))
		"neg_on":
			_expect("Negotiation: the 40 item counts 60, 40 to pay", rt.contains(M.text("neg", lg) % [W.key_name("t40"), 20]) and int(p.plan_now()["coins"]) == 40)
		"haggle_card":
			_expect("Haggle shows what it saves", lt.contains(M.text("save", lg) % 40) and _key_on(w.ransom_keys, "haggle"))
		"haggle_on":
			_expect("haggling: nothing to pay; the key now cancels", int(p.plan_now()["coins"]) == 0 and int(p.plan_now()["use"]) == 1 and (w.ransom_keys["haggle"] as Button).text == W.tx("k_haggle_off"))
		"deal":
			_expect("deal: no gold, one Wits", int(res.get("coins", -1)) == 0 and int(res.get("use", -1)) == 1 and p.coins == 30)
		"load":
			_expect("back before anything: no try, no steal", (p.try_state["tries"] as Dictionary).is_empty() and p.taken.is_empty() and p.enc_no == 1)
		"probe2":
			_expect("the probe is paid once; the probe keys are off", p.probe == 2 and not _key_on(w.card_keys, "probe3"))
		"probe_again":
			_expect("no second probe", w.message == W.tx("m_no") % W.tx("x_paid") and p.probe == 2)
		"miss":
			_expect("caught stealing: no try", lt.contains(T.text(T.X_FORCED, lg)) and not _key_on(w.chaos_keys, "chaos"))
		"lose2":
			_expect("the fight ended: the probe is cleared", p.probe == 0)
		"put70":
			_expect("a 70 item with Negotiation counts 105: nothing to pay, the 5 over is not paid back", int(p.plan_now()["credit"]) == 105 and int(p.plan_now()["coins"]) == 0 and rt.contains(M.text("waste", lg) % 5))
		"haggle_card2":
			_expect("Haggle: already covered, the key off", lt.contains(M.text(M.H_COVERED, lg)) and not _key_on(w.ransom_keys, "haggle"))
		"deal2":
			_expect("deal with the item alone: no gold, no Wits", int(res.get("coins", -1)) == 0 and int(res.get("use", -1)) == 0 and p.coins == 30 and p.left == 1)
	_expect("the history lists every change", not w.hist_lines().is_empty() or step == "start")
#endregion
