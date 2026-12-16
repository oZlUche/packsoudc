## P07-L2-14 keep one for later and the rest top-up (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_action_ledger.gd                  <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_action_ledger.gd -- --replay [--lang=zh|en]
##                                                                                <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_action_ledger.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_action_ledger.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_action_ledger.gd -- --a2
##                                                                                <- A2's route table and the seven cards (markdown) on stdout
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## The ledger is pure: every row below is a state change on a sample (run R1, map m1, enemies by key), with the L2-13
## outcomes given as fixed records (hit / miss, stay / battle, deal / no deal); nothing rolls.
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")
const W := preload("res://ui/game/p07_action_ledger_window.gd")

const SEED := 20261219
const ACT_TEXT := {"ambush": "偷袭", "steal": "偷取", "slip": "溜走", "free": "免费逃跑", "flee": "逃跑", "chaos": "趁乱脱身",
	"fight": "开战", "feint": "假退迎战", "haggle": "讨价"}
const STAGE_TEXT := {"none": "未接敌", "arrive": "初到", "pick": "选物中", "tidy": "整理中", "back": "回原页",
	"forced": "强制迎战", "done": "已结束", "ransom": "落败求饶"}
const OUT_TEXT := {"battle": "开战", "stay": "留在原点", "pick": "偷到，选物", "forced": "失手，强制迎战", "deal": "成交",
	"refused": "拒绝"}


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


## A request on the current page under [param req]
static func ask(s: Dictionary, req: String, act: String, input: String = "", more: Dictionary = {}) -> Dictionary:
	var q := {"req": req, "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": act, "input": input,
		"hand": L.next_hand(s)}
	for k in more:
		q[k] = more[k]
	return L.request(s, q)


static func lr(s: Dictionary) -> String:
	return "%d/%d" % [int(s["left"]), int(s["cap"])]


static func why_text(why: String) -> String:
	return "—" if why == L.X_OK else L.text(why)


## One route step: [param step] is a whole operation result ({ok, why, state, res}); its state is adopted as given
static func add(r: Dictionary, what: String, step: Dictionary, note: String = "") -> void:
	r["n"] = int(r["n"]) + 1
	var before := lr(r["s"])
	r["s"] = step["state"]
	var s: Dictionary = r["s"]
	var res: Dictionary = step["res"]
	var got := String(res.get("outcome", ""))
	var shown := String(OUT_TEXT.get(got, "")) if got != "" else ("完成" if bool(step["ok"]) else "")
	if not bool(step["ok"]):
		shown = "未执行：" + why_text(String(step["why"]))
	if bool(res.get("replay", false)):
		shown = "同一请求，回原结果（%s）" % String(OUT_TEXT.get(got, got))
	var e := L.enc(s)
	(r["rows"] as Array).append("|%d|%s|%s|%s → %s|%d|%s|%d|%s|" % [int(r["n"]), what, shown, before, lr(s), int(e["no"]),
		String(STAGE_TEXT.get(String(e["stage"]), String(e["stage"]))), int(s["ver"]), note])


