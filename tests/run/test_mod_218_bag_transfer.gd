extends RefCounted
## MOD-218：整包跨容器搬动与失败复位。真网格（战袋开局的棋盘）与地面列表：空包、跨容器旋转、自动逐件到地上、末件拒收、
## 目标中途变化、同一容器挪位、连续重试；对照原版在同样副本上的结果、包内相对坐标、批量通知；两轮读回 uid 集合不变。

const K := preload("res://core/run/mod_218/mod218_keys.gd")
const M := preload("res://core/run/mod_218/mod218_bag_move.gd")


static func _run() -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = MetaState.new()
	return s


static func _bag(s: RunState) -> ItemInstance:
	for it in s.board.items():
		if (it as ItemInstance).def.id == &"war_pack":
			return it
	return null


static func _fill(s: RunState, n: int) -> Array:
	var out: Array = []
	for y in s.board.size.y:
		for x in s.board.size.x:
			if out.size() >= n:
				return out
			var inst := ItemInstance.create(s.items.get_def(&"bandage"))
			if s.board.place(inst, Vector2i(x, y), 0):
				out.append(inst)
	return out


static func _empty_board(s: RunState) -> void:
	for it in s.board.items():
		var i := it as ItemInstance
		if i.def.id != &"war_pack":
			s.board.remove(i.uid)


## 原版在一份同样的副本上跑的结果
static func _orig(s: RunState, from: GridInventory, uid: int, to: ItemContainer, mode: String, at: Vector2i, rot: int) -> Array:
	var f2 := M._copy(from, s.items) as GridInventory
	var t2: ItemContainer = f2 if to == from else M._copy(to, s.items)
	var ok := M._run(f2, uid, t2, mode, at, rot)
	return [ok, M.layout(f2), M.layout(t2)]


static func run_grid_rotate(t: TestCase) -> void:
	t.begin("MOD-218 · 跨容器指定格旋转搬：包和内容物一起走，包内相对坐标不变；与原版一致；每个容器至多一次批量通知")
	var s := _run()
	_empty_board(s)
	var bag := _bag(s)
	var stuff := _fill(s, 2)
	t.check(bag != null and stuff.size() == 2 and s.board.is_bag_with_contents(bag.uid), "战袋里两件")
	var locals: Array = stuff.map(func(i: ItemInstance) -> Dictionary: return GridInventory.to_local(bag, i))
	var other := GridInventory.new(s.board.size, 9001, true)
	var o := _orig(s, s.board, bag.uid, other, "grid", Vector2i(0, 0), 1)
	var p := M.plan(s.board, bag.uid, other, s.items, "grid", Vector2i(0, 0), 1)
	t.eq([p["ok"], p["after_from"], p["after_to"]], o, "预览与原版副本结果一致")
	var r := M.commit(s.board, other, p)
	t.check(bool(r["ok"]), "提交")
	t.check(int(r["notices"]["from"]) <= 1 and int(r["notices"]["to"]) <= 1, "批量通知：来源 %d、目标 %d" % [r["notices"]["from"], r["notices"]["to"]])
	var got := other.get_item(bag.uid)
	t.check(got != null and got.rotation == 1, "包转了 1")
	t.eq(stuff.map(func(i: ItemInstance) -> Dictionary: return GridInventory.to_local(got, other.get_item(i.uid))), locals, "包内相对坐标不变")
	t.eq(String(M.commit(s.board, other, p)["why"]), "changed", "连续重试：changed")


