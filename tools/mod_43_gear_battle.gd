## MOD-43 鉴宝换装到开战表（只读，不存档；需 MOD-22 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_43_gear_battle.gd > table.md
## 一：T32 四态。二：换丙后关预查、重开恢复的逐步账。三：旧意图。四：四键 16 组开战（有效实例、盾授予与实吸收、
## 直伤增量、预查次数）。五：开战号锁定与读回。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")

const NAMES := {"appraiser.check": "预查", "appraiser.appraise": "鉴定", "gear.shield": "开场盾", "gear.hit": "直伤"}


static func _fresh(save: String = "S1") -> Dictionary:
	return Mod43Desk.fresh(save, T.CARDS, {"cat": "numeric"})


static func _uid(st: Dictionary, key: String) -> int:
	return (st["p"] as P07AppraiserCheckPractice).uid_of(key)


static func _to(stop: int, cfg: Mod43Config, save: String = "S1") -> Dictionary:
	var st := _fresh(save)
	for key in ["sw_a", "sw_b", "mail"]:
		Mod43Desk.act(st, cfg, "check", [_uid(st, key), [0]])
	if stop >= 2:
		(st["p"] as P07AppraiserCheckPractice).process(_uid(st, T.OLD))
	if stop >= 3:
		(st["p"] as P07AppraiserCheckPractice).next_chapter()
		Mod43Desk.act(st, cfg, "unwear", [_uid(st, T.OLD)])
		Mod43Desk.act(st, cfg, "wear", [_uid(st, T.NEW)])
	if stop >= 4:
		Mod43Desk.act(st, cfg, "check", [_uid(st, T.NEW), [0]])
	return st


static func _off(off: Array) -> String:
	if off.is_empty():
		return "全开"
	var out: Array[String] = []
	for k in off:
		out.append(NAMES[k])
	return "关 " + "、".join(out)


## 看板里入选的实例号（按 practice uid → 实例）
static func _inst(l: Dictionary, rows: Array) -> String:
	var out: Array[String] = []
	for u in rows:
		out.append(str(int(l["inst"].get(int(u), -1))))
	return ", ".join(out) if not out.is_empty() else "—"


static func _look_row(i: int, what: String, why: String, st: Dictionary, cfg: Mod43Config) -> String:
	var l := Mod43Desk.look(st, cfg)
	var p: P07AppraiserCheckPractice = st["p"]
	return "| %d | %s | %s | %d | %d | %d / %d%% | %s | %s |" % [i, what, why if why != "" else "成", p.acts.size(), int(l["checks"]),
		int(l["shield"]), int(l["pct"]), _inst(l, l["p1"]["rows"]), _inst(l, l["p3"]["rows"])]


