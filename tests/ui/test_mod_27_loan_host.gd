## MOD-27（Godot 4.7.1，正式游戏场景）：借包从准备页接到真实出发 ——
## 准备页、换包框、出发判定、begin 读同一有效值（GameFlow.loan_eff）；开发覆盖只关、不改内存原配置、不写设置文件；
## 关新借仍摆自有包，首赠只发一次；原出发不加确认，按「出发」那一刻的判定提交：情况变了先拒，只在借包有无 / 角色 / 章变了时重摆；
## 写档失败整份退回、同一判定可重交，成功后再交不出发；二次登录后旧判定不算数；停用后本趟借包照样收回
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const R := preload("res://core/run/mod_16/mod16_loan_rules.gd")
const D := preload("res://core/run/mod_16/mod16_loan_depart.gd")
const G := preload("res://core/run/mod_27/mod27_loan_gate.gd")
const PREFIX := "mod_27_loan"
const OFF := {K.KEY: false}


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _pick(setup, who: StringName) -> void:
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)


static func _page(g: Node, who: StringName):
	var flow: GameFlow = g.flow
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	_pick(setup, who)
	return setup


static func _setup(root: Window, who: StringName, on: bool, dev := {}, keep := false) -> Array:
	var g := Formal.game(root, PREFIX, keep)
	var flow: GameFlow = g.flow
	flow.settings.expedition_bags = on
	flow.loan_dev = dev.duplicate()
	return [g, flow, _page(g, who)]


static func _trips(flow: GameFlow, who: String) -> int:
	return int((flow.meta.expedition_bags.get("trips", {}) as Dictionary).get(who, 0))


static func _loans(board: GridInventory) -> Array:
	var out: Array = []
	if board != null:
		for it in board.items():
			if P07ExpeditionBags.is_loan(it as ItemInstance):
				out.append(P07ExpeditionBags.slot_of(it as ItemInstance))
	out.sort()
	return out


static func _own(flow: GameFlow, board: GridInventory) -> Array:
	var out: Array = []
	for it in flow.meta.warehouse.items() + flow.meta.rack.items() + (board.items() if board != null else []):
		if not P07ExpeditionBags.is_loan(it as ItemInstance) and not (it as ItemInstance).is_pinned():
			out.append((it as ItemInstance).uid)
	out.sort()
	return out


static func _go(setup) -> bool:
	return Formal.FlowSupport.depart(setup)


