## P06-1 共用托付（docs/collaboration/推进/P06-parallel.md）：免费撤离点的普通托付和信使背囊的远程托付共用同一块格子、同一份封存。
## 远程不看地点，每趟按生效的信使背囊给的次数，一次一件；预览只读，确认时重新核对；拿出、清临时层、封存、记次、存档一起做完，
## 存档写不进就整笔退回。战败后托付出去的各入账一次，没保护的真实损失。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "p06_entrust"


## 开一局（试验开关 [param on]），出生，信使背囊从地上放进棋盘。返回 {f, run, bag}；开不了 f = null
static func _start(c: TestSupport.Content, on: bool = true, seed_: int = 1) -> Dictionary:
	var f := Support.flow(c, PREFIX)
	f.settings.p06_entrust = on
	var run := f.begin(c.chapter, NodeScreens._kit(c), seed_)
	if run == null:
		return {"f": null}
	f.pick_spawn(run.map.entry_ids[0])
	var bag: ItemInstance = null
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
			bag = raw
	if bag != null:
		run.equip(bag.uid)
	return {"f": f, "run": run, "bag": bag}


## 内容里一件形状正好是 [param size]（不转）、能进托付（不是包、不是委托物、不叠）的东西
static func _def_sized(c: TestSupport.Content, size: Vector2i, cells: int) -> ItemDef:
	var ids: Array = c.items.ids()
	ids.sort()
	for id in ids:
		var d: ItemDef = c.items.get_def(id)
		if d == null or d.is_bag or d.is_commission() or d.stackable or not MetaState.keeps(d) or d.shape == null:
			continue
		if d.shape.cell_count() == cells and d.shape.size_rotated(0) == size:
			return d
	return null


## 放一件 [param def] 到地上，返回实例
static func _on_ground(run: RunState, def: ItemDef) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	run.storage.insert(inst)
	return inst


## 棋盘上一件能托付的（不是包），排除 [param skip]
static func _board_item(run: RunState, skip: Array = []) -> ItemInstance:
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not inst.def.is_bag and MetaState.keeps(inst.def) and not run.board.keeps(inst.uid) and not skip.has(inst.uid):
			return inst
	return null


## 普通托付：站上免费撤离点、开托付屏、放进去、关上（交出去）。返回交没交
static func _entrust_at_exit(f: GameFlow, run: RunState, inst: ItemInstance) -> bool:
	var free := SafeTests.extract_node(run, true)
	if free == null:
		return false
	SafeTests.stand_on(run, free)
	if not f.open_safe(free):
		return false
	var sm := SafeModule.of(run)
	var from := run.holder_of(inst.uid)
	if from == null or not InventoryService.transfer_auto(from, inst.uid, sm.inventory):
		return false
	return f.close_safe()


## 局外（仓库、待置入的棋盘）里这种东西有几件。结算时实物换成仓库编号，所以按定义数
static func _meta_count(meta: MetaState, id: StringName) -> int:
	var n := 0
	for raw in meta.warehouse.items():
		n += 1 if (raw as ItemInstance).def.id == id else 0
	if meta.board != null:
		for raw in meta.board.items():
			n += 1 if (raw as ItemInstance).def.id == id else 0
	return n


static func run_grant(t: TestCase) -> void:
	t.begin("P06-1 · 试验开关：开着新局发一只信使背囊到地上（只发一只，已有就不发）；关着不发、远程托付不开；物品字段与悬浮窗")
	var c = NodeScreens._content()
	var def: ItemDef = c.items.get_def(GameFlow.MESSENGER_ID)
	t.check(def != null and def.is_bag and def.bag_entrust_uses == 1 and def.is_no_random_source() and def.description == "", "信使背囊：包、每趟 1 次、不进随机来源、说明留空")
	t.check(not c.items.ids().has(GameFlow.MESSENGER_ID), "随机来源（搜索、掉落、商店）抽不到它")
	t.check(ItemTooltip.bag_field_lines(def).has(UiText.t("tip.bag_entrust_uses") % 1), "悬浮窗写每趟几次")
	var off := _start(c, false)
	t.not_null(off["f"], "关着开局")
	if off["f"] != null:
		var f: GameFlow = off["f"]
		t.eq(off["bag"], null, "关着：不发信使背囊")
		t.eq(f.remote_entrust_why(), GameFlow.WHY_OFF, "关着：远程托付不开")
		t.check(not f.open_remote_entrust() and f.screen == GameFlow.Screen.MAP, "关着：开不了信使托付屏")
		t.eq(SafeModule.of(f.run).to_dict().has("remote_used"), false, "关着、没用过：存档不多写键")
	var on := _start(c, true)
	t.not_null(on["f"], "开着开局")
	if on["f"] == null:
		Support.cleanup(PREFIX)
		return
	var g: GameFlow = on["f"]
	var bag: ItemInstance = on["bag"]
	t.not_null(bag, "开着：地上有一只信使背囊")
	var gifts := g.take_gifts()
	t.eq(gifts.size(), GameFlow.TRIAL_BAGS.size(), "开局弹窗：试验包各给一件（P06-2 起连牺牲匣、旧背包一起）")
	t.check(gifts.any(func(x) -> bool: return x is ItemInstance and (x as ItemInstance).def.id == GameFlow.MESSENGER_ID), "其中有信使背囊")
	t.eq(g.take_gifts().size(), 0, "弹窗只给一次")
	t.check(bag != null and g.run.board.bags().has(bag), "放进棋盘就生效")
	t.eq(g.remote_entrust_why(), "", "开着、背囊生效：能开远程托付")
	t.eq(SafeModule.of(g.run).remote_left(), 1, "这一趟 1 次")
	Support.cleanup(PREFIX)


