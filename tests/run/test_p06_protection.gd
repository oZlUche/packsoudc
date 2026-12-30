## P06-2 牺牲匣与旅人的旧背包（docs/collaboration/推进/发布/P06-2.md，C3、C4、C10）：
## 甲从匣中托付、乙留匣、丙留棋盘 → 战败后甲只归托付、乙只归牺牲、匣消耗一次、丙损失；成功撤离保留匣；空匣同耗；双匣只一个生效；
## 旧背包丢在地上或战败只回包体，每档唯一，不能卖、分解、献祭、当材料。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "p06_protect"
const BOX := &"sacrifice_box"
const OLD := &"travelers_old_pack"


## 开一局（试验开关开着、出生），三只试验包都在地上。返回 {f, run, box, old, messenger}
static func _start(c: TestSupport.Content) -> Dictionary:
	var f := Support.flow(c, PREFIX)
	f.settings.p06_entrust = true
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	if run == null:
		return {"f": null}
	f.pick_spawn(run.map.entry_ids[0])
	var out := {"f": f, "run": run}
	for raw in run.storage.items():
		var inst := raw as ItemInstance
		match inst.def.id:
			BOX:
				out["box"] = inst
			OLD:
				out["old"] = inst
			GameFlow.MESSENGER_ID:
				out["messenger"] = inst
	return out


## 把包 [param bag] 从地上放上棋盘（放不下就先把棋盘上不是包的东西挪到地上腾地方）
static func _wear(run: RunState, bag: ItemInstance) -> bool:
	for _i in 12:
		if run.equip(bag.uid):
			return true
		var spare: ItemInstance = null
		for raw in run.board.items():
			var inst := raw as ItemInstance
			if not inst.def.is_bag and not run.board.keeps(inst.uid):
				spare = inst
				break
		if spare == null:
			return false
		InventoryService.transfer_auto(run.board, spare.uid, run.storage)
	return false


## 把 [param inst]（地上或棋盘）挪进包 [param bag] 覆盖的某一格（只试不转的放法）。返回放进去没有
static func _into(run: RunState, inst: ItemInstance, bag: ItemInstance) -> bool:
	var from := run.holder_of(inst.uid)
	for c in bag.absolute_cells(bag.def.shape.cells_rotated(0)):
		if run.board.bag_at(c) == bag.uid and (from == run.board and InventoryService.move(run.board, inst.uid, run.board, c, 0)
				or from == run.storage and run.storage.remove(inst.uid) != null and (run.board.place(inst, c, 0) or run.storage.insert(inst) and false)):
			return run.board.contents_of(bag.uid).has(inst.uid)
	return false


## 一件 1×1、能进托付、不是包的定义（编号排序取第一个；[param skip] 跳过这些 id）
static func _small(c: TestSupport.Content, skip: Array = []) -> ItemDef:
	var ids: Array = c.items.ids()
	ids.sort()
	for id in ids:
		var d: ItemDef = c.items.get_def(id)
		if d != null and not d.is_bag and not d.is_commission() and MetaState.keeps(d) and d.shape != null and d.shape.cell_count() == 1 and not skip.has(d.id):
			return d
	return null


static func _count(meta: MetaState, id: StringName) -> int:
	var n := meta.rack.count_of(id) if meta.rack != null else 0
	return n + Entrust._meta_count(meta, id)


static func run_items(t: TestCase) -> void:
	t.begin("P06-2 · 两种包的定义：匣是包、空匣也耗写在悬浮窗；旧背包每档唯一、不进随机来源、不卖、不分解、不献祭、不当铁匠材料")
	var c = NodeScreens._content()
	var box: ItemDef = c.items.get_def(BOX)
	var old: ItemDef = c.items.get_def(OLD)
	t.check(box != null and box.is_bag and box.bag_sacrifice and box.is_no_random_source() and box.description == "", "牺牲匣：包、牺牲、不进随机来源、说明留空")
	t.check(old != null and old.is_bag and old.bag_homing and old.is_unique() and old.description == "", "旧背包：包、回包架、独一、说明留空")
	t.check(not c.items.ids().has(BOX) and not c.items.ids().has(OLD), "随机来源抽不到")
	t.check(ItemTooltip.bag_field_lines(box).has(UiText.t("tip.bag_sacrifice")) and ItemTooltip.bag_field_lines(old).has(UiText.t("tip.bag_homing")), "悬浮窗写明（空匣也消耗、只一只生效；旧包只保包）")
	var inst := ItemInstance.create(old, 0)
	t.eq(Alchemy.why_not(inst), Alchemy.WHY_HOMING, "不能分解")
	var meta := MetaState.new()
	var kept := ItemInstance.create(old)
	t.check(meta.put_bag(kept), "进包架（包不进仓库）")
	t.eq(meta.sell_bag(kept.uid), -1, "包架卖不掉")
	t.check(meta.rack.get_item(kept.uid) != null, "卖不掉就还在包架上")
	t.check(not ItemActions.sell(kept, 1, func(_u): pass).enabled, "出售键灰掉")
	t.check(not SmithRecipeDef.slot_fits({"material": "leather"}, old), "不顶铁匠配方的材料格")
	var refused := 0
	for fd in c.faiths:
		refused += 1 if not (fd as FaithDef).accepts_offering(old) and (fd as FaithDef).offering_value(old) == 0 else 0
	t.eq(refused, c.faiths.size(), "哪位神都不收献祭（%d 位）" % c.faiths.size())