static func frame_one_value(t: TestCase, root: Window) -> void:
	t.begin("MOD-27 A1 · 一个有效值：三名适格角色、教程、其他角色、坏值、开发覆盖；准备页与 begin 同读")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var chap: ChapterDef = setup.chapter()
	for c in flow.characters:
		t.eq([setup.loans_on(c), flow.loan_on(c, chap)], [true, true], "开着：%s 准备页与 flow 同为开" % c.id)
	var tut: ChapterDef = flow.tutorial_chapters()[0] if not flow.tutorial_chapters().is_empty() else null
	if tut != null:
		t.eq(flow.loan_eff(flow.characters[0], tut)["why"], K.WHY_TUTORIAL, "教程章不借")
	var other := CharacterDef.new()
	other.id = &"mod27_other"
	t.eq(flow.loan_eff(other, chap)["why"], K.WHY_ROLE, "其他角色不借")
	flow.loan_switch = func() -> Variant: return "yes"
	var bad := flow.loan_eff(flow.characters[0], chap)
	t.eq([bad["on"], bad["why"], (bad["cfg"]["notes"] as Array).has(K.NOTE_RULE_BAD)], [false, K.WHY_RULE_OFF, true], "坏原配置值：按原版关")
	flow.loan_switch = Callable()
	flow.loan_dev = {K.KEY: "maybe"}
	t.eq(flow.loan_on(flow.characters[0], chap), true, "坏覆盖值：忽略，照原配置")
	flow.loan_dev = {K.KEY: true}
	flow.settings.expedition_bags = false
	t.eq(flow.loan_on(flow.characters[0], chap), false, "覆盖「开」不绕过原配置关")
	flow.settings.expedition_bags = true
	flow.loan_dev = OFF.duplicate()
	t.eq([flow.loan_eff(flow.characters[0], chap)["why"], flow.settings.expedition_bags], [K.WHY_DEV_OFF, true], "覆盖关：有效值关，内存原配置不动")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_dev_off_depart(t: TestCase, root: Window) -> void:
	t.begin("MOD-27 A1 · 开发覆盖关：准备页摆自有包、首赠只发一次；出发不记趟；原配置与设置文件不动；下一页不再发首赠")
	var got := _setup(root, &"brutus", true, OFF)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var md5 := FileAccess.get_md5(flow.settings_path)
	t.eq([setup.loans_box() == null, _loans(setup.board)], [true, []], "没有借包框、棋盘没有借包")
	t.check(not setup.board.bags().is_empty(), "自有包摆上了")
	var grants := flow.meta.bag_grants.duplicate(true)
	t.check(grants.has(&"brutus") or grants.has("brutus"), "首赠发过（记在账号）")
	var tk: Dictionary = setup.loan_ticket()
	t.eq([tk["on"], tk["why"], tk["slots"]], [false, K.WHY_DEV_OFF, []], "出发判定：关，原因 dev_off")
	t.check(_go(setup), "出发")
	t.eq([_trips(flow, "brutus"), flow.settings.expedition_bags, FileAccess.get_md5(flow.settings_path)], [0, true, md5],
		"不记趟；内存原配置仍开；设置文件一字不动")
	flow.run.force_extract()
	flow.resume()
	flow.meta.store_all()
	var s2 = _page(g, &"brutus")
	t.eq([flow.meta.bag_grants, s2.loans_box() == null], [grants, true], "下一页：首赠不再发，仍没有借包")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_box_off(t: TestCase, root: Window) -> void:
	t.begin("MOD-27 A1 · 换包框读有效值：中途关新借，五种动作都拒绝、棋盘一格不动；旧回调（不给有效值）照原样能用")
	var got := _setup(root, &"marcus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var box: P07ExpeditionBagsBox = setup.loans_box()
	t.check(box != null, "开着：有借包框")
	if box == null:
		_free(g)
		return
	t.eq(box.eff()["on"], true, "框读到开")
	flow.loan_dev = OFF.duplicate()
	var snap := R.snapshot(setup.board, flow.meta, setup.loans_off())
	var res := [box.unload("C"), box.put_back("C"), box.restore(), box.swap("A")]
	t.eq(res, [false, false, false, false], "卸下 / 放回 / 恢复 / 换自有都拒绝")
	t.eq(R.step(box.eff(), setup.board, setup.character(), flow.meta, flow.items, setup.loans_off(), "preview", ["C"])["why"], R.WHY_OFF, "预览也拒绝")
	t.eq(R.snapshot(setup.board, flow.meta, setup.loans_off()), snap, "棋盘、包架、卸下的一格不动")
	t.eq(box._note, G.tx("off"), "框里写一句「这一趟不借包」")
	flow.loan_dev = {}
	var legacy := P07ExpeditionBagsBox.new(flow, setup.board, setup.character(), setup.loans_off())
	t.eq(legacy.eff()["on"], true, "旧回调：按开着走")
	t.check(legacy.unload("C"), "旧回调卸下 C")
	legacy.free()
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("MOD-27 A2 · 按「出发」那一刻的判定提交：挪了东西只拒不重摆；关新借拒绝并按有效值重摆，自有物一件不少；关着出发不记趟")
	var got := _setup(root, &"andreus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var own0 := _own(flow, setup.board)
	var tk: Dictionary = setup.loan_ticket()
	t.check(setup.loans_box().unload("C"), "判定后卸下 C")
	var snap := R.snapshot(setup.board, flow.meta, setup.loans_off())
	var r1: Dictionary = setup.submit(tk)
	t.eq([r1["ok"], r1["why"], flow.run == null], [false, D.W_LAYOUT, true], "挪了：拒绝，不出发")
	t.eq(R.snapshot(setup.board, flow.meta, setup.loans_off()), snap, "只拒不重摆")
	tk = setup.loan_ticket()
	flow.loan_dev = OFF.duplicate()
	var r2: Dictionary = setup.submit(tk)
	t.eq([r2["why"], flow.run == null, _trips(flow, "andreus")], [D.W_SWITCH, true, 0], "关了新借：拒绝，不扣趟次")
	t.eq([_loans(setup.board), setup.loans_box() == null, setup.loans_off().is_empty()], [[], true, true], "按有效值重摆：没有借包")
	t.eq(_own(flow, setup.board).filter(func(u: Variant) -> bool: return own0.has(u)), own0, "原有自有物一件不少")
	var r3: Dictionary = setup.submit(setup.loan_ticket())
	t.eq([r3["ok"], _trips(flow, "andreus"), flow.meta.expedition_bags.get("runs", []).size()], [true, 0, 0], "关着出发：不记趟")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_rollback_resend(t: TestCase, root: Window) -> void:
	t.begin("MOD-27 A2 · 写档失败整份退回、同一判定可重交；成功后再交不出发；二次登录后旧判定不算数；停用后本趟借包照样收回")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var tk: Dictionary = setup.loan_ticket()
	t.eq([tk["on"], tk["slots"], tk["trip"], tk["run_id"]], [true, ["A", "B", "C"], 1, ""], "判定：开着，A/B/C，第 1 趟")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.meta_path))
	t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录挡住局外写入")
	var bad: Dictionary = setup.submit(tk)
	t.eq([bad["ok"], bad["why"], _trips(flow, "brutus")], [false, "begin", 0], "写档失败：没记趟")
	t.eq(G.why(tk, setup.loan_ticket()), "", "退回后同一判定仍算数")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	var ok: Dictionary = setup.submit(tk)
	t.eq([ok["ok"], _trips(flow, "brutus"), _loans(flow.run.board if flow.run != null else null)], [true, 1, ["A", "B", "C"]], "重交：出发，记一趟")
	var run_id := flow.run.run_id if flow.run != null else ""
	var again: Dictionary = setup.submit(tk)
	t.eq([again["ok"], again["why"], flow.run.run_id if flow.run != null else "", _trips(flow, "brutus")], [false, G.W_IN_RUN, run_id, 1],
		"同一判定再交：不出发、不多记")
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	f2.settings.expedition_bags = true
	t.check(f2.continue_run(), "二次登录：读档继续")
	t.eq(G.why(tk, G.ticket(f2, null, null, null, [])), G.W_IN_RUN, "旧判定不算数（不靠窗口里的记录）")
	f2.loan_dev = OFF.duplicate()
	f2.run.force_extract()
	f2.resume()
	var leaked := 0
	for it in f2.meta.rack.items() + f2.meta.warehouse.items():
		if P07ExpeditionBags.is_loan(it):
			leaked += 1
	t.eq(leaked, 0, "停用后撤离：借包不进包架仓库")
	f2.meta.store_all()
	var s2 = _page(g2, &"brutus")
	t.eq([s2.loans_box() == null, _loans(s2.board), _trips(f2, "brutus")], [true, [], 1], "下一趟：停用着不再借")
	var old2: Dictionary = s2.loan_ticket()
	f2.loan_dev = {}
	var r: Dictionary = s2.submit(old2)
	t.eq([r["ok"], r["why"], _loans(s2.board)], [false, D.W_SWITCH, ["A", "B", "C"]], "重新打开：旧判定作废，重摆第 2 趟借包")
	t.eq(P07ExpeditionBags.tag_of(P07ExpeditionBags.loan_on(s2.board, "A")), "t2:A", "第 2 趟")
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)
