## P07-1O · 「试一试」的判定（P07EarthChallenge）：只读 1A 预览和格挡数。起手、对角、共边但在大地、穹顶、
## 暂存都不算；同一摆法原规则只算「还差打开试用」，开了试用才算达成（A 少 1、B 多 1、B 本体不变）；
## 两种合法解法；按身份分清谁给谁（同名两面盾对调、第三面盾抢走接收）；整盘扫一遍和 1A、格挡数逐个对上；
## 判定不动棋盘、编号计数器和随机流，判与不判格挡数一样。
extends RefCounted

const C := preload("res://core/run/faith/p07_earth_challenge.gd")
const D := preload("res://core/run/faith/p07_earth_demo.gd")


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## A fresh free-trial board with A at [param pa] and B at [param pb] (Vector2i(-1, -1) = set aside)
static func _board(d: P07EarthDemo, pa: Vector2i, pb: Vector2i) -> GridInventory:
	var f = d.free
	D.reset_trial(f)
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	f.move(b, Vector2i.ZERO, 0, [] as Array[int], true)     # out of the way first
	f.move(a, pa if pa.x >= 0 else Vector2i.ZERO, 0, [] as Array[int], pa.x < 0)
	f.move(b, pb if pb.x >= 0 else Vector2i.ZERO, 0, [] as Array[int], pb.x < 0)
	return f.board


static func run_states(t: TestCase) -> void:
	t.begin("P07-1O · 判定：起手、对角、共边但在大地、穹顶、暂存都还没有；原规则只差打开试用；开试用达成：A 少 1、B 多 1、B 本体不变；两种解法")
	var d := P07EarthDemo.new(_items(), "c1")
	var f = d.free
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	var g := C.evaluate(f.board, a, b, true)
	t.eq([g["state"], g["reason"], g["met"]], [C.NOT_YET, P07EarthShare.REASON_GROUND, false], "起手 A (0,0)、B (0,4)：A 在大地，还没有")
	var cases := [
		[Vector2i(1, 1), Vector2i(3, 3), C.NOT_YET, P07EarthShare.REASON_NO_NEIGHBOUR, "对角相碰"],
		[Vector2i(0, 0), Vector2i(2, 0), C.NOT_YET, P07EarthShare.REASON_GROUND, "共边但 A 贴边（大地）"],
		[Vector2i(2, 2), Vector2i(4, 4), C.NOT_YET, P07EarthShare.REASON_DOME, "A 压中心（穹顶）"],
		[Vector2i(1, 1), Vector2i(-1, -1), C.OFF_BOARD, "", "B 在暂存"],
		[Vector2i(-1, -1), Vector2i(3, 1), C.OFF_BOARD, "", "A 在暂存"],
	]
	for row in cases:
		var bd := _board(d, row[0], row[1])
		g = C.evaluate(bd, a, b, true)
		t.eq([g["state"], g["reason"], g["met"], g["gain"]], [row[2], row[3], false, 0], "%s：%s" % [row[4], row[2]])
	for sol in [[Vector2i(1, 2), Vector2i(3, 3), "解法 1：A 支柱、B 穹顶"], [Vector2i(1, 1), Vector2i(3, 1), "解法 2：两面都是支柱"]]:
		var bd := _board(d, sol[0], sol[1])
		var off := C.evaluate(bd, a, b, false)
		t.eq([off["state"], off["met"], off["loss"], off["gain"]], [C.RULE_OFF, false, 1, 1], "%s，原规则：只差打开试用" % sol[2])
		var on := C.evaluate(bd, a, b, true)
		t.eq([on["state"], on["met"], on["target"], on["loss"], on["gain"], on["a_extra"], on["b_extra"]], [C.MET, true, b, 1, 1, [1, 0], [1, 2]],
			"%s，开试用：达成，A 额外 +1 → +0，B 额外 +1 → +2" % sol[2])
		var body: Array = on["b_body"]
		var total: Array = on["b_total"]
		t.check(body[0] == body[1] and int(total[1]) - int(total[0]) == 1, "%s：B 本体格挡 %d 不变，合计多 1" % [sol[2], int(body[0])])
	d.close()


