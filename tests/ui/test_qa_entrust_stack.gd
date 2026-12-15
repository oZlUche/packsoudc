## QA-Entrust-Stack：托付屏里交出去的大地结晶和还没交的不叠成一摞。真实拖放落点，两个方向都走：
## 交出去的 5 压到没交的 3 上、没交的 3 压到交出去的 5 上，都不合，交出去的还是那 5 个、没交的还能取回；
## 地上同种的一摞也不当合的搭档；没交的两摞之间照常叠。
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


## 在托付格子里拿起 [param inst]，松手在 [param onto] 正中（真实 DragLayer 落点）；松手后手上若还拿着被顶出来的那件，撤销放回
static func _drag_onto(screen, inst: ItemInstance, onto: ItemInstance) -> void:
	var view: InventoryView = screen.safe_view()
	for i in 2:
		_sort(screen)
	var drag: DragLayer = screen._drag
	view.grab_requested.emit(view, inst.uid, view.item_rect(inst.uid).get_center())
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


static func frame_sealed_stack(t: TestCase, root: Window) -> void:
	t.begin("QA-Entrust-Stack · 交出去的 5 颗和没交的 3 颗大地结晶：真实拖放两个方向都不叠，交出去的还是 5、没交的还能取回；地上的不当搭档；没交的两摞照常叠")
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
	var run := flow.begin(c.chapter, kit, 1)
	var free := SafeTests.extract_node(run, true) if run != null else null
	if run == null or free == null:
		t.check(false, "开局、有免费撤离点")
		game.queue_free()
		Support.cleanup(PREFIX)
		return
	flow.pick_spawn(run.map.entry_ids[0])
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
	t.check(not bool(drag.fuse_partner.call(sealed, draft)) and not bool(drag.fuse_partner.call(draft, sealed)), "交出去的和没交的互不当合的搭档（拿起时不标）")
	# 交出去的 5 压到没交的 3 上
	_drag_onto(screen, sealed, draft)
	t.eq(_where(run, sealed), {"home": "safe", "n": 5, "sealed": true}, "5 → 3：交出去的还是格子里那 5 颗")
	t.eq(_where(run, draft), {"home": "safe", "n": 3, "sealed": false}, "5 → 3：没交的还是 3 颗、没交")
	# 没交的 3 压到交出去的 5 上
	_drag_onto(screen, draft, sealed)
	t.eq(_where(run, sealed), {"home": "safe", "n": 5, "sealed": true}, "3 → 5：交出去的还是 5 颗")
	t.eq(_where(run, draft), {"home": "safe", "n": 3, "sealed": false}, "3 → 5：没交的没被锁")
	t.check(not screen.take_back(sealed.uid), "交出去的照旧拿不回")
	# 地上同种的一摞：不当交出去那摞的搭档（地上那条路不过落点过滤）
	var ground := _crystals(c, 2)
	run.storage.admit(ground)
	t.check(not bool(drag.fuse_partner.call(sealed, ground)), "地上的 2 颗不当交出去那摞的搭档")
	# 对照：没交的两摞照常叠
	var more := _crystals(c, 2)
	_put(t, run, screen, more, "再托 2 颗")
	t.check(bool(drag.fuse_partner.call(more, draft)), "没交的两摞能合")
	_drag_onto(screen, more, draft)
	t.eq(_where(run, draft), {"home": "safe", "n": 5, "sealed": false}, "没交的 2 叠到没交的 3 上 = 5 颗")
	t.eq(_where(run, more)["home"], "", "叠上去的那摞没了")
	t.check(screen.take_back(draft.uid), "没交的那摞还能取回")
	t.eq(_where(run, draft)["home"], "board", "取回到棋盘")
	t.check(game.escape(), "关上")
	t.eq(SafeModule.of(run).sealed.keys(), [sealed.uid], "交出去的只有原来那 5 颗")
	game.queue_free()
	Support.cleanup(PREFIX)
