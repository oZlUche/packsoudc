## P07-L2-13 escape at a fixed battle point and the choice before a fight (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_action_choice.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
## Real reads: Andreus' ambush skill (data/characters/andreus.tres), the chapter's flee chance (data/node_rules/*.tres),
## the flee bonus effect, the standard load levels. The snapshots (hero, encounter, stage, chances, hands, cards) are
## samples. Exit 0 = the tables were written and the item uid counter, the global random stream and every file under
## user:// (logs and caches left out) are as before.
extends CliTool

const R := preload("res://core/run/faith/p07_action_choice.gd")

const SEED := 20261218
const ROLE_TEXT := {"andreus": "安德烈乌斯", "marcus": "马库斯", "brutus": "布鲁图斯"}
const KIND_TEXT := {"battle": "普通固定", "elite": "精英固定", "core": "核心", "story": "强制剧情", "search": "搜索遭遇",
	"ambushed": "伏击", "hunter": "猎手"}
const STAGE_TEXT := {"arrive": "初到", "pick": "选物中", "tidy": "整理中", "back": "回原页", "forced": "强制迎战", "done": "已结束"}
const TO_TEXT := {"battle": "开战", "stay": "留在原点", "roll": "成功留点／失败开战", "steal": "成功选物／失手迎战", "step": "退回上一点"}
const MUTEX_NAME := {"flee": "概率逃跑", "free": "免费逃跑"}
const AFTER_TEXT := {"stolen": "本次已偷到（弃置也算）", "steal_miss": "偷取失手", "picking": "选物中", "tidying": "整理中",
	"no_chances": "随机应变 0", "cant_fight": "不能开战", "known_empty": "已知无货", "ended": "开战或离开之后"}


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


static func on(d: Dictionary = {}) -> Dictionary:
	var s := d.duplicate(true)
	s["on"] = true
	return s


## One action as a table cell: name, chance, cost, where it leads; or the reason it is greyed
static func cell(r: Dictionary) -> String:
	if r.is_empty():
		return "—"
	var name := R.text(String(r["id"]))
	if String(r["why"]) != R.X_OK:
		return "%s：%s" % [name, R.text(String(r["why"]))]
	var bits: Array[String] = [name]
	if int(r["pct"]) >= 0:
		bits.append("%d%%" % int(r["pct"]))
	bits.append("免费" if int(r["cost"]) == 0 else "耗 %d" % int(r["cost"]))
	if r.has("left_hp"):
		bits.append("剩 %d" % int(r["left_hp"]))
	return "%s → %s" % [" ".join(bits), TO_TEXT.get(String(r["to"]), r["to"])]


static func cells(d: Dictionary) -> String:
	var out: Array[String] = []
	for r in R.actions(d):
		out.append(cell(r))
	return "<br>".join(out)


static func table() -> String:
	var parts: Array[String] = ["# P07-L2-13 固定战点逃跑与行动选择 · A1 表", roles_table(), stages_table(), hands_table(),
		chaos_table(), mutex_table(), off_table(), card_table(), reasons_table()]
	return "\n\n".join(parts)


static func roles_table() -> String:
	var rows: Array[String] = ["## 角色 × 遭遇（初到，候选开，随机应变 3/3，敌人 200 生命已显示）", "|遭遇|安德烈乌斯|马库斯 / 布鲁图斯|",
		"|---|---|---|"]
	var base := R.chapter_flee("standard")
	for kind in R.KINDS:
		rows.append("|%s|%s|%s|" % [KIND_TEXT[kind], cells(on({"kind": kind})),
			cells(on({"kind": kind, "role": "marcus", "has_skill": false, "flee_base": base}))])
	rows.append("")
	rows.append("标准章节逃跑基础 %d%%（data/node_rules/standard.tres），当前修正 0。搜索遭遇、伏击、猎手沿用各自原流程，页上没有新增按钮。" % roundi(base * 100.0))
	return "\n".join(rows)