static func run_shared_grid(t: TestCase) -> void:
	t.begin("P06-1 · C1 / C2 样本：3×3 托付格左上已交出 2×2，剩五格放不下第二件 2×2；1×1 落右上；预览一格不动；送出即封存、记一次")
	var c = NodeScreens._content()
	var two := _def_sized(c, Vector2i(2, 2), 4)
	var one := _def_sized(c, Vector2i(1, 1), 1)
	t.check(two != null and one != null, "内容里有 2×2 和 1×1 的东西（%s、%s）" % [str(two.id) if two else "?", str(one.id) if one else "?"])
	var s := _start(c)
	if s["f"] == null or two == null or one == null:
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var sm := SafeModule.of(run)
	t.eq(sm.inventory.size, Vector2i(3, 3), "托付格读实际配置：3×3")
	var a := ItemInstance.create(two, 0)
	t.check(sm.inventory.place(a, Vector2i.ZERO, 0), "甲（2×2）放进左上")
	t.check(sm.lock() and sm.is_sealed(a.uid), "关上：甲交出去")
	var b := _on_ground(run, two)
	var before := run.to_dict()
	var plan := f.remote_entrust_plan(b.uid)
	t.eq(plan["why"], SafeModule.WHY_NO_ROOM, "第二件 2×2：剩五格放不下（不是按格数算）")
	t.eq(JSON.stringify(run.to_dict()), JSON.stringify(before), "预览不改这一局的任何东西")
	var small := _on_ground(run, one)
	plan = f.remote_entrust_plan(small.uid)
	t.eq([plan["why"], plan["origin"], plan["rot"], (plan["cells"] as Array).size(), plan["left"], plan["from"]], ["", Vector2i(2, 0), 0, 1, 1, "ground"], "1×1：落在右上 (2,0)，占 1 格，还剩 1 次，从地上来")
	t.eq(f.remote_entrust(small.uid, String(plan["key"])), "", "确认送出")
	t.check(sm.is_sealed(small.uid) and sm.inventory.get_item(small.uid) != null and sm.inventory.get_item(small.uid).origin == Vector2i(2, 0), "乙封存在右上")
	t.check(not run.storage.has_item(small.uid) and not run.board.has_item(small.uid), "原处没有了")
	t.eq([sm.remote_used, sm.remote_left()], [1, 0], "记一次、用完")
	t.eq(f.remote_entrust_why(), SafeModule.WHY_NO_USES, "再开：用完了")
	t.eq(f.remote_entrust(small.uid, String(plan["key"])), SafeModule.WHY_NO_USES, "同一张确认再交一次（连点）：不认，不重复移交")
	t.eq(sm.sealed.size(), 2, "封存的还是两件")
	Support.cleanup(PREFIX)


