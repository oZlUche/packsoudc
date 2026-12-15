## P06-3B 战败后能查到每件物品的去向（docs/collaboration/推进/发布/P06-3B.md，C1、C3～C5、C11）：
## 战败页保留简短账单和「继续」，多一枚「逐件去向」键展开可滚动的明细（已保住 / 可追索 / 已损失 / 去向待核实）。
## 只读这一次结算和实际入账；每件只进一组，同名不同去向分开，堆叠显示件数；展开、收起、滚动、继续都不改账目。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const PREFIX := "p06_protect"


## [param groups] 里含 [param def] 的组键（按出现的组，一组只记一次）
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


## 1×1、能进局外、不是包，跳过 [param skip] 里的 id 和开局装备里有的
static func _fresh(c: TestSupport.Content, run: RunState, skip: Array) -> ItemDef:
	var taken := skip.duplicate()
	for raw in run.board.items():
		taken.append((raw as ItemInstance).def.id)
	return Protect._small(c, taken)


## 甲托付、乙匣内送回、丙进遗失行囊、丁普通损失、匣消耗 —— 一局里四种去向都有
static func run_four_ways(t: TestCase) -> void:
	t.begin("P06-3B · 甲托付 / 乙匣内送回 / 丙可追索 / 丁未保护 + 匣消耗：各进一组、只进一组，按「已保住 → 可追索 → 已损失」排")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var gear := LostPack._gear(c)
	if s["f"] == null or not s.has("box") or not s.has("messenger") or gear.is_empty():
		t.check(false, "开局、地上有匣和信使背囊、名单里有装备")
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	var d1 := _fresh(c, run, [])
	var d2 := _fresh(c, run, [d1.id] if d1 != null else [])
	var d3 := _fresh(c, run, [d1.id, d2.id] if d1 != null and d2 != null else [])
	if d1 == null or d2 == null or d3 == null:
		t.check(false, "有三种开局没带的 1×1")
		Support.cleanup(PREFIX)
		return
	t.check(Protect._wear(run, s["messenger"]) and Protect._wear(run, box), "信使背囊和匣放上棋盘")
	var a := Entrust._on_ground(run, d1)
	var b := Entrust._on_ground(run, d2)
	t.check(Protect._into(run, a, box) and Protect._into(run, b, box), "甲乙放进匣里")
	var cc := Entrust._on_ground(run, gear[0])
	var dd := Entrust._on_ground(run, d3)
	if d3.stackable:
		dd.set_stack(3)
	f.lost_pack_rules = {"eligible": [String(cc.def.id)], "chances": 3}
	var plan := f.remote_entrust_plan(a.uid)
	t.eq(f.remote_entrust(a.uid, String(plan["key"])), "", "甲从匣中远程托付")
	run.fail(&"p06_test")
	f.resume()
	if f.result == null:
		t.check(false, "结算")
		Support.cleanup(PREFIX)
		return
	var groups := P06LossLedger.groups(f.result, f.meta, c.items, f.lost_pack_rules["eligible"])
	t.eq(_group_keys(groups), [P06LossLedger.KEPT, P06LossLedger.RECOVERABLE, P06LossLedger.LOST], "三组，按顺序；没有待核实")
	t.eq([_keys_of(groups, d1), _keys_of(groups, d2), _keys_of(groups, gear[0]), _keys_of(groups, d3), _keys_of(groups, box.def)],
		[[P06LossLedger.KEPT], [P06LossLedger.KEPT], [P06LossLedger.RECOVERABLE], [P06LossLedger.LOST], [P06LossLedger.LOST]],
		"甲乙已保住、丙可追索、丁和匣已损失，每件只在一组")
	var arrived := UiText.t("loss_ledger.arrived")
	t.eq(String(_row(groups, P06LossLedger.KEPT, d1).get("note", "")), UiText.t("loss_ledger.entrusted") + " · " + arrived, "甲：托付 · 已到账")
	t.eq(String(_row(groups, P06LossLedger.KEPT, d2).get("note", "")), UiText.t("loss_ledger.sacrificed") + " · " + arrived, "乙：牺牲匣送回 · 已到账")
	var pack := _row(groups, P06LossLedger.RECOVERABLE, gear[0])
	t.eq(String(pack.get("note", "")), UiText.t("loss_ledger.pack") % [f.result.chapter_name, int(f.meta.lost_pack["danger"]), 3],
		"丙：章节、危险、3 次机会、找回后仍要带出")
	t.eq(int(_row(groups, P06LossLedger.LOST, d3).get("count", 0)), dd.stack_count(), "丁按件数（堆叠 %d）" % dd.stack_count())
	t.eq(String(_row(groups, P06LossLedger.LOST, d3).get("note", "")), UiText.t("loss_ledger.unprotected"), "丁：没有保护")
	t.eq(String(_row(groups, P06LossLedger.LOST, box.def).get("note", "")), UiText.t("loss_ledger.box"), "匣：消耗")
	var meta_before := f.meta.to_dict()
	P06LossLedger.groups(f.result, f.meta, c.items, f.lost_pack_rules["eligible"])
	t.eq(f.meta.to_dict(), meta_before, "再读一次不改账")
	t.eq(P06LossLedger.groups(f.result, f.meta, c.items, []).size(), groups.size(), "名单只影响说明，不影响分组")
	Support.cleanup(PREFIX)


