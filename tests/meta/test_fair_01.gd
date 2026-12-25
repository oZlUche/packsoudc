## FAIR-01 营地大集：来与散、十个摊子各做一次、存档、带进局里的两样
extends RefCounted

const Support := preload("res://tests/support.gd")


static func _flow(name: String) -> GameFlow:
	var f := NodeTrial.new_flow("user://fair01_" + name)
	f.meta.fair = {}
	return f


static func _bye(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## 开着大集、只要这几个摊子
static func _open(f: GameFlow, stalls: Array, p_seed: int = 7) -> void:
	f.meta.fair = {"open": true, "n": 1, "seed": p_seed, "stalls": stalls, "done": {}, "told": true}


static func _put(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.rescue(inst)
	return inst


static func _again(f: GameFlow) -> void:
	f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)


static func _result(n: int) -> RunResult:
	var r := RunResult.new()
	r.run_id = "fair-%d" % n
	return r


static func run_come_and_go(t: TestCase) -> void:
	t.begin("FAIR-01 · 隔 4 到 6 次出征来一回，还差几次说得准，出征一次就散；六个里至少三个是上回没有的")
	var m := MetaState.new()
	t.check(not m.to_dict().has("fair"), "没来过：不写键")
	var last: Array = []
	var gaps := {}
	var was := 0
	for n in range(1, 101):
		var left := CampFair.runs_left(m)
		m.absorb(_result(n))
		t.eq(CampFair.is_open(m), left == 1, "第 %d 次：说好的还差 %d 次" % [n, left])
		if CampFair.is_open(m):
			gaps[n - was] = true
			was = n
			var now := CampFair.stalls(m)
			t.eq(now.size(), 6, "六个摊子")
			t.check(now.filter(func(s: String) -> bool: return not last.has(s)).size() >= 3, "至少三个新的")
			last = now
	var kinds := gaps.keys()
	kinds.sort()
	t.eq(kinds, [4, 5, 6], "隔几次")
	for runs in [10, 23, 49]:     # 以前的存档：没记下一回
		var old := MetaState.new()
		old.runs = runs
		old.fair = {"n": 1, "last": []}
		t.check(CampFair.runs_left(old) <= 6, "%d 次的旧存档：还差 %d 次" % [runs, CampFair.runs_left(old)])
		var due := CampFair.runs_left(old)
		for k in due:
			old.absorb(_result(k))
			t.eq(CampFair.is_open(old), k == due - 1, "旧存档再走 %d 次" % (k + 1))
	var fresh := MetaState.new()     # 分批露面的新存档：没轮到不来，轮到了头一次就来
	fresh.pace = {"runs": 5, "at": 0, "lit": []}
	for k in 8:
		fresh.absorb(_result(k))
	t.check(fresh.fair.is_empty(), "没轮到：不来，也不记")
	fresh.pace["runs"] = 6
	fresh.absorb(_result(9))
	t.check(CampFair.is_open(fresh), "轮到了就来")
	var seen := {}
	for s in 200:
		for id: String in CampFair.draw([], s):
			seen[id] = int(seen.get(id, 0)) + 1
	t.eq(seen.size(), 10, "十个都抽得到")
	t.check(seen.values().min() > 80, "机会差不多：%s" % str(seen))


## 大地之神那份记着这一局的号，两局本来就不同
static func _no_id(v: Variant, of: Dictionary) -> Variant:
	var id := String(of.get("run_id", ""))
	return str(v).replace(id, "ID") if v is Dictionary and id != "" else v


static func run_skipped(t: TestCase) -> void:
	t.begin("FAIR-01 · 不去：出发就散，钱、仓库、下一趟都和没来过一样")
	var plain := _flow("skip0")
	t.eq(NodeTrial.enter(plain, {"kind": "rest"}), "", "没来过的那份出发")
	var f := _flow("skip")
	_open(f, CampFair.STALLS.slice(0, 6))
	t.check(f.fair_open(), "开着")
	t.eq(NodeTrial.enter(f, {"kind": "rest"}), "", "出发")
	t.check(not f.fair_open(), "散了")
	t.eq(f.meta.fair, {"n": 1, "last": CampFair.STALLS.slice(0, 6)}, "只记得上回来过谁")
	t.eq(f.run.fair, {}, "局里什么也没有")
	t.check(not f.run.to_dict().has("fair"), "局内存档不写键")
	for pair: Array in [[f.meta.to_dict(), plain.meta.to_dict(), "局外"], [f.run.to_dict(), plain.run.to_dict(), "局里"]]:
		for key: String in pair[1]:
			if not key in ["fair", "run_id", "departed_run", "session", "history", "battle_receipt"]:
				t.eq(_no_id(pair[0].get(key), pair[0]), _no_id(pair[1][key], pair[1]), "%s的 %s 一样" % [pair[2], key])
	_bye(plain)
	t.eq(CampFair.why_not(f.meta, "tale"), UiText.t("fair.gone"), "散了就做不成")
	_bye(f)


static func _edged(f: GameFlow) -> ItemInstance:
	for s in 200:
		var inst := ItemInstance.create(f.items.get_def(&"broadsword" if s % 2 == 0 else &"chain_mail"), 0)
		inst.uid = f.meta.allocate_uid()
		ItemAffixes.stamp(inst, s, ItemAffixes.SRC_SEARCH, f.items)
		if (ItemAffixes.of(inst).get("rolls", []) as Array).size() >= 1:
			f.meta.warehouse.rescue(inst)
			if CampFair.why_not_grind(f.meta, inst.uid, 0, f.items) == "":
				return inst
			f.meta.warehouse.remove(inst.uid)
	return null


static func run_grind(t: TestCase) -> void:
	t.begin("FAIR-01 · 磨刀的：换掉一条、不花钱、只一次；锁着的那条才动得了")
	var f := _flow("grind")
	_open(f, ["grind"])
	var inst := _edged(f)
	t.check(inst != null, "有一件带词条的")
	if inst == null:
		return
	var old := (ItemAffixes.of(inst)["rolls"][0] as Dictionary).duplicate()
	var n := (ItemAffixes.of(inst)["rolls"] as Array).size()
	var funds := f.meta.funds
	t.eq(CampFair.grind(f.meta, inst.uid, 9, f.items), UiText.t("refresh.bad_slot"), "没有这一条")
	var step := func() -> String: return CampFair.grind(f.meta, inst.uid, 0, f.items)
	t.eq(f.fair_step(step), "", "换了")
	var now: Dictionary = ItemAffixes.of(inst)["rolls"][0]
	t.check(String(now["id"]) != String(old["id"]), "换成了别的：%s → %s" % [old, now])
	t.eq((ItemAffixes.of(inst)["rolls"] as Array).size(), n, "条数不变")
	t.eq(f.meta.funds, funds, "不花钱")
	t.eq(f.fair_step(step), UiText.t("fair.once"), "只一次")
	t.eq(ItemAffixes.problems(inst.def, ItemAffixes.of(inst), f.items), [] as Array[String], "词条合规则")
	_bye(f)


static func run_weigh(t: TestCase) -> void:
	t.begin("FAIR-01 · 称重的：三样按重量排对得 50；一样重的先后都算；猜错没有第二次")
	var f := _flow("weigh")
	for inst: ItemInstance in f.meta.warehouse.items():
		f.meta.warehouse.remove(inst.uid)
	_open(f, ["weigh"])
	_put(f, &"club")
	_put(f, &"cabbage")
	t.eq(CampFair.weigh(f.meta, ["club", "cabbage", "x"]), UiText.t("fair.weigh_few"), "不到三样")
	for id: StringName in [&"felling_axe", &"club", &"broadsword", &"rope_coil"]:
		_put(f, id)
	t.eq(CampFair.weigh_kinds(f.meta).size(), 5, "同样的只算一样")
	t.eq(CampFair.weigh(f.meta, ["club", "club", "broadsword"]), UiText.t("fair.pick_n") % 3, "不能重")
	var keep := f.meta.fair.duplicate(true)
	var funds := f.meta.funds
	for right: Array in [["club", "felling_axe", "broadsword"], ["felling_axe", "club", "broadsword"]]:
		f.meta.fair = keep.duplicate(true)
		f.meta.funds = funds
		t.eq(CampFair.weigh(f.meta, right), "", "猜")
		t.check(bool(CampFair.result(f.meta, "weigh")["ok"]) and f.meta.funds == funds + 50, "对了 %s" % str(right))
	f.meta.fair = keep.duplicate(true)
	f.meta.funds = funds
	t.eq(CampFair.weigh(f.meta, ["club", "broadsword", "felling_axe"]), "", "猜")
	t.check(not bool(CampFair.result(f.meta, "weigh")["ok"]) and f.meta.funds == funds, "次序不对：不给")
	t.eq(CampFair.weigh(f.meta, ["club", "felling_axe", "broadsword"]), UiText.t("fair.once"), "只一次")
	_bye(f)


static func run_seeds(t: TestCase) -> void:
	t.begin("FAIR-01 · 换种子的：三颗换一颗没种过的；锁着的不拿；全种过了不换")
	var f := _flow("seeds")
	_open(f, ["seeds"])
	f.meta.nursery.sown = {}
	var mine: Array[ItemInstance] = [_put(f, &"dried_herbs"), _put(f, &"dried_herbs"), _put(f, &"dried_herbs"), _put(f, &"dried_herbs")]
	mine[3].set_locked(true)
	var uids := mine.map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(CampFair.swap_seeds(f.meta, uids.slice(0, 2), f.items), UiText.t("fair.pick_n") % 3, "少一颗不换")
	f.meta.nursery.sown["bitter_leaf"] = true
	var left := CampFair.unsown(f.meta)
	t.check(not left.is_empty() and not left.has(&"bitter_leaf"), "种过的不在里面")
	t.eq(f.fair_step(func() -> String: return CampFair.swap_seeds(f.meta, uids.slice(0, 3), f.items)), "", "换了")
	var got := f.items.get_def(StringName(String(CampFair.result(f.meta, "seeds")["def"])))
	t.check(left.any(func(c: StringName) -> bool: return got.id in [Nursery.seed_of(c), StringName(Nursery.CROPS[c]["product"])]), "是没种过的 %s" % got.id)
	t.check(uids.slice(0, 3).all(func(u: int) -> bool: return not f.meta.warehouse.has_item(u)), "三颗收走了")
	t.check((f.meta.warehouse.items() + f.meta.canteen.store.items()).any(func(i: ItemInstance) -> bool: return i.def == got), "到手一颗")
	_open(f, ["seeds"])
	for crop in Nursery.ORDER:
		f.meta.nursery.sown[String(crop)] = true
	_again(f)
	t.check(CampFair.unsown(f.meta).is_empty(), "种过的读档还记得")
	var three := CampFair.seed_stock(f.meta).slice(0, 3).map(func(i: ItemInstance) -> int: return i.uid)
	while three.size() < 3:
		three.append(_put(f, &"dried_herbs").uid)
	t.eq(CampFair.swap_seeds(f.meta, three, f.items), UiText.t("fair.seeds_all"), "全种过了：不换、不收")
	_bye(f)


static func run_books(t: TestCase) -> void:
	t.begin("FAIR-01 · 收旧书的：两件纸换一条没见过的配方，以后悬浮窗上看得见；券也算纸")
	var f := _flow("books")
	_open(f, ["books"])
	f.meta.tickets = {"ticket_standard": 3}
	var book := _put(f, &"blank_book")
	var stock := CampFair.paper_stock(f.meta)
	t.eq(stock.size(), 3, "一本册子、最多算两张券")
	var mine: Dictionary = stock.filter(func(p: Dictionary) -> bool: return p.has("uid"))[0]
	var ticket: Dictionary = stock.filter(func(p: Dictionary) -> bool: return p.has("ticket"))[0]
	var left := CampFair.unknown_recipes(f.meta, f.items).size()
	t.check(left > 10, "还有没见过的")
	t.eq(CampFair.swap_books(f.meta, [mine, mine], f.items), UiText.t("fair.pick_n") % 2, "同一件不能算两次")
	t.eq(f.fair_step(func() -> String: return CampFair.swap_books(f.meta, [mine, ticket], f.items)), "", "换了")
	t.check(not f.meta.warehouse.has_item(book.uid) and f.meta.ticket_count(&"ticket_standard") == 2, "册子和一张券收走")
	t.eq(CampFair.unknown_recipes(f.meta, f.items).size(), left - 1, "多认得一条")
	var res := CampFair.result(f.meta, "books")
	t.check((res["inputs"] as Array).size() == 2 and f.items.get_def(StringName(String(res["output"]))) != null, "说得出是哪两样")
	_bye(f)


static func run_portrait(t: TestCase) -> void:
	t.begin("FAIR-01 · 画像的：画上次撤离时的背包，挂进陈列室；没撤离过的没得画")
	var f := _flow("portrait")
	_open(f, ["portrait"])
	t.eq(CampFair.paint(f.meta, "marcus"), UiText.t("fair.portrait_none"), "没撤离过")
	var r := _result(1)
	r.outcome = &"extracted"
	r.character_id = &"marcus"
	r.board_size = Vector2i(6, 5)
	var sword := ItemInstance.create(f.items.get_def(&"broadsword"), 1)
	sword.origin = Vector2i(2, 3)
	r.carried = [sword] as Array[ItemInstance]
	if not r.is_extracted():
		t.check(false, "造的结算得算撤离")
		return
	f.meta.absorb(r)
	_open_keep(f, ["portrait"])
	t.eq(CampFair.sitters(f.meta), ["marcus"], "画得了的")
	t.eq(f.fair_step(func() -> String: return CampFair.paint(f.meta, "marcus")), "", "画了")
	_again(f)
	t.eq(f.meta.gallery.portraits.size(), 1, "挂着，读档还在")
	var p: Dictionary = f.meta.gallery.portraits[0]
	t.eq(p["pack"]["rows"], [["broadsword", 2, 3, 1]], "摆法照旧")
	t.eq(p["pack"]["size"], [6, 5], "棋盘大小")
	_bye(f)


static func _open_keep(f: GameFlow, stalls: Array) -> void:
	var packs: Dictionary = f.meta.fair.get("packs", {})
	_open(f, stalls)
	f.meta.fair["packs"] = packs


static func run_rings(t: TestCase) -> void:
	t.begin("FAIR-01 · 套圈的：八件、每次不同；整件在圈里才归你；读档还是那块地")
	var f := _flow("rings")
	var shapes := {}
	var takeable := 0.0
	var blind := 0.0
	for s in 60:
		_open(f, ["rings"], s)
		var lumps := CampFair.lumps(f.meta, f.items)
		t.eq(lumps.size(), 8, "八件（种子 %d）" % s)
		var taken := {}
		for l in lumps:
			for c: Vector2i in l["cells"]:
				t.check(not taken.has(c) and Rect2i(Vector2i.ZERO, CampFair.GROUND).has_point(c), "不重叠、不出界")
				taken[c] = true
		shapes[str(lumps)] = true
		takeable += _best_rings(f, lumps, true)
		blind += _best_rings(f, lumps, false)
	t.check(shapes.size() == 60, "每次都不一样")
	print("套圈：看得见里面最多平均值 %.1f 金，只看大小平均值 %.1f 金" % [takeable / 60.0, blind / 60.0])
	t.check(blind / 60.0 > CampFair.RING_COST and blind / 60.0 < 115.0, "值得玩，也不发财")     # 300 场平均约 99，60 场会晃几金
	_open(f, ["rings"], 3)
	f.meta.funds = 5
	t.eq(CampFair.buy_rings(f.meta), UiText.t("fair.poor"), "没钱")
	t.eq(CampFair.lay_ring(f.meta, Vector2i.ZERO, f.items), UiText.t("fair.ring_bad"), "没买圈")
	f.meta.funds = 100
	t.eq(f.fair_step(func() -> String: return CampFair.buy_rings(f.meta)), "", "买")
	t.eq(f.meta.funds, 90, "10 金")
	var ground := CampFair.lumps(f.meta, f.items)
	var had := _count(f)
	t.eq(f.fair_step(func() -> String: return CampFair.lay_ring(f.meta, Vector2i(1, 1), f.items)), "", "一个圈")
	t.eq(CampFair.lay_ring(f.meta, Vector2i(1, 1), f.items), UiText.t("fair.ring_bad"), "同一处不放两次")
	t.eq(CampFair.lay_ring(f.meta, Vector2i(5, 1), f.items), UiText.t("fair.ring_bad"), "不能伸出去")
	_again(f)
	t.eq(str(CampFair.lumps(f.meta, f.items)), str(ground), "读档：地上不变")
	t.eq(CampFair.rings_laid(f.meta), [[1, 1]], "圈也在")
	for at: Vector2i in [Vector2i(3, 0), Vector2i(4, 2)]:
		t.eq(f.fair_step(func() -> String: return CampFair.lay_ring(f.meta, at, f.items)), "", "再放")
	var got := CampFair.ringed(ground, [[1, 1], [3, 0], [4, 2]])
	t.eq(CampFair.result(f.meta, "rings")["got"], got, "套中的")
	t.eq(_count(f), had + got.size(), "到手的件数对")
	t.eq(CampFair.lay_ring(f.meta, Vector2i.ZERO, f.items), UiText.t("fair.once"), "三个圈用完")
	_bye(f)


static func _count(f: GameFlow) -> int:
	return f.meta.warehouse.items().size() + f.meta.canteen.store.items().size() + f.meta.reward_pending.size()


## 三个圈一个接一个挑：[param peek] = 看得见里面，挑最值的；不然挑能整件套住格数最多的。返回套中的值多少
static func _best_rings(f: GameFlow, lumps: Array[Dictionary], peek: bool) -> float:
	var laid: Array = []
	var best := 0
	var size := {}
	for l in lumps:
		size[l["def"]] = (l["cells"] as Array).size()
	for _i in 3:
		var pick: Array = []
		for y in 3:
			for x in 5:
				var v := 0
				for id: String in CampFair.ringed(lumps, laid + [[x, y]]):
					v += ItemValue.of(f.items.get_def(StringName(id))) if peek else int(size[id])
				if v > best:
					best = v
					pick = [x, y]
		if not pick.is_empty():
			laid.append(pick)
	var sum := 0
	for id: String in CampFair.ringed(lumps, laid):
		sum += ItemValue.of(f.items.get_def(StringName(id)))
	return float(sum)


## 一次大集平均值多少：东西按卖得掉的价算，猜得对、抬得起、只看大小套圈；种子和配方不算钱，磨刀按省下的刷新费算
static func run_value(t: TestCase) -> void:
	t.begin("FAIR-01 · 一次大集平均值 80 到 120 金")
	var f := _flow("value")
	var rings := 0.0
	for s in 40:
		_open(f, ["rings"], 1000 + s)
		rings += _best_rings(f, CampFair.lumps(f.meta, f.items), false) * f.meta_rules.sell_ratio / 40.0
	var bag := 0.0
	for def in CampFair.lift_prizes(f.items):
		bag += MetaState.sell_price_of(ItemInstance.create(def, 0), f.meta_rules.sell_ratio) / float(CampFair.lift_prizes(f.items).size())
	var fee: Dictionary = AffixRefresh.fee(2)
	var each := {"grind": float(fee["funds"]), "weigh": 50.0, "rings": rings - 10.0, "lift": bag, "sugar": -5.0}
	var sum := 0.0
	for id in each:
		sum += each[id] * CampFair.PICKS / CampFair.STALLS.size()
	print("大集平均值 %.1f 金：%s" % [sum, each])
	t.check(sum >= 80.0 and sum <= 120.0, "平均 %.1f" % sum)
	_bye(f)


static func run_lift_piles(t: TestCase) -> void:
	t.begin("FAIR-01 · 抬重的：每一堆、每只包都装得成，十二次以内")
	var f := _flow("piles")
	for i in CampFair.PILES.size():
		for size in CampFair.PACKS:
			var rows := _solve(f, CampFair.PILES[i], size)
			t.check(not rows.is_empty() and rows.size() <= CampFair.LIFT_MOVES, "第 %d 堆 %s：%s" % [i, size, rows])
	t.check(CampFair.lift_prizes(f.items).size() > 5, "有得给")
	_bye(f)


## 一格不空、够重的一种装法：[[第几件, x, y, rot]…]；没有是空的
static func _solve(f: GameFlow, pile: Array, size: Vector2i) -> Array:
	var spots := {}     # 最左上那格 → [[掩码, 第几件, 重, x, y, rot]…]
	for i in pile.size():
		var def := f.items.get_def(pile[i])
		for rot in def.shape.distinct_rotation_count():
			var cells := def.shape.cells_rotated(rot)
			for x in size.x:
				for y in size.y:
					if cells.any(func(c: Vector2i) -> bool: return c.x + x >= size.x or c.y + y >= size.y):
						continue
					var mask := 0
					for c in cells:
						mask |= 1 << ((c.y + y) * size.x + c.x + x)
					var low := mask & -mask
					(spots.get_or_add(low, []) as Array).append([mask, i, ItemWeight.of(def), x, y, rot])
	for low in spots:     # 重的先试
		(spots[low] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return _fill(spots, (1 << (size.x * size.y)) - 1, 0, 0, 0, [])


static func _fill(spots: Dictionary, full: int, mask: int, used: int, weight: int, rows: Array) -> Array:
	if mask == full:
		return rows if weight >= CampFair.LIFT_WEIGHT else []
	var low := ~mask & -(~mask)
	for p: Array in spots.get(low, []):
		if mask & p[0] or used >> p[1] & 1:
			continue
		var out := _fill(spots, full, mask | p[0], used | 1 << p[1], weight + p[2], rows + [[p[1], p[3], p[4], p[5]]])
		if not out.is_empty():
			return out
	return []


static func run_lift(t: TestCase) -> void:
	t.begin("FAIR-01 · 抬重的：一下算一次，动过手不换包，读档不变；装成给稀有的包，十二次用完就完了")
	var f := _flow("lift")
	_open(f, ["lift"], 11)
	t.eq(CampFair.lift_move(f.meta, [], f.items), UiText.t("fair.lift_pick"), "先选包")
	t.eq(f.fair_step(func() -> String: return CampFair.lift_choose(f.meta, 1)), "", "选")
	t.eq(f.fair_step(func() -> String: return CampFair.lift_choose(f.meta, 0)), "", "没动手能换")
	var rows := _solve(f, CampFair.lift_pile(f.meta), CampFair.PACKS[0])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var had := f.meta.rack.items().size()
	var one: Array = [rows[0]]
	t.eq(f.fair_step(func() -> String: return CampFair.lift_move(f.meta, one, f.items)), "", "放一件")
	t.eq(f.fair_step(func() -> String: return CampFair.lift_move(f.meta, one, f.items)), "", "原地放下")
	t.eq(CampFair.lift_moves(f.meta), 1, "不算一次")
	t.eq(CampFair.lift_choose(f.meta, 1), UiText.t("fair.lift_started"), "动过手不换包")
	t.check(CampFair.lift_move(f.meta, [[0, 40, 0, 0]], f.items) != "", "摆不下的不认")
	_again(f)
	t.eq(CampFair.lift_rows(CampFair.lift_board(f.meta, f.items)), one, "读档：摆法不变")
	t.eq(CampFair.lift_moves(f.meta), 1, "次数不变")
	for n in range(2, rows.size() + 1):
		t.eq(f.fair_step(func() -> String: return CampFair.lift_move(f.meta, rows.slice(0, n), f.items)), "", "第 %d 件" % n)
	var res := CampFair.result(f.meta, "lift")
	t.check(bool(res.get("ok", false)), "装成了")
	var def := f.items.get_def(StringName(String(res.get("def", ""))))
	t.check(def != null and def.is_bag and def.rarity == 2 and f.meta.rack.items().size() == had + 1, "得一只稀有的包")
	_open(f, ["lift"], 11)
	CampFair.lift_choose(f.meta, 0)
	for n in 12:
		t.check(not CampFair.done(f.meta, "lift"), "还没完")
		CampFair.lift_move(f.meta, one if n % 2 == 0 else [], f.items)
	t.check(CampFair.done(f.meta, "lift") and not bool(CampFair.result(f.meta, "lift")["ok"]), "十二次用完")
	_bye(f)


static func run_tale(t: TestCase) -> void:
	t.begin("FAIR-01 · 说书的：只讲还没找着的")
	var f := _flow("tale")
	for key: String in CampFair.TALES:
		t.check(key == "fallen_thrice" or key in f.meta, "存档上有 %s" % key)
		if key != "fallen_thrice":
			f.meta.set(key, key != "cloud_learned")
	f.meta.achievements["fallen_thrice"] = 1
	_open(f, ["tale"])
	t.eq(f.fair_step(func() -> String: return CampFair.hear(f.meta)), "", "听")
	t.eq(CampFair.tale_text(f.meta), CampFair.TALES["cloud_learned"]["zh"], "剩下的那条")
	f.meta.cloud_learned = true
	_open(f, ["tale"])
	t.eq(CampFair.hear(f.meta), "", "全找着了也能听")
	t.eq(CampFair.tale_text(f.meta), CampFair.TALE_LAST["zh"], "说的是你自己走过的路")
	_bye(f)


static func run_sugar(t: TestCase) -> void:
	t.begin("FAIR-01 · 卖糖的：下一趟头三场多 6 点耐力，第四场没有；读档接得上")
	var f := _flow("sugar")
	_open(f, ["sugar"])
	f.meta.funds = 100
	t.eq(f.fair_step(func() -> String: return CampFair.buy_sugar(f.meta)), "", "买")
	t.eq(f.meta.funds, 95, "5 金")
	_again(f)
	t.eq(NodeTrial.enter(f, {"kind": "rest"}), "", "出发")
	t.check(not f.meta.fair.has("sugar"), "带走了")
	t.eq(int(f.run.fair.get("sugar", 0)), 3, "三场")
	var with_it := _stamina(f.run)
	for left in [2, 1, 0]:
		CampFair.on_battle(f.run)
		t.eq(int(f.run.fair.get("sugar", 0)), left, "还剩 %d 场" % left)
		if left == 2:
			t.eq(_stamina(f.run), with_it, "第二场也有")
	t.check(absf(with_it - _stamina(f.run) - (6.0)) < 0.01, "多 6 点")
	t.check(not f.run.to_dict().has("fair"), "用完不写键")
	_bye(f)


static func _stamina(run: RunState) -> float:
	return StatMath.to_float(CombatantRuntime.from_spec(run.compile_player(), 0).stat(BattleStats.MAX_STAMINA))


static func run_coin(t: TestCase) -> void:
	t.begin("FAIR-01 · 空摊子：拿走的头一家店贵一成，放一枚的便宜一成；第二家照旧")
	for take: bool in [true, false]:
		var f := _flow("coin")
		_open(f, ["coin"])
		f.meta.funds = 100
		t.eq(f.fair_step(func() -> String: return CampFair.touch_coin(f.meta, take)), "", "碰一下")
		t.eq(f.meta.funds, 101 if take else 99, "一枚")
		t.eq(NodeTrial.enter(f, {"kind": "shop"}), "", "进店")
		var shop := f.run.events.current_shop
		t.check(shop != null, "开着")
		if shop != null:
			var ctx := f.run.events.hooks.run_context()
			t.check(absf(shop.price_mult / (ctx.shop_price_mult * ctx.fair_buy) - (1.1 if take else 0.9)) < 0.0001, "贵或便宜一成")
		t.check(f.run.fair.is_empty(), "用掉了")
		_bye(f)


static func run_unsaved(t: TestCase) -> void:
	t.begin("FAIR-01 · 存不上：钱、东西、摊子全退回去")
	var f := _flow("unsaved")
	_open(f, ["seeds", "sugar", "books", "rings"])
	f.meta.funds = 100
	f.save_meta()
	var uids := [_put(f, &"dried_herbs").uid, _put(f, &"dried_herbs").uid, _put(f, &"dried_herbs").uid]
	_put(f, &"blank_book")
	_put(f, &"blank_book")
	var before := f.meta.to_dict()
	var wall := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(wall)
	var papers := CampFair.paper_stock(f.meta).slice(0, 2)
	for step: Callable in [func() -> String: return CampFair.swap_seeds(f.meta, uids, f.items), func() -> String: return CampFair.buy_sugar(f.meta),
			func() -> String: return CampFair.swap_books(f.meta, papers, f.items), func() -> String: return CampFair.buy_rings(f.meta)]:
		t.eq(f.fair_step(step), UiText.t("fair.unsaved"), "说没存上")
		var now := f.meta.to_dict()
		for key in before:
			if key != "next_uid":
				t.eq(_no_seq(now.get(key)), _no_seq(before[key]), "%s 照旧" % key)
		t.eq(now.has("fair"), true, "大集还在")
	DirAccess.remove_absolute(wall)
	t.eq(f.fair_step(func() -> String: return CampFair.buy_sugar(f.meta)), "", "写得进就成")
	_bye(f)


## 仓库页自己的先后计数往前走了没关系，每件的先后要照旧
static func _no_seq(v: Variant) -> Variant:
	if v is Dictionary and v.has("pages"):
		v = (v as Dictionary).duplicate(true)
		for p: Dictionary in v["pages"]:
			p.erase("place_seq")
	return v


static func run_bad_save(t: TestCase) -> void:
	t.begin("FAIR-01 · 坏的、旧的存档读得开")
	t.eq(CampFair.from_save(null), {}, "没有")
	t.eq(CampFair.from_save([1]), {}, "不是表")
	var d := CampFair.from_save({"open": true, "stalls": ["grind", "nobody", 3], "done": 5, "seed": 12.0})
	t.eq(d["stalls"], ["grind"], "认不得的摊子丢掉")
	t.check(not d.has("done") and d["seed"] is int, "坏的结果丢掉、数是整的")
