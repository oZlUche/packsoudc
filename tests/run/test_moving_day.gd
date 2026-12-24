extends RefCounted
## AREA-02 帮人搬家：十条纸条、任意四条都有解、家当带不走、报酬按条数给、读档不重抽、钟走完先结账、隔 3 趟再开。

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Solver := preload("res://tests/run/house_solver.gd")
const SLOT := "moving_day"
const HERE := &"moving_day"
const MINE := &"sunken_mine"
const SIZE := Vector2i(6, 5)


static func _flow(c: TestSupport.Content, open: bool = true) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	if open:
		f.meta.grant_unlock(&"main:sunken_mine")
		f.meta.core_clears.append(MINE)
	return f


static func _begin(f: GameFlow, s: int = 7) -> MovingModule:
	var r := f.begin(f.chapter_of(HERE), null, s)
	f.resume()
	return MovingModule.of(r)


static func _car(rows: Dictionary) -> Dictionary:
	var out := {}
	for k: String in rows:
		out[k] = rows[k].map(func(c: Array) -> Vector2i: return Vector2i(c[0], c[1]))
	return out


## 照解法把车装好（家当从各间屋里拿）
static func _pack_cart(m: MovingModule, car: Dictionary) -> void:
	for key: String in car:
		var def := HouseThings.def(key)
		for at: int in m.rooms:
			for inst: ItemInstance in m.rooms[at].items().duplicate():
				if HouseThings.key_of(inst) == key:
					m.rooms[at].remove(inst.uid)
		var want: Array = car[key].duplicate()
		want.sort()
		var low: Vector2i = want.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return Vector2i(mini(a.x, b.x), mini(a.y, b.y)))
		for rot in 4:
			var here := def.cells_rotated(rot).map(func(c: Vector2i) -> Vector2i: return c + low)
			here.sort()
			if here == want:
				m.cart.place(ItemInstance.create(def), low, rot)
				break


static func run_notes(t: TestCase) -> void:
	t.begin("AREA-02 十条纸条各测做到和没做到")
	var bed := [[0, 3], [1, 3], [2, 3], [0, 4], [1, 4], [2, 4]]
	var cases := {
		"bed": [{"bed": bed}, {"nest": [[0, 0], [1, 0]]}],
		"mirror": [{"mirror": [[0, 0], [0, 1]], "stove": [[2, 0], [3, 0], [2, 1], [3, 1]]}, {"mirror": [[0, 0], [0, 1]], "stove": [[1, 1], [2, 1], [1, 2], [2, 2]]}],
		"pots": [{"pot_big": [[0, 0], [1, 0], [0, 1], [1, 1]], "pot_mid": [[2, 0], [3, 0], [2, 1]], "pot_small": [[4, 0], [5, 0]]},
			{"pot_big": [[0, 0], [1, 0], [0, 1], [1, 1]], "pot_mid": [[2, 0], [3, 0], [2, 1]], "pot_small": [[4, 1], [5, 1]]}],
		"heavy": [{"bed": bed, "books": [[3, 4], [4, 4]], "nest": [[0, 0], [1, 0]]}, {"bed": bed, "books": [[3, 3], [4, 3]], "nest": [[0, 4], [1, 4]]}],
		"nest": [{"nest": [[5, 1], [5, 2]]}, {"nest": [[2, 2], [3, 2]]}],
		"books": [{"books": [[0, 1], [1, 1]], "lamp": [[2, 0]]}, {"books": [[0, 1], [1, 1]], "lamp": [[1, 0]]}],
		"seat": [{"bed": bed}, {}],
		"his": [{"bed": bed}, {"his_rod": [[0, 0], [1, 0], [2, 0], [3, 0]]}],
		"seeds": [{"seeds": [[2, 0], [3, 0]]}, {"seeds": [[2, 1], [3, 1]]}],
		"lamp": [{"lamp": [[0, 0]]}, {}],
	}
	t.eq(cases.keys(), HouseNotes.ids(), "十条都在")
	var full := {}
	for y in 5:
		for x in 6:
			if (x + y) % 2 == 0:
				full["x%d_%d" % [x, y]] = [[x, y]]
	cases["seat"][1] = full     # 隔一格放一件：没有一块 2×2
	var no_seat := full.duplicate()
	no_seat.erase("x0_0")
	no_seat["lamp"] = [[0, 0]]
	cases["lamp"][1] = no_seat
	for id: String in cases:
		t.check(HouseNotes.done(id, _car(cases[id][0]), SIZE), "%s 做到" % id)
		t.check(not HouseNotes.done(id, _car(cases[id][1]), SIZE), "%s 没做到" % id)
	for id in ["bed", "mirror", "pots", "heavy", "nest", "books", "seeds", "lamp"]:
		t.check(not HouseNotes.done(id, {}, SIZE), "%s 空车不算" % id)
	t.check(HouseNotes.done("lamp", {"lamp": [Vector2i(5, 4)]}, SIZE), "灯在右下角")


