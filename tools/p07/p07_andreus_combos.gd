## P07-L2-17 Andreus' ten character cards and their combos (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_andreus_combos.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_andreus_combos.gd -- --a2
##                                                                             <- A2's tables: three trips, maps, IDs, L1-18
##     godot --headless --path . --script res://tools/p07/p07_andreus_combos.gd -- --replay [--lang=zh|en]
##                                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_combos.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                             <- same replay, one screenshot per step
##     godot --path . --script res://tools/p07/p07_andreus_combos.gd          <- the practice window by hand
## A1 rows are pure calls: the card table, a five-slot pick, the ambush cut and first strikes, Vanish after Eye for
## Loot, and the pre-battle page through L2-13.
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const TR := preload("res://core/run/faith/p07_andreus_combos_trip.gd")
const PR := preload("res://core/run/faith/p07_andreus_combos_practice.gd")
const W := preload("res://ui/game/p07_andreus_combos_window.gd")

const SEED := 20261217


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


static func secs(tenths: int) -> String:
	return "%d.%d 秒" % [floori(tenths / 10.0), tenths % 10]


static func table() -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-17 十张专属牌 · A1 表")
	out.append("")
	out.append("## 十张牌")
	out.append("|编号|牌|种类|路线|要的系统|时机|必须输入|实际后果|结算方|未接项|与旧版|")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var kinds := {C.PASSIVE: "被动", C.SPECIAL: "事件"}
	var routes := {C.R_DODGE: "闪避核心", C.R_THEFT: "偷取核心", C.R_SCOUT: "侦察核心", C.R_FLEX: "侦察或闪避", C.R_ANY: "通用"}
	var wired := {C.W_HERE: "本卡", C.W_UPSTREAM: "上游", C.W_EVENTS: "战斗事件（A2）", C.W_PAY: "支付待接"}
	for id in C.card_ids():
		var up := C.upstream_of(id)
		out.append("|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|" % [id, C.name_of(id), kinds[C.kind_of(id)], routes[C.route_of(id)],
			"、".join(PackedStringArray(C.systems_of(id))) if not C.systems_of(id).is_empty() else "—", C.text("when_" + id),
			C.text("needs_" + id), C.text("does_" + id), String(wired[C.wired_by(id)]) + ("（%s）" % up if up != "" else ""),
			C.text("gap_" + id), C.old_note(id)])
	out.append("")
	out.append("## 五个正常位（明确无信；样例：暗记、通用、错过、探头、眼力；无闪避系统）")
	out.append("|步|操作|结果|已选专属|用过的位|")
	out.append("|---:|---|---|---|---|")
	var ctx := {"systems": [C.SYS_AMBUSH, C.SYS_STEAL, C.SYS_RANSOM, C.SYS_INSIGHT], "waiting": {"01S1": "现在没有偷袭次数"},
		"dead": {"01S2": "样本：本趟不会再有求饶"}}
	var s := C.fresh()
	var steps := [["第 3 级选暗记", "pick", 3, "01P4"], ["第 6 级选暗记", "pick", 6, "01P4"], ["第 6 级再选探头", "pick", 6, "01S3"],
		["第 12 级走过不选", "pass", 12, ""], ["第 18 级选通用", "generic", 18, "generic"], ["回到第 12 级选探头", "pick", 12, "01S3"],
		["第 24 级选躲藏（无闪避系统）", "pick", 24, "01P3"], ["第 24 级选讨个价（整趟无机会）", "pick", 24, "01S2"],
		["第 24 级选探头", "pick", 24, "01S3"], ["第 30 级选眼力", "pick", 30, "01P5"]]
	for i in steps.size():
		var st: Array = steps[i]
		var r: Dictionary
		match String(st[1]):
			"pick":
				r = C.pick(s, int(st[2]), String(st[3]), ctx)
			"generic":
				r = C.pick_generic(s, int(st[2]), String(st[3]))
			_:
				r = C.pass_slot(s, int(st[2]))
		s = r["state"]
		out.append("|%d|%s|%s|%s|%s|" % [i + 1, st[0], "成" if bool(r["ok"]) else "拒：" + String(r.get("text_zh", C.text(String(r["why"])))),
			"、".join(PackedStringArray(C.chosen(s).map(func(id): return C.name_of(String(id))))), "、".join(PackedStringArray(C.used_levels(s).map(func(lv): return str(lv))))])
	out.append("")
	out.append("第 6 级的选牌页（同样样例）：")
	out.append("|编号|牌|状态|说明|")
	out.append("|---|---|---|---|")
	var states := {C.S_OPEN: "可选", C.S_TAKEN: "已选", C.S_GREY: "标灰", C.S_HIDDEN: "隐藏", C.S_CLOSED: "本位不给"}
	for row in C.rows(C.fresh(), 6, ctx):
		out.append("|%s|%s|%s|%s|" % [row["id"], C.name_of(String(row["id"])), states[String(row["state"])], C.row_text(row)])
	out.append("")
	out.append("## 偷袭削血（敌人 200 生命；真实偷袭基础 %d%%，合计只取整一次）" % C.base_pct())
	out.append("|暗记|抢先一步|削血|剩余生命|")
	out.append("|---:|---|---:|---:|")
	for r in [[0, false], [1, false], [2, false], [0, true], [1, true], [2, true]]:
		var got := C.raid(200, int(r[0]), bool(r[1]))
		out.append("|%d|%s|%d%%|%d|" % [r[0], "是" if bool(r[1]) else "否", got["pct"], got["left"]])
	out.append("")
	out.append("## 首动（敌方原 1.2 秒，己方一件定时武器原 2.4 秒）")
	out.append("|对照|暗记|探头|洞察|敌方首动|己方首动（抢先一步）|剩余生命（普通偷袭 / 抢先）|")
	out.append("|---|---:|---:|---:|---|---|---|")
	for r in [["无暗记直达", 0, 0], ["持暗记经合格 A 直达", 1, 0], ["经 A 再探 3", 1, 3], ["两处暗记", 2, 0], ["仅探头 3", 0, 3],
		["两处暗记再探 2", 2, 2], ["两处暗记再探 3", 2, 3]]:
		var f := C.first_strikes(12, 24, int(r[1]), int(r[2]), true)
		out.append("|%s|%d|%d|%d|%s|%s|%d / %d|" % [r[0], r[1], r[2], f["insight"], secs(int(f["foe"])), secs(int(f["me"])),
			C.raid(200, int(r[1]), false)["left"], C.raid(200, int(r[1]), true)["left"]])
	out.append("")
	out.append("## 眼力连取后的趁乱脱身（上限 48，标准档位）")
	out.append("|拿下|累计格数|整理后负重|探头|脱身率|")
	out.append("|---|---:|---:|---|---:|")
	var std := EncumbranceRules.standard()
	var one := [{"key": "E1#13", "cells": 1, "weight": 1}]
	var two := one + [{"key": "E1#11", "cells": 3, "weight": 9}]
	for r in [["伤药", one, 41, 0], ["伤药、短剑", two, 50, 0], ["伤药、短剑", two, 50, 1], ["伤药、短剑", two, 50, 3],
		["伤药、短剑（整理后丢掉短剑）", two, 41, 3], ["伤药、短剑（加重到吃力）", two, 60, 3]]:
		var od := C.chaos_after(r[1], int(r[2]), 48, std, int(r[3]))
		out.append("|%s|%d|%d|%s|%d%%|" % [r[0], od["cells"], r[2], ("%d 点" % int(r[3])) if int(r[3]) > 0 else "无", od["pct"]])
	out.append("")
	out.append("## 战前页（L2-13 P07ActionChoice，候选开，持假退与趁乱脱身）")
	out.append("|时机|假退|偷袭|趁乱脱身|开战|偷取|")
	out.append("|---|---|---|---|---|---|")
	var cards := ["01S4", "01S5"]
	for r in [["初到", {}], ["偷到并整理回页", {"stolen": 1, "cells": 1, "weight": 41, "stage": AC.ST_BACK}],
		["偷取失手", {"stolen": 1, "cells": 1, "stage": AC.ST_FORCED}], ["已偷袭开战", {"stage": AC.ST_DONE}]]:
		var d: Dictionary = (r[1] as Dictionary).duplicate()
		d["cards"] = cards
		var p := C.page(d)
		out.append("|%s|%s|%s|%s|%s|%s|" % [r[0], _cell(p, AC.A_FEINT), _cell(p, AC.A_AMBUSH), _cell(p, AC.A_CHAOS), _cell(p, AC.A_FIGHT), _cell(p, AC.A_STEAL)])
	out.append("")
	out.append("## 谈判与讨个价（只列输入和预期；支付取 L2-16 经核版本）")
	out.append("- 报价 100、估价 40：只谈判抵 60 补 40；只讨个价补 20 用 1 次；两张都有、开讨价成交 0 金用 1 次")
	out.append("- 报价 100、估价 70：谈判抵 105，直接成交，不找零、不耗次；讨个价写「已抵足」不能开")
	out.append("- 代码：L2-16 `P07EscapeOddsRansom.plan` / `deal`（`6791eccb3`），本卡不另写公式")
	return "\n".join(out)


