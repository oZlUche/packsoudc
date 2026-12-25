## CARGO-01 难带的货（docs/plans/2026-12-24-awkward-cargo.md）：六件的脾气各一次好的、一次坏的；坏了几档给多少；
## 送到、没送到、战败；读档不换货、不重抽收货点；卖、拆、存、押都不行；七张主图各档规模的收货点；没接货时什么都不多
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const N2 := preload("res://tests/run/test_note_02.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const Result := preload("res://ui/game/result_screen.gd")
const MAP := "rest_two_exits"


## 棋盘上铺两只皮包（6×3），货放在 [param at]，站上出生点；收货点先挪到走不到的地方，专看脾气
static func _with(c: TestSupport.Content, id: StringName, at: Vector2i, rot: int = 0) -> RunState:
	var r := RunState.start(TestSupport.on_map(c.chapter, MAP), 1, c.items, c.enemies, c.sets, [] as Array[StringName])
	r.board.clear()
	for x in [0, 3]:
		r.board.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i(x, 0), 0)
	r.board.place(Cargo.make(c.items.get_def(id)), at, rot)
	r.module_inputs[CargoModule.ID] = {"pool": [{"id": "ale", "n": 2}, {"id": "ration", "n": 1}]}
	r.install_module(CargoModule.new())
	r.pick_spawn(1)
	CargoModule.of(r).to = 4
	return r


static func _goods(r: RunState) -> ItemInstance:
	return CargoModule.of(r).item()


static func _hurt(r: RunState) -> int:
	return Cargo.hurt_of(_goods(r))