## 无候选 / 旧记录再败 / 双匣
static func run_compare(t: TestCase) -> void:
	t.begin("P06-3B · 对照：无候选全算未保护；已有旧行囊再败单独提示、旧件不算进这次；两只匣只消耗一只，另一只照常损失")
	var c = NodeScreens._content()
	var gear := LostPack._gear(c)
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	Entrust._on_ground(s["run"], gear[0])
	f.lost_pack_rules = {"eligible": [], "chances": 3}
	s["run"].fail(&"p06_test")
	f.resume()
	var groups := P06LossLedger.groups(f.result, f.meta, c.items, [])
	t.eq(_keys_of(groups, gear[0]), [P06LossLedger.LOST], "无候选：那件装备已损失")
	t.eq(String(_row(groups, P06LossLedger.LOST, gear[0]).get("note", "")), UiText.t("loss_ledger.unprotected"), "无候选：标「没有保护」")
	t.check(not _group_keys(groups).has(P06LossLedger.RECOVERABLE), "无候选：没有可追索组")
	Support.cleanup(PREFIX)

	s = Protect._start(c)
	f = s["f"]
	Entrust._on_ground(s["run"], gear[0])
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	s["run"].fail(&"p06_test")
	f.resume()
	f.meta.board = null
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.pick_spawn(run.map.entry_ids[0])
	Entrust._on_ground(run, gear[0])
	run.fail(&"p06_test")
	f.resume()
	groups = P06LossLedger.groups(f.result, f.meta, c.items, f.lost_pack_rules["eligible"])
	var rec: Dictionary = (groups.filter(func(g: Dictionary) -> bool: return g["key"] == P06LossLedger.RECOVERABLE).front() as Dictionary) \
		if _group_keys(groups).has(P06LossLedger.RECOVERABLE) else {}
	t.eq((rec.get("rows", []) as Array).map(func(r: Dictionary) -> String: return P06LossLedger.row_text(r)), [UiText.t("loss_ledger.pack_old")],
		"再败：可追索只有一行「旧行囊还在、这次没新增」，不把旧件列进来")
	t.eq(_keys_of(groups, gear[0]), [P06LossLedger.LOST], "这次那件已损失")
	t.eq(String(_row(groups, P06LossLedger.LOST, gear[0]).get("note", "")), UiText.t("loss_ledger.not_picked"), "标「没入选」")
	Support.cleanup(PREFIX)

	s = Protect._start(c)
	f = s["f"]
	run = s["run"]
	var box: ItemInstance = s.get("box", null)
	if box == null or not s.has("messenger"):
		t.check(false, "地上有匣")
		Support.cleanup(PREFIX)
		return
	var box2 := Entrust._on_ground(run, box.def)
	t.check(Protect._wear(run, s["messenger"]) and Protect._wear(run, box) and Protect._wear(run, box2), "两只匣都放上棋盘")
	f.lost_pack_rules = {"eligible": [], "chances": 3}
	run.fail(&"p06_test")
	f.resume()
	groups = P06LossLedger.groups(f.result, f.meta, c.items, [])
	var lost: Array = (groups.filter(func(g: Dictionary) -> bool: return g["key"] == P06LossLedger.LOST).front() as Dictionary)["rows"]
	var box_rows := lost.filter(func(r: Dictionary) -> bool: return r["def"] == box.def)
	t.eq(box_rows.map(func(r: Dictionary) -> Array: return [String(r["note"]), int(r["count"])]),
		[[UiText.t("loss_ledger.box"), 1], [UiText.t("loss_ledger.unprotected"), 1]], "同名不同去向分两行：一只消耗、一只未保护")
	Support.cleanup(PREFIX)