static func _cell(p: Dictionary, id: String) -> String:
	if not p.has(id):
		return "—"
	var row: Dictionary = p[id]
	if String(row["why"]) == "":
		return "可（%s）" % ("开战" if String(row["to"]) == AC.TO_BATTLE else ("掷，败则开战" if String(row["to"]) == AC.TO_ROLL else "掷，败则失手"))
	return "不可：" + AC.text(String(row["why"]))


#region A2 tables
const ROUTE_ZH := {
	"give_up": "放弃", "raid_win": "偷袭（抢先）赢", "marks_probe_raid_lose": "两处暗记、探 3、偷袭输、托盘求饶",
	"probe_then_detour": "先探 3 再绕 B、偷袭赢", "plain_fight": "直接开战赢", "vanish_ok": "偷一件、趁乱脱身成功",
	"vanish_fail": "偷一件、趁乱脱身失败、输、托盘求饶", "steal_feint": "偷一件后假退迎战赢",
	"escape_back": "逃跑留点、到 B、回 E 再偷、溜走", "feint_win": "假退迎战赢", "feint_lose_neg": "假退输、谈判抵足",
	"fight_lose_haggle": "开战输、谈判加讨个价", "zero_left": "0 次随机应变、开战输、补金",
}
const OUT_ZH := {"": "—", "stay": "留在原点", "won": "打赢", "paid": "求饶成交"}
const USE_ZH := {"none": "没牌", "held": "持牌未触发", "used": "实际使用"}