static func _put(r: RunState, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var it := ItemInstance.create(r.items.get_def(id))
	return it if r.board.place(it, at, rot) else null


## 在出生点和两个休息点之间来回走 [param n] 步
static func _pace(t: TestCase, r: RunState, n: int) -> void:
	for i in n:
		if not r.events.pending.is_empty():
			r.events.choose(-1)
		if not r.travel.step_to(5 if r.travel.current_id == 1 else 1):
			t.check(false, "第 %d 步走得动" % i)
			return


static func _fight(r: RunState) -> void:
	r.events.last_battle = {}
	r.events.battle_finished.emit(r.current_node(), BattleResult.new(), true)


static func run_eggs(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("鸡蛋：上面空着、贴着盘顶都不碎；压着几格一场碎几颗，碎完为止")
	var r := _with(c, Cargo.EGGS, Vector2i(0, 1))
	_fight(r)
	t.eq(_hurt(r), 0, "上面空着")
	_put(r, &"salve", Vector2i(1, 0))
	_fight(r)
	t.eq(_hurt(r), 1, "压着一格碎一颗")
	_pace(t, r, 2)
	t.eq(_hurt(r), 1, "走路不碎")
	_put(r, &"salve", Vector2i(0, 0))
	for i in 4:
		_fight(r)
	t.eq([_hurt(r), Cargo.badge_of(_goods(r))], [6, "0"], "压着两格一场两颗，最多六颗")
	r = _with(c, Cargo.EGGS, Vector2i(0, 0))
	_fight(r)
	t.eq(_hurt(r), 0, "贴着盘顶")


static func run_glass(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("玻璃：转不了方向，掉到地上再捡也是原来的朝向；挨着金属每走一步一道，最多三道")
	var r := _with(c, Cargo.GLASS, Vector2i(0, 1))
	var pane := _goods(r)
	_pace(t, r, 3)
	t.eq(_hurt(r), 0, "旁边没有金属")
	t.check(not r.board.can_place_item(pane, Vector2i(0, 0), 2) and r.board.can_place_item(pane, Vector2i(1, 0), 0), "只能照原来的朝向挪")
	r.board.remove(pane.uid)
	pane.rotation = 1     # 躺在地上时会转
	t.check(r.board.try_add(pane) and pane.rotation == 0, "放回来还是横的")
	r.board.remove(pane.uid)
	r.board.place(pane, Vector2i(0, 1), 0)
	t.not_null(_put(r, &"shortsword", Vector2i(5, 0)), "短剑竖着贴在右边")
	_pace(t, r, 2)
	t.eq(_hurt(r), 2, "两步两道")
	_pace(t, r, 4)
	t.eq(_hurt(r), 3, "最多三道")


static func run_fish(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("冰着的鱼：三步化一格、轻 1 重；挨着冰霜不化；十步以内都算完好；在脚下也认得")
	var r := _with(c, Cargo.FISH, Vector2i(0, 0))
	_pace(t, r, 2)
	t.eq([_hurt(r), ItemWeight.of_in(_goods(r), r.board)], [0, 8], "两步还没化")
	_pace(t, r, 1)
	t.eq([_hurt(r), ItemWeight.of_in(_goods(r), r.board)], [1, 7], "三步一格")
	_pace(t, r, 7)
	t.eq([_hurt(r), Cargo.tier_of(Cargo.FISH, _hurt(r))], [3, 0], "十步：化了三格，还算完好")
	_pace(t, r, 2)
	t.eq(Cargo.tier_of(Cargo.FISH, _hurt(r)), 1, "十二步差一档")
	_pace(t, r, 9)
	t.eq([_hurt(r), ItemWeight.of_in(_goods(r), r.board), Cargo.tier_of(Cargo.FISH, _hurt(r))], [6, 2, 3], "化光")
	r = _with(c, Cargo.FISH, Vector2i(0, 0))
	t.not_null(_put(r, &"ice_crystal_low", Vector2i(3, 0)), "贴着冰霜晶石")
	_pace(t, r, 7)
	t.eq(_hurt(r), 0, "不化")
	r = _with(c, Cargo.FISH, Vector2i(0, 0))
	var fish := _goods(r)
	r.board.remove(fish.uid)
	r.storage.insert(fish, -1)
	t.check(CargoModule.of(r).item() == fish, "在脚下也认得")
	_pace(t, r, 3)
	t.eq(_hurt(r), 0, "丢下走开了就不管它")


static func run_hound(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("狗：挨着食物不动；没挨着一步挪一格；挪不动就叫，最近的猎手近一步")
	var r := _with(c, Cargo.HOUND, Vector2i(1, 0))
	var dog := _goods(r)
	t.not_null(_put(r, &"ration", Vector2i(0, 0)), "旁边有口粮")
	_pace(t, r, 3)
	t.eq([dog.origin, _hurt(r)], [Vector2i(1, 0), 0], "不动")
	r.board.remove(r.board.cell_uid(Vector2i(0, 0)))
	for i in 5:
		var was := dog.origin
		_pace(t, r, 1)
		t.eq(absi(dog.origin.x - was.x) + absi(dog.origin.y - was.y), 1, "挪一格")
	t.eq(_hurt(r), 0, "挪得动就不叫")
	r = _with(c, Cargo.HOUND, Vector2i(0, 0))
	dog = _goods(r)
	for at in [Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2)]:
		t.not_null(_put(r, &"flint", at), "塞住 %s" % at)
	var heard: Array = []
	CargoModule.of(r).said.connect(func(x: String): heard.append(x))
	_pace(t, r, 2)
	t.eq([dog.origin, _hurt(r), heard.size()], [Vector2i.ZERO, 2, 2], "叫了两声")
	_pace(t, r, 3)
	t.eq([_hurt(r), heard.size()], [3, 5], "坏到底以后照样叫")


## 狗叫引来的那一步：最近的猎手走近，守着东西的不来
static func run_hunter(t: TestCase) -> void:
	t.begin("狗叫：离得最近的那名猎手走近一步，别的不动")
	var c := TestSupport.load_content("free_mode", ["difficulties", "hunter_defs"])
	var hard: DifficultyDef = c.difficulties.filter(func(d: DifficultyDef) -> bool: return d.mechanics.any(func(m: Variant) -> bool: return m is HunterMechanic))[0]
	var r := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {}, [], null, [], hard, c.hunter_defs)
	r.pick_spawn(r.map.entry_ids[0])
	var hs := r.hunters
	hs.spawn()
	for h in hs.alive():
		h.territory = [] as Array[int]     # 领地会挡路，这里只看谁动
	var walkers := hs.alive().filter(func(h: Hunter) -> bool: return hs.def_of(h).speed > 0 and not h.guarding)
	t.check(not walkers.is_empty(), "有走得动的猎手")
	var before := {}
	var near := INF
	for h: Hunter in walkers:
		before[h.uid] = hs.distance_to_player(h)
		near = minf(near, before[h.uid])
	var racing: Dictionary = r.race.duplicate()
	hs.lure_one()
	t.check(racing.is_empty() or walkers.all(func(h: Hunter) -> bool: return h.uid != racing["uid"] or hs.distance_to_player(h) == before[h.uid]), "正抢着东西的不来")
	r.race = {}
	hs.lure_one()
	var moved := walkers.filter(func(h: Hunter) -> bool: return hs.distance_to_player(h) != before[h.uid])
	t.eq(moved.size(), 1, "只有一名")
	if moved.size() == 1:
		t.eq([before[moved[0].uid], hs.distance_to_player(moved[0])], [near, near - 1.0], "最近的那名近了一步")


static func run_seal(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("匣子：拿起放回原处不算；挪一次裂一道，连包一起搬、放到地上也算；最多三道")
	var r := _with(c, Cargo.SEAL, Vector2i(0, 0))
	var box := _goods(r)
	_pace(t, r, 3)
	r.board.remove(box.uid)
	r.board.place(box, Vector2i(0, 0), 0)
	_put(r, &"ale", Vector2i(3, 0))
	t.eq(_hurt(r), 0, "没挪过")
	r.board.remove(box.uid)
	r.board.place(box, Vector2i(1, 0), 0)
	t.eq(_hurt(r), 1, "挪一格")
	var bag := r.board.get_item(r.board.bag_at(Vector2i(0, 0)))
	var held := r.board.detach_bag(bag.uid)
	t.check(r.board.attach_bag(held, Vector2i(0, 1), 0), "连包搬")
	t.eq(_hurt(r), 2, "跟着包挪也算")
	r.board.remove(box.uid)
	r.storage.insert(box, -1)
	t.eq(_hurt(r), 3, "放到地上")
	r.storage.remove(box.uid)
	r.board.place(box, Vector2i(0, 1), 0)
	t.eq(_hurt(r), 3, "最多三道")


static func run_bell(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("钟：在最下一排，超重多花的时间免一半，预览和真走一样；不在最下一排、没超重都不免；怎么都不坏")
	var r := _with(c, Cargo.BELL, Vector2i(0, 0))
	r.board.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i(0, 3), 0)
	for state: Array in [[Vector2i(0, 3), 2, 6], [Vector2i(0, 0), 2, 8], [Vector2i(0, 3), 1, 4]]:
		var bell := _goods(r)
		r.board.remove(bell.uid)
		r.board.place(bell, state[0], 0)
		r.travel.step_mult = func(_i: MoveIntent) -> int: return state[1]
		var spent := r.travel.clock.total
		for i in 4:
			var to := 5 if r.travel.current_id == 1 else 1
			var said := r.travel.cost_of(MapNavigator.resolve_step(r.map, r.travel.current_id, to))
			var was := r.travel.clock.total
			_pace(t, r, 1)
			t.eq(r.travel.clock.total - was, said, "预览的和真花的一样")
		t.eq(r.travel.clock.total - spent, state[2], "四步共花 %d（钟在 %s，倍数 %d）" % [state[2], state[0], state[1]])
	t.eq([Cargo.most(Cargo.BELL), Cargo.tier_of(Cargo.BELL, 9)], [0, 0], "不会坏")


static func run_tiers(t: TestCase) -> void:
	t.begin("坏了几档：金币 60、45、30、15；坏到底声望只有 1；鸡蛋两颗一档；每件每种结局都有话，中英都有")
	t.eq(range(4).map(func(n: int) -> int: return Cargo.pay_of(n)), [60, 45, 30, 15], "金币")
	t.eq(range(4).map(func(n: int) -> int: return Cargo.rep_for(n)), [5, 5, 5, 1], "声望")
	t.eq(range(4).map(func(g: int) -> Array: return [Cargo.pay_of(0, g), Cargo.rep_for(0, g), Cargo.pay_of(3, g), Cargo.rep_for(3, g)]),
		[[60, 5, 15, 1], [90, 6, 23, 1], [120, 7, 30, 1], [150, 8, 38, 1]], "酬劳四档")
	t.eq(range(7).map(func(n: int) -> int: return Cargo.tier_of(Cargo.EGGS, n)), [0, 1, 1, 2, 2, 3, 3], "鸡蛋")
	t.eq(range(7).map(func(n: int) -> int: return Cargo.tier_of(Cargo.FISH, n)), [0, 0, 0, 0, 1, 2, 3], "鱼")
	for id: StringName in [Cargo.GLASS, Cargo.HOUND, Cargo.SEAL]:
		t.eq(range(4).map(func(n: int) -> int: return Cargo.tier_of(id, n)), [0, 1, 2, 3], "%s" % id)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for id: StringName in Cargo.ROWS:
			t.check(Cargo.temper_of(id) != "" and Cargo.line_of(id, 0) != "" and (id == Cargo.BELL or Cargo.line_of(id, 2) != ""), "%s %s 有话" % [lang, id])
	UiText.lang = "zh"


static func run_deliver(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	t.begin("交货：货在脚下不算，在背包里走到才算；格子空出来，三样里挑一样落在地上；坏到底没得挑；读档不换")
	var r := _with(c, Cargo.EGGS, Vector2i(0, 0))
	var mod := CargoModule.of(r)
	mod.to = 5
	t.eq(mod.tags().keys(), [5], "地图上标着")
	var goods := mod.item()
	r.board.remove(goods.uid)
	r.storage.insert(goods, -1)
	_pace(t, r, 1)
	t.check(not mod.delivered, "货留在原地，人到了不算")
	_pace(t, r, 1)
	t.check(r.storage.has_item(goods.uid), "回来还在地上")
	r.storage.remove(goods.uid)
	r.board.place(goods, Vector2i(0, 0), 0)
	var coins := r.wallet.balance
	_pace(t, r, 1)
	t.eq([mod.delivered, mod.waiting, r.wallet.balance - coins, r.board.has_item(goods.uid), mod.tags().size()], [true, true, 60, false, 0], "送到")
	var back := RunState.from_dict(r.to_dict(), r.chapter, c.items, c.enemies, c.sets)
	var bm := CargoModule.of(back)
	t.eq([bm.delivered, bm.waiting, bm.pool, bm.cargo], [true, true, mod.pool, Cargo.EGGS], "读档：还等着挑，还是那几样")
	t.eq(mod.pick(9).size(), 0, "没有这一样")
	t.eq([mod.pick(0).size(), r.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"ale").size(), mod.waiting], [2, 2, false], "两瓶酒落在地上")
	t.eq(mod.pick(1).size(), 0, "只挑一次")
	r = _with(c, Cargo.SEAL, Vector2i(0, 0))
	mod = CargoModule.of(r)
	mod.item().state[Cargo.HURT] = 3
	mod.to = 5
	coins = r.wallet.balance
	_pace(t, r, 1)
	t.eq([r.wallet.balance - coins, mod.pool.size(), mod.waiting], [15, 0, true], "坏到底：15 金，没得挑")
	mod.pick(-1)
	t.check(not mod.waiting, "收起来")
	r = _with(c, Cargo.FISH, Vector2i(0, 0))
	_pace(t, r, 4)
	back = RunState.from_dict(r.to_dict(), r.chapter, c.items, c.enemies, c.sets)
	t.eq([CargoModule.of(back).to, CargoModule.of(back).steps, _hurt(back), _goods(back).uid], [CargoModule.of(r).to, 1, 1, _goods(r).uid], "半路读档：收货点、化到哪都不变")


static func run_dest(t: TestCase) -> void:
	t.begin("收货点：七张主图、每档规模，离出生点三到八步，比最近的免费撤离点远的不超过五步，送到了还走得出去；同一局每次都一样")
	var n := 0
	for file in ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk"]:
		var c := TestSupport.load_content(file)
		var scales: Array = c.chapter.map_source.scale_options().map(func(o: Dictionary) -> StringName: return o["id"])
		for scale: StringName in (scales if not scales.is_empty() else [&""]):
			for sd in [11, 12, 13]:
				var r := RunState.start(c.chapter, sd, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {}, [], null, [], null, {}, scale)
				for entry: int in r.map.entry_ids:
					r.travel.start_at(entry)
					var to := CargoModule.destination(r, entry)
					var dist := r.map.spread({entry: 0}, [entry] as Array[int])
					var exits := r.map.node_ids().filter(func(i: int) -> bool: return r.map.get_node(i).type == &"extract" and PaidExtracts.fee_of(r.map.get_node(i)) <= 0 and dist.has(i))
					if exits.is_empty():     # 大陆大图只有收费的
						exits = r.map.node_ids().filter(func(i: int) -> bool: return r.map.get_node(i).type == &"extract" and dist.has(i))
					var near: int = exits.map(func(i: int) -> int: return dist[i]).min()
					n += 1
					t.check(to >= 0 and dist.has(to) and CargoModule.DEST_TYPES.has(r.map.get_node(to).type), "%s %s %d：有收货点" % [file, scale, sd])
					if to >= 0:
						var on := r.map.spread({to: 0}, [to] as Array[int])
						t.check(exits.any(func(i: int) -> bool: return on.has(i)), "%s %s %d：送到了走得出去" % [file, scale, sd])
						t.check(int(dist[to]) >= 3 and int(dist[to]) <= (8 if int(dist[to]) < near else 5), "%s %s %d 从 %d：%d 步，撤离点 %d 步" % [file, scale, sd, entry, dist[to], near])
						t.eq(CargoModule.destination(r, entry), to, "再问一次一样")
	t.check(n >= 60, "看了 %d 个出生点" % n)


## 一局的货进出：从委托板接到结算
static func _camp() -> GameFlow:
	var f := N2._camp("legion")
	f.meta.cargo = {"id": "cargo_eggs", "chapter": "free_mode"}
	return f


static func _carry(f: GameFlow) -> RunState:
	var r := Comm._run(f, &"free_mode", 3)
	r.wallet.earn(500, &"test")     # 3 号撤离点要收费
	Comm._give(r, &"bag_leather")
	var goods := Cargo.make(f.items.get_def(Cargo.EGGS))
	r.board.try_add(goods, true)
	r.module_inputs[CargoModule.ID] = {"pool": Cargo.choices(f.meta, &"growers", f.items, 3)}
	r.install_module(CargoModule.new())
	return r


static func run_ends(t: TestCase) -> void:
	t.begin("结算：送到加 5 声望，战败也算；没送到就撤离 = 退回；战败 = 丢了；都不进仓库，栏上换下一件")
	for how in ["delivered", "delivered_lost", "returned", "lost"]:
		var f := _camp()
		var rep := f.meta.commissions.rep_of(&"growers")
		var r := _carry(f)
		var mod := CargoModule.of(r)
		mod.to = 2
		if how.begins_with("delivered"):
			t.check(r.travel.step_to(2), "走到")
			t.check(mod.delivered, "送到")
			t.eq(mod.pick(0).size() > 0, true, "挑一样")
			S.settle(f)
		if how in ["lost", "delivered_lost"]:
			r.fail(&"time_out")
			f._settle_run()
		else:
			t.check(N2._leave_at(f, 3), "%s：撤离" % how)
		var end: String = how.trim_suffix("_lost") if how != "lost" else "lost"
		t.eq([f.last_cargo["end"], f.last_cargo["rep"], f.meta.commissions.rep_of(&"growers") - rep], [end, 5 if end == "delivered" else 0, 5 if end == "delivered" else 0], how)
		t.eq([f.meta.cargo, f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == Cargo.EGGS).size()], [{}, 0], "%s：手头空了，不进仓库" % how)
		var rows := Result.commission_rows({"cargo": f.last_cargo}, f.meta)
		t.eq(rows.map(func(x: Dictionary) -> String: return String(x["state"])), ["cargo.end_" + end], "%s：结算页写一条" % how)
	S.cleanup(N2.SLOT)


static func run_board(t: TestCase) -> void:
	t.begin("营地：每次出征换一件，和上一次不重样，六件都轮得到；接了存读不变；不带了没有代价；没登场的那一方不来")
	var f := N2._camp("legion")
	for id: StringName in Cargo.ROWS:
		f.meta.commissions.arrived[String(Cargo.faction_of(id))] = 0
	t.eq(Cargo.open_ids(f.meta).size(), 6, "六方都在")
	var seen := {}
	var last := ""
	for n in 24:
		f.meta.runs = n
		var now := f.cargo_offer()
		t.check(String(now["id"]) != last, "第 %d 趟换了一件" % n)
		t.eq(f.cargo_offer(), now, "再看还是它")
		last = String(now["id"])
		seen[last] = true
	t.eq(seen.size(), 6, "都轮到过")
	t.check(not f.meta.to_dict().has("cargo"), "没接不写存档")
	var got := f.cargo_offer()
	t.check(f.take_cargo() and not f.take_cargo(), "一次一件")
	f.meta.runs += 3
	t.eq(f.cargo_offer(), got, "接了没带走的，下一趟还是它")
	var back := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules, f.tech_defs)
	t.eq(back.cargo, got, "存读")
	var ch := f.chapter_of(StringName(String(got["chapter"])))
	t.eq(f.cargo_for(ch), StringName(String(got["id"])), "去那张图才带")
	for c in f.chapters:
		if c != ch:
			t.eq(f.cargo_for(c), &"", "别的图不带")
	var goods := Cargo.make(f.items.get_def(StringName(String(got["id"]))))
	var row := {"id": String(goods.def.id), "origin": [0, 0], "rot": 0, "state": goods.state}
	t.eq(f.start_refusal(ch, [row], null), "", "出发放行")
	t.check(f.start_refusal(ch, [row, row], null) != "", "两件不行")
	var rep: Dictionary = f.meta.commissions.rep.duplicate()
	t.check(f.drop_cargo() and not Cargo.taken(f.meta), "不带了")
	t.eq(f.meta.commissions.rep, rep, "没有代价")
	t.check(f.start_refusal(ch, [row], null) != "", "没接的带不出去")
	for id: StringName in Cargo.ROWS:
		var pool := Cargo.choices(f.meta, Cargo.faction_of(id), f.items, 7)
		t.eq([pool.size(), pool], [3, Cargo.choices(f.meta, Cargo.faction_of(id), f.items, 7)], "%s 三样，同一局不变" % id)
	f.meta.commissions.arrived.erase("hunters")
	t.check(not Cargo.open_ids(f.meta).has(Cargo.HOUND), "猎盟没来，没有狗")
	S.cleanup(N2.SLOT)


static func run_guards(t: TestCase) -> void:
	t.begin("货：不能卖、不能合成、不能托付、事件拿不走、进不了随机池；没带货的局没有这个模块、没有存档键")
	var c := TestSupport.load_content("free_mode")
	var r := _with(c, Cargo.EGGS, Vector2i(0, 0))
	var it := _goods(r)
	t.check(LoanCase.is_loan(it) and it.is_issued() and it.def.is_commission(), "借来的委托物")
	t.check(not EventContext.takeable(it), "事件拿不走")
	t.check(not Forge.accepts(it), "不进铸炉")
	var f := N2._camp("legion")
	r.board.remove(it.uid)
	it.uid = 987654     # 和仓库里的编号错开
	t.check(f.meta.warehouse.try_add(it, true), "硬塞进仓库")
	t.eq(f.meta.sell_item(it.uid), -1, "卖不掉")
	for id: StringName in Cargo.ROWS:
		var d := c.items.get_def(id)
		t.check(not c.items.ids().has(id) or d.is_commission(), "%s 不随机出现" % id)
		t.eq(d.description, "", "%s 说明留空" % id)
	var plain := RunState.start(TestSupport.on_map(c.chapter, MAP), 1, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName])
	plain.pick_spawn(1)
	t.check(CargoModule.of(plain) == null and not (plain.to_dict()["modules"] as Dictionary).has("cargo"), "没带货：没有模块")
	S.cleanup(N2.SLOT)


static func run_grades(t: TestCase) -> void:
	t.begin("酬劳按那一方的声望升档：0、25、50、75；挑的东西跟着多；出发时定下，读档不变，旧的局内存档算头一档")
	var f := _camp()
	var worth := 0
	for row: Array in [[0, 0], [24, 0], [25, 1], [50, 2], [75, 3], [100, 3]]:
		f.meta.commissions.rep["growers"] = row[0]
		t.eq(Cargo.grade_of(f.meta, &"growers"), row[1], "声望 %d" % row[0])
	var last := 0
	for g in 4:
		f.meta.commissions.rep["growers"] = Cargo.GRADES[g]
		worth = 0
		for c in Cargo.choices(f.meta, &"growers", f.items, 3):
			worth += int(c["n"]) * ItemValue.of(f.items.get_def(StringName(String(c["id"]))))
		t.check(worth > last, "第 %d 档值 %d" % [g + 1, worth])
		last = worth
	var r := Comm._run(f, &"free_mode", 3)
	Comm._give(r, &"bag_leather")
	r.board.try_add(Cargo.make(f.items.get_def(Cargo.EGGS)), true)
	r.module_inputs[CargoModule.ID] = {"pool": [], "grade": 2}
	r.install_module(CargoModule.new())
	var mod := CargoModule.of(r)
	var d := mod.to_dict()
	var back := CargoModule.new()
	back.restore(d)
	d.erase("grade")
	var old := CargoModule.new()
	old.restore(d)
	t.eq([mod.grade, back.grade, old.grade], [2, 2, 0], "定下的档")
	mod.to = r.travel.current_id
	var coins := r.wallet.balance
	mod._arrive(mod.to)
	t.eq(r.wallet.balance - coins, 120, "照第三档给")