static func run_solvable(t: TestCase) -> void:
	t.begin("AREA-02 十条里任意四条：穷举都摆得出来，而且够半车")
	var ids := HouseNotes.ids()
	var bad := []
	var n := 0
	for a in ids.size():
		for b in range(a + 1, ids.size()):
			for c in range(b + 1, ids.size()):
				for d in range(c + 1, ids.size()):
					var four := [ids[a], ids[b], ids[c], ids[d]]
					n += 1
					var car := Solver.solve(four)
					if car.is_empty() or HouseNotes.taken(car).size() < 15 or not four.all(func(x: String) -> bool: return HouseNotes.done(x, car, SIZE)):
						bad.append(four)
	t.eq([n, bad], [210, []], "210 组都有解")


static func run_house(t: TestCase) -> void:
	t.begin("AREA-02 屋子：200 个种子都是 24 件、点名的十三件都在、放得下；家当不在道具库里，重量两两不同")
	var c := Base._content()
	var f := _flow(c)
	var bad := []
	for s in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var got := HouseThings.draw(24, rng)
		if got.size() != 24 or not HouseThings.ALWAYS.all(func(k: String) -> bool: return got.has(k)):
			bad.append(s)
		for i in 8:
			var ground := GridInventory.new(Vector2i(8, 5), 0, false)
			for k in got.slice(i * 3, i * 3 + 3):
				if not ground.try_add(ItemInstance.create_preview(HouseThings.def(k), 0, i + 1 + ground.item_count()), true):
					bad.append([s, k])
	t.eq(bad, [], "都对")
	var kg := {}
	var area := 0
	for k: String in HouseThings.TABLE:
		kg[HouseThings.TABLE[k]["kg"]] = true
		area += HouseThings.def(k).cell_count()
		t.is_null(c.items.get_def(HouseThings.def(k).id), "%s 不在道具库" % k)
		t.not_null(c.items.get_def(HouseThings.gift(k)["id"]), "%s 换得成材料" % k)
	t.eq(kg.size(), HouseThings.TABLE.size(), "重量两两不同")
	var m := _begin(f)
	t.eq([m.rooms.size(), m.notes.size(), m.cart.size], [8, 4, SIZE], "8 间屋、4 条、6×5")
	t.eq(m.left_behind().size(), 24, "一共 24 件")
	S.cleanup(SLOT)


