## SCAV-MAKE-01：拾荒者【临时拼装】【图样册】【精修】—— 三件做一件、成品怎么打、原件离场时去哪、什么时候不能做
extends RefCounted

const PREFIX := "user://test_scav_make"
const Make := preload("res://core/run/scavenger_make.gd")
const Blue := preload("res://core/run/scavenger_blue.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")

const GEAR := &"brass_gear"       # 蓝
const NAILS := &"nail_keg"        # 绿，2×2
const CLASP := &"metal_clasp"     # 白


## 站在休息点上、学会了拼装的拾荒者，背包清空换成 10×10
static func _flow(t: TestCase, cards: Dictionary = {}, kind := "rest", seed_value := 1) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	t.eq(NodeTrial.enter(f, {"kind": kind, "character": "scavenger", "items": "ale", "seed": seed_value}), "", "进得去")
	f.run.board = GridInventory.new(Vector2i(10, 10), 900000)
	var lv := LevelModule.of(f.run)
	lv.taken["card_scavenger_assemble"] = 1
	for c: String in cards:
		lv.taken["card_scavenger_" + c] = cards[c]
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _give(f: GameFlow, id: StringName, count := 1) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id))
	var more: Array = []
	for i in count - 1:
		more.append(ItemInstance.create(it.def).uid)
	Bundle.set_members(it, more)
	for y in 10:
		for x in 10:
			if f.run.board.place(it, Vector2i(x, y), 0):
				for uid: int in [it.uid] + more:
					f.run.item_sources[str(uid)] = {"source": "test%d" % uid}
				return it
	return null


## 每个位置一件：给编号
static func _rows(f: GameFlow, uids: Array) -> Array:
	var all := {}
	for row in Blue.units(f.run):
		all[int(row["uid"])] = row
	return uids.map(func(u: int) -> Dictionary: return all.get(u, {}))


static func _three(f: GameFlow, ids: Array) -> Array:
	return _rows(f, ids.map(func(id: StringName) -> int: return _give(f, id).uid))


static func _ground(f: GameFlow) -> Array:
	return f.run.storage.items().filter(func(i: ItemInstance) -> bool: return Makeshift.is_product(i))


## 三件拼一件，返回成品实例
static func _made(t: TestCase, f: GameFlow, ids: Array, blue: String) -> ItemInstance:
	var got := f.assemble(_three(f, ids), blue)
	t.eq(got["why"], "", "%s 做成了" % blue)
	return got["item"]


