## P07-L1-19 A1 正式开局页（Godot 4.7.1，正式游戏场景，魔法废墟）：候选开关开着，三名基础角色的棋盘直接摆好三只借包，
## 「每趟借包 · 可用 N 格」；首次选人不再发首赠（不叠发）；旧档领过的首赠留在包架、可原位「换自有」；「卸下」先预览再确认、
## 「放回」「恢复推荐」；借包拖不进包架；换角色、返回基地时借包不进包架。对照：开关关着照旧发首赠、从包架摆首赠。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_expedition_bags"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


## 开局页：魔法废墟，选 [param who]（开关 [param on]）
static func _setup(root: Window, who: StringName, on: bool, old_gift := false) -> Array:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.expedition_bags = on
	if old_gift:
		var ch := _ch(flow, who)
		flow.meta.grant_starting_bags(ch, flow.items)     # 旧档：首赠早领过了，在包架上
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)
	return [g, flow, setup]


static func _ch(flow: GameFlow, who: StringName) -> CharacterDef:
	for c in flow.characters:
		if c.id == who:
			return c
	return null


static func _loans(board: GridInventory) -> Array:
	var out: Array = []
	for b in board.bags():
		if P07ExpeditionBags.is_loan(b):
			out.append(P07ExpeditionBags.slot_of(b))
	out.sort()
	return out


