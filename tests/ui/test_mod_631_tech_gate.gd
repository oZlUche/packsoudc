## MOD-631：科技设施开放前后，基地页签、科技面板【点亮】键与 GameFlow.upgrade_tech 的资格是否一致。
## 主线 = 新档按任务自然开放（委托页【办理】走的 GameFlow.report_commission）；见识是【直接置位】（新档没有）；直接授予设施只作对照。
extends RefCounted

const G := preload("res://core/run/mod_631/mod631_tech_gate.gd")
const P := preload("res://tools/mod_631_tech_probe.gd")


static func frame_natural(t: TestCase, root: Window) -> void:
	t.begin("MOD-631 主线：开放前页签是说明板、方法调用照样能升；办完《第一份勘察记录》开放后按键升级一次")
	var got := P.open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var counter: Dictionary = got[2]
	var book := flow.meta.commissions
	t.check(book.gated and not flow.facility_open(G.FACILITY), "新档门控开着，科技设施没开")
	t.check(book.state_of(P.OPENER) == CommissionBook.TAKEN, "《第一份勘察记录》已自动接上（%s）" % book.state_of(P.OPENER))
	flow.meta.insight += 10     # 【直接置位】见识
	var screen = P.to_tech(game, flow)
	var l0 := P.look(screen, P.ONE)
	t.check(l0["locked_shown"] and not l0["panel_built"], "开放前：页签是说明板，科技面板没建（玩家点不到升级）")
	t.check(G.why(flow, P.ONE) == ["facility"], "开放前拒因只有 facility（%s）" % str(G.why(flow, P.ONE)))
	t.check(G.host_would_allow(flow, P.ONE), "宿主方法自己的判断会放行（不看设施）")
	var g0 := G.guarded(flow, P.ONE)
	t.check(not bool(g0["ok"]) and g0["before"] == g0["after"], "副本：开放前拒、一分不扣（%s）" % str(g0["why"]))
	var c0 := int(counter["changed"])
	var s0 := G.snap(flow, P.TWO)
	var host_ok := flow.upgrade_tech(P.TWO)
	var s1 := G.snap(flow, P.TWO)
	t.check(host_ok and int(G.diff(s0, s1)["level"]) == 1 and int(G.diff(s0, s1)["insight"]) == -2, "【方法调用】开放前 upgrade_tech 照样升了一级、扣 2 见识（玩家路径触发不到）")
	t.check(int(counter["changed"]) - c0 == 1, "方法调用发了一次 meta.changed（%d）" % (int(counter["changed"]) - c0))
	var l1 := P.look(screen, P.ONE)
	t.check(l1["locked_shown"] and not l1["panel_built"], "方法调用升完，页签仍是说明板")
	# 自然开放：委托页【办理】
	var rep := flow.report_commission(P.OPENER)
	t.check(bool(rep["ok"]) and bool(rep.get("done", false)), "办理《第一份勘察记录》当场结案（%s）" % str(rep))
	t.check(flow.facility_open(G.FACILITY), "开放后 facility_open(tech) 为真")
	var l2 := P.look(screen, P.ONE)
	t.check(l2["locked_shown"], "旧页没重切：办完那一刻页签仍挂着说明板（_on_meta_changed 只刷新、不重切页）")
	screen.show_tab("expedition")
	screen.show_tab("tech")
	var l3 := P.look(screen, P.ONE)
	t.check(l3["panel_shown"] and not l3["locked_shown"] and not bool(l3["key_disabled"]), "重开页签：科技面板在、【%s】可按" % l3["key"])
	var tech = screen.get("_tech")
	tech.select(P.ONE)
	var stale: Button = tech.upgrade_button(P.ONE)
	var a := G.snap(flow, P.ONE)
	var c1 := int(counter["changed"])
	t.check(P.press(screen, P.ONE), "按【点亮】")
	var b := G.snap(flow, P.ONE)
	var d := G.diff(a, b)
	t.check(int(d["level"]) == 1 and int(d["insight"]) == -1 and int(d["funds"]) == 0, "合法点亮：级数 +1、见识 −1（%s）" % str(d))
	t.check(String(P.look(screen, P.ONE)["said"]) != "", "面板说了一句（%s）" % P.look(screen, P.ONE)["said"])
	t.check(int(counter["changed"]) - c1 >= 1, "点亮发了 meta.changed（%d 次）" % (int(counter["changed"]) - c1))
	P.press_stale(stale)
	var c2 := G.snap(flow, P.ONE)
	t.check(c2 == b, "旧键再发一次：满级拒，一分不扣、不再涨级")
	var l4 := P.look(screen, P.ONE)
	t.check(l4["key"] == "none" or bool(l4["key_disabled"]), "满级后键不在或灰着（%s）" % str(l4["key"]))
	t.check(G.why(flow, P.ONE) == ["max"], "满级拒因 max")
	P.close(game)


