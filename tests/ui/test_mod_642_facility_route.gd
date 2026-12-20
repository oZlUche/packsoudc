## MOD-642：委托开放设施时说明板与跳转按钮的实际去向。纯算副本（只在看着那个设施时换内容）与资源快照；
## 真实基地屏（新档、门控开着、科技没开）：同一帧里按键发 pressed（【按键】，鼠标 / 键盘的真实输入在 tools/mod_642_route_table.gd 等帧排版后跑）；
## 直接调用 flow.report_commission 单列（【直接调用】，玩家点不到）。
extends RefCounted

const Run := preload("res://tools/mod_642_route_run.gd")


static func run_expect(t: TestCase) -> void:
	t.begin("MOD-642 副本：只在看着那个设施时换内容")
	t.eq(Mod642RouteCheck.expect("tech", &"tech", true), Mod642RouteCheck.SHOW_PANEL, "看着科技、开了 → 面板")
	t.eq(Mod642RouteCheck.expect("tech", &"tech", false), Mod642RouteCheck.SHOW_LOCKED, "看着科技、没开 → 说明板")
	t.eq(Mod642RouteCheck.expect("commissions", &"tech", true), Mod642RouteCheck.SHOW_SAME, "看着委托页 → 不动")
	t.check(Mod642RouteCheck.agrees("warehouse", &"tech", true, "warehouse"), "别的页一律算一致")
	t.check(not Mod642RouteCheck.agrees("tech", &"tech", true, "locked"), "开了还挂说明板 = 不一致")
	t.eq(Mod642RouteCheck.opener(&"tech"), &"society_first_survey", "科技由《第一份勘察记录》开")
	t.eq(Mod642RouteCheck.opener(&"nowhere"), &"", "没有开它的委托")
	t.eq(Mod642RouteCheck.diff({"funds": 3, "x": [1]}, {"funds": 5, "x": [1], "y": 1}), {"funds": 2, "y": [null, 1]}, "差：数字给差值，新键给前后")


static func frame_opens(t: TestCase, root: Window) -> void:
	var d: Object = Run.open(root, "mod642_t_opens", "zh")
	d.tab("tech")
	var l: Dictionary = d.look("tech")
	t.check(l["shown"] == "locked" and int(l["papers"]) == 1 and int(l["go_keys"]) == 1, "没开：科技页是说明板，一张纸一颗【去办】")
	var go: Button = d.key("LockedGo")
	t.check(d.press("LockedGo"), "【按键】【去办】")
	l = d.look("go")
	t.eq(String(l["page"]), "commissions", "【去办】→ 委托页")
	t.eq(String(d.screen.get("_commissions").call("sub")), "story", "落在剧情子页")
	var fin: Button = d.story_key(d.opener())
	t.check(fin != null and String(fin.name) == "Finish_society_first_survey", "剧情页有《第一份勘察记录》的【完成】")
	if fin == null:
		d.close()
		return
	var s0: Dictionary = Mod642RouteCheck.snap(d.flow.meta)
	var ch0: int = d.changed
	fin.pressed.emit()
	l = d.look("finish")
	t.check(bool(l["open"]) and l["page"] == "tech" and l["shown"] == "panel", "【完成】：科技开了，跳回科技面板")
	t.check(bool(l["agree"]), "副本一致")
	t.check(String(l["notice"]) != "", "告示说了一句开放（%s）" % l["notice"])
	var dd := Mod642RouteCheck.diff(s0, Mod642RouteCheck.snap(d.flow.meta))
	t.eq(dd.get("rep"), [{}, {"society": 10}], "学会声望 +10（一次）")
	t.eq(int(d.changed) - ch0, 1, "meta.changed 一次")
	var s1: Dictionary = Mod642RouteCheck.snap(d.flow.meta)
	if is_instance_valid(fin):
		fin.pressed.emit()
	t.eq(Mod642RouteCheck.diff(s1, Mod642RouteCheck.snap(d.flow.meta)), {}, "旧【完成】键再发：不重复领奖")
	t.eq(String(d.look("stale finish")["page"]), "tech", "旧【完成】键不抢页")
	t.check(go != null and is_instance_valid(go) and not go.is_visible_in_tree(), "开放后旧【去办】还在树里但藏着（玩家点不到）")
	d.tab("commissions")
	d.tab("tech")
	l = d.look("reopen")
	t.check(l["shown"] == "panel" and int(l["papers"]) == 0 and int(l["go_keys"]) == 0, "重开科技页签：面板，没有说明板和【去办】")
	d.close()


static func frame_pending_and_other(t: TestCase, root: Window) -> void:
	var d: Object = Run.open(root, "mod642_t_other", "zh")
	d.tab("tech")
	d.press("LockedGo")
	d.tab("tech")
	var l: Dictionary = d.look("back")
	t.check(l["shown"] == "locked" and not bool(l["open"]) and int(l["changed"]) == d.changed, "未结案回科技：还是说明板")
	d.press("LockedGo")
	var ob: Button = d.story_key(Mod642RouteCheck.opener(&"market"))
	t.check(ob != null, "剧情页有开集市那份的键")
	if ob != null:
		ob.pressed.emit()
		l = d.look("other")
		t.check(l["page"] == "market" and not bool(l["open"]), "办开集市那份：跳到集市，科技仍没开")
	d.tab("tech")
	l = d.look("tech again")
	t.check(l["shown"] == "locked" and bool(l["agree"]), "回科技：说明板，副本一致")
	d.close()


static func frame_already_and_direct(t: TestCase, root: Window) -> void:
	var a: Object = Run.open(root, "mod642_t_already", "en", true)
	a.tab("tech")
	var l: Dictionary = a.look("tech")
	t.check(l["shown"] == "panel" and int(l["papers_all"]) == 0, "已开放（【直接置位】）：科技页签直接是面板，从没建过说明板")
	a.tab("commissions")
	t.check(a.press("Go_tech"), "剧情页设施行【去看看】")
	t.eq(String(a.look("go")["shown"]), "panel", "【去看看】→ 科技面板")
	a.close()
	var d: Object = Run.open(root, "mod642_t_direct", "zh")
	d.tab("tech")
	var rep: Dictionary = d.flow.report_commission(d.opener())
	t.check(bool(rep.get("ok")) and bool(rep.get("done")), "【直接调用】report_commission 办成")
	l = d.look("direct")
	t.check(bool(l["open"]) and l["shown"] == "locked" and not bool(l["agree"]),
		"【直接调用】发现：看着科技说明板时开放，页不重切（副本要面板）；玩家路径点不到")
	d.tab("commissions")
	d.tab("tech")
	t.eq(String(d.look("reopen")["shown"]), "panel", "切走再切回：面板")
	d.close()
