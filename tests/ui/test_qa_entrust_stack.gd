## QA-Entrust-Stack：托付屏里交出去的大地结晶和还没交的不叠成一摞。真实拖放落点，两个方向都走：
## 交出去的 5 压到没交的 3 上、没交的 3 压到交出去的 5 上，都不合，交出去的还是那 5 个、没交的还能取回；
## 松手叠上那一步单独再拦一道；背包里的拖上去、地上的、信使送来的（有信使托付的版本）对照；没交的两摞之间照常叠。
## 撤回没交的、存档、续局再败：交出去的 5 颗只入库一次，撤回的 3 颗按随身算。
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "qa_entrust_stack"


static func _sort(n: Node) -> void:
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		_sort(c)


static func _crystals(c, n: int) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(&"earth_crystal"))
	inst.set_stack(n)
	return inst


## 棋盘上放一摞再托进格子
static func _put(t: TestCase, run: RunState, screen, inst: ItemInstance, tag: String) -> void:
	t.check(run.board.try_add(inst, true), "%s：先放到棋盘上" % tag)
	t.check(screen.put_in(inst.uid), "%s：托进格子" % tag)


## 在 [param from] 视图里拿起 [param inst]，松手在托付格子里 [param onto] 正中（真实 DragLayer 落点）；
## 松手后手上若还拿着被顶出来的那件，撤销放回
static func _drag_onto(screen, from: InventoryView, inst: ItemInstance, onto: ItemInstance) -> void:
	var view: InventoryView = screen.safe_view()
	for i in 2:
		_sort(screen)
	var drag: DragLayer = screen._drag
	from.grab_requested.emit(from, inst.uid, from.item_rect(inst.uid).get_center())
	var at := view.get_global_transform() * view.item_rect(onto.uid).get_center()
	drag.update_preview(at)
	drag.drop_at(at)
	if drag.is_dragging():
		drag.cancel()


## 这一摞现在在哪、几个、交没交：{home, n, sealed}；不见了 home = ""
static func _where(run: RunState, inst: ItemInstance) -> Dictionary:
	var sm := SafeModule.of(run)
	var home := ""
	if sm.inventory.has_item(inst.uid):
		home = "safe"
	elif run.board.has_item(inst.uid):
		home = "board"
	elif run.storage.has_item(inst.uid):
		home = "ground"
	return {"home": home, "n": inst.stack_count(), "sealed": sm.is_sealed(inst.uid)}


## 仓库里大地结晶一共几颗（按摞里的个数加）
static func _stock(meta: MetaState) -> int:
	var n := 0
	for raw in meta.warehouse.items():
		if (raw as ItemInstance).def.id == &"earth_crystal":
			n += (raw as ItemInstance).stack_count()
	return n


## 有信使托付的版本（P06-1 起）：试验开关打开、背囊上身；没有这一套返回 false（main 上跳过信使对照）
static func _messenger_on(flow: GameFlow) -> bool:
	return flow.has_method("remote_entrust_plan") and "p06_entrust" in flow.settings


static func _equip_messenger(flow: GameFlow, run: RunState) -> bool:
	var id: Variant = (flow.get_script() as Script).get_script_constant_map().get("MESSENGER_ID")
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == id:
			return run.equip((raw as ItemInstance).uid)
	return false