static func run_reject(t: TestCase) -> void:
	t.begin("P06-1 · 拒绝：格子里有草稿、包、锁住的、委托物、不在手上的、确认时变了（来源挪了）—— 都一格不动、不记次")
	var c = NodeScreens._content()
	var one := _def_sized(c, Vector2i(1, 1), 1)
	var s := _start(c)
	if s["f"] == null or one == null:
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var sm := SafeModule.of(run)
	var bag: ItemInstance = s["bag"]
	t.eq(f.remote_entrust_plan(bag.uid)["why"], SafeModule.WHY_BAG, "包不进托付（信使背囊自己也不行）")
	var locked := _on_ground(run, one)
	locked.state[ItemInstance.LOCKED_KEY] = true
	t.eq(f.remote_entrust_plan(locked.uid)["why"], SafeModule.WHY_KEPT, "玩家锁住的：先解锁")
	t.eq(f.remote_entrust_plan(987654)["why"], SafeModule.WHY_GONE, "不在棋盘或地上的编号")
	var quest: ItemDef = null
	for id in c.items.all_ids():
		if c.items.get_def(id).is_commission():
			quest = c.items.get_def(id)
			break
	if quest != null:
		t.eq(f.remote_entrust_plan(_on_ground(run, quest).uid)["why"], SafeModule.WHY_COMMISSION, "委托物不托付")
	# 普通托付格里还有没交出去的草稿：远程不连带封存它们
	var draft := _on_ground(run, one)
	t.check(InventoryService.transfer_auto(run.storage, draft.uid, sm.inventory), "放一件进托付格、没关上（草稿）")
	var other := _on_ground(run, one)
	t.eq(f.remote_entrust_why(), SafeModule.WHY_DRAFTS, "有草稿：远程不开")
	t.eq(f.remote_entrust(other.uid, ""), SafeModule.WHY_DRAFTS, "有草稿：确认也不认")
	t.check(not sm.is_sealed(draft.uid) and sm.remote_used == 0, "草稿没被封存、没记次")
	t.check(InventoryService.transfer_auto(sm.inventory, draft.uid, run.storage), "草稿取回")
	# 预览后来源挪了：确认不认
	var moved := _on_ground(run, one)
	var plan := f.remote_entrust_plan(moved.uid)
	t.eq(plan["why"], "", "预览能送")
	t.check(run.equip(moved.uid), "预览之后把它从地上放进棋盘")
	t.eq(f.remote_entrust(moved.uid, String(plan["key"])), SafeModule.WHY_STALE, "来源变了：确认不认")
	t.check(run.board.has_item(moved.uid) and not sm.is_sealed(moved.uid) and sm.remote_used == 0, "一格不动、没记次")
	f.settings.p06_entrust = false
	plan = f.remote_entrust_plan(moved.uid)
	t.eq([plan["why"], f.remote_entrust(moved.uid, "x")], ["", SafeModule.WHY_STALE], "试验开关中途关掉：MOD-01 起这一局按出发快照照旧（下趟生效），旧凭据照样不认")
	Support.cleanup(PREFIX)


static func run_persist(t: TestCase) -> void:
	t.begin("P06-1 · 次数随远征保存：存读往返、换包、拿下背囊再放回都不刷新；旧档没这个键 = 0；存档写不进整笔退回")
	var c = NodeScreens._content()
	var one := _def_sized(c, Vector2i(1, 1), 1)
	var s := _start(c)
	if s["f"] == null or one == null:
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var sm := SafeModule.of(run)
	var bag: ItemInstance = s["bag"]
	# 存档写不进：整笔退回
	var item := _on_ground(run, one)
	item.state[TempLayers.MARK_KEY] = {"kind": "earth_guard"}
	var spot := run.storage.spot_of(item.uid)
	var plan := f.remote_entrust_plan(item.uid)
	var good_path := f.save_path
	f.save_path = "user://p06_no_such_dir/deeper/run.json"
	t.eq(f.remote_entrust(item.uid, String(plan["key"])), GameFlow.WHY_SAVE_FAILED, "存档写不进：报没存上")
	f.save_path = good_path
	t.check(run.storage.has_item(item.uid) and run.storage.spot_of(item.uid) == spot and not sm.inventory.has_item(item.uid), "退回地上原来的位置")
	t.check(not sm.is_sealed(item.uid) and sm.remote_used == 0 and item.state.has(TempLayers.MARK_KEY), "没封存、没记次、临时层还原")
	# 正常送出：临时层清掉
	plan = f.remote_entrust_plan(item.uid)
	t.eq(f.remote_entrust(item.uid, String(plan["key"])), "", "再送一次：送出、存好")
	t.check(not item.state.has(TempLayers.MARK_KEY), "送出清临时层")
	t.eq(int(sm.to_dict().get("remote_used", 0)), 1, "存档里记着用过 1 次")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	var bsm := SafeModule.of(back) if back != null else null
	t.check(bsm != null and bsm.remote_used == 1 and bsm.is_sealed(item.uid) and bsm.remote_left() == 0, "读档：次数、封存都还在，不刷新")
	var read := RunSave.read(c.items, c.enemies, c.sets, f.save_path)
	t.check(read != null and SafeModule.of(read).remote_used == 1, "真存档文件里也是 1 次")
	# 换包：拿下背囊、再放回去
	t.check(InventoryService.transfer_auto(run.board, bag.uid, run.storage), "拿下信使背囊")
	t.eq(f.remote_entrust_why(), SafeModule.WHY_NO_MESSENGER, "没生效：远程不开")
	t.check(run.equip(bag.uid), "再放回棋盘")
	t.eq(f.remote_entrust_why(), SafeModule.WHY_NO_USES, "放回去也不刷新次数")
	# 旧档：没有这个键
	var d := run.to_dict()
	var modules: Dictionary = d.get("modules", {})
	var safe_d: Dictionary = modules.get(String(SafeModule.ID), {})
	t.check(safe_d.has("remote_used"), "新档写了键（找得到模块存档）")
	safe_d.erase("remote_used")
	var old := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), c.chapter, c.items, c.enemies, c.sets)
	t.check(old != null and SafeModule.of(old).remote_used == 0 and SafeModule.of(old).is_sealed(item.uid), "旧档没键：按没用过算，原有封存照旧")
	Support.cleanup(PREFIX)