static func run_identity(t: TestCase) -> void:
	t.begin("P07-1O · 按身份：同名两面盾对调问「A 能不能给 B」不成立；第三面盾被规则选中时，问 B 不算达成；不合法的输入什么都不说")
	var d := P07EarthDemo.new(_items(), "c2")
	var f = d.free
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	var bd := _board(d, Vector2i(1, 2), Vector2i(3, 3))
	t.check(Names.of_item(f.item(a)) == Names.of_item(f.item(b)), "两面盾同名")
	var swapped := C.evaluate(bd, b, a, true)
	t.eq([swapped["state"], swapped["reason"], swapped["met"]], [C.NOT_YET, P07EarthShare.REASON_NO_LAYER, false], "对调：B 没有大地守护，不成立")
	for bad in [[null, a, b], [bd, a, a], [bd, GridInventory.EMPTY_UID, b], [bd, a, GridInventory.EMPTY_UID]]:
		t.eq(C.evaluate(bad[0], bad[1], bad[2], true)["state"], C.OTHER, "不合法的输入：%s" % [bad.slice(1)])
	# a third shield on the other side of A: whichever the rule picks, only that one can be the answer
	var board := bd.layout_copy()
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = D.UID_BASE + 50
	var third := ItemInstance.create(f.item(b).def)
	ItemInstance._next_uid = saved
	t.check(board.place(third, Vector2i(1, 4), 0), "第三面盾放在 A 下边，也和 A 共边")
	var pick := int(P07EarthDemo.share(board, a, false)["target_uid"])
	var other := b if pick == third.uid else third.uid
	t.check(pick == b or pick == third.uid, "规则从两面邻盾里选了一面（%d）" % pick)
	t.eq(C.evaluate(board, a, pick, true)["state"], C.MET, "问规则选中的那面：达成")
	var g := C.evaluate(board, a, other, true)
	t.eq([g["state"], g["met"], g["target"]], [C.OTHER, false, pick], "问另一面：不算达成，也不冒认")
	d.close()


static func run_sweep(t: TestCase) -> void:
	t.begin("P07-1O · 整盘扫一遍：A、B 每种合法摆法，达成 = 1A 原规则会传给 B 且开了试用；达成时格挡数逐个对上（A 合计少 1、B 合计多 1、B 本体不变）")
	var d := P07EarthDemo.new(_items(), "c3")
	var f = d.free
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	var layouts := 0
	var met := 0
	var bad: Array = []
	for ya in 6:
		for xa in 6:
			for yb in 6:
				for xb in 6:
					var pa := Vector2i(xa, ya)
					var pb := Vector2i(xb, yb)
					if absi(pa.x - pb.x) < 2 and absi(pa.y - pb.y) < 2:
						continue     # overlap
					var bd := _board(d, pa, pb)
					if bd.get_item(a).origin != pa or bd.get_item(b).origin != pb:
						bad.append([pa, pb, "not placed"])
						continue
					layouts += 1
					var off := P07EarthDemo.share(bd, a, false)
					var would := String(off["reason"]) == P07EarthShare.REASON_DISABLED and int(off["target_uid"]) == b
					var on := C.evaluate(bd, a, b, true)
					var no := C.evaluate(bd, a, b, false)
					if bool(on["met"]) != would or no["state"] != (C.RULE_OFF if would else C.NOT_YET):
						bad.append([pa, pb, on["state"], no["state"]])
						continue
					if not would:
						continue
					met += 1
					var bo := P07EarthDemo.blocks(bd, a, false)
					var bt := P07EarthDemo.blocks(bd, a, true)
					if int(bo[a]["total"]) - int(bt[a]["total"]) != 1 or int(bt[b]["total"]) - int(bo[b]["total"]) != 1 or int(bo[b]["body"]) != int(bt[b]["body"]):
						bad.append([pa, pb, "numbers"])
	print("   扫过 %d 种摆法，达成 %d 种" % [layouts, met])
	t.check(layouts > 900 and met > 0, "扫过 %d 种摆法，其中 %d 种能达成" % [layouts, met])
	t.eq(bad, [], "每一种都和 1A、格挡数对上")
	d.close()


static func run_pure(t: TestCase) -> void:
	t.begin("P07-1O · 只读：判定不动棋盘、物件、编号计数器、全局随机流；判与不判，格挡数和 1A 预览都一样")
	var d := P07EarthDemo.new(_items(), "c4")
	var f = d.free
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	var bd := _board(d, Vector2i(1, 2), Vector2i(3, 3))
	var before := JSON.stringify([bd.to_dict(), f.item(a).state, f.item(b).state])
	var blocks_before := JSON.stringify([P07EarthDemo.blocks(bd, a, true), P07EarthDemo.share(bd, a, true)])
	var uid0 := ItemInstance._next_uid
	seed(9191)
	var r0 := randi()
	seed(9191)
	for _n in 5:
		C.evaluate(bd, a, b, true)
		C.evaluate(bd, a, b, false)
	t.eq(randi(), r0, "全局随机流没动")
	t.eq(ItemInstance._next_uid, uid0, "编号计数器没动")
	t.eq(JSON.stringify([bd.to_dict(), f.item(a).state, f.item(b).state]), before, "棋盘和两面盾原样")
	t.eq(JSON.stringify([P07EarthDemo.blocks(bd, a, true), P07EarthDemo.share(bd, a, true)]), blocks_before, "判完之后格挡数、1A 预览和判之前一样")
	t.check(not d.discovered() and d.events.size() == 1, "没有发现，演练档里只有开局那一条")
	d.close()