## 合成的结算：待领、同名合并、归属对不上、清单对不上
static func run_synthetic(t: TestCase) -> void:
	t.begin("P06-3B · 仓满待领 / 同名同因合并按件数 / 选中却归属对不上进待核实 / 去向不认识的计入待核实；撤离不列")
	var c = NodeScreens._content()
	var gear := LostPack._gear(c)
	var small: ItemDef = Protect._small(c, [])
	var meta := MetaState.new()
	meta.board = GridInventory.new(Vector2i(4, 3), 0, false)
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.run_id = "syn"
	var a := ItemInstance.create(small)
	var b := ItemInstance.create(small)
	meta.board.try_add(b, true)     # b 仓满落在待置入棋盘 = 待领
	r.safe_items = [a, b] as Array[ItemInstance]
	var l1 := ItemInstance.create(small)
	var l2 := ItemInstance.create(small)
	l2.set_stack(4)
	var g1 := ItemInstance.create(gear[0])
	r.lost_items = [l1, l2, g1] as Array[ItemInstance]
	for inst in [a, b]:
		r.destinations[inst.uid] = {"target": "entrusted"}
	for inst in [l1, l2, g1]:
		r.destinations[inst.uid] = {"target": "lost"}
	r.lost_pack_reason = "none"
	var groups := P06LossLedger.groups(r, meta, c.items, [])
	var kept: Array = (groups[0] as Dictionary)["rows"]
	t.eq(kept.map(func(x: Dictionary) -> String: return String(x["note"])),
		[UiText.t("loss_ledger.entrusted") + " · " + UiText.t("loss_ledger.arrived"), UiText.t("loss_ledger.entrusted") + " · " + UiText.t("loss_ledger.waiting")],
		"同名托付：一件已到账、一件待领，分两行")
	t.eq(int(_row(groups, P06LossLedger.LOST, small).get("count", 0)), 5, "同名同因并成一行：1 + 4 = 5")
	t.eq(P06LossLedger.row_text(_row(groups, P06LossLedger.LOST, small)), "%s ×5 · %s" % [Names.of(small), UiText.t("loss_ledger.unprotected")], "行字：名字 ×5 · 说明")

	r.lost_pack_reason = "invalid"     # P06-3 选中了 g1 但归属对不上：没进行囊
	groups = P06LossLedger.groups(r, meta, c.items, [String(gear[0].id)])
	t.eq(_keys_of(groups, gear[0]), [P06LossLedger.UNVERIFIED], "归属对不上的那件只进「去向待核实」，不算已损失")
	t.eq(_keys_of(groups, small), [P06LossLedger.KEPT, P06LossLedger.LOST], "别的照旧")

	r.lost_pack_reason = "none"
	r.destinations[99999] = {"target": "mystery"}
	groups = P06LossLedger.groups(r, meta, c.items, [])
	t.eq((groups.back() as Dictionary)["key"], P06LossLedger.UNVERIFIED, "去向不认识：多一组待核实")
	t.eq(P06LossLedger.row_text((groups.back() as Dictionary)["rows"][0]), UiText.t("loss_ledger.invalid") + " ×1", "写件数")
	r.outcome = &"extracted"
	t.eq(P06LossLedger.groups(r, meta, c.items, []), [], "撤离不列")


