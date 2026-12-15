## P06-3 r2 战败明细（docs/collaboration/推进/发布/P06-3.md 第 4 条，C5、C11；展示沿用 3B）：
## 战败页保留简短账单和「继续」，多一枚「逐件去向」键展开可滚动的明细（已保住 / 遗失 / 不可保留 / 去向待核实）。
## 每件只进一组；只说明本次结果，不写包裹在哪、还有几次；展开、收起、滚动、继续都不改账目。没参与包裹的局不摆这枚键。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const PREFIX := "p06_parcel_ui"


static func _keys_of(groups: Array, def: ItemDef) -> Array:
	var out: Array = []
	for g: Dictionary in groups:
		for row: Dictionary in g["rows"]:
			if row["def"] == def and not out.has(g["key"]):
				out.append(g["key"])
	return out


static func _row(groups: Array, key: String, def: ItemDef) -> Dictionary:
	for g: Dictionary in groups:
		if g["key"] != key:
			continue
		for row: Dictionary in g["rows"]:
			if row["def"] == def:
				return row
	return {}


static func _group_keys(groups: Array) -> Array:
	return groups.map(func(g: Dictionary) -> String: return String(g["key"]))


static func _fresh(c: TestSupport.Content, run: RunState, skip: Array) -> ItemDef:
	var taken := skip.duplicate()
	for raw in run.board.items():
		taken.append((raw as ItemInstance).def.id)
	return Protect._small(c, taken)


