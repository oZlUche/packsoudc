## NOTE-02 六种新纸条，从真实页面走：出征页摆上借来的货捆（和工具箱互不相干）、带着餐食出发、休息点的选项、
## 左上石板和撤离确认框写指定的撤离点、铁匠铺点两种做法、委托页【换一张】
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const N2 := preload("res://tests/run/test_note_02.gd")
const Slate := preload("res://ui/hud/widgets/status_slate_widget.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const S05 := preload("res://tests/ui/test_p05_smithy_ui.gd")


## 手头接着 [param fids] 的新条，去的是固定地图
static func hold(flow: GameFlow, fids: Array) -> void:
	var book := flow.meta.commissions
	for i in flow.chapters.size():
		if flow.chapters[i].id == &"free_mode":
			flow.chapters[i] = TestSupport.on_map(flow.chapters[i], "rest_two_exits")
	book.board_init = true
	book.pins = ["", "", "", "", "", ""]
	for i in fids.size():
		var nid := "note_%d" % (i + 1)
		book.arrived[fids[i]] = 0
		book.notes[nid] = SecondNotes.note_of(fids[i], N2._orig(fids[i]))
		book.pins[i] = nid
		book.note_seq = i + 1
		Commissions.take(book, Commissions.def(StringName(nid)))


static func rest_option(flow: GameFlow) -> int:
	var opts: Array = flow.event_defs[&"rest_default"].options
	for i in opts.size():
		if opts[i].requires.any(func(c: EventCondition) -> bool: return c is CommissionReady and c.action == CommissionModule.DONATE):
			return i
	return -1


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("NOTE-02 · 出征页摆上货捆、带上餐食，休息点留一份，从指定的撤离点回来：三张都能交")
	var game = TF._game(root, {"legion": 25, "cartographers": 25, "greylamp": 25})
	var flow: GameFlow = game.flow
	hold(flow, ["legion", "cartographers", "greylamp"])
	t.eq(flow.meta.commissions.taken().size(), 3, "手头三张")
	var setup = TF._setup(game)
	var parcel: ItemInstance = setup._parcel()
	t.not_null(parcel, "棋盘上摆着借来的货捆")
	if parcel == null:
		TF._close(game)
		return
	t.eq(parcel.def.cell_count(), 2, "占 2 格")
	t.check(not setup.carried().has(parcel) and not setup.carry_out(parcel.uid) and not setup._allow_drop(parcel, flow.meta.warehouse), "不算自己带的，进不了仓库")
	t.check(setup.choose_specialty(&"legion") and setup._loan_box() != null and setup._parcel() == parcel, "和工具箱各占各的")
	setup.choose_specialty(&"")
	t.check(setup._loan_box() == null and setup._parcel() == parcel, "专精换掉，货捆还在")
	var meal := TF._bring(setup, &"dried_fruit")
	t.not_null(meal, "带上一份普通餐食")
	var run := TF._depart(t, game, setup)
	t.check(CommissionModule.of(run).holds_parcel(), "货捆进了局")
	t.eq(Names.of(CommissionModule.of(run).spare_meal().def) if CommissionModule.of(run).spare_meal() != null else "", Names.of(meal.def), "认得是自己带的")
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(1)
		TF.Support.skip_opening_pick(game.base(), run)
	var way: Dictionary = CommissionModule.of(run).ways()[0]
	t.check(Slate.way_text(game.base(), way).contains("2"), "石板写方位和步数：%s" % Slate.way_text(game.base(), way))
	t.check(run.travel.step_to(2), "走到休息点")
	var at := rest_option(flow)
	t.check(at >= 0, "休息点有这一项")
	var opt: EventOption = flow.event_defs[&"rest_default"].options[at]
	t.eq(TextTemplate.render(Names.pick(opt.labels, opt.label), TextTemplate.context_for(run, run.current_node())).contains(Names.of(meal.def)), true, "写着留下哪一份")
	run.events.handle(run.current_node())
	t.check(run.hooks.commission_can(CommissionModule.DONATE, run.current_node()), "能留")
	run.events.choose(at)
	t.eq(CommissionModule.of(run).progress(&"note_3", 0), 1, "留下了")
	for n in [int(way["to"]), 7 - int(way["to"])]:
		var said: String = TextTemplate.context_for(run, run.map.get_node(n))["extract_way_line"]
		t.eq(said, UiText.t("event.way_here" if n == int(way["to"]) else "event.way_other"), "撤离页写是不是这一处")
	run.travel.current_id = int(way["to"])
	flow.run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	for nid in [&"note_1", &"note_2", &"note_3"]:
		t.eq(flow.meta.commissions.state_of(nid), CommissionBook.READY, "%s 能交" % nid)
	flow.finish_result()
	setup = TF._setup(game)
	t.check(setup._parcel() == null, "交完就不再摆货捆")
	TF._close(game)


static func frame_smithy(t: TestCase, root: Window) -> void:
	t.begin("NOTE-02 · 铁匠铺：短剑的「尘制」「真料」各点一次就记上，仓库和钱不动")
	var f := W178._flow()
	S05._ready(f)
	f.meta.commissions.grants["alchemy"] = true
	f.meta.commissions.arrived["society"] = 0
	f.meta.commissions.rep["society"] = 60
	hold(f, ["society"])
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	p.open_recipe(&"smith_shortsword")
	var had := [f.meta.funds, f.meta.dust]
	var sc: ForgeDrawer = p.drawer()
	sc.options.mode_key(StandardCraft.MODE_DUST).pressed.emit()
	t.eq(f.meta.commissions.state_of(&"note_1"), CommissionBook.TAKEN, "只看了一种")
	sc.options.mode_key(StandardCraft.MODE_REAL).pressed.emit()
	t.eq(f.meta.commissions.state_of(&"note_1"), CommissionBook.READY, "两种都看了")
	t.eq([f.meta.funds, f.meta.dust], had, "没扣东西")
	s.queue_free()
	W178._cleanup()


static func frame_swap(t: TestCase, root: Window) -> void:
	t.begin("NOTE-02 · 委托页：办不成的有【换一张】，办得成的是【放弃】；说明写免费换回")
	var f := W178._flow()
	S05._ready(f)
	N2.J._open_all(f.meta, 60)
	hold(f, ["pantheon", "greylamp"])
	f.meta.commissions.rep["pantheon"] = 0
	var s: Control = W178._screen(f, root)
	s.show_tab("commissions")
	var p = s.commission_panel()
	p.show_sub("regular")
	var key: Control = p.find_child("Swap_note_1", true, false)
	t.not_null(key, "没有重选次数：能换")
	t.check(p.find_child("Swap_note_2", true, false) == null and p.find_child("Abandon_note_2", true, false) != null, "办得成的照旧")
	if key != null:
		t.eq(key.tooltip_text, UiText.t("commission.swap_back_tip"), "说明")
	t.eq(N2.J.Bare.audit(p, "note02"), [] as Array[String], "字不裸")
	p.last_sub = "story"
	s.queue_free()
	W178._cleanup()