static func run_box_defeat(t: TestCase) -> void:
	t.begin("P06-2 · C3：甲从匣中远程托付、乙留匣、丙留棋盘 → 战败：甲只归托付、乙只归牺牲、匣消耗一次、丙损失；账单写牺牲匣送回")
	var c = NodeScreens._content()
	var s := _start(c)
	var d1 := _small(c)
	var d2 := _small(c, [d1.id] if d1 != null else [])
	if s["f"] == null or not s.has("box") or not s.has("messenger") or d1 == null or d2 == null:
		t.check(false, "开局、地上有匣和信使背囊、有两种 1×1")
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	t.check(_wear(run, s["messenger"]) and _wear(run, box), "信使背囊和匣放上棋盘")
	var a := Entrust._on_ground(run, d1)
	var b := Entrust._on_ground(run, d2)
	t.check(_into(run, a, box) and _into(run, b, box), "甲乙都放进匣里")
	t.eq(P06Protection.boxed(run.board), [a.uid, b.uid] if a.uid < b.uid else [b.uid, a.uid], "匣里完整装着甲乙")
	var cc := Entrust._board_item(run, [a.uid, b.uid])
	t.not_null(cc, "棋盘上还有丙（匣外）")
	var plan := f.remote_entrust_plan(a.uid)
	t.eq(f.remote_entrust(a.uid, String(plan["key"])), "", "甲从匣中远程托付")
	t.eq(P06Protection.boxed(run.board), [b.uid], "匣里只剩乙")
	var uids := [a.uid, b.uid, cc.uid, box.uid]
	var ids := [a.def.id, b.def.id, cc.def.id, BOX]
	var before := {}
	for id in ids:
		before[id] = _count(f.meta, id)
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	t.not_null(f.result, "结算")
	if f.result == null:
		Support.cleanup(PREFIX)
		return
	t.eq(uids.map(func(u: int) -> String: return String(f.result.destinations.get(u, {}).get("target", ""))),
		["entrusted", "sacrificed", "lost", "box_used"], "去向：甲托付、乙牺牲、丙损失、匣消耗")
	t.eq([f.result.safe_items.size(), f.result.sacrifice_items.size(), f.result.box_used], [1, 1, BOX], "托付清单一件、牺牲清单一件、消耗的是牺牲匣")
	var expect := before.duplicate()
	expect[a.def.id] = int(expect[a.def.id]) + 1     # 甲、乙各进一次；丙和匣不进
	expect[b.def.id] = int(expect[b.def.id]) + 1
	var actual := {}
	for id in ids:
		actual[id] = _count(f.meta, id)
	t.eq(actual, expect, "局外按种类数：甲乙各多一件，丙和匣都没有")
	var rows := LedgerView.rows_for(f.result, 0)
	var row: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["key"] == "sacrificed").front() if rows.any(func(r: Dictionary) -> bool: return r["key"] == "sacrificed") else {}
	t.eq(LedgerView.text_at(row) if not row.is_empty() else "", UiText.t("ledger.sacrificed_fmt") % 1, "账单一行：牺牲匣送回 1 件（匣子消耗）")
	t.eq(int(f.result.to_dict().get("sacrificed", -1)), 1, "历史记录写了送回几件")
	Support.cleanup(PREFIX)


static func run_box_extract(t: TestCase) -> void:
	t.begin("P06-2 · 成功撤离：匣和匣里的东西照常带出，匣保留、不算牺牲")
	var c = NodeScreens._content()
	var s := _start(c)
	var d1 := _small(c)
	if s["f"] == null or not s.has("box") or d1 == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	t.check(_wear(run, box), "匣放上棋盘")
	var b := Entrust._on_ground(run, d1)
	t.check(_into(run, b, box), "乙放进匣里")
	var uids := [b.uid, box.uid]
	var before := _count(f.meta, BOX)
	t.check(run.force_extract(), "撤离")
	f.resume()
	t.eq(uids.map(func(u: int) -> String: return String(f.result.destinations.get(u, {}).get("target", ""))), ["carried", "carried"], "乙和匣都带出")
	t.check(f.result.sacrifice_items.is_empty() and f.result.box_used == &"", "没有牺牲、匣没消耗")
	t.eq(_count(f.meta, BOX), before + 1, "匣回到局外")
	Support.cleanup(PREFIX)