static func run_auto_and_refusals(t: TestCase) -> void:
	t.begin("MOD-218 · 自动逐件到地上；空包不归这里；末件拒收整包退回、源容器无残留；目标中途变化 changed")
	var s := _run()
	_empty_board(s)
	var bag := _bag(s)
	t.eq(M.plan(s.board, bag.uid, s.storage, s.items)["why"], "not_loaded_bag", "空包：not_loaded_bag")
	var stuff := _fill(s, 3)
	var o := _orig(s, s.board, bag.uid, s.storage, "auto", Vector2i.ZERO, 0)
	var p := M.plan(s.board, bag.uid, s.storage, s.items)
	t.eq([p["ok"], p["after_from"], p["after_to"]], o, "到地上：预览与原版一致")
	t.check(bool(M.commit(s.board, s.storage, p)["ok"]) and s.storage.has_item(bag.uid) and stuff.all(func(i: ItemInstance) -> bool: return s.storage.has_item(i.uid)), "包和三件都在地上")
	var s2 := _run()
	_empty_board(s2)
	var bag2 := _bag(s2)
	_fill(s2, 3)
	var bsize: Vector2i = bag2.def.shape.size_rotated(0)
	var tight := GridInventory.new(bsize, 9002, false)
	var before := M.layout(s2.board)
	var o2 := _orig(s2, s2.board, bag2.uid, tight, "auto", Vector2i.ZERO, 0)
	var p2 := M.plan(s2.board, bag2.uid, tight, s2.items)
	t.eq([p2["why"], o2[0]], ["refused", false], "目标只放得下包和少量件：末件拒收（同原版）")
	t.eq(M.layout(s2.board), before, "预览不动源容器")
	t.eq(String(M.commit(s2.board, tight, p2)["why"]), "refused", "不提交")
	t.check(InventoryService.transfer_auto(s2.board, bag2.uid, tight) == false and M.layout(s2.board) == before and tight.item_count() == 0, "（对照）原版也整包退回、无残留")
	var s3 := _run()
	_empty_board(s3)
	var bag3 := _bag(s3)
	_fill(s3, 1)
	var p3 := M.plan(s3.board, bag3.uid, s3.storage, s3.items)
	s3.storage.admit(ItemInstance.create(s3.items.get_def(&"bandage")))
	t.eq(String(M.commit(s3.board, s3.storage, p3)["why"]), "changed", "目标中途变化：changed，不动")
	t.check(s3.board.has_item(bag3.uid), "包还在原处")


static func run_same_container_and_reload(t: TestCase) -> void:
	t.begin("MOD-218 · 同一容器内挪包；成功后两轮读回 uid 集合不变")
	var s := _run()
	_empty_board(s)
	var bag := _bag(s)
	_fill(s, 2)
	var bs: Vector2i = bag.def.shape.size_rotated(0)
	var at := Vector2i(s.board.size.x - bs.x, s.board.size.y - bs.y)
	var o := _orig(s, s.board, bag.uid, s.board, "grid", at, 0)
	var p := M.plan(s.board, bag.uid, s.board, s.items, "grid", at, 0)
	t.eq([p["ok"], p["after_from"]], [o[0], o[1]], "同容器：预览与原版一致（%s）" % [p["why"]])
	if bool(p["ok"]):
		t.check(bool(M.commit(s.board, s.board, p)["ok"]), "同容器提交")
	var ids: Array = M.layout(s.board).map(func(r: Array) -> int: return int(r[0]))
	var g: GridInventory = s.board
	for turn in 2:
		g = M._copy(g, s.items) as GridInventory
		t.eq(M.layout(g).map(func(r: Array) -> int: return int(r[0])), ids, "第 %d 次读回：uid 集合不变" % (turn + 1))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-218 · 明细开关：关 / 坏值只去明细，结果一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "on"}]:
		var s := _run()
		_empty_board(s)
		var bag := _bag(s)
		_fill(s, 2)
		var p := M.plan(s.board, bag.uid, s.storage, s.items, "auto", Vector2i.ZERO, 0, cfg)
		res.append([(p["detail"] as Array).size(), p["ok"], p["assist_why"]])
	t.check(int(res[0][0]) == 3, "开：三行明细（包 + 两件）")
	t.eq([res[1][0], res[2][0], res[2][2]], [0, 0, "bad_value"], "关 / 坏值：没明细")
	t.eq([res[1][1], res[2][1]], [res[0][1], res[0][1]], "结果一样")