static func frame_granted(t: TestCase, root: Window) -> void:
	t.begin("MOD-631 对照：【直接置位】设施开放（不办委托），界面与提交判断和自然开放后一样")
	var got := P.open(root, true)
	var game = got[0]
	var flow: GameFlow = got[1]
	flow.meta.insight += 10     # 【直接置位】见识
	var screen = P.to_tech(game, flow)
	var l := P.look(screen, P.TWO)
	t.check(l["panel_shown"] and not l["locked_shown"] and not bool(l["key_disabled"]), "直接授予：页签就是科技面板、【%s】可按" % l["key"])
	var g1 := G.guarded(flow, P.TWO)
	var g2 := G.guarded(flow, P.TWO)
	var g3 := G.guarded(flow, P.TWO)
	t.check(bool(g1["ok"]) and int(G.diff(g1["before"], g1["after"])["level"]) == 1, "副本第 1 次合法：+1 级")
	t.check(bool(g2["ok"]) and int(G.diff(g2["before"], g2["after"])["insight"]) == -3, "副本第 2 次合法：第二级扣 3 见识")
	t.check(not bool(g3["ok"]) and g3["why"] == ["max"] and g3["before"] == g3["after"], "副本第 3 次：满级拒、不扣")
	t.check(flow.meta.commissions.state_of(P.OPENER) == CommissionBook.TAKEN, "委托没办，仍接着（直接授予不碰委托）")
	P.close(game)


static func frame_reload(t: TestCase, root: Window) -> void:
	t.begin("MOD-631 重开界面与存读档：开放前方法调用升的级、自然开放后的级存进档，派生 buff 读档后一致")
	var got := P.open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	flow.meta.insight += 10     # 【直接置位】见识
	flow.upgrade_tech(P.TWO)     # 【方法调用】开放前
	flow.report_commission(P.OPENER)
	var before := G.snap(flow, P.TWO)
	flow.save_meta()
	var meta2 := MetaSave.read(flow.items, flow.meta_path, flow.meta_rules, flow.tech_defs)
	t.check(meta2 != null, "读得回来")
	if meta2 != null:
		t.check(TechService.level(meta2, P.TWO) == int(before["level"]) and meta2.insight == int(before["insight"]), "级数 %d、见识 %d 原样" % [int(before["level"]), int(before["insight"])])
		var bufs: Array = []
		for x in meta2.tech_buffs:
			bufs.append(String(x))
		bufs.sort()
		t.check(bufs == before["buffs"], "派生 buff 读档后一致（%s）" % str(bufs))
		t.check(meta2.commissions.grants.has("tech"), "设施开放记进档")
	P.close(game)


static func run_core(t: TestCase) -> void:
	t.begin("MOD-631 核心：没 flow、开关")
	t.check(G.why(null, P.ONE) == ["no_flow"], "缺服务：没 flow 拒因 no_flow")
	t.check(G.on({}) and not G.on({"camp.tech_gate_check": false}), "开关默认开，写 false 才关")