static func stages_table() -> String:
	var rows: Array[String] = ["## 安德烈乌斯在普通固定战点（持 01S4 假退、01S5 趁乱脱身）", "|阶段|本次已偷|随机应变|可选与禁用|",
		"|---|---:|---:|---|"]
	var samples := [[R.ST_ARRIVE, 0, 3], [R.ST_ARRIVE, 0, 0], [R.ST_PICK, 1, 2], [R.ST_TIDY, 1, 2], [R.ST_BACK, 1, 2],
		[R.ST_BACK, 1, 0], [R.ST_FORCED, 0, 2], [R.ST_FORCED, 1, 1], [R.ST_DONE, 1, 1]]
	for c in samples:
		var d := on({"stage": c[0], "stolen": c[1], "cells": c[1], "enemy_hands": c[1] if c[0] != R.ST_FORCED else c[1] + 1,
			"left": c[2], "cards": ["01S4", "01S5"], "weight": 20})
		rows.append("|%s|%d|%d/3|%s|" % [STAGE_TEXT[c[0]], c[1], c[2], cells(d)])
	return "\n".join(rows)


static func hands_table() -> String:
	var rows: Array[String] = ["## 同一敌人的第几手偷取（踩点只抬第二手）", "|手序|基础|踩点 1|踩点 3|踩点 3 · 有洞察|", "|---:|---:|---:|---:|---:|"]
	for h in range(1, 7):
		rows.append("|%d|%d%%|%d%%|%d%%|%d%%|" % [h, R.steal_pct(h), R.steal_pct(h, 1), R.steal_pct(h, 3), R.steal_pct(h, 3, true)])
	rows.append("")
	rows.append("以 0～99 取样，低于百分数成功：95% 时 94 成、95 败。再次接敌按该敌人已用手序续算，例如首次偷到一件后溜走，回来第一手是该敌人第二手 70%。")
	return "\n".join(rows)


static func chaos_table() -> String:
	var rows: Array[String] = ["## 01S5 趁乱脱身（负重上限 48，按标准负重档位判级）", "|整理后负重|档位|累计 1 格|2～3 格|4 格以上|1 格 · 有探头|",
		"|---:|---|---:|---:|---:|---:|"]
	var names := ["轻装", "吃力", "超重及以上"]
	for w in [57, 58, 76, 77, 105, 106]:
		rows.append("|%d|%s|%d%%|%d%%|%d%%|%d%%|" % [w, names[R.load_row(w, 48, true)], R.chaos_pct(1, w, 48, true, false),
			R.chaos_pct(2, w, 48, true, false), R.chaos_pct(4, w, 48, true, false), R.chaos_pct(1, w, 48, true, true)])
	rows.append("|关闭负重|吃力|%d%%|%d%%|%d%%|%d%%|" % [R.chaos_pct(1, 0, 48, false, false), R.chaos_pct(2, 0, 48, false, false),
		R.chaos_pct(4, 0, 48, false, false), R.chaos_pct(1, 0, 48, false, true)])
	rows.append("")
	rows.append("不耗随机应变，零次也能试；只在本次已偷到并整理回原页后可选；失败立即开战。")
	return "\n".join(rows)


static func mutex_table() -> String:
	var rows: Array[String] = ["## 互斥：什么之后关掉什么", "|之后|关掉|显示原因|", "|---|---|---|"]
	for m in R.MUTEX:
		var names: Array[String] = []
		for id in m[1]:
			names.append(String(MUTEX_NAME.get(String(id), R.text(String(id)))))
		rows.append("|%s|%s|%s|" % [AFTER_TEXT[m[0]], "、".join(names), R.text(String(m[2]))])
	rows.append("")
	rows.append("另：偷袭与假退迎战都是一次就开战的选择，不能并用；溜走与趁乱脱身并列，不替玩家花次数；概率逃跑失败直接开战，不给第二次选择。")
	return "\n".join(rows)