static func run_four_ways(t: TestCase) -> void:
	t.begin("P06-3 r2 · 明细：甲托付 / 乙匣内送回 → 已保住；丙丁 → 遗失；试验配发的信使背囊和消耗的匣 → 不可保留；每件只进一组、不写位置和次数")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	if s["f"] == null or not s.has("box") or not s.has("messenger"):
		t.check(false, "开局、地上有匣和信使背囊")
		Support.cleanup(Protect.PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	var d1 := _fresh(c, run, [])
	var d2 := _fresh(c, run, [d1.id])
	var d3 := _fresh(c, run, [d1.id, d2.id])
	t.check(Protect._wear(run, s["messenger"]) and Protect._wear(run, box), "信使背囊和匣放上棋盘")
	var a := Entrust._on_ground(run, d1)
	var b := Entrust._on_ground(run, d2)
	t.check(Protect._into(run, a, box) and Protect._into(run, b, box), "甲乙放进匣里")
	var dd := Entrust._on_ground(run, d3)
	if d3.stackable:
		dd.set_stack(3)
	t.eq(f.remote_entrust(a.uid, String(f.remote_entrust_plan(a.uid)["key"])), "", "甲从匣中远程托付")
	run.fail(&"p06_test")
	f.resume()
	if f.result == null:
		t.check(false, "结算")
		Support.cleanup(Protect.PREFIX)
		return
	var groups := P06ParcelLedger.groups(f.result, c.items)
	t.eq(_group_keys(groups), [P06ParcelLedger.KEPT, P06ParcelLedger.LOST, P06ParcelLedger.UNKEPT], "三组，按顺序；没有待核实")
	t.eq([_keys_of(groups, d1), _keys_of(groups, d2), _keys_of(groups, d3), _keys_of(groups, box.def), _keys_of(groups, (s["messenger"] as ItemInstance).def)],
		[[P06ParcelLedger.KEPT], [P06ParcelLedger.KEPT], [P06ParcelLedger.LOST], [P06ParcelLedger.UNKEPT], [P06ParcelLedger.UNKEPT]],
		"甲乙已保住、丁遗失、匣和试验背囊不可保留，每件只在一组")
	t.eq(String(_row(groups, P06ParcelLedger.KEPT, d1).get("note", "")), UiText.t("loss_ledger.entrusted"), "甲：托付")
	t.eq(String(_row(groups, P06ParcelLedger.KEPT, d2).get("note", "")), UiText.t("loss_ledger.sacrificed"), "乙：牺牲匣送回")
	t.eq(String(_row(groups, P06ParcelLedger.LOST, d3).get("note", "")), "", "遗失行不写位置、次数或能不能找回")
	t.eq(int(_row(groups, P06ParcelLedger.LOST, d3).get("count", 0)), dd.stack_count(), "按件数（堆叠 %d）" % dd.stack_count())
	t.eq(String(_row(groups, P06ParcelLedger.UNKEPT, box.def).get("note", "")), UiText.t("loss_ledger.box"), "匣：消耗")
	var lost_rows := 0
	for g: Dictionary in groups:
		if g["key"] == P06ParcelLedger.LOST:
			for row: Dictionary in g["rows"]:
				lost_rows += int(row["count"])
	t.eq(lost_rows, P06MapParcels.count_of(P06MapParcels.of(f.meta, c.chapter.id)), "遗失组件数 = 入包件数")
	var before := f.meta.to_dict()
	P06ParcelLedger.groups(f.result, c.items)
	t.eq(f.meta.to_dict(), before, "再读一次不改账")
	Support.cleanup(Protect.PREFIX)


static func run_unverified(t: TestCase) -> void:
	t.begin("P06-3 r2 · 明细：归属不明的那件进「去向待核实」，不算遗失；没参与包裹、撤离都不列")
	var c = NodeScreens._content()
	var u: ItemDef = null
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.is_unique() and not d.is_bag and MetaState.keeps(d):
			u = d
			break
	var plain := Protect._small(c)
	if u == null or plain == null:
		t.check(false, "内容里有独一道具")
		return
	var meta := MetaState.new()
	meta.warehouse.try_add(ItemInstance.create(u), true)
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.run_id = "run-10-1"
	for def in [u, plain]:
		var inst := ItemInstance.create(def)
		r.lost_items.append(inst)
		r.destinations[inst.uid] = {"source": "found", "target": "lost"}
	r.parcel_plan = P06MapParcels.plan(r, meta, c.items, &"m")
	r.parcel_done = P06MapParcels.commit(meta, r.parcel_plan)
	var groups := P06ParcelLedger.groups(r, c.items)
	t.eq([_keys_of(groups, u), _keys_of(groups, plain)], [[P06ParcelLedger.UNVERIFIED], [P06ParcelLedger.UNVERIFIED]], "独一冲突那件待核实；同一次混进了归属不明，另一件也整笔暂缓、待核实（QA-Loss-Conflict r2）")
	var none := RunResult.new()
	none.outcome = &"defeated"
	none.lost_items = r.lost_items
	t.eq(P06ParcelLedger.groups(none, c.items), [], "没参与包裹：不列")
	r.outcome = &"extracted"
	t.eq(P06ParcelLedger.groups(r, c.items), [], "撤离不列")


static func _defeat_screen(root: Window, f: GameFlow, r: RunResult) -> Node:
	var screen = load("res://ui/game/result_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.RESULT
	root.add_child(screen)
	screen.open({"result": r})
	return screen


## 长清单：五十种各一件，都入包
static func long_result(c: TestSupport.Content) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.reason = &"vitality_depleted"
	r.run_id = "run-20-1"
	var list: Array[ItemInstance] = []
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d.is_bag or not MetaState.keeps(d) or d.is_unique() or d.is_ticket():
			continue
		var inst := ItemInstance.create(d)
		list.append(inst)
		r.destinations[inst.uid] = {"source": "found", "target": "lost"}
		if list.size() >= 50:
			break
	r.lost_items = list
	r.parcel_plan = P06MapParcels.plan(r, MetaState.new(), c.items, &"m")
	r.parcel_done = P06MapParcels.DONE_CREATED
	return r


static func frame_detail(t: TestCase, root: Window) -> void:
	t.begin("P06-3 r2 · 战败页：账单和继续照旧，「逐件去向」展开换成可滚动的明细、收起换回；展开 / 收起不改账；撤离和没参与包裹的没有这枚键")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX, 10000.0)
	f.last_absorbed = {"lit": 0}
	var screen := _defeat_screen(root, f, long_result(c))
	var toggle: Button = screen.detail_toggle()
	var panel: PanelContainer = screen.detail_panel()
	var ledger: LedgerView = screen.ledger()
	t.check(toggle != null and panel != null, "战败页有「逐件去向」键和明细")
	if toggle == null or panel == null:
		screen.queue_free()
		Support.cleanup(PREFIX)
		return
	t.eq([ledger.visible, panel.visible, toggle.text], [true, false, UiText.t("loss_ledger.show")], "先看账单，明细收着")
	t.check(toggle.offset_left > screen.continue_button().offset_right, "键在继续右边，不压继续")
	var before := f.meta.to_dict()
	toggle.pressed.emit()
	t.eq([ledger.visible, panel.visible, toggle.text], [false, true, UiText.t("loss_ledger.hide")], "展开：账单换成明细，键字换「收起」")
	t.check(not screen.continue_button().disabled, "展开时账单已全显，继续可点")
	var texts: PackedStringArray = screen.detail_texts()
	t.eq(texts.size(), 51, "一个组头 + 五十行")
	t.eq(texts[0], UiText.t("loss_ledger.lost"), "组头：遗失")
	var rows := panel.find_child("Rows", true, false) as VBoxContainer
	t.check(rows.get_combined_minimum_size().y > LedgerView.LEDGER_SIZE.y, "五十行比框高（%.0f > %.0f），要滚动" % [rows.get_combined_minimum_size().y, LedgerView.LEDGER_SIZE.y])
	toggle.pressed.emit()
	t.eq([ledger.visible, panel.visible], [true, false], "收起：换回账单")
	t.eq(f.meta.to_dict(), before, "展开、收起都不改账")
	screen.queue_free()
	var bare := RunResult.new()
	bare.outcome = &"defeated"
	bare.reason = &"vitality_depleted"
	bare.lost_items = long_result(c).lost_items
	var plain := _defeat_screen(root, f, bare)
	t.check(plain.detail_toggle() == null, "没参与包裹：不摆键")
	plain.queue_free()
	var out := RunResult.new()
	out.outcome = &"extracted"
	out.reason = &"extract"
	var ext := _defeat_screen(root, f, out)
	t.check(ext.detail_toggle() == null, "撤离：没有这枚键")
	ext.queue_free()
	UiText.lang = "en"
	var en := _defeat_screen(root, f, long_result(c))
	en.detail_toggle().pressed.emit()
	t.eq([en.detail_toggle().text, en.detail_texts()[0]], ["Hide", "Lost"], "英文：Hide / Lost")
	en.queue_free()
	UiText.lang = "zh"
	Support.cleanup(PREFIX)
