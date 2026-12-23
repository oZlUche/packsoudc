extends RefCounted
## MOD-559：通用局（自由模式、无进阶、无角色）RunState.leaving 上实际接着的监听与 _leave_current 的影响。
## 单步只走原入口 RunState.step_to；节点事件隔离成「到了就标用过」、进点闸门关掉（不让猎手 / 事件挡路），
## 在 leaving 末尾追加只读快照看离点那一刻。注入删边的阳性对照只在工具里跑。

const K := preload("res://core/run/mod_559/mod559_keys.gd")
const V := preload("res://core/run/mod_559/mod559_leave.gd")


static func _run(p_seed: int = 7) -> RunState:
	var c := TestSupport.load_content("free_mode", ["loadouts", "events"])
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], null)
	if s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	s.travel.arrival_gate = Callable()
	var tw: WeakRef = weakref(s.travel)
	s.travel.on_node_event = func(n: MapNode) -> void: (tw.get_ref() as MapTravel).mark_visited(n.id)
	return s


static func _drop(s: RunState, id: StringName) -> int:
	var inst := ItemInstance.create(s.items.get_def(id))
	s.storage.insert(inst)
	return inst.uid


static func _a(s: RunState) -> int:
	return s.travel.available_moves()[0]


static func _one_place(t: TestCase, s: RunState, uids: Array, what: String) -> void:
	var o := V.owners(s, uids)
	t.check(o.values().all(func(p): return (p as Array).size() == 1), what + "：每件只在一处 %s" % str(o))


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var s := _run()
	var n0 := s.leaving.get_connections().size()
	var a := _a(s)
	var r := V.step(s, a, {K.KEY: false})
	t.eq([r.own, r.ok, s.travel.current_id, s.leaving.get_connections().size()], ["off", true, a, n0], "关：照常走，不接快照")
	s.dispose()



static func run_listeners(t: TestCase) -> void:
	var s := _run()
	t.eq(V.listeners(s), [{"src": "SafeModule", "method": "_on_leaving"}, {"src": "NodeStorageModule", "method": "_on_leaving"},
		{"src": "AltarModule", "method": "_on_leaving"}], "通用局 leaving 上三个监听（按连接顺序）")
	var a := _a(s)
	var before := V.listeners(s)
	var r := V.step(s, a)
	t.eq(V.listeners(s), before, "单步之后监听原样（快照已断开）")
	t.eq([r.ok, r.left, r.second_refusal, r.refused], [true, true, false, []], "普通点：入口放行、离点、走成")
	t.check(not r.leave_diff.has("roads_md5") and not r.leave_diff.has("target_ok") and not r.leave_diff.has("cost") and not r.leave_diff.has("holding"),
		"离点那一刻：道路、费用、挂起、目标合法性都没变（变了的只有 %s）" % str(r.leave_diff))
	t.check(r.mid.target_ok, "原监听跑完后目标仍合法 → 不具备二次拒绝的条件")
	t.eq(r.after.clock - r.before.clock, r.before.cost, "实扣 = 入口前报价")
	s.dispose()



static func run_ground(t: TestCase) -> void:
	var s := _run()
	var start := s.travel.current_id
	var u1 := _drop(s, &"bandage")
	var u2 := _drop(s, &"earth_crystal")
	var a := _a(s)
	var r := V.step(s, a)
	t.eq([r.before.ground, r.mid.ground, r.mid.kept], [[u1, u2], [], {start: [u1, u2]}], "地面有物：离点那一刻（原监听跑完）地上清空、留在原点")
	t.eq(r.leave_diff.filter(func(k): return k in ["roads_md5", "target_ok", "cost", "holding"]), [], "道路 / 费用 / 挂起 / 目标都没动")
	_one_place(t, s, [u1, u2], "走开后")
	var back := V.step(s, start)
	t.eq([back.ok, back.after.ground, back.after.kept], [true, [u1, u2], {}], "重访：东西回到脚下")
	_one_place(t, s, [u1, u2], "重访后")
	s.dispose()