static func table_a2() -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-17 十张专属牌 · A2 表")
	out.append("")
	out.append("## 三趟（每趟按 6/12/18/24/30 级正常位依次选进来，至多五张）")
	out.append("|趟|专属牌|选在|普通牌|样本地图|开局负重|")
	out.append("|---:|---|---|---|---|---:|")
	for trip in TR.TRIP_IDS:
		var s := TR.fresh(trip, 1)
		var def: Dictionary = TR.TRIPS[trip]
		out.append("|%d|%s|%s|%s|%s|%d/%d|" % [trip, "、".join(PackedStringArray((s["cards"] as Array).map(func(id): return C.name_of(String(id))))),
			"、".join(PackedStringArray((s["slots"]["slots"] as Array).map(func(x): return str(x["level"])))), JSON.stringify(def["normal"]),
			SC.text(String(def["map"])), int(def["weight"]), TR.CAPACITY])
	out.append("")
	out.append("敌人 200 生命、敌方首动 1.2 秒、己方 2.4 秒；倒计时 %d、随机应变 %d；敌方来袭每 2 秒一次（第二次三段）、每次落地损失 %d、5 秒一次持续伤害 %d；己方每 1 秒一次共十次、第四次落空。胜负由操作者点（演练边界）。" % [TR.COUNTDOWN, TR.LEFT, TR.FOE_LOSS, TR.DOT_LOSS])
	for trip in TR.TRIP_IDS:
		out.append("")
		out.append("### 第 %d 趟" % trip)
		out.append("|路线|种子|步骤（拒绝的步标出原因）|结果|倒计时|随机应变|金币|开战余血|首动 敌/己|洞察|必闪|掉血|先手|求饶|")
		out.append("|---|---|---|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|")
		for name in PR.ROUTES[trip]:
			var rr := PR.run_route(trip, name)
			var p: P07AndreusCombosPractice = rr["practice"]
			var s := p.state
			var steps := PackedStringArray()
			for st in rr["steps"]:
				var label := String(st["label"])
				steps.append(label if bool(st["ok"]) else "%s（拒：%s）" % [label, PR.why_text(String(st["why"]), "zh")])
			var f: Dictionary = s["fight"]
			var deal := "—"
			if (s["ransom"] as Dictionary).has("deals") and (s["ransom"]["deals"] as Dictionary).has("d1"):
				var d: Dictionary = s["ransom"]["deals"]["d1"]
				deal = "托盘 %d · 谈判 +%d · 讨价 %d · 付 %d 金 · 用 %d 次 · 多抵 %d" % [int(d["items"]), int(d["neg_extra"]), int(d["haggle"]),
					int(d["coins"]), int(d["use"]), int(d["waste"])]
			out.append("|%s|%s|%s|%s|%d→%d|%d→%d|%d→%d|%s|%s|%s|%s|%s|%s|%s|" % [ROUTE_ZH.get(name, name), "%d%s" % [p.state["seed"], "" if p.lucky else "（偏差）"],
				" → ".join(steps), OUT_ZH.get(String(s["outcome"]), String(s["outcome"])), TR.COUNTDOWN, int(s["countdown"]),
				TR.LEFT if p.left0 < 0 else p.left0, int(s["left"]), int(TR.TRIPS[trip]["coins"]), int(s["coins"]),
				str(f["start_hp"]) if not f.is_empty() else "—",
				"%s / %s" % [secs(int(f["foe_first"])), secs(int(f["me_first"]))] if not f.is_empty() else "—",
				str(f["insight"]) if not f.is_empty() else "—", str(f["sure"]) if not f.is_empty() else "—",
				str(f["lost"]) if not f.is_empty() else "—", str(f["head"]) if not f.is_empty() else "—", deal])
	out.append("")
	out.append("## 地图对照（首次接敌前）")
	out.append("|地图|暗记|能否探头|实走|")
	out.append("|---|---:|---|---|")
	var walks := {"two_ways": ["A", "C", "B", "E"], "second_past": ["A", "E"], "dead_end": ["A", "E"], "no_way": ["A", "E"], "bad_entry": ["X", 3, "E"]}
	for id in SC.MAP_ORDER:
		var r := SC.reach(SC.map_of(id))
		var w := SC.run(id, {"mark": true, "probe": true}, walks[id])
		var walked: Dictionary = w["state"]
		out.append("|%s|%d|%s|%s → 暗记 %d · 探头 %d%s|" % [SC.text(id), int(r["marks"]), "能" if bool(r["probe"]) else "不能",
			"→".join(PackedStringArray((walks[id] as Array).map(func(x): return str(x)))), (walked["marks"] as Array).size(), int(walked["probe"]),
			"" if bool(w["ok"]) else "（%s 处拒：%s）" % [str(w["at"]), SC.text(String(w["why"]))]])
	out.append("")
	out.append("A—E—B（第二邻点须先过敌人）：")
	out.append("|步|结果|暗记|步数|探头|洞察|")
	out.append("|---|---|---:|---:|---:|---:|")
	for r in SC.back_and_forth():
		out.append("|%s|%s|%d|%d|%d|%d|" % [r["step"], "成" if bool(r["ok"]) else "拒：" + SC.text(String(r["why"])), r["marks"], r["steps"], r["probe"], r["insight"]])
	out.append("")
	out.append("设计表（双入口图，200 生命，敌方首动 1.2 秒，己方 2.4 秒，普通偷袭）：")
	out.append("|对照|比直达多耗|洞察|敌方余血|敌方首动|己方首动|")
	out.append("|---|---:|---:|---:|---|---|")
	for r in SC.table():
		out.append("|%s|%d|%d|%d|%s|%s%s|" % [SC.text(String(r["id"])), r["extra"], r["insight"], r["left"], secs(int(r["foe"])), secs(int(r["me"])),
			"（同秒，沿用原执行顺序）" if bool(r["same"]) else ""])
	out.append("")
	out.append("## 闪避共同样例（常驻 20%、5 层，假退两次必闪）")
	out.append("|来袭|时刻|段数|取样|来源|层数|总率（判定前）|借势|")
	out.append("|---|---|---:|---:|---|---|---:|---:|")
	var ds := D.fresh({"hide": 20, "light": 4, "feint": true, "lean": 1, "stamina": 14, "stamina_max": 20, "rat": 3})
	out.append("|面板|开战|—|—|—|%d|%s|—|" % [int(ds["layers"]), D.panel(ds)["line"]])
	for ev in [["f1", 40, 3, 0], ["f2", 60, 1, 0], ["f3", 80, 1, 0], ["f4", 100, 1, 0], ["f5", 120, 1, 0]]:
		var pct := D.chance(ds)
		var r := D.foe(ds, {"id": ev[0], "t": ev[1], "kind": D.F_HIT, "segments": ev[2], "loss": 10, "roll": ev[3]})
		ds = r["state"]
		var rec: Dictionary = r["res"]
		out.append("|%s|%s|%d|%d|%s|%d→%d|%s|%d|" % [ev[0], secs(int(ev[1])), ev[2], ev[3], D.text(String(rec["src"])), rec["layers_before"],
			rec["layers_after"], "必闪" if String(rec["src"]) == D.SRC_SURE else "%d%%" % pct, rec["stamina"]])
	for k in 3:
		ds = D.mine(ds, {"id": "m%d" % (k + 1), "t": 130 + 5 * k, "kind": D.M_OWN, "hit": true})["state"]
	out.append("|游走三份|三击后|—|—|—|%d|%d%%|—|" % [int(ds["layers"]), D.chance(ds)])
	out.append("")
	out.append("## 十个应测牌号（15 条路线合计）")
	var states: Array = []
	var names: Array = []
	for trip in TR.TRIP_IDS:
		for name in PR.ROUTES[trip]:
			states.append((PR.run_route(trip, name)["practice"] as P07AndreusCombosPractice).state)
			names.append("%d·%s" % [trip, ROUTE_ZH.get(name, name)])
	var rep := TR.id_report(states)
	out.append("应测 %d · 实测 %d · 差集 %s" % [(rep["should"] as Array).size(), (rep["tested"] as Array).size(),
		"无" if (rep["missing"] as Array).is_empty() else ", ".join(PackedStringArray(rep["missing"]))])
	out.append("")
	out.append("|编号|牌|没牌|持牌未触发|实际使用|来源|")
	out.append("|---|---|---|---|---|---|")
	for row in rep["rows"]:
		var buckets := {"none": [], "held": [], "used": []}
		for i in (row["per"] as Array).size():
			(buckets[String(row["per"][i])] as Array).append(names[i])
		out.append("|%s|%s|%d 条|%s|%s|%s|" % [row["id"], C.name_of(String(row["id"])), (buckets["none"] as Array).size(),
			"、".join(PackedStringArray(buckets["held"])) if not (buckets["held"] as Array).is_empty() else "—",
			"、".join(PackedStringArray(buckets["used"])), "仅演示（固定来袭样本）" if String(row["src"]) == TR.SRC_DEMO else "上游事件（%s）" % (String(row["upstream"]) if String(row["upstream"]) != "" else "本卡侦察 / 真实偷袭技能")])
	out.append("")
	out.append("## 给 L1-18 的样本（第 3 趟假退赢；模拟边界：来袭、损失是固定样本，不是战斗结算）")
	out.append("|出手|方|时刻|层数前→后|判定来源|实际损失|额外伤害|同秒|")
	out.append("|---|---|---|---|---|---:|---:|---|")
	var s3 := (PR.run_route(3, "feint_win")["practice"] as P07AndreusCombosPractice).state
	for r in TR.for_l118(s3):
		out.append("|%s|%s|%s|%d→%d|%s|%d|%d|%s|" % [r["id"], {"foe": "敌", "me": "己", "loss": "持续"}[r["side"]], secs(int(r["t"])),
			r["layers_before"], r["layers_after"], D.text(String(r["src"])) if String(r["src"]) != "" else ("—" if r["side"] == "me" else "不判定"), r["loss"], r["extra"], "是" if bool(r["same"]) else ""])
	out.append("")
	out.append("取用：`P07AndreusCombosDodge`（core/run/faith/p07_andreus_combos_dodge.gd）的 `fresh` / `foe` / `mine` / `other_loss` / `panel` / `snapshot`；`P07AndreusCombosTrip.for_l118(状态)`。上游：L2-13 `164e27536`、L2-15 `7cc5550f6`、L2-16 `6791eccb3`（原样复制）。")
	return "\n".join(out)
