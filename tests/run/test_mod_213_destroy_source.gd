extends RefCounted
## MOD-213：销毁实物时核对来源与通知。真棋盘与地面：合法销毁只通知一次；移动后旧请求、异局同号、同名异件、读回后旧实例重放、
## 回调重入、没有订阅者；换位、丢下不算销毁；拒绝不动件；局档除了被销毁那件以外不变（不抽随机数）。

const K := preload("res://core/run/mod_213/mod213_keys.gd")
const M := preload("res://core/run/mod_213/mod213_destroy.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _run(c: TestSupport.Content) -> RunState:
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = MetaState.new()
	return s


static func _place(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	for y in s.board.size.y:
		for x in s.board.size.x:
			if s.board.place(inst, Vector2i(x, y), 0):
				return inst
	return null


static func _snap(s: RunState) -> Dictionary:
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	return d


static func run_legit(t: TestCase) -> void:
	t.begin("MOD-213 · 合法销毁：棋盘 / 地上各一件，移除并只通知一次；同名另一把不动；局档只差那一件")
	var c := _content()
	var s := _run(c)
	var k1 := _place(s, &"knife")
	var k2 := _place(s, &"knife")
	var g := ItemInstance.create(s.items.get_def(&"bandage"))
	s.storage.admit(g)
	t.check(k1 != null and k2 != null, "两把同名刀在棋盘")
	var calls: Array = [0]
	s.item_destroyed.connect(func(_i: ItemInstance, _r: StringName) -> void: calls[0] += 1)
	var before := _snap(s)
	var r := M.destroy(s, k1, s.board)
	t.check(bool(r["ok"]) and int(r["events"]) == 1 and calls[0] == 1, "棋盘那把：销毁，通知一次")
	t.check(not s.board.has_item(k1.uid) and s.board.has_item(k2.uid), "同名另一把不动")
	var after := _snap(s)
	var changed: Array = []
	for k in before:
		if JSON.stringify(before[k]) != JSON.stringify(after.get(k)):
			changed.append(k)
	t.check(changed.size() <= 2 and changed.has("board"), "局档只有棋盘（与相关记账）变了：%s" % [changed])
	t.check(bool(M.destroy(s, g, s.storage)["ok"]) and s.storage.get_item(g.uid) == null, "地上那件：销毁")
	t.eq(r["log"], [{"uid": k1.uid, "def": "knife", "from": "board", "reason": "erosion"}], "记录：哪件、从哪、为什么")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-213 · 拒绝不动件：移动后旧请求、异局同号、读回后的旧实例、未知原因、空件")
	var c := _content()
	var s := _run(c)
	var k := _place(s, &"knife")
	InventoryService.transfer_auto(s.board, k.uid, s.storage)
	var mv := M.destroy(s, k, s.board)
	t.eq([mv["why"], mv["events"]], ["moved", 0], "已挪到地上，拿棋盘的旧请求：moved")
	t.check(s.storage.has_item(k.uid), "件还在地上")
	var other := _run(c)
	var twin := ItemInstance.create(other.items.get_def(&"knife"))
	twin.uid = k.uid
	other.storage.admit(twin)
	t.eq(M.destroy(other, k, other.storage)["why"], "other_instance", "异局同号：other_instance")
	t.check(other.storage.has_item(k.uid) and s.storage.has_item(k.uid), "两边的件都在")
	t.eq(M.destroy(s, k, other.storage)["why"], "not_this_run", "别的局的容器：not_this_run")
	var k2 := _place(s, &"knife")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.eq(M.destroy(back, k2, back.board)["why"], "other_instance", "读回后拿旧实例重放：other_instance")
	t.check(back.board.has_item(k2.uid), "读回的那件还在")
	t.check(back.destroy_item(k2, back.board), "（对照）原版拿旧实例照删了读回后同号的那件")
	t.eq(M.destroy(s, k2, s.board, &"sold")["why"], "reason_unknown", "未知原因：不扩大可销毁对象")
	t.eq(M.destroy(s, null, s.board)["why"], "no_item", "空件")
	t.check(s.board.has_item(k2.uid), "拒绝后件都在")


static func run_reentry_and_no_listener(t: TestCase) -> void:
	t.begin("MOD-213 · 回调里再销毁同一件被拦（missing），只通知一次；没有订阅者也照样移除")
	var c := _content()
	var s := _run(c)
	var k := _place(s, &"knife")
	var inner: Array = []
	s.item_destroyed.connect(func(i: ItemInstance, _r: StringName) -> void: inner.append(M.destroy(s, i, s.board)["why"]))
	var r := M.destroy(s, k, s.board)
	t.check(bool(r["ok"]) and int(r["events"]) == 1, "外层：销毁，通知一次")
	t.eq(inner, ["missing"], "回调里重入：missing")
	var bare := _run(c)
	var k2 := _place(bare, &"knife")
	t.check(bool(M.destroy(bare, k2, bare.board)["ok"]) and not bare.board.has_item(k2.uid), "没有订阅者：照样移除")


static func run_classify(t: TestCase) -> void:
	t.begin("MOD-213 · 换位、丢下、捡起不算销毁；走销毁入口的算 destroyed")
	var c := _content()
	var s := _run(c)
	var a := _place(s, &"knife")
	var b := _place(s, &"knife")
	var d := _place(s, &"bandage")
	var g := ItemInstance.create(s.items.get_def(&"bandage"))
	s.storage.admit(g)
	var w0 := M.watch(s)
	InventoryService.transfer_auto(s.board, a.uid, s.storage)
	InventoryService.transfer_auto(s.storage, g.uid, s.board)
	M.destroy(s, d, s.board)
	var res := M.diff(w0, M.watch(s), [d.uid])
	t.eq([res[a.uid], res[g.uid], res[d.uid], res[b.uid]], ["dropped", "picked", "destroyed", "kept"], "丢下 / 捡起 / 销毁 / 留着")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-213 · 记录开关：关 / 坏值只去记录；信号与订阅照常")
	var c := _content()
	for cfg in [{K.KEY: false}, {K.KEY: 1}]:
		var s := _run(c)
		var k := _place(s, &"knife")
		var calls: Array = [0]
		s.item_destroyed.connect(func(_i: ItemInstance, _r: StringName) -> void: calls[0] += 1)
		var r := M.destroy(s, k, s.board, &"erosion", cfg)
		t.check(bool(r["ok"]) and (r["log"] as Array).is_empty() and calls[0] == 1, "%s：没记录，订阅照收一次" % [cfg])