static func run_trip(t: TestCase) -> void:
	t.begin("AREA-02 一趟：开场看纸条，8 间走得完；做到几条挑几次，档位对；读档不重抽；家当带不走")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	var r := f.run
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
		f.resume()
	t.eq([f.screen, m.at_door()], [GameFlow.Screen.MOVING, true], "先在门口看见纸条")
	t.check(f.moving_close(), "收起")
	for id in range(1, 9):
		t.check(f.step_to(id), "走到 %d" % id)
		t.eq([f.screen, m.ground().item_count()], [GameFlow.Screen.MOVING, 3], "第 %d 间开着，三件" % id)
		f.moving_close()
		t.eq(f.screen, GameFlow.Screen.MAP, "回地图")
	t.eq(CountdownModule.of(r).left(), 4, "看完八间剩 4 点")
	_pack_cart(m, Solver.solve(m.notes))
	t.eq([m.done_notes().size(), m.loaded_enough()], [4, true], "四条都做到")
	var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	var bm := MovingModule.of(back)
	t.eq([bm.car(), bm.notes, bm.left_behind()], [m.car(), m.notes, m.left_behind()], "存读后车、纸条、屋里都一样")
	t.eq(bm.offer(2).map(_id), m.offer(2).map(_id), "报酬不重抽")
	back.dispose()
	f.step_to(1)
	f.moving_close()
	f.step_to(0)
	t.eq(f.screen, GameFlow.Screen.MOVING, "回到门口")
	var coins := r.wallet.balance
	var rows := m.full_rows()
	t.check(f.moving_depart() and m.tally, "出发先结账")
	t.eq(r.wallet.balance - coins, mini(100, rows * 20), "装满几排给几排的钱")
	t.check(not f.moving_go(), "没挑完走不了")
	var got: Array[ItemInstance] = []
	var tiers := []
	while m.picks_left() > 0:
		t.eq(m.offer(m.picked).size(), 3, "三件里挑")
		got.append(f.moving_pick(1))
		tiers.append(got.back().def.rarity)
	t.eq(tiers, [1, 2, 3, 3], "优良、稀有、史诗、再一件史诗")
	t.is_null(f.moving_pick(0), "没有第五次")
	var key := m.left_behind()[0]
	var mats := f.moving_gift(key)
	t.eq([mats.size(), f.moving_gift(m.left_behind()[1]).size()], [HouseThings.gift(key)["count"], 0], "送一件，只送一件")
	t.eq(m.last_line(), UiText.t("moving.gone_all"), "一次都没回头")
	t.check(f.moving_go(), "走了")
	t.eq(f.result.outcome, &"extracted", "算成功撤离")
	t.check(got.all(func(i: ItemInstance) -> bool: return f.result.carried.any(func(x: ItemInstance) -> bool: return x.uid == i.uid)), "报酬都回了营地")
	t.check(not f.result.carried.any(func(x: ItemInstance) -> bool: return String(x.def.id).begins_with(HouseThings.PREFIX)), "家当一件都没跟回来")
	t.check(not f.available_chapters().any(func(ch: ChapterDef) -> bool: return ch.id == HERE), "刚去过，关着")
	t.eq(f.meta.side_waits, {"moving_day": 3}, "再打 3 趟主图才开")
	S.cleanup(SLOT)


static func _id(d: ItemDef) -> StringName:
	return d.id


static func run_empty(t: TestCase) -> void:
	t.begin("AREA-02 空车不能白拿；做到几条就到哪一档；钟走完先看完这间屋再结账，读档还在结账")
	var c := Base._content()
	var f := _flow(c)
	t.check(not _flow(c, false).available_chapters().any(func(ch: ChapterDef) -> bool: return ch.id == HERE), "没赢过沉根矿井：没有")
	f = _flow(c)
	var m := _begin(f, 3)
	var r := f.run
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
		f.resume()
	f.moving_close()
	m.notes = ["seat", "his", "bed", "mirror"]
	t.eq([m.done_notes().size(), m.picks()], [2, 0], "空车：两条碰巧算做到，但一次都不能挑")
	for i in 12:
		t.eq(m.tally, false, "第 %d 步前没结账" % (i + 1))
		f.step_to([1, 2][i % 2])
		if f.screen == GameFlow.Screen.MOVING:
			f.moving_close() if i < 11 else null
	t.eq([f.screen, m.tally, CountdownModule.of(r).left()], [GameFlow.Screen.MOVING, false, 0], "钟走完，这间屋还能搬")
	_pack_cart(m, _car({"bed": [[0, 3], [1, 3], [2, 3], [0, 4], [1, 4], [2, 4]], "quilt": [[3, 3], [4, 3], [3, 4], [4, 4]],
		"books": [[0, 0], [1, 0]], "pot_mid": [[2, 0], [3, 0], [2, 1]]}))
	t.check(m.loaded_enough() and m.picks() == 3, "座位、他的、床三条")
	f.moving_close()
	t.eq([m.tally, f.screen], [true, GameFlow.Screen.MOVING], "收起就结账")
	f.moving_pick(0)
	var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
	t.eq([MovingModule.of(back).tally, MovingModule.of(back).picks_left(), MovingModule.of(back).open()], [true, 2, true], "读档还在结账，挑过的不再给")
	t.eq(back.wallet.balance, r.wallet.balance, "钱不重给")
	back.dispose()
	f.moving_pick(0)
	f.moving_pick(0)
	f.moving_gift("")
	t.eq(m.last_line(), UiText.t("moving.gone"), "回了一次头")
	t.check(f.moving_go() and r.end_reason == SideAreaDef.HOME, "回营地")
	S.cleanup(SLOT)
