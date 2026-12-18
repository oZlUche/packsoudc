## MOD-64 预查后的搜索风险与换装共用记录的对照表（L2-12 预查演练真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_64_search_gear.gd -- --table
## 需要 MOD-22（#1857）与 MOD-35（#1864）临时配测在场；不在时只打一行说明，退出 1。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const G := preload("res://core/run/mod_64/mod64_search_gear.gd")
const SEED := 20261764
const DECK: Array[String] = ["08P1", "08P3", "08P4"]


func run() -> void:
	if not G.have22() or not G.have35():
		print("MOD-22 或 MOD-35 不在（#1857、#1864 临时配测），不出表")
		finish(1)
		return
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _u(st: Dictionary, key: String) -> int:
	return (st["p"] as P07AppraiserCheckPractice).uid_of(key)


static func _row(tag: String, st: Dictionary, cfg: Dictionary) -> String:
	var l := G.look(st, cfg)
	var pc: Dictionary = l["pieces"]["keys"]
	var p: P07AppraiserCheckPractice = st["p"]
	return "| %s | %d%% | %d | %d%% | %s | %s | %s | %d | %d |" % [tag, int(round(float(l["risk"]["now"]))), int(l["shield"]), int(l["pct"]),
		"、".join(pc["checked"]), "、".join((pc["on"] as Array).filter(func(k): return String(k).begins_with("sw_"))),
		"、".join((pc["raw"] as Array).filter(func(k): return String(k).begins_with("sw_"))), p.left(), (p.record["checks"] as Array).size()]


static func _ch2(st: Dictionary, cfg: Dictionary) -> void:
	G.act(st, cfg, "check", [_u(st, "mail"), [0]])
	(st["p"] as P07AppraiserCheckPractice).next_chapter()


static func _walk(st: Dictionary, cfg: Dictionary, steps: Array, out: Array[String] = []) -> void:
	var p: P07AppraiserCheckPractice = st["p"]
	for s in steps:
		match String(s):
			"查甲乙":
				G.act(st, cfg, "check", [_u(st, "sw_a"), [0]])
				G.act(st, cfg, "check", [_u(st, "sw_b"), [0]])
			"重看乙":
				G.act(st, cfg, "check", [_u(st, "sw_b"), [0]])
			"加工甲":
				p.process(_u(st, "sw_a"))
			"换丙":
				G.act(st, cfg, "unwear", [_u(st, "sw_a")])
				G.act(st, cfg, "wear", [_u(st, "sw_c")])
			"查丙":
				G.act(st, cfg, "check", [_u(st, "sw_c"), [0]])
		out.append(_row(String(s), st, cfg))


const STEPS := ["查甲乙", "重看乙", "加工甲", "换丙", "查丙"]


static func table() -> String:
	var cfg := G.config({})
	var head := "| 步骤 | 遇敌率 | 开场盾 | 直伤 | 本章查过 | 在身剑 | 在身未加工剑 | 余次 | 记录条数 |"
	var sep := "|---|---|---|---|---|---|---|---|---|"
	var lines: Array[String] = ["## T32 甲乙丙（牌组 08P1·08P3·08P4；第一章查锁甲后进第二章，k = 0）", "", head, sep]
	var st := G.fresh("S1", DECK, {"cat": "numeric"})
	_ch2(st, cfg)
	lines.append(_row("第二章开头", st, cfg))
	_walk(st, cfg, STEPS, lines)
	lines.append_array(["", "## 牌组分路（同一路径走到查丙后）", "", "| 牌组 | 遇敌率 | 开场盾 | 直伤 | 持 08P4 |", "|---|---|---|---|---|"])
	for deck in [DECK, ["08P1", "08P3"], ["08P4"]]:
		var s2 := G.fresh("S1", deck, {"cat": "numeric"})
		_ch2(s2, cfg)
		_walk(s2, cfg, STEPS)
		var l := G.look(s2, cfg)
		lines.append("| %s | %d%% | %d | %d%% | %s |" % ["·".join(deck), int(round(float(l["risk"]["now"]))), int(l["shield"]), int(l["pct"]),
			"是" if bool(l["risk"]["held"]) else "否"])
	lines.append_array(["", "## 开关（停在查甲乙之后）", "", "| 配置 | 遇敌率 | 开场盾 | 直伤 | 新查丙 |", "|---|---|---|---|---|"])
	for raw in [{}, {"appraiser.check": false}, {"search.p4_cut": false}, {"gear.shield": false}, {"gear.hit": false}, {"search.p4_cut": 3}]:
		var s3 := G.fresh("S1", DECK, {"cat": "numeric"})
		_ch2(s3, cfg)
		_walk(s3, cfg, ["查甲乙"])
		var c3 := G.config(raw)
		var l3 := G.look(s3, c3)
		var why := G.act(s3, c3, "check", [_u(s3, "sw_c"), [0]])
		lines.append("| %s | %d%% | %d | %d%% | %s |" % [JSON.stringify(raw), int(round(float(l3["risk"]["now"]))), int(l3["shield"]),
			int(l3["pct"]), "成" if why == "" else why])
	lines.append_array(["", "## 7% 掷点与重放（查丙后第一次搜索）", "", "| 存档 | 掷点 | 遇敌 | 再确认 | 两次读回后改键再确认 | 结算数 |", "|---|---|---|---|---|---|"])
	for roll in [6, 7]:
		var s4 := G.fresh("R%d" % roll, DECK, {"cat": "numeric"})
		_ch2(s4, cfg)
		_walk(s4, cfg, STEPS)
		var q := G.quote(s4, cfg)
		var r := G.confirm(s4, cfg, q, roll)
		var a := G.confirm(s4, cfg, q, 99)
		var back := G.round_trip(G.round_trip(s4))
		var b := G.confirm(back, G.config({"search.p4_cut": false}), q, 0)
		lines.append("| R%d | %d | %s | 回原（%s，掷 %d） | 回原（%s，掷 %d） | %d |" % [roll, roll, "是" if bool(r["res"]["met"]) else "否", str(a["replay"]),
			int(a["res"]["roll"]), str(b["replay"]), int(b["res"]["roll"]), (back["risk"]["searches"] as Dictionary).size()])
	lines.append_array(["", "## 确认前变化（查丙后的报价）", "", "| 变化 | 结果 | 写入 | 新报价 |", "|---|---|---|---|"])
	for what in ["改配置", "换布局", "换章", "脱丙"]:
		var s5 := G.fresh("S1", DECK, {"cat": "numeric"})
		_ch2(s5, cfg)
		_walk(s5, cfg, STEPS)
		var q5 := G.quote(s5, cfg)
		var c5 := cfg
		var p5: P07AppraiserCheckPractice = s5["p"]
		match what:
			"改配置":
				c5 = G.config({"search.p4_cut": false})
			"换布局":
				p5.set_layout("inner")
			"换章":
				p5.next_chapter()
			"脱丙":
				G.act(s5, cfg, "unwear", [_u(s5, "sw_c")])
		var r5 := G.confirm(s5, c5, q5, 0)
		lines.append("| %s | %s | %d | %d%% |" % [what, String(r5["why"]), (s5["risk"]["searches"] as Dictionary).size(),
			int(round(float(r5["fresh"]["pct"])))])
	return "\n".join(lines)