## 一趟：甲、乙按 [param remote_first] 的先后用两种入口交出去，丙留在棋盘上，然后战败
static func _trip(t: TestCase, c: TestSupport.Content, remote_first: bool) -> void:
	var tag := "远程先" if remote_first else "普通先"
	var s := _start(c)
	if s["f"] == null:
		t.check(false, "%s：开局" % tag)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var sm := SafeModule.of(run)
	var a := _board_item(run)
	var b := _board_item(run, [a.uid] if a != null else [])
	var cc := _board_item(run, [a.uid, b.uid] if a != null and b != null else [])
	t.check(a != null and b != null and cc != null, "%s：棋盘上有甲乙丙三件（%s / %s / %s）" % [tag, str(a.def.id) if a else "?", str(b.def.id) if b else "?", str(cc.def.id) if cc else "?"])
	if a == null or b == null or cc == null:
		Support.cleanup(PREFIX)
		return
	if remote_first:
		var plan := f.remote_entrust_plan(b.uid)
		t.eq(f.remote_entrust(b.uid, String(plan["key"])), "", "%s：远程交出乙（不站在撤离点上）" % tag)
		t.check(_entrust_at_exit(f, run, a), "%s：再到免费撤离点交出甲，用剩下的格子" % tag)
	else:
		t.check(_entrust_at_exit(f, run, a), "%s：免费撤离点交出甲" % tag)
		var path_away: Array = run.map.node_ids()
		for id in path_away:
			if NodeEvents.effective_type(run.map.get_node(id)) != &"extract":
				SafeTests.stand_on(run, run.map.get_node(id))
				break
		t.check(not f.entrust_open(run.current_node()), "%s：走开了，普通托付不开" % tag)
		var plan := f.remote_entrust_plan(b.uid)
		t.eq(plan["why"], "", "%s：远程照样能开" % tag)
		f.open_remote_entrust()
		t.eq(f.screen, GameFlow.Screen.MESSENGER, "%s：信使托付屏" % tag)
		t.eq(f.remote_entrust(b.uid, String(plan["key"])), "", "%s：远程交出乙" % tag)
		f.hide_overlay()
	t.check(sm.is_sealed(a.uid) and sm.is_sealed(b.uid) and not sm.is_sealed(cc.uid), "%s：甲乙封存、丙没有" % tag)
	var uids := [a.uid, b.uid, cc.uid]     # 结算时入账的实物会换成仓库编号：先记下局内编号
	var held := {}
	for id in [a.def.id, b.def.id, cc.def.id]:
		held[id] = _meta_count(f.meta, id)
	t.check(run.fail(&"p06_test"), "%s：战败" % tag)
	f.resume()
	t.not_null(f.result, "%s：结算了" % tag)
	if f.result == null:
		Support.cleanup(PREFIX)
		return
	var dest: Dictionary = f.result.destinations
	t.eq(uids.map(func(u: int) -> String: return String(dest.get(u, {}).get("target", ""))),
		["entrusted", "entrusted", "lost"], "%s：甲乙托付、丙损失" % tag)
	var expect := held.duplicate()
	expect[a.def.id] = int(expect[a.def.id]) + 1     # 托付的各进一次，丙不进
	expect[b.def.id] = int(expect[b.def.id]) + 1
	var actual := {}
	for id in expect:
		actual[id] = _meta_count(f.meta, id)
	t.eq(actual, expect, "%s：甲乙各入账一次、丙没有（按种类数：%s）" % [tag, expect])
	t.eq(f.result.safe_items.size(), 2, "%s：结算的托付清单正好两件" % tag)
	Support.cleanup(PREFIX)


static func run_trip(t: TestCase) -> void:
	t.begin("P06-1 · 一趟远征：免费撤离点交甲、走开后远程交乙、丙留棋盘；战败甲乙各入账一次、丙真实损失；两种入口先后对调再跑一次")
	var c = NodeScreens._content()
	_trip(t, c, false)
	_trip(t, c, true)