static func run_box_edge(t: TestCase) -> void:
	t.begin("P06-2 · 空匣战败也消耗；两只匣只编号小的那只生效：另一只里的东西照常损失；拆堆的一摞按整摞送回")
	var c = NodeScreens._content()
	var d1 := _small(c)
	var s := _start(c)
	if s["f"] == null or not s.has("box") or d1 == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	t.check(_wear(run, box), "空匣放上棋盘")
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	t.eq([String(f.result.destinations.get(box.uid, {}).get("target", "")), f.result.box_used, f.result.sacrifice_items.size()], ["box_used", BOX, 0], "空匣：消耗、没送回东西")
	t.check(LedgerView.rows_for(f.result, 0).any(func(r: Dictionary) -> bool: return r["key"] == "sacrificed"), "账单照样写一行（0 件，匣子消耗）")
	Support.cleanup(PREFIX)
	# 两只匣
	s = _start(c)
	f = s["f"]
	run = s["run"]
	var first: ItemInstance = s["box"]
	var second := ItemInstance.create(c.items.get_def(BOX), 0)
	run.storage.insert(second)
	t.check(_wear(run, first) and _wear(run, second), "两只匣都放上棋盘")
	t.eq(P06Protection.box_count(run.board), 2, "棋盘上两只")
	var low := first if first.uid < second.uid else second
	var high := second if low == first else first
	t.eq(P06Protection.active_box(run.board), low, "生效的是编号小的那只")
	var in_low := Entrust._on_ground(run, d1)
	var in_high := Entrust._on_ground(run, d1)
	in_low.state[ItemInstance.STACK_KEY] = 3
	t.check(_into(run, in_low, low) and _into(run, in_high, high), "两只匣里各放一件（生效那只里是一摞 3 个）")
	var uids := [in_low.uid, in_high.uid, low.uid, high.uid]
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	t.eq(uids.map(func(u: int) -> String: return String(f.result.destinations.get(u, {}).get("target", ""))),
		["sacrificed", "lost", "box_used", "lost"], "只有生效那只送回、消耗；另一只和里面的东西照常损失")
	var back: Array = f.result.sacrifice_items
	t.check(back.size() == 1 and (back[0] as ItemInstance).stack_count() == 3, "送回的一摞还是 3 个")
	Support.cleanup(PREFIX)


static func run_old_pack(t: TestCase) -> void:
	t.begin("P06-2 · C4：旧背包丢在地上战败 / 背着战败 / 丢在地上撤离都只回包体，里面的东西另判；每档唯一（有了不再发）")
	var c = NodeScreens._content()
	var d1 := _small(c)
	for mode in ["ground_defeat", "worn_defeat", "ground_extract"]:
		var s := _start(c)
		if s["f"] == null or not s.has("old") or d1 == null:
			t.check(false, "%s：开局、地上有旧背包" % mode)
			Support.cleanup(PREFIX)
			continue
		var f: GameFlow = s["f"]
		var run: RunState = s["run"]
		var old: ItemInstance = s["old"]
		var inside: ItemInstance = null
		if mode == "worn_defeat":
			t.check(_wear(run, old), "%s：背上旧背包" % mode)
			inside = Entrust._on_ground(run, d1)
			t.check(_into(run, inside, old), "%s：包里放一件" % mode)
		if mode == "ground_defeat":     # 拾荒者打过补丁的，回包架前拆掉
			old.state["scav_patch_cells"] = [[9, 0]]
			preload("res://core/inventory/patched_bag.gd").restore(old)
		var uid := old.uid
		var inside_uid := inside.uid if inside != null else -1
		var before := _count(f.meta, OLD)
		t.check(run.force_extract() if mode == "ground_extract" else run.fail(&"p06_test"), "%s：结束" % mode)
		f.resume()
		t.eq(String(f.result.destinations.get(uid, {}).get("target", "")), "homed", "%s：包体回包架" % mode)
		if inside != null:
			t.eq(String(f.result.destinations.get(inside_uid, {}).get("target", "")), "lost", "%s：包里的东西照常损失" % mode)
		t.check(f.meta.rack.count_of(OLD) == 1 and _count(f.meta, OLD) == before + 1, "%s：包架上正好一只" % mode)
		for it: ItemInstance in f.meta.rack.items():
			if it.def.id == OLD:
				t.eq([it.state, it.def.shape.cells], [{}, c.items.get_def(OLD).shape.cells], "%s：包架上的是原样" % mode)
		t.check(LedgerView.rows_for(f.result, 0).any(func(r: Dictionary) -> bool: return r["key"] == "homed"), "%s：账单写回到包架" % mode)
		# 每档唯一：同一局外再开一局，不再发
		f.finish_result()
		var again := f.begin(c.chapter, NodeScreens._kit(c), 2)
		t.check(again != null and not again.storage.items().any(func(i): return (i as ItemInstance).def.id == OLD), "%s：包架上已有，新局不再发" % mode)
		Support.cleanup(PREFIX)