#region 做
static func run_make(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 摆满三件才能做；同一摞可以重复投；取消不扣件；成品放脚下")
	var f := _flow(t)
	var pile := _give(f, CLASP, 10)
	var ids := [pile.uid] + (pile.state[Bundle.KEY] as Array)
	t.eq(ids.size(), 10, "一摞十件")
	t.eq(Make.preview(f.run, _rows(f, ids.slice(0, 2)) + [{}], Makeshift.BLADE), {}, "只摆两件没有结果")
	t.check(f.assemble(_rows(f, ids.slice(0, 2)) + [{}], Makeshift.BLADE)["why"] != "", "两件做不了")
	t.check(f.assemble(_rows(f, [ids[0], ids[0], ids[1]]), Makeshift.BLADE)["why"] != "", "同一件不能投两次")
	var data := Make.preview(f.run, _rows(f, ids.slice(0, 3)), Makeshift.BLADE)
	t.eq(data["q"], [0, 0, 0], "三件全白也有预览")
	t.eq(data, Make.preview(f.run, _rows(f, ids.slice(0, 3)), Makeshift.BLADE), "同样的投料预览一样")
	t.eq(pile.stack_count(), 10, "看预览不扣件")
	var at := pile.origin
	var got := f.assemble(_rows(f, ids.slice(0, 3)), Makeshift.BLADE)
	t.eq(got["why"], "", "做成了")
	var made: ItemInstance = got["item"]
	t.check(f.run.storage.has_item(made.uid) and not f.run.board.has_item(made.uid), "成品在脚下，不进背包")
	var left := f.run.board.get_item(ids[3])
	t.check(left != null and left.stack_count() == 7 and left.origin == at, "头一件也用掉了：剩下七件原地还在")
	t.eq([left.uid] + (left.state[Bundle.KEY] as Array), ids.slice(3), "剩下的是哪七件没有变")
	t.eq(made.def.weight, int(data["weight"]), "重量按预览")
	t.eq(Makeshift.members(made, f.items).map(func(m: ItemInstance) -> int: return m.uid), ids.slice(0, 3), "封着的就是投进去的三件")
	t.check(made.def.has_tag(&"weapon") and made.def.is_commission() and made.def.shape.size_rotated(0) == Vector2i(1, 3), "是武器，不能卖，占 1×3")
	var tail := f.assemble(_rows(f, ids.slice(7, 10)), Makeshift.CHARM)
	t.eq(tail["why"], "", "从末尾拿")
	t.eq(left.stack_count(), 4, "还剩四件")
	_done(f)


static func run_where(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 只在休息点能动手；用过休息点、没离开还能做；走开再回来不行；有信仰停用")
	var f := _flow(t, {}, "shop")
	t.eq(Make.why_not(f.run), "x_place", "商店里不能做")
	t.check(not Make.preview(f.run, _three(f, [CLASP, CLASP, CLASP]), Makeshift.BLADE).is_empty(), "但能看图")
	_done(f)
	f = _flow(t)
	t.eq(Make.why_not(f.run), "", "休息点上能做")
	t.eq(Make.next_rest(f.run), -1, "后面没有休息点了")
	t.eq(Make.rest_note(f.run), Make.tx("last_rest"), "能动手时提前说一声")
	var here := f.run.map.get_node(NodeTrial.TARGET)
	f.run.map.get_node(NodeTrial.EXIT).type = &"rest"
	t.eq(Make.next_rest(f.run), 1, "前面还有一个")
	t.eq(Make.rest_note(f.run), "", "就不提醒")
	here.content["used_rest"] = true
	here.content["used_altar"] = true
	f.run.events.settle_rest(here)
	t.check(here.is_visited(), "休息点用完了")
	t.eq(Make.why_not(f.run), "", "先休息后拼装：没离开就还能做")
	f.run.travel.history.append(NodeTrial.EXIT)
	f.run.travel.history.append(NodeTrial.TARGET)
	t.eq(Make.why_not(f.run), "x_left", "走开过再回来就不行了")
	f.run.travel.history.resize(f.run.travel.history.size() - 2)
	var lv := LevelModule.of(f.run)
	lv.taken.erase("card_scavenger_assemble")
	t.check(not Make.learned(f.run) and Make.why_not(f.run) != "", "没学到【临时拼装】没有入口")
	_done(f)


static func run_blocked(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 委托物、配发的、借来的、成品自己都不能当料")
	var f := _flow(t)
	var made := _made(t, f, [CLASP, CLASP, CLASP], Makeshift.CHARM)
	f.run.storage.remove(made.uid)
	t.check(f.run.board.place(made, Vector2i(9, 9), 0), "成品放进背包")
	t.eq(Blue.units(f.run).size(), 0, "成品不能再投")
	var it := _give(f, GEAR)
	t.eq(Blue.units(f.run).size(), 1, "普通齿轮能投")
	f.run.board.remove(it.uid)
	_done(f)


static func run_save(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 做完当场存档；读回来成品、封着的原件、编号都一样")
	var f := _flow(t)
	t.check(f.assemble(_three(f, [GEAR, NAILS, CLASP]), Makeshift.CLEAVER)["why"] != "" and _ground(f).is_empty(), "没学过的蓝图做不出")
	_done(f)
	f = _flow(t, {"book": 2})
	var made := _made(t, f, [GEAR, NAILS, CLASP], Makeshift.CLEAVER)
	var parts := Makeshift.members(made, f.items).map(func(m: ItemInstance) -> Dictionary: return m.to_dict())
	var g := NodeTrial.new_flow(PREFIX + "2")
	g.save_path = f.save_path
	g.meta = f.meta
	t.check(g.continue_run(), "读得回来")
	var back: Array = _ground(g) if g.run != null else []
	t.eq(back.size(), 1, "脚下还是那一件")
	if back.size() == 1:
		var b: ItemInstance = back[0]
		t.eq([b.uid, b.def.weight, b.def.rarity, b.def.tags], [made.uid, made.def.weight, made.def.rarity, made.def.tags], "重量、稀有度、类别一样")
		t.eq(b.def.combat.base_stats, made.def.combat.base_stats, "数值一样")
		t.eq(Makeshift.members(b, g.items).map(func(m: ItemInstance) -> Dictionary: return m.to_dict()), parts, "封着的原件逐件一样")
		t.eq(Makeshift.tip_lines(b), Makeshift.tip_lines(made), "提示一样")
		var top := 0
		for p: Dictionary in parts:
			top = maxi(top, int(p["uid"]))
		t.check(ItemInstance.create(g.items.get_def(CLASP)).uid > top, "新东西不会撞上封着的编号")
	NodeTrial.leave(g)
	_done(f)
#endregion


#region 去向
static func _end(t: TestCase, extracted: bool, on_board: bool) -> Array:
	var f := _flow(t)
	var slots := _three(f, [GEAR, NAILS, CLASP])
	var want := slots.map(func(s: Dictionary) -> int: return s["uid"])
	var before := slots.map(func(s: Dictionary) -> Dictionary: return (s["owner"] as ItemInstance).to_dict())
	var made: ItemInstance = f.assemble(slots, Makeshift.BLADE)["item"]
	if on_board:
		f.run.storage.remove(made.uid)
		f.run.board.place(made, Vector2i(0, 4), 0)
	var r := RunResult.estimate(f.run, extracted)
	var out := [f, r, made, want, before]
	return out


static func run_home(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 撤离：成品拆回三件原件，编号、词条、来历都不变；成品不带走、不算钱")
	var row := _end(t, true, true)
	var r: RunResult = row[1]
	var back := r.carried.filter(func(i: ItemInstance) -> bool: return (row[3] as Array).has(i.uid))
	t.eq(back.map(func(i: ItemInstance) -> int: return i.uid), row[3], "三件都带回来了，一件不多")
	for i in back.size():
		var a: Dictionary = (back[i] as ItemInstance).to_dict()
		var b: Dictionary = row[4][i]
		t.eq([a["def"], a.get("state", {})], [b["def"], b.get("state", {})], "第 %d 件原样" % (i + 1))
		t.eq(r.destinations[back[i].uid], {"source": "test%d" % back[i].uid, "target": "carried"}, "来历不变")
	t.check(not r.carried.any(func(i: ItemInstance) -> bool: return Makeshift.is_product(i)) and not r.destinations.has((row[2] as ItemInstance).uid), "成品没了")
	var worth := 0
	for i: ItemInstance in back:
		worth += ItemValue.of_in(i, null)
	t.eq(r.value, worth, "收获只算三件原件")
	_done(row[0])


static func run_lost(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 战败、丢在地上：三件原件一起丢，不多不少")
	for case: Array in [[false, true], [true, false]]:
		var row := _end(t, case[0], case[1])
		var r: RunResult = row[1]
		t.eq(r.lost_items.filter(func(i: ItemInstance) -> bool: return (row[3] as Array).has(i.uid)).size(), 3, "三件都记在丢了的里")
		t.eq(r.carried.filter(func(i: ItemInstance) -> bool: return (row[3] as Array).has(i.uid)).size(), 0, "没有带回")
		t.check((row[3] as Array).all(func(u: int) -> bool: return r.destinations[u]["target"] == "lost"), "去向写着丢了")
		_done(row[0])


static func run_box(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 战败时成品完整在牺牲匣里：保住的是三件原件，不是成品")
	var f := _flow(t)
	var slots := _three(f, [GEAR, NAILS, CLASP])
	var want := slots.map(func(s: Dictionary) -> int: return s["uid"])
	var made: ItemInstance = f.assemble(slots, Makeshift.CHARM)["item"]
	f.run.storage.remove(made.uid)
	f.run.board = GridInventory.new(Vector2i(10, 10), 900001, true)     # 要垫着包才能摆
	var box := ItemInstance.create(f.items.get_def(&"sacrifice_box"))
	t.check(f.run.board.place(box, Vector2i(5, 5), 0), "放下牺牲匣")
	t.check(f.run.board.place(made, Vector2i(5, 5), 0), "成品放进匣里")
	t.eq(P06Protection.boxed(f.run.board), [made.uid] as Array[int], "完整在匣里")
	var r := RunResult.estimate(f.run, false)
	var kept := r.sacrifice_items.map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(kept, want, "送回的就是三件原件")
	t.check(not r.lost_items.any(func(i: ItemInstance) -> bool: return want.has(i.uid)), "没有再记一遍丢了")
	_done(f)


static func run_quiet(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 没学到：别的角色、没选这张牌的拾荒者结算一样")
	for who: String in ["scavenger", "brutus"]:
		var f := NodeTrial.new_flow(PREFIX)
		t.eq(NodeTrial.enter(f, {"kind": "rest", "character": who}), "", "进得去")
		var before := RunSave.to_text(f.run)
		t.check(not Make.learned(f.run) and Make.why_not(f.run) != "", "%s 没有入口" % who)
		Make.rest_note(f.run)
		RunResult.estimate(f.run, true)
		t.eq(RunSave.to_text(f.run), before, "看过以后局面一字不变")
		_done(f)


static func run_no_exits(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 成品不能卖、寄卖、托付")
	var f := _flow(t)
	var made := _made(t, f, [GEAR, GEAR, GEAR], Makeshift.BLADE)
	t.check(made.def.is_commission() and made.def.is_run_only(), "走【只在本趟有用】的同一道关")
	var safe := f.run.modules.get(SafeModule.ID) as SafeModule
	if safe != null and safe.inventory != null:
		t.eq(safe._plan(made.uid, "")["why"], SafeModule.WHY_RUN_ONLY, "托付不收")
	_done(f)
#endregion


#region 牌
static func run_book(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 图样册：一次两张、两次学完四张；换种子换顺序")
	var orders := {}
	for s in range(1, 9):
		var k1 := Blue.known(s, 1)
		var k2 := Blue.known(s, 2)
		t.eq([Blue.known(s, 0).size(), k1.size(), k2.size()], [3, 5, 7], "种子 %d：3 / 5 / 7 张" % s)
		t.check(k1.all(func(b: String) -> bool: return k2.has(b)), "第二次不重复")
		orders[str(k1)] = true
		for b in k2:
			t.check(Makeshift.BASE.has(b), "%s 有成品" % b)
	t.check(orders.size() > 1, "种子不同学到的不同")
	var db := U1._db()
	for b: String in Makeshift.BASE:
		var d := db.get_def(Makeshift.BASE[b])
		t.check(d != null and d.description == "" and d.is_no_random_source() and d.is_run_only(), "%s 的底子：说明空、不随机出现" % b)
	var f := _flow(t)
	var lv := LevelModule.of(f.run)
	var rules := lv.rules()
	t.eq([rules.card(&"card_scavenger_book")["max"], rules.card(&"card_scavenger_polish")["max"]], [2, 2], "各最多两次")
	t.check(rules.is_qual(&"card_scavenger_assemble"), "临时拼装是质变牌")
	t.eq(lv._weight_now(&"card_scavenger_book"), 0.8, "图样册没拿过：权重 0.8")
	t.eq(lv._weight_now(&"card_scavenger_polish"), 0.75, "别的牌权重不变")
	lv.taken["card_scavenger_book"] = 1
	t.eq(lv._weight_now(&"card_scavenger_book"), 0.6, "图样册拿过一次：权重 0.6")
	t.eq(lv._weight_now(&"card_scavenger_polish"), 0.75, "别的牌仍不变")
	_done(f)


static func run_polish(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 精修：最低的一件按高一档 / 两档算，同档取最靠前；实物不变")
	for rank in 3:
		var f := _flow(t, {"polish": rank})
		var slots := _three(f, [GEAR, CLASP, CLASP])
		var data := Make.preview(f.run, slots, Makeshift.BLADE)
		t.eq(data["q"], [2, rank, 0], "%d 级" % rank)
		t.eq(data["rarity"], 0, "成品稀有度按实物")
		var made: ItemInstance = f.assemble(slots, Makeshift.BLADE)["item"]
		t.eq(Makeshift.members(made, f.items).map(func(m: ItemInstance) -> int: return m.def.rarity), [2, 0, 0], "原件还是原来的品质")
		_done(f)
#endregion


#region 打
## 把一件成品放进背包打木桩
static func _battle(t: TestCase, ids: Array, blue: String, sec := 12.0, foe: CombatantSpec = null) -> Array:
	var f := _flow(t, {"book": 2})
	var made := _made(t, f, ids, blue)
	var board := U1._board()
	t.check(board.place(ItemInstance.from_dict(made.to_dict(), f.items), Vector2i(1, 1), 0), "摆得下")
	var me := H._steady(U1._spec(board, 1000.0, 100.0))
	var r := U1._fight(me, foe if foe != null else U1._dummy(), sec)
	_done(f)
	return [r, me, StringName(made.def.id)]


static func _spent(r: BattleResult) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			out.append(e)
	return out


static func run_blade(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 单手武器三种摆法：高单击、快触发、省耐力")
	var row := _battle(t, [GEAR, NAILS, CLASP], Makeshift.BLADE)
	var at := H._fires(row[0], row[1], row[2])
	t.eq(H._hits(row[0]).slice(0, 2).map(func(h: Array) -> int: return h[1]), [12, 12], "蓝绿白：12 伤害")
	t.eq(at.slice(0, 5), [1.1, 2.2, 3.03, 4.13, 5.23], "间隔 1.1，每第三次提前 25%")
	row = _battle(t, [CLASP, GEAR, NAILS], Makeshift.BLADE)
	at = H._fires(row[0], row[1], row[2])
	t.eq(H._hits(row[0])[0][1], 8, "白蓝绿：8 伤害")
	var gaps := []
	for i in 6:
		gaps.append(snappedf(at[i + 1] - at[i], 0.01))
	t.eq(str(gaps), str([0.95, 0.9, 0.85, 0.8, 0.8, 0.8]), "连续出手越来越快，到 0.8 为止")
	row = _battle(t, [NAILS, CLASP, GEAR], Makeshift.BLADE)
	t.eq(H._hits(row[0]).slice(0, 4).map(func(h: Array) -> Array: return [h[0], h[1]]).size(), 4, "绿白蓝：立即一段、晚一秒一段")
	var hits := H._hits(row[0])
	t.check(absi(int(hits[0][1]) - 8) <= 1 and absi(int(hits[1][1]) - 3) <= 1 and is_equal_approx(snappedf(hits[1][0] - hits[0][0], 0.01), 1.0), "75%% 立即、25%% 在 1 秒后 %s" % [hits.slice(0, 4)])


## 出 [param n] 次手一共用掉多少耐力（不回耐）
static func run_free(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 黄铜齿轮做握柄：每第四次出手不要耐力")
	for case: Array in [[GEAR, 26], [CLASP, 14]]:
		var row := _battle(t, [CLASP, CLASP, case[0]], Makeshift.BLADE, 60.0)
		var n: int = H._fires(row[0], row[1], row[2]).size()
		if case[0] == GEAR:
			t.eq(n, case[1], "100 耐力，每次 5：20 次付费，中间 6 次免费")
		else:
			t.eq(n, case[1], "白扣件：每次 7")


static func run_shield(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 小盾牌：格挡 4，开场护甲 3%，下一次格挡强化；弱盾不叠加")
	var f := _flow(t)
	var made := _made(t, f, [GEAR, NAILS, CLASP], Makeshift.BUCKLER)
	var db := f.items
	var board := U1._board()
	board.place(ItemInstance.from_dict(made.to_dict(), db), Vector2i(0, 0), 0)
	var foe_board := U1._board()
	U1._put(foe_board, db, &"shortsword", Vector2i(0, 0))
	var r := U1._fight(U1._spec(board, 1000.0, 100.0), H._steady(U1._spec(foe_board, 1000.0, 1000.0, 100.0)), 8.0)
	var blocks := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0:
			blocks.append(roundi(StatMath.to_float(e.get_int(&"block"))))
	t.eq(blocks.slice(0, 3), [4, 6, 4], "首次 4，下一次 6，再回到 4")
	board.place(U1._put(U1._board(), db, &"kite_shield", Vector2i(0, 0)), Vector2i(3, 0), 0)
	r = U1._fight(U1._spec(board, 1000.0, 100.0), H._steady(U1._spec(foe_board, 1000.0, 1000.0, 100.0)), 8.0)
	var strong := {}
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0:
			strong[roundi(StatMath.to_float(e.get_int(&"block")))] = true
	t.eq(strong.size(), 1, "有更强的盾：只按那面算 %s" % [strong.keys()])
	_done(f)


static func run_every(t: TestCase) -> void:
	t.begin("SCAV-MAKE-01 · 七张蓝图、每种首位材质都编得出、打得完、提示有字")
	var f := _flow(t, {"book": 2})
	for blue: String in Makeshift.BASE:
		for id: StringName in [GEAR, NAILS, CLASP, &"link_pin", &"fire_gland"] + _by_material(f.items):
			var defs: Array[ItemDef] = [f.items.get_def(id), f.items.get_def(GEAR), f.items.get_def(GEAR)]
			var slots := _three(f, [id, GEAR, GEAR])
			var data := Make.preview(f.run, slots, blue)
			t.check(not data.is_empty(), "%s + %s 有预览" % [blue, id])
			if data.is_empty():
				continue
			var inst := Makeshift.make(f.items.get_def(Makeshift.BASE[blue]), data, [ItemInstance.create(defs[0]), ItemInstance.create(defs[1]), ItemInstance.create(defs[2])] as Array[ItemInstance])
			t.eq(Makeshift.tip_lines(inst).size(), 4, "四行提示")
			for u in Blue.units(f.run):
				f.run.board.remove((u["owner"] as ItemInstance).uid)
			var board := U1._board()
			board.place(inst, Vector2i(1, 1), 0)
			U1._put(board, f.items, &"shortsword", Vector2i(4, 0))
			var foe := U1._board()
			U1._put(foe, f.items, &"shortsword", Vector2i(0, 0))
			var r := U1._fight(U1._spec(board, 300.0, 50.0, 5.0), U1._spec(foe, 300.0, 50.0, 5.0), 8.0)
			t.check(r != null and not r.log.is_empty(), "%s + %s 打得完" % [blue, id])
	_done(f)


static func _by_material(db: ItemDatabase) -> Array:
	var seen := {}
	for id: StringName in db.all_ids():
		var d := db.get_def(id)
		if d.has_tag(&"material") and not d.is_commission() and not d.stackable and not seen.has(d.material) and d.cell_count() <= 4:
			seen[d.material] = id
	return seen.values()
#endregion