static func frame_first_trip(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-19 A1 · 正式开局页：开关开着、第一次选布鲁图斯 —— 棋盘摆好三只借包、可用 22 格，不发首赠；卸下先预览再确认，放回")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	t.eq(setup.character().id, &"brutus", "选了布鲁图斯")
	t.eq(_loans(setup.board), ["A", "B", "C"], "三只借包")
	t.eq([flow.meta.bag_grants.has(&"brutus"), flow.meta.rack.item_count()], [false, 0], "首赠没发（不叠发），包架空")
	var box: P07ExpeditionBagsBox = setup.loans_box()
	t.check(box != null and box.is_inside_tree(), "棋盘下有「每趟借包」")
	if box == null:
		_free(g)
		return
	var room := box.find_child("BagsRoom", true, false) as Label
	t.check(room != null and room.text.contains("22"), "写可用 22 格（%s）" % (room.text if room != null else ""))
	var sw := box.find_child("Swap_A", true, false) as Button
	t.check(sw != null and sw.disabled, "包架上没有自有包：「换自有」灰着")
	(box.find_child("Unload_C", true, false) as Button).pressed.emit()
	var ok := box.find_child("UnloadConfirm", true, false) as Button
	t.check(ok != null and not ok.disabled and box.find_child("UnloadLines", true, false) != null, "卸下先预览，确认键可按")
	t.eq(_loans(setup.board), ["A", "B", "C"], "预览不动")
	ok.pressed.emit()
	t.eq([_loans(setup.board), setup.loans_off().size(), flow.meta.rack.item_count()], [["A", "B"], 1, 0], "确认：C 下来留在这一页，不进包架")
	var back := box.find_child("PutBack_C", true, false) as Button
	t.check(back != null, "「放回」")
	if back != null:
		back.pressed.emit()
	t.eq(_loans(setup.board), ["A", "B", "C"], "放回推荐位")
	t.eq(setup._allow_drop(P07ExpeditionBags.loan_on(setup.board, "A"), flow.meta.rack), false, "借包拖不进包架")
	t.eq(setup._allow_drop(P07ExpeditionBags.loan_on(setup.board, "A"), setup.board), true, "棋盘上照常挪")
	t.eq(setup.rack_bag(P07ExpeditionBags.loan_on(setup.board, "A").uid), false, "双击收包也不收借包")
	setup.choose_character(0 if setup._characters[0].id != &"brutus" else 1)
	var leaked := 0
	for it in flow.meta.rack.items():
		if P07ExpeditionBags.is_loan(it):
			leaked += 1
	t.eq(leaked, 0, "换角色：借包不进包架")
	_free(g)


static func frame_old_gift(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-19 A1 · 旧档首赠已领：马库斯的首赠（皮革包、小包）留在包架是自有的；棋盘仍是三只借包；「换自有」把皮革包原位换上，借包留这一页；恢复推荐")
	var got := _setup(root, &"marcus", true, true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	t.eq([flow.meta.rack.count_of(&"bag_leather"), flow.meta.rack.count_of(&"bag_small")], [1, 1], "包架上是旧档首赠")
	t.eq(_loans(setup.board), ["A", "B", "C"], "棋盘仍摆借包，首赠不自动摆（不叠发）")
	var box: P07ExpeditionBagsBox = setup.loans_box()
	var room := box.find_child("BagsRoom", true, false) as Label
	t.check(room.text.contains("17"), "马库斯可用 17（军功牌自己的底板不算）")
	var sw := box.find_child("Swap_A", true, false) as Button
	t.check(not sw.disabled, "皮革槽可换")
	t.check((box.find_child("Swap_B", true, false) as Button).disabled, "长条槽：包架上没长条包，灰着")
	sw.pressed.emit()
	t.eq([_loans(setup.board), flow.meta.rack.count_of(&"bag_leather"), setup.loans_off().size()], [["B", "C"], 0, 1], "换上自有皮革包，借包 A 留这一页")
	var own := setup.board.get_item(setup.board.bags().filter(func(b: ItemInstance) -> bool: return not P07ExpeditionBags.is_loan(b))[0].uid) as ItemInstance
	t.eq([own.def.id, own.origin], [&"bag_leather", Vector2i(0, 1)], "原位 (0,1)")
	(box.find_child("BagsRestore", true, false) as Button).pressed.emit()
	t.eq([_loans(setup.board), flow.meta.rack.count_of(&"bag_leather"), setup.loans_off().size()], [["A", "B", "C"], 1, 0], "恢复推荐：借包回位，自有回包架")
	setup.cancel()
	t.eq([flow.meta.rack.count_of(&"bag_leather"), flow.meta.rack.count_of(&"bag_small"), flow.meta.rack.item_count()], [1, 1, 2], "返回基地：包架只剩自己的两只，借包没进来")
	_free(g)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-19 A1 · 开关关着：照旧第一次选人发首赠、从包架摆上棋盘，没有借包那一块")
	var got := _setup(root, &"andreus", false)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	t.eq([flow.meta.bag_grants.has(&"andreus"), _loans(setup.board), setup.loans_box()], [true, [], null], "发了首赠、没有借包")
	t.eq(setup.board.bags().size(), 2, "两只首赠皮革包在棋盘上")
	_free(g)


static func _trips(flow: GameFlow, who: String) -> int:
	return int((flow.meta.expedition_bags.get("trips", {}) as Dictionary).get(who, 0))


static func _disk(flow: GameFlow) -> MetaState:
	return MetaSave.read(flow.items, flow.meta_path)


static func frame_depart(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-19 A2 · 正式出征：取消准备、换章不记；写档失败整份退回、重试只记一次；读档继续不重记；撤离后空借包收回、装货的借包垫货，置入后不进包架仓库；下一趟第 2 趟")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	setup.choose_character(0 if setup._characters[0].id != &"brutus" else 1)     # 反复进出、换角色
	for i in setup._characters.size():
		if setup._characters[i].id == &"brutus":
			setup.choose_character(i)
	t.eq([_trips(flow, "brutus"), flow.meta.expedition_bags.get("runs", []).size()], [0, 0], "准备页来回：不记")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.meta_path))
	t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录挡住局外写入")
	t.check(not Formal.FlowSupport.depart(setup), "出发写档失败")
	t.eq([_trips(flow, "brutus"), flow.run == null], [0, true], "整份退回：没记一趟，也没进局")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.check(Formal.FlowSupport.depart(setup), "重试出发")
	var run := flow.run
	if run == null:
		_free(g)
		return
	var rec := P07ExpeditionBags.record_of(flow.meta, run.run_id)
	t.eq([_trips(flow, "brutus"), rec.get("trip"), rec.get("slots")], [1, 1, ["A", "B", "C"]], "记一趟：第 1 趟带 A、B、C")
	t.eq(_disk(flow).expedition_bags, flow.meta.expedition_bags, "盘上同一份")
	t.eq(_loans(run.board), ["A", "B", "C"], "局内棋盘上是这三只借包（带标记）")
	var a := P07ExpeditionBags.loan_on(run.board, "A")
	var knife := ItemInstance.create(flow.items.get_def(&"knife"))
	t.check(a != null and run.board.place(knife, a.origin, 0), "小刀放进借包 A")
	t.check(flow.save(), "局内存档")
	var run_id := run.run_id
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	f2.settings.expedition_bags = true
	t.check(f2.continue_run(), "读档继续同一局")
	if f2.run == null:
		_free(g2)
		return
	t.eq([f2.run.run_id, _trips(f2, "brutus"), f2.meta.expedition_bags.get("runs", []).size()], [run_id, 1, 1], "读档：不重记")
	t.eq(_loans(f2.run.board), ["A", "B", "C"], "借包标记随局内档存读")
	f2.run.force_extract()
	f2.resume()
	var back := f2.meta.board
	t.check(back != null, "带回来的棋盘")
	if back != null:
		t.eq(_loans(back), ["A"], "空借包 B、C 收回，A 垫着小刀")
	var leaked := 0
	for it in f2.meta.rack.items() + f2.meta.warehouse.items():
		if P07ExpeditionBags.is_loan(it):
			leaked += 1
	t.eq([leaked, int(f2.meta.codex.get("bag_small", 0))], [0, 0], "借包不进包架仓库、不补图鉴")
	var knives := func() -> int: return f2.meta.warehouse.items().filter(func(i: Variant) -> bool: return (i as ItemInstance).def.id == &"knife").size()
	var had: int = knives.call()
	var out := f2.meta.store_all()
	t.eq([int(out["left"]), f2.meta.has_pending_board()], [0, false], "一键置入：小刀入库、借包收回，棋盘清空")
	t.eq(int(knives.call()), had + 1, "小刀进了仓库（%d → %d）" % [had, int(knives.call())])
	f2.new_run()
	var s2 = g2.base()
	for i in s2._chapters.size():
		if s2._chapters[i].id == &"free_mode":
			s2.choose_chapter(i)
	for i in s2._characters.size():
		if s2._characters[i].id == &"brutus":
			s2.choose_character(i)
	var tag := P07ExpeditionBags.tag_of(P07ExpeditionBags.loan_on(s2.board, "A"))
	t.eq(tag, "t2:A", "下一趟准备页：第 2 趟的借包")
	t.check(Formal.FlowSupport.depart(s2), "第二趟出发")
	t.eq(_trips(f2, "brutus"), 2, "第 2 趟记上")
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)