static func run_storage_switch(t: TestCase) -> void:
	var s := _run()
	var start := s.travel.current_id
	t.check(s.set_module_enabled(NodeStorageModule.ID, false), "按点暂存关掉（暂停）")
	var u1 := _drop(s, &"bandage")
	var a := _a(s)
	var r := V.step(s, a)
	t.eq([r.ok, r.mid.ground, r.mid.kept], [true, [u1], {}], "暂存暂停：原监听直接返回，离点那一刻（原监听跑完）东西还在地上")
	t.eq([r.after.ground, r.after.kept], [[], {start: [u1]}], "随后 _keep_ground 按原整理流程留在原点（leaving 之后、动身之前）")
	t.eq(V.owners(s, [u1]), {u1: ["kept@%d" % start]}, "归属唯一")
	t.check(s.set_module_enabled(NodeStorageModule.ID, true), "再打开")
	var r2 := V.step(s, start)
	t.eq([r2.ok, r2.after.ground, r2.after.kept], [true, [u1], {}], "打开后走回原点：原整理流程留下的东西回到脚下")
	s.dispose()



static func run_trade(t: TestCase) -> void:
	var s := _run()
	var shop_id := -1
	for id in s.map.node_ids():
		if s.map.get_node(id).type == &"shop":
			shop_id = id
			break
	t.check(shop_id >= 0, "图上有商店点")
	var prev := {s.travel.current_id: -1}
	var q: Array = [s.travel.current_id]
	while not q.is_empty():
		var at: int = q.pop_front()
		for nb in MapNavigator.available_moves(s.map, at):
			if not prev.has(nb):
				prev[nb] = at
				q.append(nb)
	var path: Array = []
	var x := shop_id
	while x != s.travel.current_id:
		path.push_front(x)
		x = int(prev[x])
	for id in path:
		s.step_to(id)
	t.eq(s.travel.current_id, shop_id, "走到商店点")
	s.wallet.earn(1000, &"test")
	s.events.handle(s.map.get_node(shop_id))
	var shop := s.events.current_shop
	t.not_null(shop, "开了店（交易会话）")
	if shop == null:
		return
	var mine_uid := _drop(s, &"bandage")     # 自由模式没背包：自己的东西在地上
	s.reconcile_owned()
	var mine := s.storage.get_item(mine_uid)
	var ware := shop.board.items()[0] as ItemInstance
	s.storage.remove(mine.uid)
	var placed := shop.board.try_add(mine, true)
	shop.board.remove(ware.uid)
	var took := s.storage.insert(ware)
	shop.sync()
	t.check(placed and took, "桌上：我的一件放到他那边、他的一件拿到我这边（地上）")
	var a := _a(s)
	var r := V.step(s, a)
	t.eq([r.ok, r.before.shop, r.mid.shop], [true, true, false], "交易会话：离点那一刻会话已关")
	var o := V.owners(s, [mine.uid, ware.uid])
	t.eq([o[ware.uid], shop.board.has_item(ware.uid)], [[], true], "他的货退回他的棋盘（不在我这）")
	t.eq((o[mine.uid] as Array).size(), 1, "我的那件回来了，只在一处 %s" % str(o[mine.uid]))
	t.check(r.mid.target_ok and not r.leave_diff.has("roads_md5"), "关会话不改路、不改目标合法性")
	s.dispose()



static func run_pending(t: TestCase) -> void:
	var s := _run()
	var a := _a(s)
	s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
	var r := V.step(s, a)
	t.eq([r.ok, r.left, r.refused, r.after.at], [false, false, [], r.before.at], "未结战斗：入口直接拒，不离点、不发 refused")
	t.eq(r.move_diff, [], "什么都没变")
	s.events.pending_battle = {}
	s.events.pending_ransom = {"price": 10}
	var r2 := V.step(s, a)
	t.eq([r2.ok, r2.left], [false, false], "待付买路钱（pending_ransom）：同样入口拒")
	s.events.pending_ransom = {}
	var far := -1
	for id in s.map.node_ids():
		if id != s.travel.current_id and not s.travel.available_moves().has(id):
			far = id
			break
	var r3 := V.step(s, far)
	t.eq([r3.ok, r3.left, r3.refused], [false, false, ["not_adjacent"]], "不相邻：预检拒（旅程发 refused），不离点")
	s.dispose()
