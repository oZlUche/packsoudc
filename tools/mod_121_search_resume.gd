## MOD-121：搜索遇敌中断与收获续接对照（真实 free_mode 开局经 MOD-06；事件表照宿主装）。
##
##     godot --headless --path . --script res://tools/mod_121_search_resume.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_121_resume.gd")


func _foe(shot: Dictionary) -> String:
	var src := String(shot["foe"]) if String(shot["foe"]) != "{}" else String(shot["enc"])
	var d: Variant = JSON.parse_string(src) if src != "" else null
	return String((d as Dictionary).get("enemy", "")) if d is Dictionary else ""


func _row(step: String, s: Dictionary) -> String:
	return "| %s | %s | %d / %d | %s | %s | %s | …%s |" % [step, String(s["event"]) if String(s["event"]) != "" else "—",
		int(s["searches"]), int(s["left"]), str(s["uids"]), _foe(s) if _foe(s) != "" else "—",
		"开" if bool(s["active"]) else "停", String(s["rng"]).right(6)]


func _init() -> void:
	var c := T._content()
	var out: Array[String] = ["# MOD-121 搜索遇敌中断与收获续接（free_mode 种子 %d，普通搜索点写曲线 %s：第二次必遇敌）" % [T.SEED, str(T.CURVE_MET)], "",
		"## 调用点", ""]
	for k in Mod121Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod121Run.HOST_POINTS[k]])
	out.append_array(["", "## 连续搜索（基准）", "", "| 步 | 待处理事件 | 已搜 / 剩 | 收获 UID | 遭遇 | 会话 | 随机状态 |", "|---|---|---|---|---|---|---|"])
	var a := T._start(c)
	var na := T._enter(a, T.CURVE_MET)
	var ta: Array = T._play(a, c, na, T.PATH)["trace"]
	for k in ta.size():
		out.append(_row(String(T.PATH[k]), ta[k]))
	out.append_array(["", "## 每一步后存读一次", "", "| 存读点 | 接回 | 读回来与存前 | 后续与连续 |", "|---|---|---|---|"])
	for at in range(1, T.PATH.size()):
		var b := T._start(c)
		var nb := T._enter(b, T.CURVE_MET)
		var steps := T.PATH.duplicate()
		steps.insert(at, "reload")
		var cut: Dictionary = T._play(b, c, nb, steps)
		var tb: Array = cut["trace"]
		var m: Mod121Run = cut["m"]
		var same_here: bool = tb[at] == tb[at - 1]
		tb.remove_at(at)
		var why := "—"
		if m.restored.has("ok"):
			why = "接回" if bool(m.restored["ok"]) else String(m.restored.get("why", ""))
		out.append("| %s 之后 | %s | %s | %s |" % [String(T.PATH[at - 1]), why, "一致" if same_here else "不同", "一致" if tb == ta else "不同"])
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	# 同一回调两次
	var d := T._start(c)
	var nd := T._enter(d, T.CURVE_MET)
	d.run.events.handle(nd)
	var tk: Dictionary = d.look()["ticket"]
	var r1 := d.choose("r1", T._opt(d, "搜索"), tk)
	var r2 := d.choose("r1", T._opt(d, "搜索"), tk)
	out.append("| 「搜索」同号两次 | 第一次搜到 %d 次，第二次%s（%d 次） |" % [int(r1["searches_after"]), "回放" if bool(r2.get("replay", false)) else "又搜", int(r2["searches_after"])])
	var back := T._reload(d, c)
	out.append("| 存读后同号再来 | %s |" % ("回放" if bool(back.choose("r1", 0, back.look()["ticket"]).get("replay", false)) else "又执行"))
	out.append("| 接回后再接一次 | %s |" % String(Mod121Resume.restore(back.run.events, Mod121Resume.capture(back.run.events), back.cfg, c["items"])["why"]))
	# 原流程对照
	var e := T._start(c)
	var ne := T._enter(e, T.CURVE_MET)
	var me: Mod121Run = T._play(e, c, ne, ["enter", "搜索", "pause", "再搜"])["m"]
	var plain := RunState.from_dict(JSON.parse_string(JSON.stringify(me.run.to_dict())), c["ch"], c["items"], c["enemies"], c["sets"])
	plain.event_defs = c["defs"]
	plain.events.pause_before_battle = true
	plain.events.choose(0)
	plain.events.smite_pending_battle()
	out.append("| 原流程：遇敌后存读再打赢 | 会话 %s、点%s、待拾取 %d 件 |" % ["接着开" if plain.events.current_search != null else "没了",
		"用过" if plain.map.get_node(ne.id).is_visited() else "没用过", plain.pending_loot.item_count() if plain.pending_loot != null else 0])
	var be := T._reload(me, c)
	be.choose("f1", 0, be.look()["ticket"])
	be.run.events.smite_pending_battle()
	out.append("| 接回：遇敌后存读再打赢 | 会话 %s、已搜 %d、剩 %d |" % ["接着开" if be.run.events.current_search != null and be.run.events.current_search.active else "没了",
		int(be.look()["searches"]), int(be.look()["left"])])
	# 主动离开
	var f := T._start(c)
	var nf := T._enter(f, T.CURVE_MET)
	var mf: Mod121Run = T._play(f, c, nf, ["enter", "搜索", "pause", "离开"])["m"]
	out.append("| 主动离开后存读 | %s，总账 %d |" % [String(T._reload(mf, c).restored.get("why", "")), mf.run.events.searches_closed])
	# 达到上限
	var g := T._start(c)
	var ng := T._enter(g, T.CURVE_NONE)
	var mg: Mod121Run = T._play(g, c, ng, ["enter", "搜索", "pause", "再搜", "pause", "再搜", "pause", "reload"])["m"]
	out.append("| 搜满三次后存读 | %s，剩 %d，能再搜：%s，待处理 %s |" % ["接回" if bool(mg.restored.get("ok", false)) else String(mg.restored.get("why", "")),
		int(mg.look()["left"]), str(mg.run.events.current_search.can_search()), String(mg.look()["event"])])
	# 关风险
	var same := 0
	var met_on := 0
	for sd in [T.SEED, 11, 23, 31]:
		var on := T._start(c, {}, sd)
		var off := T._start(c, {"map.search_risk": false}, sd)
		var t_on: Array = T._play(on, c, T._node(on), ["enter", "搜索", "pause", "再搜", "pause", "再搜"])["trace"]
		var t_off: Array = T._play(off, c, T._node(off), ["enter", "搜索", "pause", "再搜", "pause", "再搜"])["trace"]
		for k in [1, 3, 5]:
			if bool(t_on[k]["met"]):
				met_on += 1
				break
			if t_on[k]["found"] == t_off[k]["found"] and t_on[k]["rng"] == t_off[k]["rng"]:
				same += 1
	out.append("| 关风险 vs 开风险（4 个种子，开风险遇敌前） | %d 次搜索收获与随机状态相同；开风险遇敌 %d 次，关风险 0 次 |" % [same, met_on])
	# 关搜索 / 非布尔 / 改快照
	var h := T._start(c)
	var nh := T._enter(h, T.CURVE_MET)
	var mh: Mod121Run = T._play(h, c, nh, ["enter", "搜索", "pause"])["m"]
	var n_haul := mh.run.events.current_search.haul().item_count()
	var hb := T._reload(mh, c, {"map.search": false})
	out.append("| 读档时关搜索 | %s，会话 %s，已搜 %d（不追抽），待拾取 %d / %d 件 |" % [String(hb.restored.get("why", "")), "无" if hb.run.events.current_search == null else "有",
		int(hb.run.map.get_node(nh.id).content.get("searches", 0)), hb.run.pending_loot.item_count() if hb.run.pending_loot != null else 0, n_haul])
	out.append("| 读档时 map.search 填 \"yes\" | %s |" % String(T._reload(mh, c, {"map.search": "yes"}).restored.get("why", "")))
	var dd: Dictionary = JSON.parse_string(JSON.stringify(mh.save()))
	dd["mod121"]["snap"]["searches"] = 0
	var cfg := Mod06Config.from({})
	var bad := Mod121Run.load_from(dd, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict())
	out.append("| 快照被改（已搜改成 0） | %s，收获 %s（%d 件） |" % [String(bad.restored.get("why", "")), String(bad.restored.get("fallback", "")),
		bad.run.pending_loot.item_count() if bad.run.pending_loot != null else 0])
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