static func _defeat_screen(root: Window, f: GameFlow, r: RunResult) -> Node:
	var screen = load("res://ui/game/result_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.RESULT
	root.add_child(screen)
	screen.open({"result": r})
	return screen


## 长清单：五十种各一件未保护
static func _long_result(c: TestSupport.Content) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.reason = &"vitality_depleted"
	r.run_id = "long"
	var list: Array[ItemInstance] = []
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d.is_bag or not MetaState.keeps(d):
			continue
		var inst := ItemInstance.create(d)
		list.append(inst)
		r.destinations[inst.uid] = {"target": "lost"}
		if list.size() >= 50:
			break
	r.lost_items = list
	r.lost_pack_reason = "none"
	return r


static func frame_detail(t: TestCase, root: Window) -> void:
	t.begin("P06-3B · 战败页：账单和继续照旧，「逐件去向」展开换成可滚动的明细、收起换回；展开 / 滚动 / 继续都不改账；撤离和空手战败没有这枚键")
	var c = NodeScreens._content()
	var f := Support.flow(c, "p063b", 10000.0)
	f.last_absorbed = {"lit": 0}
	var r := _long_result(c)
	var screen := _defeat_screen(root, f, r)
	var toggle: Button = screen.detail_toggle()
	var panel: PanelContainer = screen.detail_panel()
	var ledger: LedgerView = screen.ledger()
	t.check(toggle != null and panel != null, "战败页有「逐件去向」键和明细")
	if toggle == null or panel == null:
		screen.queue_free()
		Support.cleanup("p063b")
		return
	t.eq([ledger.visible, panel.visible, toggle.text], [true, false, UiText.t("loss_ledger.show")], "先看账单，明细收着")
	t.eq(toggle.custom_minimum_size, Vector2(180, 67), "小石键 180 × 67（和第二页小钮同款）")
	t.check(toggle.offset_left > screen.continue_button().offset_right, "键在继续右边，不压继续")
	var meta_before := f.meta.to_dict()
	toggle.pressed.emit()
	t.eq([ledger.visible, panel.visible, toggle.text], [false, true, UiText.t("loss_ledger.hide")], "展开：账单换成明细，键字换「收起」")
	t.check(not screen.continue_button().disabled, "展开时账单已全显，继续可点")
	t.eq(Vector2(panel.offset_left, panel.offset_top), Vector2(368, 210) - Vector2(800, 500), "明细摆在账单的位置")
	var texts: PackedStringArray = screen.detail_texts()
	t.eq(texts.size(), 51, "一个组头 + 五十行")
	t.eq(texts[0], UiText.t("loss_ledger.lost"), "组头：已损失")
	var scroll: ScrollContainer = screen.detail_scroll()
	var rows := panel.find_child("Rows", true, false) as VBoxContainer
	t.check(scroll != null and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED,
		"明细装在只竖着滚的框里")
	t.check(rows.get_combined_minimum_size().y > LedgerView.LEDGER_SIZE.y, "五十行比框高（%.0f > %.0f），要滚动；滚到底最后一行可见交图形工具核对" % [rows.get_combined_minimum_size().y, LedgerView.LEDGER_SIZE.y])
	toggle.pressed.emit()
	t.eq([ledger.visible, panel.visible, toggle.text], [true, false, UiText.t("loss_ledger.show")], "收起：换回账单")
	t.eq(f.meta.to_dict(), meta_before, "展开、滚动、收起都不改账")
	screen.queue_free()

	var empty := RunResult.new()
	empty.outcome = &"defeated"
	empty.reason = &"vitality_depleted"
	var bare := _defeat_screen(root, f, empty)
	t.check(bare.detail_toggle() == null, "空手战败：没有可列的，不摆键")
	bare.queue_free()
	var out := RunResult.new()
	out.outcome = &"extracted"
	out.reason = &"extract"
	var ext := _defeat_screen(root, f, out)
	t.check(ext.detail_toggle() == null, "撤离：没有这枚键")
	ext.queue_free()

	UiText.lang = "en"
	var en := _defeat_screen(root, f, _long_result(c))
	en.detail_toggle().pressed.emit()
	t.eq(en.detail_toggle().text, "Hide", "英文：Hide")
	t.eq(en.detail_texts()[0], "Lost", "英文组头 Lost")
	en.queue_free()
	UiText.lang = "zh"
	Support.cleanup("p063b")


static func frame_continue(t: TestCase, root: Window) -> void:
	t.begin("P06-3B · 展开明细后按继续：照常离开结算屏，账目和展开前一样")
	var c = NodeScreens._content()
	var f := Support.flow(c, "p063c", 10000.0)
	f.last_absorbed = {"lit": 0}
	var screen := _defeat_screen(root, f, _long_result(c))
	var before := f.meta.to_dict()
	screen.detail_toggle().pressed.emit()
	var cont: Button = screen.continue_button()
	t.check(not cont.disabled, "继续可点")
	f.screen = GameFlow.Screen.RESULT
	cont.pressed.emit()
	t.eq(f.screen, GameFlow.Screen.META, "离开结算屏回基地")
	t.eq(f.meta.to_dict(), before, "账目不变")
	screen.queue_free()
	Support.cleanup("p063c")