#endregion


#region window and replay
## The window replay: [label, what] — what is trip:N / lucky / zero / act:<id> / pick / same / map / ids / restart / close_window
const ROUTE := [
	["start", ""],
	["t1_walk_a", "act:walk:A"], ["t1_walk_c", "act:walk:C"], ["t1_walk_b", "act:walk:B"], ["t1_probe3", "act:probe:3"],
	["t1_walk_e", "act:walk:E"], ["t1_ambush", "act:ambush"], ["t1_lose", "act:lose"], ["t1_tray70", "act:tray:t70"],
	["t1_tray40", "act:tray:t40"], ["t1_pay", "act:pay"], ["t1_same", "same"], ["map", "map"],
	["t2", "trip:2"], ["t2_walk_a", "act:walk:A"], ["t2_probe2", "act:probe:2"], ["t2_probe_again", "act:probe:1"],
	["t2_walk_e", "act:walk:E"], ["t2_steal", "act:steal"], ["t2_pick", "pick"], ["t2_chaos", "act:chaos"],
	["t2_walk_b", "act:walk:B"], ["t2_back_e", "act:walk:E"], ["t2_feint", "act:feint"], ["t2_win", "act:win"],
	["t2_unlucky", "lucky"], ["t2u_walk_a", "act:walk:A"], ["t2u_walk_e", "act:walk:E"], ["t2u_steal", "act:steal"],
	["t2u_pick", "pick"], ["t2u_chaos", "act:chaos"],
	["t3", "trip:3"], ["t3_walk_a", "act:walk:A"], ["t3_walk_e", "act:walk:E"], ["t3_feint", "act:feint"], ["t3_lose", "act:lose"],
	["t3_tray70", "act:tray:t70"], ["t3_off70", "act:tray:t70"], ["t3_tray40", "act:tray:t40"], ["t3_haggle", "act:haggle"],
	["t3_pay", "act:pay"],
	["t3_zero", "zero"], ["t3z_walk_a", "act:walk:A"], ["t3z_walk_e", "act:walk:E"], ["t3z_fight", "act:fight"],
	["t3z_lose", "act:lose"], ["t3z_tray40", "act:tray:t40"], ["ids", "ids"], ["close_window", "close_window"],
]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07AndreusCombosWindow = null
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
	_w = P07AndreusCombosWindow.open(_host)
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
		var path := "%s/p07_l217_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(ROUTE[_i][0])]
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
	var what := String(ROUTE[i][1])
	print("%02d %s" % [i + 1, step])
	if what == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		return
	var lg := W.lang()
	if what.begins_with("act:"):
		var id := what.trim_prefix("act:")
		var b: Variant = w.act_keys.get(id, null)
		if b == null or not is_instance_valid(b):
			_expect("key %s is shown" % id, false)
		else:
			(b as Button).pressed.emit()
	elif what.begins_with("trip:"):
		(w.trip_keys[what.trim_prefix("trip:")] as Button).pressed.emit()
	else:
		match what:
			"pick":
				var picks: Array = w.act_keys.keys().filter(func(k): return String(k).begins_with("pick:"))
				_expect("pick keys shown", not picks.is_empty())
				if not picks.is_empty():
					(w.act_keys[picks[0]] as Button).pressed.emit()
			"lucky", "zero":
				(w.trip_keys[what] as Button).pressed.emit()
			"same", "map", "ids":
				(w.check_keys[what] as Button).pressed.emit()
	var p := w.practice
	var s := p.state
	var rt := w.report_text()
	var lt := w.list_text()
	var shown := true
	for line in p.lines(lg):
		shown = shown and rt.contains(String(line))
	_expect("the report shows the trip's lines", shown)
	var f: Dictionary = s["fight"]
	match step:
		"t1_probe3":
			_expect("two Marks and peek 3: insight 5, countdown 12-6", TR.insight(s) == 5 and int(s["countdown"]) == 6)
		"t1_ambush":
			_expect("Rush + two Marks: 140 left, foe 3.2 s, own 0.9 s", int(f["start_hp"]) == 140 and int(f["foe_first"]) == 32 and int(f["me_first"]) == 9)
			_expect("each attack is listed", w.event_lines().size() == (f["rows"] as Array).size())
		"t1_pay":
			_expect("the tray covers 110 of 100: no gold, no use", String(s["outcome"]) == TR.O_PAID and int(s["coins"]) == 30 and int(s["left"]) == 2)
		"t1_same":
			_expect("the same request: the first result", w.message == W.tx("m_replay"))
		"map":
			_expect("the map comparison is shown", rt.contains(SC.text("second_past", lg)) and rt.contains(SC.text("two_marks_probe3", lg)))
		"t2_probe_again":
			_expect("no top-up peek", not _key_on(w.act_keys, "probe:1") and int(s["scout"]["probe"]) == 2)
		"t2_pick":
			_expect("Eye showed two", (TR.TRIPS[2]["cards"] as Array).has("01P5") and s["used"].has("01P5"))
		"t2_chaos":
			_expect("Vanish succeeded: still here with the loot, no use", String(s["outcome"]) == TR.O_STAY and int(s["left"]) == 2)
		"t2_walk_b":
			_expect("A—E—B: the second Mark at B", (s["scout"]["marks"] as Array).size() == 2)
		"t2_back_e":
			_expect("back at E: second encounter, two steps paid", int(s["enc"]) == 2 and int(s["countdown"]) == 6)
		"t2_feint":
			_expect("feint: two sure dodges", int(f["sure"]) == 2)
		"t2u_chaos":
			_expect("Vanish failed: the fight starts at once", String(s["stage"]) == TR.ST_FIGHT and String(f["mode"]) == AC.A_FIGHT)
		"t3_feint":
			_expect("Hide 21%", int(f["hide"]["pct"]) == 21)
		"t3_tray70":
			_expect("70 counts 105: haggle off", not _key_on(w.act_keys, "haggle") and int(TR.ransom_plan(s, false)["credit"]) == 105)
		"t3_haggle":
			_expect("40 counts 60, haggle on", bool(s["haggle_on"]))
		"t3_pay":
			_expect("haggle used once, no gold", int(s["left"]) == 2 and int(s["coins"]) == 50)
		"t3z_tray40":
			_expect("zero Wits: haggle closed, 40 gold to pay", not _key_on(w.act_keys, "haggle") and int(TR.ransom_plan(s, false)["coins"]) == 40)
		"ids":
			_expect("ten should, none missing", rt.contains(W.tx("g_ids") % [10, W.tx("none")]))
	if step != "start":
		_expect("the history lists every change", not w.hist_lines().is_empty() or what in ["map", "ids", "lucky", "zero"] or what.begins_with("trip:"))
	_expect("keys line: %d keys" % w.chips().size(), not lt.is_empty())
#endregion
