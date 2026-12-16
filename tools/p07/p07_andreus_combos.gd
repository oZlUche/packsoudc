## P07-L2-17 Andreus' ten character cards and their combos (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_andreus_combos.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
## A1 rows are pure calls: the card table, a five-slot pick, the ambush cut and first strikes, Vanish after Eye for
## Loot, and the pre-battle page through L2-13.
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")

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
	if not opts.has("table"):
		print("usage: -- --table")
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