static func off_table() -> String:
	var rows: Array[String] = ["## 开关关闭保留旧页（对照）", "|情形|关闭|开启|", "|---|---|---|"]
	var samples := [["安德烈乌斯 · 普通 · 有上一步", {}], ["安德烈乌斯 · 普通 · 无上一步", {"prev_step": false}],
		["安德烈乌斯 · 精英 · 无上一步", {"kind": "elite", "prev_step": false}],
		["马库斯 · 普通 · 无上一步", {"role": "marcus", "has_skill": false, "prev_step": false}],
		["安德烈乌斯 · 核心", {"kind": "core"}], ["安德烈乌斯 · 猎手", {"kind": "hunter"}]]
	for c in samples:
		rows.append("|%s|%s|%s|" % [c[0], cells(c[1]), cells(on(c[1]))])
	return "\n".join(rows)


static func card_table() -> String:
	var rows: Array[String] = ["## 卡内核对方法", "|核对|预期|实际|", "|---|---|---|"]
	var marcus := on({"role": "marcus", "has_skill": false})
	var add := func(what: String, want: String, got: String) -> void:
		rows.append("|%s|%s|%s%s|" % [what, want, got, "" if want == got else "（不符）"])
	add.call("普通敌人 200 生命，基础偷袭", "剩 140", "剩 %d" % int(R.action(on(), R.A_AMBUSH)["left_hp"]))
	var steal_ok := String(R.action(on(), R.A_STEAL)["why"]) == "" and R.actions(on({"known_empty": false})) == R.actions(on())
	add.call("普通固定战点偷取，掉落未知", "可请求，不暗示空池", "可请求，不暗示空池" if steal_ok else "不符")
	add.call("普通、精英无上一步", "可逃", "可逃" if String(R.action(on({"prev_step": false, "kind": "elite"}), R.A_FREE)["why"]) == "" and String(R.action(on({"prev_step": false}), R.A_FREE)["why"]) == "" else "不可")
	for pair in [[0.0, "50%"], [0.2, "70%"], [0.6, "95%"], [-0.7, "0%"]]:
		var m := marcus.duplicate()
		m["flee_bonus"] = pair[0]
		var bonus := roundi(float(pair[0]) * 100.0)
		add.call("其他角色 50%% 加修正 %s%d" % ["+" if bonus >= 0 else "-", absi(bonus)], pair[1], "%d%%" % int(R.action(m, R.A_FLEE)["pct"]))
	add.call("安德烈乌斯未偷，随机应变 0", "100% 免费", "%d%% %s" % [int(R.action(on({"left": 0}), R.A_FREE)["pct"]), "免费" if int(R.action(on({"left": 0}), R.A_FREE)["cost"]) == 0 else "收费"])
	var blocked := on({"fight_why": "x"})
	var blocked_m := marcus.duplicate()
	blocked_m["fight_why"] = "x"
	add.call("不能开战", "概率逃跑禁、免费逃跑可", "%s、%s" % ["概率逃跑禁" if String(R.action(blocked_m, R.A_FLEE)["why"]) == R.X_CANT_FIGHT else "概率逃跑可",
		"免费逃跑可" if String(R.action(blocked, R.A_FREE)["why"]) == "" else "免费逃跑禁"])
	add.call("核心、强制剧情", "禁用", "禁用" if String(R.action(on({"kind": "core"}), R.A_FREE)["why"]) == R.X_CORE and String(R.action(on({"kind": "story"}), R.A_FREE)["why"]) == R.X_STORY else "可用")
	var same := true
	for kind in R.OWN_FLOW:
		var d := on({"kind": kind})
		var off := d.duplicate()
		off["on"] = false
		same = same and R.actions(d) == R.actions(off)
	add.call("搜索、伏击、猎手", "无新增按钮", "无新增按钮" if same else "有新增")
	return "\n".join(rows)


static func reasons_table() -> String:
	var rows: Array[String] = ["## 禁用原因（中英）", "|键|中文|English|", "|---|---|---|"]
	for k in R.REASONS:
		rows.append("|`%s`|%s|%s|" % [k, R.text(k, "zh"), R.text(k, "en")])
	for k in ["note_roll", "note_stay"]:
		rows.append("|`%s`|%s|%s|" % [k, R.text(k, "zh"), R.text(k, "en")])
	return "\n".join(rows)