static func table() -> String:
	var out: Array[String] = ["# P07-L2-14 留一手与休息补次 · A1 表", ""]
	out.append("## 卡内核对路线（安德烈乌斯，新趟 3/3；敌人键 = 存档槽:远征:地图:敌人实例）")
	out.append("|步|操作|结果|随机应变|遭遇号|阶段|阶段版本|说明|")
	out.append("|---:|---|---|---|---:|---|---:|---|")
	var r := {"s": L.fresh("R1"), "rows": [], "n": 0}
	add(r, "进入 E（敌人 s1:R1:m1:e1）", L.enter(r["s"], "s1:R1:m1:e1"))
	add(r, "偷袭（确认 a1）", ask(r["s"], "a1", L.A_AMBUSH), "付 1，开战")
	add(r, "同一确认 a1 再到", ask(r["s"], "a1", L.A_AMBUSH), "不再扣、不再开一场")
	add(r, "打赢", L.battle_over(r["s"], true), "这个敌人的记录清掉")
	add(r, "进入下一个 E（敌人 e2）", L.enter(r["s"], "s1:R1:m1:e2"))
	add(r, "偷取第 1 手（固定记录：偷到银块，1 格）", ask(r["s"], "b1", L.A_STEAL, L.IN_HIT, {"item": "silver_nugget", "cells": 1}), "付 1")
	add(r, "选物中再发偷取", ask(r["s"], "b1x", L.A_STEAL, L.IN_HIT), "同一手不能并付")
	add(r, "拿走", L.took(r["s"]))
	add(r, "整理完回原页", L.tidied(r["s"]), "下一手才可开始")
	add(r, "溜走（确认 b2）", ask(r["s"], "b2", L.A_SLIP), "付 1，留在 E")
	add(r, "存档再读回", {"ok": true, "why": "", "state": L.read_back(r["s"]), "res": {}}, "不开新遭遇，页面仍关着")
	add(r, "再次挑战", L.rechallenge(r["s"]), "新遭遇；本次未偷")
	add(r, "免费逃跑（确认 b3）", ask(r["s"], "b3", L.A_FREE), "0 次也能走")
	add(r, "休息（结算 rest:R1:m1:n7）", L.rest(r["s"], "rest:R1:m1:n7"), "补 1")
	add(r, "同一休息再回调", L.rest(r["s"], "rest:R1:m1:n7"), "仍为 1")
	add(r, "取消休息（结算 n8）", L.rest(r["s"], "rest:R1:m1:n8", true))
	out.append_array(r["rows"])
	out.append("")

	out.append("## 不付的情况（每行从同一页起：初到，3/3）")
	out.append("|情况|结果|随机应变|状态|")
	out.append("|---|---|---|---|")
	var s0: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	var cases: Array = [
		["空池（请求时才知道）", ask(s0, "q1", L.A_STEAL, L.IN_HIT, {"empty": true})],
		["过期确认（旧阶段版本）", L.request(s0, {"req": "q2", "enc": 1, "ver": int(s0["ver"]) - 1, "act": L.A_AMBUSH})],
		["别的遭遇号", L.request(s0, {"req": "q3", "enc": 7, "ver": int(s0["ver"]), "act": L.A_AMBUSH})],
		["偷取绑错手序", L.request(s0, {"req": "q4", "enc": 1, "ver": int(s0["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})],
		["撤回已选的偷取", L.withdraw(L.select(s0, L.A_STEAL)["state"])],
		["写入失败", L.attempt(s0, ask(s0, "q5", L.A_AMBUSH), false)],
		["取消休息", L.rest(s0, "r", true)],
	]
	for c in cases:
		var step: Dictionary = c[1]
		var st: Dictionary = step["state"]
		var changed := "不变" if st == s0 else ("只记下已知无货、页面版本 +1" if bool(L.enemy(st).get("known_empty", false)) else "选择已撤回")
		out.append("|%s|%s|%s → %s|%s|" % [c[0], "完成（未付）" if bool(step["ok"]) else why_text(String(step["why"])), lr(s0), lr(st), changed])
	out.append("")

	out.append("## 两类记录（同一敌人 k：偷到 2 格、趁乱脱身留点、走开再回）")
	out.append("|时点|遭遇号|本次已偷|本次格数|逃跑尝试|敌人手数|敌人已失物|下一手|")
	out.append("|---|---:|---:|---:|---|---:|---|---:|")
	var k: Dictionary = L.enter(L.fresh("R1"), "k")["state"]
	k = ask(k, "h1", L.A_STEAL, L.IN_HIT, {"item": "oil_lamp", "cells": 2})["state"]
	k = L.tidied(L.took(k)["state"])["state"]
	out.append(_rec("偷到回原页", k))
	k = ask(k, "c1", L.A_CHAOS, L.IN_STAY)["state"]
	out.append(_rec("趁乱脱身成功", k))
	k = L.read_back(k)
	out.append(_rec("读回", k))
	k = L.walk_off(k)["state"]
	k = L.enter(k, "k")["state"]
	out.append(_rec("走开再回", k))
	var old := L.request(k, {"req": "h1", "enc": int(L.enc(k)["no"]), "ver": int(k["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})
	out.append("")
	out.append("上一遭遇的请求 h1 再到：%s，状态%s。" % [why_text(String(old["why"])), "不变" if old["state"] == k else "有变"])
	out.append("")

	out.append("## 其他角色与落败")
	out.append("|情况|结果|随机应变|")
	out.append("|---|---|---|")
	var m: Dictionary = L.enter(L.fresh("R1", "marcus"), "e")["state"]
	for c in [["马库斯逃跑（固定记录：成功）", ask(m, "f", L.A_FLEE, L.IN_STAY)], ["马库斯逃跑（固定记录：失败）", ask(m, "g", L.A_FLEE, L.IN_BATTLE)],
			["马库斯偷取", ask(m, "h", L.A_STEAL, L.IN_HIT)]]:
		var step: Dictionary = c[1]
		out.append("|%s|%s|%s → %s|" % [c[0], OUT_TEXT.get(String(step["res"]["outcome"]), "") if bool(step["ok"]) else why_text(String(step["why"])), lr(m), lr(step["state"])])
	var lost: Dictionary = L.battle_over(ask(L.enter(L.fresh("R1"), "e")["state"], "f", L.A_FIGHT)["state"], false)["state"]
	for c in [["落败后讨价未成交", ask(lost, "h1", L.A_HAGGLE, L.IN_NO_DEAL)], ["落败后讨价成交", ask(lost, "h2", L.A_HAGGLE, L.IN_DEAL)]]:
		var step: Dictionary = c[1]
		out.append("|%s|%s|%s → %s|" % [c[0], OUT_TEXT.get(String(step["res"]["outcome"]), "") if bool(step["ok"]) else why_text(String(step["why"])), lr(lost), lr(step["state"])])
	return "\n".join(out)


static func _rec(at: String, s: Dictionary) -> String:
	var e := L.enc(s)
	var foe := L.enemy(s)
	return "|%s|%d|%d|%d|%s|%d|%s|%d|" % [at, int(e["no"]), int(e["stolen"]), int(e["cells"]),
		"、".join((e["tried"] as Array).map(func(a): return ACT_TEXT.get(String(a), String(a)))) if not (e["tried"] as Array).is_empty() else "—",
		int(foe.get("hands", 0)), "、".join(foe.get("taken", [])), L.next_hand(s)]


#region A2 route
## The route: [step, [[window method, args], ...]]. The same calls drive the practice for the --a2 table (by WIN2PRAC)
const ROUTE: Array = [
	["start", []],
	["up_first", [["level_up", []]]],
	["skip", [["skip_now", []]]],
	["face", [["face", ["E1"]]]],
	["pick_ambush", [["choose", ["ambush"]]]],
	["withdraw", [["withdraw", []]]],
	["steal1", [["choose", ["steal"]], ["confirm", []]]],
	["same", [["resend_same", []]]],
	["take", [["take_now", []]]],
	["tidy", [["tidy_now", []]]],
	["old", [["resend_old", []]]],
	["slip", [["choose", ["slip"]], ["confirm", []]]],
	["save", [["save_now", []]]],
	["again", [["again_now", []]]],
	["free", [["choose", ["free"]], ["confirm", []]]],
	["load", [["load_now", []]]],
	["up_keep", [["level_up", []]]],
	["keep1", [["pick", ["keep"]]]],
	["keep_same", [["pick_again", []]]],
	["keep2", [["level_up", []], ["pick", ["keep"]]]],
	["keep3", [["level_up", []], ["pick", ["keep"]]]],
	["rest", [["rest_now", []]]],
	["rest_again", [["rest_again", []]]],
	["rest_cancel", [["rest_cancel", []]]],
	["off", [["off_now", []]]],
	["face2", [["face", ["E1"]]]],
	["choose2", [["choose", ["steal"]]]],
	["fail_on", [["toggle_fail", []]]],
	["fail_write", [["confirm", []]]],
	["steal2", [["confirm", []]]],
	["take2", [["take_now", []], ["tidy_now", []]]],
	["drop", [["drop_now", []]]],
	["steal3", [["choose", ["steal"]], ["confirm", []]]],
	["feint", [["choose", ["feint"]], ["confirm", []]]],
	["lost", [["lost_now", []]]],
	["no_deal", [["haggle_now", [false]]]],
	["deal", [["haggle_now", [true]]]],
	["settle", [["settle_now", []]]],
	["map", [["map_now", []]]],
	["faith", [["faith_now", []]]],
	["up_cards", [["level_up", []]]],
	["case", [["pick", ["case_mark"]]]],
	["new_run", [["new_run", []]]],
	["up_new", [["level_up", []]]],
	["old_save", [["old_save", []]]],
	["close_window", []],
]
const WIN2PRAC := {"choose": "select", "confirm": "confirm", "withdraw": "withdraw", "face": "enter", "again_now": "rechallenge",
	"off_now": "walk_off", "take_now": "take", "tidy_now": "tidy", "drop_now": "drop", "won_now": "won", "lost_now": "lost",
	"haggle_now": "haggle", "settle_now": "ransom_done", "resend_same": "resend_same", "resend_old": "resend_old",
	"toggle_fail": "toggle_fail", "rest_now": "rest", "rest_again": "rest_again", "rest_cancel": "rest_cancel",
	"level_up": "level_up", "pick": "pick", "pick_again": "pick_again", "skip_now": "skip", "map_now": "switch_map",
	"faith_now": "switch_faith", "save_now": "save", "load_now": "load_saved", "new_run": "new_run", "old_save": "old_save"}
## After each step: [left, cap, stage]
const EXPECT := {
	"start": [3, 3, "none"], "up_first": [3, 3, "none"], "skip": [3, 3, "none"], "face": [3, 3, "arrive"],
	"pick_ambush": [3, 3, "arrive"], "withdraw": [3, 3, "arrive"], "steal1": [2, 3, "pick"], "same": [2, 3, "pick"],
	"take": [2, 3, "tidy"], "tidy": [2, 3, "back"], "old": [2, 3, "back"], "slip": [1, 3, "done"], "save": [1, 3, "done"],
	"again": [1, 3, "arrive"], "free": [1, 3, "done"], "load": [1, 3, "done"], "up_keep": [1, 3, "done"],
	"keep1": [2, 4, "done"], "keep_same": [2, 4, "done"], "keep2": [3, 5, "done"], "keep3": [4, 6, "done"],
	"rest": [5, 6, "done"], "rest_again": [5, 6, "done"], "rest_cancel": [5, 6, "done"], "off": [5, 6, "none"],
	"face2": [5, 6, "arrive"], "choose2": [5, 6, "arrive"], "fail_on": [5, 6, "arrive"], "fail_write": [5, 6, "arrive"],
	"steal2": [4, 6, "pick"], "take2": [4, 6, "back"], "drop": [4, 6, "back"], "steal3": [3, 6, "forced"],
	"feint": [3, 6, "done"], "lost": [3, 6, "ransom"], "no_deal": [3, 6, "ransom"], "deal": [2, 6, "done"],
	"settle": [2, 6, "none"], "map": [2, 6, "none"], "faith": [2, 6, "none"], "up_cards": [2, 6, "none"],
	"case": [2, 6, "none"], "new_run": [3, 3, "none"], "up_new": [3, 3, "none"], "old_save": [1, 3, "none"],
}
const STEP_TEXT := {
	"start": "新趟", "up_first": "首次普通升级（还没付过次数）", "skip": "跳过", "face": "面对 E1", "pick_ambush": "选偷袭，出确认栏",
	"withdraw": "撤回", "steal1": "偷取第 1 手（记录：偷到）", "same": "同一确认再发", "take": "拿走", "tidy": "整理完回原页",
	"old": "旧页确认", "slip": "溜走", "save": "存档", "again": "再次挑战", "free": "免费逃跑", "load": "读档",
	"up_keep": "普通升级", "keep1": "选留一手", "keep_same": "同一选择再发", "keep2": "升级，再选留一手", "keep3": "升级，再选留一手",
	"rest": "休息", "rest_again": "同一休息再回调", "rest_cancel": "取消休息", "off": "走开", "face2": "回到 E1",
	"choose2": "选偷取", "fail_on": "设下次写入失败", "fail_write": "确认（写入失败）", "steal2": "再确认（第 2 手，记录：偷到）",
	"take2": "拿走、整理完", "drop": "丢掉刚拿的", "steal3": "偷取第 3 手（记录：失手）", "feint": "假退迎战", "lost": "落败",
	"no_deal": "讨价未成交", "deal": "讨价成交", "settle": "求饶了结", "map": "换图", "faith": "改信", "up_cards": "普通升级",
	"case": "选踩点", "new_run": "新一趟", "up_new": "新一趟的首次升级", "old_save": "读入旧档（剩 1 次）", "close_window": "关窗",
}


static func run_prac(p: P07ActionLedgerPractice, calls: Array) -> Variant:
	var res: Variant = null
	for c in calls:
		var m := String(WIN2PRAC[String(c[0])])
		var args: Array = c[1]
		if m == "old_save":
			args = [1]
		res = p.callv(m, args)
	return res


static func _a2_result(r: Dictionary) -> String:
	var o := String(r.get("outcome", ""))
	if o != "":
		return String(OUT_TEXT.get(o, "完成"))
	if not r.has("offer"):
		return "完成"
	match String(r.get("state", "")):
		C.UP_SKIPPED:
			return "跳过（下次升级照样可选）"
		C.UP_PICKED:
			var b: Dictionary = r["before"]
			var a: Dictionary = r["after"]
			return "选了%s（%d/%d → %d/%d）" % [C.name_of(String(r["pick"])) if C.CARDS.has(String(r["pick"])) else String(r["pick"]),
				int(b["left"]), int(b["cap"]), int(a["left"]), int(a["cap"])]
	return "开出：" + "、".join((r["offer"] as Array).map(func(c): return C.name_of(String(c))))


static func table_a2() -> String:
	var out: Array[String] = ["# P07-L2-14 留一手与休息补次 · A2 表", ""]
	out.append("## 演练路线（安德烈乌斯，远征 R1，地图 m1；E1 三手的固定记录为偷到、偷到、失手）")
	out.append("|步|操作|结果|随机应变|遭遇号|阶段|角色牌份数|")
	out.append("|---:|---|---|---|---:|---|---|")
	var p := P.open()
	var n := 0
	for row in ROUTE:
		var step := String(row[0])
		if step in ["start", "close_window"]:
			continue
		n += 1
		run_prac(p, row[1])
		var res := p.last
		var shown := ""
		if step == "save":
			shown = "已存"
		elif step == "fail_on":
			shown = "下次写入会失败"
		elif bool(res.get("res", {}).get("replay", false)):
			shown = "同一请求，回原结果"
		elif not bool(res.get("ok", false)):
			shown = "未执行：" + why_text(String(res.get("why", "")))
		else:
			shown = _a2_result(res["res"])
		var e := L.enc(p.s)
		var counts: Array[String] = []
		for card in C.CARDS:
			if C.copies(p.s, card) > 0:
				counts.append("%s %d" % [C.name_of(card), C.copies(p.s, card)])
		out.append("|%d|%s|%s|%s|%d|%s|%s|" % [n, STEP_TEXT.get(step, step), shown, lr(p.s), int(e["no"]),
			String(STAGE_TEXT.get(String(e["stage"]), "")), "、".join(counts) if not counts.is_empty() else "—"])
	out.append("")
	out.append("## 七张角色牌（预览取 0 份时与已有 2 份时；识破按洞察 0 与 4 层）")
	out.append("|牌|出现条件|0 份 → 1 份|2 份 → 3 份|上限|")
	out.append("|---|---|---|---|---|")
	var two := L.fresh("R9")
	two["first_spend_up"] = 0
	two["keep"] = 2
	two["cap"] = 5
	two["left"] = 2
	two["cards"] = {C.C_LIGHT: 2, C.C_SCURRY: 2, C.C_MOMENTUM: 2, C.C_SEE: 2, C.C_SEIZE: 2, C.C_CASE: 2}
	var zero := L.fresh("R9")
	zero["first_spend_up"] = 0
	var when := {C.C_KEEP: "本趟首次实付之后新开的普通升级", C.C_LIGHT: "预计开场未满 8 层", C.C_SCURRY: "未满 3 份", C.C_MOMENTUM: "总是",
		C.C_SEE: "总是", C.C_SEIZE: "总是", C.C_CASE: "未满 3 份"}
	var cap := {C.C_KEEP: "无", C.C_LIGHT: "开场 8 层", C.C_SCURRY: "3 份", C.C_MOMENTUM: "无", C.C_SEE: "无", C.C_SEIZE: "无", C.C_CASE: "3 份，最高 95%"}
	for card in C.CARDS:
		var a := C.preview_text(zero, card, "zh", {"insight": 0})
		var b := C.preview_text(two, card, "zh", {"insight": 4 if card == C.C_SEE else 0})
		out.append("|%s|%s|%s|%s|%s|" % [C.name_of(card), when[card], a, b, cap[card]])
	out.append("")
	out.append("## 隐藏与交接")
	var full := L.fresh("R9")
	full["cards"] = {C.C_LIGHT: 7, C.C_SCURRY: 3, C.C_CASE: 3}
	var offer: Array = C.open_up(full, "u", {})["res"]["offer"]
	out.append("- 轻步 7 份（开场 8 层）、游走 3 份、踩点 3 份、未付过次数时，升级只开出：%s" % "、".join(offer.map(func(c): return C.name_of(String(c)))))
	out.append("- 开场已有 8 层（其他来源）时轻步：%s" % ("隐藏" if C.why_hidden(L.fresh("R9"), C.C_LIGHT, 0, {"base": 8}) != C.X_OK else "出现"))
	out.append("- 两份借势回 %d 耐力；两份识破在洞察 0 / 4 层抵 %d / %d" % [2 * C.MOMENTUM_STAMINA, C.see_block(2, 0), C.see_block(2, 4)])
	out.append("- 旧档剩 1 次：%s；新趟：3/3，角色牌清零" % lr(C.from_old("R0", 1)))
	out.append("- 给 L2-15：`P07ActionLedgerCards.case_count(状态)`；给 L1-16 / 18：`P07ActionLedgerCards.snapshot(状态)`（余量、上限、各牌份数、每次升级的编号、状态、所选与前后值）")
	return "\n".join(out)
#endregion


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07ActionLedgerWindow = null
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
	_w = P07ActionLedgerWindow.open(_host)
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
		var path := "%s/p07_l214_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(ROUTE[_i][0])]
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
	for c in ROUTE[i][1]:
		w.callv(String(c[0]), c[1])
	var s := w.practice.s
	var want: Array = EXPECT[step]
	_expect("Wits %d/%d, stage %s" % [want[0], want[1], want[2]], int(s["left"]) == int(want[0]) and int(s["cap"]) == int(want[1]) and L.stage(s) == String(want[2]))
	var lt := w.list_text()
	var rt := w.report_text()
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
		"up_first", "up_new":
			_expect("six character cards and the normal cards, no keep one back", _key_on(w.up_keys, C.C_LIGHT) and not w.up_keys.has(C.C_KEEP) and _key_on(w.up_keys, "card_hp_flat"))
		"pick_ambush":
			_expect("the confirm panel: 1 Wit (3 → 2), nothing paid yet", lt.contains(W.tx("cf_cost") % [W.tx("cost") % 1, 3, 2]) and _key_on(w.confirm_keys, "yes"))
		"withdraw":
			_expect("withdrawn: nothing paid, no panel", w.confirm_keys.is_empty())
		"same", "keep_same":
			_expect("the same request: the same result", w.message.begins_with(W.tx("m_replay").split("%")[0]))
		"old":
			_expect("an older page: refused", w.message == W.tx("m_no") % L.text(L.X_STALE, W.lang()))
		"tidy":
			_expect("back on the page: steal again, slip away for 1; free escape and ambush greyed", _key_on(w.act_keys, L.A_STEAL) and _key_on(w.act_keys, L.A_SLIP) and not _key_on(w.act_keys, L.A_FREE) and not _key_on(w.act_keys, L.A_AMBUSH))
		"again":
			_expect("a new encounter: nothing stolen this time, the free escape is back", int(L.enc(s)["no"]) == 2 and _key_on(w.act_keys, L.A_FREE) and not _key_on(w.act_keys, L.A_SLIP))
		"load":
			_expect("read back: the encounter of the save, page still closed", int(L.enc(s)["no"]) == 1 and w.act_keys.has(L.A_FREE) and not _key_on(w.act_keys, L.A_FREE))
		"up_keep":
			_expect("after the first spend: keep one back, preview 1/3 → 2/4", _key_on(w.up_keys, C.C_KEEP) and lt.contains(C.preview_text(s, C.C_KEEP, W.lang())) and lt.contains("1/3"))
		"keep1", "keep2", "keep3":
			_expect("the upgrade record shows before and after", rt.contains(W.tx("up_change") % [int(s["left"]) - 1, int(s["cap"]) - 1, int(s["left"]), int(s["cap"])]))
		"rest_again":
			_expect("the same rest: nothing more", w.message == W.tx("m_no") % L.text(L.X_REST_SEEN, W.lang()))
		"rest_cancel":
			_expect("a cancelled rest: nothing", w.message == W.tx("m_no") % L.text(L.X_CANCELLED, W.lang()))
		"face2":
			_expect("back at E1: a new encounter, the enemy's next hand is its second", L.next_hand(s) == 2 and rt.contains(W.tx("rec_enc") % [0, 0, 0, 2]))
		"fail_write":
			_expect("the write failed: nothing paid, the choice still waits", w.message == W.tx("m_no") % L.text(L.X_WRITE, W.lang()) and String(L.enc(s)["sel"]) == L.A_STEAL)
		"drop":
			_expect("dropped: nothing back, slip away still costs 1, the free escape does not return", _key_on(w.act_keys, L.A_SLIP) and not _key_on(w.act_keys, L.A_FREE))
		"steal3":
			_expect("caught: only fight and the feint", _key_on(w.act_keys, L.A_FIGHT) and _key_on(w.act_keys, L.A_FEINT) and not _key_on(w.act_keys, L.A_STEAL) and not _key_on(w.act_keys, L.A_SLIP))
		"no_deal":
			_expect("no deal: nothing paid", w.message == W.tx("m_no") % L.text(L.X_NO_DEAL, W.lang()))
		"map", "faith":
			_expect("a map or faith change: copies unchanged", C.copies(s, C.C_KEEP) == 3)
		"up_cards":
			_expect("keep one back and case the mark offered", _key_on(w.up_keys, C.C_KEEP) and _key_on(w.up_keys, C.C_CASE))
		"case":
			_expect("case the mark: 1 copy", C.case_count(s) == 1)
		"new_run":
			_expect("a new run: 3/3, no copies", C.copies(s, C.C_KEEP) == 0 and C.case_count(s) == 0)
		"old_save":
			_expect("an old save with 1 left: 1/3, not topped up", rt.contains(W.tx("h_old_save") % 1))
	var hist := w.hist_lines()
	_expect("the history lists every change", not hist.is_empty() or step in ["start"])
#endregion