func _init() -> void:
	if not Mod43Keys.m22_present():
		print("MOD-22 不在本支（%s）：请在含 #1857 71981b93b core/run/mod_22/ 的配套副本里运行。" % Mod43Keys.WHY_ABSENT)
		quit(0)
		return
	var on := Mod43Config.from({})
	var off_c := Mod43Config.without([Mod43Keys.CHECK])
	var out: Array[String] = ["# MOD-43 鉴宝换装到开战（L2-12 一份预查演练，T32 卡 08P1 + 08P3，类别 numeric）", "", "## 一、T32 四态（全开）", "",
		"| 态 | 盾 / 直伤 | 盾入选实例 | 直伤入选实例 | 动作数 | 预查次数 |", "|---|---|---|---|---|---|"]
	var names := ["加工前", "甲已加工", "换未查丙", "丙预查后"]
	for i in 4:
		var st := _to(i + 1, on)
		var l := Mod43Desk.look(st, on)
		out.append("| %s | %d / %d%% | %s | %s | %d | %d |" % [names[i], int(l["shield"]), int(l["pct"]), _inst(l, l["p1"]["rows"]),
			_inst(l, l["p3"]["rows"]), (st["p"] as P07AppraiserCheckPractice).acts.size(), int(l["checks"])])
	out.append_array(["", "## 二、换丙后关预查，再重开", "", "| 步 | 动作 | 结果 | 动作数 | 预查次数 | 盾 / 直伤 | 盾入选实例 | 直伤入选实例 |",
		"|---|---|---|---|---|---|---|---|"])
	var s2 := _to(3, on)
	var old := Mod43Desk.intent(s2, on, "check", [_uid(s2, T.NEW), [0]])
	out.append(_look_row(1, "换上丙（开着看板）", "", s2, on))
	out.append(_look_row(2, "关预查，预查丙", Mod43Desk.act(s2, off_c, "check", [_uid(s2, T.NEW), [0]]), s2, off_c))
	out.append(_look_row(3, "关着交开着时的旧意图", String(Mod43Desk.submit(s2, off_c, old)["why"]), s2, off_c))
	out.append(_look_row(4, "关着回看丙（只读）", String(Mod43Desk.check_look(s2, off_c, _uid(s2, T.NEW), [0])["why"]), s2, off_c))
	out.append(_look_row(5, "重开，预查丙", Mod43Desk.act(s2, on, "check", [_uid(s2, T.NEW), [0]]), s2, on))
	out.append_array(["", "## 三、旧意图（甲已加工后，脱锁子甲那份看板上的「脱乙」）", "", "| 交到 | 动作数 | MOD-40 戳相同 | 结果 |", "|---|---|---|---|"])
	var base := _to(2, on)
	var bp: P07AppraiserCheckPractice = base["p"]
	var a := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict(bp.to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	(a["p"] as P07AppraiserCheckPractice).unequip(_uid(a, "mail"))
	var it := Mod43Desk.intent(a, on, "unwear", [_uid(a, "sw_b")])
	var b := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict(bp.to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	(b["p"] as P07AppraiserCheckPractice).set_layout("inner")
	var c := {"save": "S2", "p": P07AppraiserCheckPractice.from_dict((a["p"] as P07AppraiserCheckPractice).to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	var d := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict((a["p"] as P07AppraiserCheckPractice).to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	(d["p"] as P07AppraiserCheckPractice).record["chapter"] = 2
	for row in [["布局 inner（同动作数）", b, on], ["另一存档 S2（演练逐字同）", c, on], ["换章", d, on], ["关开场盾", a, Mod43Config.without([Mod43Keys.SHIELD])], ["原样", a, on]]:
		var tgt: Dictionary = row[1]
		var tp: P07AppraiserCheckPractice = tgt["p"]
		var same := Mod40Gear.stamp(tp, (row[2] as Mod43Config).gear) == Mod40Gear.stamp(a["p"], on.gear)
		var n := tp.acts.size()
		var r := Mod43Desk.submit(tgt, row[2], it)
		out.append("| %s | %d | %s | %s |" % [row[0], n, "是" if same else "否", "成" if String(r["why"]) == "" else "拒 " + String(r["why"])])
	out.append_array(["", "## 四、四键 16 组（丙预查后，鉴定乙槽 0 并保留原件，再开战）", "",
		"| 组合 | 预查次数 | 鉴定用掉 | 盾入选实例 | 盾 授予 / 实吸收 | 直伤 % / 加成次数 | 有牌 / 无牌伤害 | 增量 |", "|---|---|---|---|---|---|---|---|"])
	for mask in 16:
		var off: Array = []
		for i in 4:
			if mask & (1 << i):
				off.append(Mod43Keys.ORDER[i])
		var cfg := Mod43Config.without(off)
		var st := _to(4, cfg)
		Mod43Desk.act(st, cfg, "appraise", [_uid(st, "sw_b"), 0])
		Mod43Desk.act(st, cfg, "appraise_take", [-1])
		var f := Mod43Desk.fight(st, cfg)
		var p1: Array[String] = []
		for u in f["p1_inst"]:
			p1.append(str(u))
		out.append("| %s | %d | %s | %s | %d / %s | %d%% / %d | %s / %s | %s |" % [_off(off), int(f["checks"]),
			"是" if bool(((st["p"] as P07AppraiserCheckPractice).record["appraise"] as Dictionary).get("used", false)) else "否",
			", ".join(p1) if not p1.is_empty() else "—", int(f["granted"]), String.num(int(f["absorbed"]) / 10000.0, 2), int(f["pct"]), int(f["boosted"]),
			String.num(int(f["dealt_with"]) / 10000.0, 2), String.num(int(f["dealt_plain"]) / 10000.0, 2),
			String.num((int(f["dealt_with"]) - int(f["dealt_plain"])) / 10000.0, 2)])
	out.append_array(["", "## 五、开战号（存档 : 本趟种子 : 场次）", "", "| 步 | 有效键 | 开战号 | 重放 | 盾 授予 / 实吸收 | 直伤 % |", "|---|---|---|---|---|---|"])
	var s5 := _to(4, on)
	var steps: Array = []
	steps.append(["第一场", on, 0, s5])
	steps.append(["关盾与直伤后同号再确认", Mod43Config.without([Mod43Keys.SHIELD, Mod43Keys.HIT]), 1, s5])
	steps.append(["下一场（关盾）", Mod43Config.without([Mod43Keys.SHIELD]), 0, s5])
	var i5 := 0
	for row in steps:
		i5 += 1
		var f := Mod43Desk.fight(row[3], row[1], row[2])
		out.append("| %d %s | %s | `%s` | %s | %d / %s | %d%% |" % [i5, row[0], _off((row[1] as Mod43Config).off_keys()), String(f["id"]),
			"是" if bool(f["replay"]) else "否", int(f["granted"]), String.num(int(f["absorbed"]) / 10000.0, 2), int(f["pct"])])
	var back := Mod43Run.round_trip(s5, on)
	back = Mod43Run.round_trip(back[0], back[1])
	var rb := Mod43Desk.fight(back[0], Mod43Config.without([Mod43Keys.HIT]), 1)
	out.append("| 4 两次读回后第一场再确认 | 关 直伤 | `%s` | %s | %d / %s | %d%% |" % [String(rb["id"]), "是" if bool(rb["replay"]) else "否",
		int(rb["granted"]), String.num(int(rb["absorbed"]) / 10000.0, 2), int(rb["pct"])])
	print("\n".join(out))
	quit(0)