static func frame_sealed_stack(t: TestCase, root: Window) -> void:
	t.begin("QA-Entrust-Stack · 交出去的 5 颗和没交的 3 颗：真实拖放两个方向、松手那一步、背包 / 地上 / 信使来源都不叠；没交的照常叠；撤回再败，5 颗只入库一次")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	Support.cleanup(PREFIX)
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(PREFIX)["run"])
	game.meta_path = String(Support.paths(PREFIX)["meta"])
	game.settings_path = String(Support.paths(PREFIX)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var messenger := _messenger_on(flow)
	if messenger:
		flow.settings.set("p06_entrust", true)
	var run := flow.begin(c.chapter, kit, 1)
	var free := SafeTests.extract_node(run, true) if run != null else null
	if run == null or free == null:
		t.check(false, "开局、有免费撤离点")
		game.queue_free()
		Support.cleanup(PREFIX)
		return
	flow.pick_spawn(run.map.entry_ids[0])
	if messenger:
		flow.call("take_gifts")
	# 信使送来的 4 颗（有信使托付的版本才有）：送出即交出
	var sent: ItemInstance = null
	if messenger:
		t.check(_equip_messenger(flow, run), "信使：背囊上身")
		sent = _crystals(c, 4)
		run.storage.insert(sent)
		var plan: Dictionary = flow.call("remote_entrust_plan", sent.uid)
		t.eq(String(plan.get("why", "?")), "", "信使：4 颗能送")
		t.eq(String(flow.call("remote_entrust", sent.uid, String(plan.get("key", "")))), "", "信使：送出")
		t.check(SafeModule.of(run).is_sealed(sent.uid), "信使：4 颗交出去了")
	SafeTests.stand_on(run, free)
	# 第一回托 5 颗、关上 = 交出去
	t.check(flow.open_safe(free), "开托付屏")
	var screen = game.overlay()
	var sealed := _crystals(c, 5)
	_put(t, run, screen, sealed, "5 颗")
	t.check(game.escape(), "关上")
	t.check(SafeModule.of(run).is_sealed(sealed.uid), "5 颗交出去了")
	# 回来再托 3 颗，还没确认
	t.check(flow.open_safe(free), "回来再开")
	screen = game.overlay()
	var draft := _crystals(c, 3)
	_put(t, run, screen, draft, "3 颗")
	t.check(not SafeModule.of(run).is_sealed(draft.uid), "3 颗还没交")
	var drag: DragLayer = screen._drag
	var view: InventoryView = screen.safe_view()
	# 预览：互不当搭档（拿起时不标）
	t.check(not bool(drag.fuse_partner.call(sealed, draft)) and not bool(drag.fuse_partner.call(draft, sealed)), "预览：交出去的和没交的互不当搭档")
	# 提交：绕过预览直接叠，也不叠
	drag.fuse_drop.call(sealed, view.inventory, draft, view.inventory, Rect2())
	drag.fuse_drop.call(draft, view.inventory, sealed, view.inventory, Rect2())
	t.eq([_where(run, sealed), _where(run, draft)], [{"home": "safe", "n": 5, "sealed": true}, {"home": "safe", "n": 3, "sealed": false}], "提交：两个方向直接叠都不动")
	# 真实拖放：交出去的 5 压到没交的 3 上
	_drag_onto(screen, view, sealed, draft)
	t.eq(_where(run, sealed), {"home": "safe", "n": 5, "sealed": true}, "5 → 3：交出去的还是格子里那 5 颗")
	t.eq(_where(run, draft), {"home": "safe", "n": 3, "sealed": false}, "5 → 3：没交的还是 3 颗、没交")
	# 没交的 3 压到交出去的 5 上
	_drag_onto(screen, view, draft, sealed)
	t.eq(_where(run, sealed), {"home": "safe", "n": 5, "sealed": true}, "3 → 5：交出去的还是 5 颗")
	t.eq(_where(run, draft), {"home": "safe", "n": 3, "sealed": false}, "3 → 5：没交的没被锁")
	t.check(not screen.take_back(sealed.uid), "交出去的照旧拿不回")
	# 信使送来的那摞：两个方向同样不叠
	if sent != null:
		_drag_onto(screen, view, sent, draft)
		_drag_onto(screen, view, draft, sent)
		t.eq([_where(run, sent), _where(run, draft)], [{"home": "safe", "n": 4, "sealed": true}, {"home": "safe", "n": 3, "sealed": false}], "信使送来的 4 颗和没交的 3 颗：两个方向都不叠")
	# 背包里的 2 颗拖到交出去的那摞上
	var pack := _crystals(c, 2)
	t.check(run.board.try_add(pack, true), "背包里放 2 颗")
	t.check(not bool(drag.fuse_partner.call(pack, sealed)), "预览：背包里的不当交出去那摞的搭档")
	_drag_onto(screen, screen._inv.board_view, pack, sealed)
	t.eq(_where(run, sealed), {"home": "safe", "n": 5, "sealed": true}, "背包 2 → 交出去的 5：还是 5 颗")
	var at_pack := _where(run, pack)
	t.check(at_pack["n"] == 2 and not at_pack["sealed"] and at_pack["home"] in ["board", "safe"], "背包那 2 颗没被锁、没少（按普通落点处理，现在在 %s）" % at_pack["home"])
	if at_pack["home"] == "safe":
		t.check(screen.take_back(pack.uid), "落进格子的那 2 颗还能撤回")
	# 地上同种的一摞：不当交出去那摞的搭档（地上那条路不过落点过滤）
	var ground := _crystals(c, 2)
	run.storage.admit(ground)
	t.check(not bool(drag.fuse_partner.call(sealed, ground)) and not bool(drag.fuse_partner.call(ground, sealed)), "地上的 2 颗和交出去的互不当搭档")
	# 对照：没交的两摞照常叠
	var a2 := _crystals(c, 2)
	var b2 := _crystals(c, 2)
	_put(t, run, screen, a2, "再托 2 颗")
	_put(t, run, screen, b2, "又托 2 颗")
	t.check(bool(drag.fuse_partner.call(a2, b2)), "没交的两摞能合")
	_drag_onto(screen, view, a2, b2)
	t.eq(_where(run, b2), {"home": "safe", "n": 4, "sealed": false}, "没交的 2 叠到没交的 2 上 = 4 颗")
	t.eq(_where(run, a2)["home"], "", "叠上去的那摞没了")
	# 撤回没交的，再关上
	t.check(screen.take_back(draft.uid) and screen.take_back(b2.uid), "没交的都撤回")
	t.eq([_where(run, draft)["home"], _where(run, b2)["home"]], ["board", "board"], "撤回到棋盘")
	t.check(game.escape(), "关上")
	var keep := [sealed.uid] + ([sent.uid] if sent != null else [])
	var keys := SafeModule.of(run).sealed.keys()
	keys.sort()
	keep.sort()
	t.eq(keys, keep, "交出去的只有原来那几摞")
	t.check(flow.save(), "存档")
	game.queue_free()
	# 续局再败：交出去的只入库一次，撤回的按随身算
	var f := Support.flow(c, PREFIX, 10000.0, null, true)
	t.check(f.continue_run(), "续局")
	var back := f.run
	if back == null:
		Support.cleanup(PREFIX)
		return
	var stock0 := _stock(f.meta)
	t.eq([_where(back, sealed)["n"], _where(back, sealed)["sealed"], _where(back, draft)["home"], _where(back, draft)["sealed"]], [5, true, "board", false], "续局：5 颗还是交出去的、3 颗在棋盘上没交")
	back.fail(&"time_out")
	f.resume()
	var r: RunResult = f.result
	t.check(r != null and not r.is_extracted(), "这一局失败")
	if r == null:
		Support.cleanup(PREFIX)
		return
	var want := 5 + (4 if sent != null else 0)
	var counted := 0
	for inst in r.safe_items:
		counted += inst.stack_count()
	t.eq([r.safe_items.size(), counted], [keep.size(), want], "结算：托付的就是交出去那几摞（%d 颗）" % want)
	t.eq(String(r.destinations.get(draft.uid, {}).get("target", "")), "lost", "结算：撤回的 3 颗按随身（失败没带出）")
	f.finish_result()
	f.store_all()
	t.eq(_stock(f.meta) - stock0, want, "入库：交出去的 %d 颗只进一次" % want)
	Support.cleanup(PREFIX)
