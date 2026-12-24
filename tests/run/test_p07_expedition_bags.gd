## P07-L1-19 A1：三名基础角色每趟借包 —— 真实开局棋盘上的推荐摆法与容量、凭标记认借包、换自有、卸下（先预览、放不下整步拒绝）、
## 放回、恢复推荐、账号趟数读回、进阶说明（[P07ExpeditionBags]，规则取自 L2-18 [P07LoanLayout]）
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")


static func _ch(c: TestSupport.Content, id: StringName) -> CharacterDef:
	for ch in c.characters:
		if ch.id == id:
			return ch
	return null


## 一块真实开局棋盘（不含科技加宽），随身之物钉好、三只借包摆在推荐位
static func _board(c: TestSupport.Content, meta: MetaState, ch: CharacterDef, off: Array) -> GridInventory:
	var b := GridInventory.new(ch.board_size, RunState.BOARD_ID, true)
	ch.shape_board(b, c.items, meta.allocate_uid, false)
	P07ExpeditionBags.lay(b, ch, c.items, meta.allocate_uid, P07ExpeditionBags.next_trip(meta, ch), off)
	return b


static func _put(c: TestSupport.Content, meta: MetaState, b: GridInventory, id: StringName, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(id))
	inst.uid = meta.allocate_uid()
	return inst if b.place(inst, at, 0) else null


static func run_plans(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 推荐摆法：安德烈乌斯 7×6、马库斯 8×6、布鲁图斯 9×6，借包摆在推荐位，包内可用 17 / 17 / 22；马库斯军功牌单占 (3,2)")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var want := {&"andreus": [Vector2i(7, 6), 17], &"marcus": [Vector2i(8, 6), 17], &"brutus": [Vector2i(9, 6), 22]}
	for id in want:
		var ch := _ch(c, id)
		if ch == null:
			t.check(false, "有角色 %s" % id)
			continue
		var meta := MetaState.new()
		var off: Array = []
		var b := _board(c, meta, ch, off)
		t.eq(ch.board_size, want[id][0], "%s 棋盘" % id)
		t.eq(off.size(), 0, "%s：三只借包都摆上了" % id)
		var spots: Array = []
		for bag in b.bags():
			var inst := bag as ItemInstance
			t.check(P07ExpeditionBags.is_loan(inst), "%s：%s 带借用标记 %s" % [id, inst.def.id, P07ExpeditionBags.tag_of(inst)])
			spots.append([P07ExpeditionBags.slot_of(inst), inst.def.id, inst.origin])
		var plan: Array = []
		for row in L.plan_of(String(id))["bags"]:
			plan.append([row[0], row[1], row[2]])
		spots.sort_custom(func(a: Array, z: Array) -> bool: return String(a[0]) < String(z[0]))
		t.eq(spots, plan, "%s：槽、包、锚点同推荐表" % id)
		var r := P07ExpeditionBags.room(b, ch, meta, c.items, off)
		t.eq([int(r["free"]), int(r["real_free"])], [want[id][1], want[id][1]], "%s：可用 %d（手算与真实棋盘一致）" % [id, want[id][1]])
		t.eq(int(P07ExpeditionBags.plan_rows(ch)["cap"]), want[id][1], "%s：推荐表的容量" % id)
	var marcus := _ch(c, &"marcus")
	var mb := _board(c, MetaState.new(), marcus, [])
	var pin: ItemInstance = null
	for it in mb.items():
		if (it as ItemInstance).is_pinned():
			pin = it
	t.check(pin != null and pin.origin == Vector2i(3, 2), "军功牌钉在 (3,2)，自己的底板")
	# 入局后把军功牌移进空包：剩 16（L2-18 的出发后状态）
	var s := P07ExpeditionBags.state_of(mb, marcus, 1, [], [])
	s["phase"] = L.RUN
	var moved := L.move_item(s, c.items, pin.uid, Vector2i(1, 2))
	t.check(bool(moved["ok"]), "出发后军功牌可移进皮革包 (1,2)")
	if bool(moved["ok"]):
		t.eq(int(L.room(moved["state"], c.items)["free"]), 16, "移进包里占一格：17 → 16")


static func run_identity(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 凭标记认借包：自有同款包（同定义同形）不是借包；包架里的自有包不被当借包换走或收走")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"brutus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch, [])
	var own := ItemInstance.create(c.items.get_def(&"bag_leather"))
	own.uid = meta.allocate_uid()
	meta.put_bag(own)
	var loan := P07ExpeditionBags.loan_on(b, "A")
	t.eq([loan.def.id, P07ExpeditionBags.is_loan(loan), P07ExpeditionBags.is_loan(own)], [&"bag_leather", true, false], "同是皮革包：借的带标记，自有的不带")
	t.eq(P07ExpeditionBags.rack_bags(meta), [own], "包架上能换的只有自有包")
	t.eq(P07ExpeditionBags.tag_of(loan), "t1:A", "第一趟的标记")


static func run_swap(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 换自有：包架里同款的自有包原位原朝向顶上，里面的东西不动；借包留在这一页；只能换同款")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"andreus")
	var meta := MetaState.new()
	var off: Array = []
	var b := _board(c, meta, ch, off)
	var knife := _put(c, meta, b, &"knife", Vector2i(0, 1))
	t.check(knife != null, "皮革包里放一把小刀")
	var gift := ItemInstance.create(c.items.get_def(&"bag_leather"))
	gift.uid = meta.allocate_uid()
	meta.put_bag(gift)     # 旧档领过的首赠
	t.eq(P07ExpeditionBags.own_for(meta, b, "B"), null, "小包槽：包架上没有同款小包")
	var no := P07ExpeditionBags.step(b, ch, meta, c.items, off, "swap", ["B", gift.uid])
	t.eq([bool(no["ok"]), String(no["why"])], [false, L.WHY_OTHER_DEF], "皮革包换不了小包槽")
	t.eq(P07ExpeditionBags.own_for(meta, b, "A"), gift, "皮革槽：包架上的皮革包")
	var r := P07ExpeditionBags.step(b, ch, meta, c.items, off, "swap", ["A", gift.uid])
	t.check(bool(r["ok"]), "换上")
	t.eq([gift.origin, b.get_item(gift.uid) != null, meta.rack.get_item(gift.uid) == null], [Vector2i(0, 1), true, true], "自有包在 (0,1)，离开包架")
	t.eq([knife.origin, b.get_item(knife.uid) != null], [Vector2i(0, 1), true], "小刀原位")
	t.eq([off.size(), P07ExpeditionBags.slot_of(off[0]) if not off.is_empty() else ""], [1, "A"], "借包 A 留在这一页")
	t.eq(String(P07ExpeditionBags.slot_now(b, ch, off, "A")["kind"]), L.OWN, "槽 A 现在是自有")
	var kc := knife.def.cells_rotated(0).size()
	t.eq(int(P07ExpeditionBags.room(b, ch, meta, c.items, off)["free"]), 17 - kc, "容量照算：17 − 小刀 %d 格" % kc)


static func run_unload(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 卸下：先预览要挪的东西、不动；确认后挪走、借包留在这一页；放不下整步拒绝、布局不变；放回推荐位")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"andreus")
	var meta := MetaState.new()
	var off: Array = []
	var b := _board(c, meta, ch, off)
	var ale := _put(c, meta, b, &"salve", Vector2i(5, 1))
	var before := RunState.layout_of(b)
	var p := P07ExpeditionBags.step(b, ch, meta, c.items, off, "preview", ["C"])
	t.eq([bool(p["ok"]), (p["note"].get("moves", []) as Array).size(), (p["note"].get("stuck", []) as Array).size()], [true, 1, 0], "预览：药膏要挪一处")
	t.eq(RunState.layout_of(b), before, "预览不动棋盘")
	var r := P07ExpeditionBags.step(b, ch, meta, c.items, off, "unload", ["C"])
	t.check(bool(r["ok"]), "确认卸下")
	t.eq([P07ExpeditionBags.loan_on(b, "C"), off.size()], [null, 1], "借包 C 下来了，留在这一页")
	t.check(b.get_item(ale.uid) != null and ale.origin != Vector2i(5, 1), "药膏挪到 %s" % ale.origin)
	t.eq(meta.rack.item_count(), 0, "没进包架")
	t.eq(int(P07ExpeditionBags.room(b, ch, meta, c.items, off)["free"]), 12, "可用 17 − 4 − 药膏 1 = 12")
	var back := P07ExpeditionBags.step(b, ch, meta, c.items, off, "put_back", ["C"])
	t.check(bool(back["ok"]) and P07ExpeditionBags.loan_on(b, "C") != null and off.is_empty(), "放回推荐位")
	# 塞满再卸：放不下就整步拒绝
	var g := MetaState.new()
	var off2: Array = []
	var full := _board(c, g, ch, off2)
	for y in full.size.y:
		for x in full.size.x:
			_put(c, g, full, &"salve", Vector2i(x, y))
	var snap := RunState.layout_of(full)
	var pv := P07ExpeditionBags.step(full, ch, g, c.items, off2, "preview", ["B"])
	t.eq([bool(pv["ok"]), (pv["note"]["stuck"] as Array).size() > 0], [false, true], "塞满：预览列出放不下的")
	var no := P07ExpeditionBags.step(full, ch, g, c.items, off2, "unload", ["B"])
	t.eq([bool(no["ok"]), String(no["why"])], [false, L.WHY_NO_ROOM], "确认也拒绝")
	t.eq([RunState.layout_of(full), off2.size()], [snap, 0], "布局与这一页一点不变")


static func run_restore(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 恢复推荐：借包回推荐位，自有包回包架，随身之物不动；东西原位还合法就不动")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"marcus")
	var meta := MetaState.new()
	var off: Array = []
	var b := _board(c, meta, ch, off)
	var gift := ItemInstance.create(c.items.get_def(&"bag_leather"))
	gift.uid = meta.allocate_uid()
	meta.put_bag(gift)
	var knife := _put(c, meta, b, &"knife", Vector2i(0, 1))
	P07ExpeditionBags.step(b, ch, meta, c.items, off, "swap", ["A", gift.uid])
	P07ExpeditionBags.step(b, ch, meta, c.items, off, "unload", ["C"])
	t.eq([off.size(), meta.rack.item_count()], [2, 0], "换了 A、卸了 C")
	var r := P07ExpeditionBags.step(b, ch, meta, c.items, off, "restore")
	t.check(bool(r["ok"]), "恢复推荐")
	var slots: Array = []
	for bag in b.bags():
		slots.append(P07ExpeditionBags.slot_of(bag))
	slots.sort()
	t.eq(slots, ["A", "B", "C"], "三只借包都回推荐位")
	t.eq([meta.rack.get_item(gift.uid) != null, off.is_empty()], [true, true], "自有皮革包回包架，这一页不留")
	t.eq(knife.origin, Vector2i(0, 1), "小刀原位仍合法：不动")
	var pin: ItemInstance = null
	for it in b.items():
		if (it as ItemInstance).is_pinned():
			pin = it
	t.eq(pin.origin, Vector2i(3, 2), "军功牌不动")


static func run_trips(t: TestCase) -> void:
	t.begin("P07-L1-19 A1 · 账号趟数：没借过是第 1 趟；读回只认三名角色的非负整数；进阶说明只给安德烈乌斯，没接进来的玩法不写")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var meta := MetaState.new()
	var ch := _ch(c, &"andreus")
	t.eq(P07ExpeditionBags.next_trip(meta, ch), 1, "第 1 趟")
	meta.expedition_bags = {"trips": {"andreus": 2}}
	t.eq(P07ExpeditionBags.next_trip(meta, ch), 3, "出发过两趟：第 3 趟，标记 t3")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), c.items)
	t.eq(back.expedition_bags, {"trips": {"andreus": 2}}, "存档读回（整数）")
	t.eq(P07ExpeditionBags.load_state({"trips": {"andreus": -1, "nobody": 3, "brutus": "x", "marcus": 1.0}}), {"trips": {"marcus": 1}}, "坏值丢掉")
	t.eq([P07ExpeditionBags.load_state(null), P07ExpeditionBags.load_state("x")], [{}, {}], "缺 / 坏 = 没借过")
	var lines := P07ExpeditionBags.advanced_lines(ch)
	t.eq(lines.slice(0, 2), [P07ExpeditionBags.tx("advanced"), P07ExpeditionBags.tx("hearts") % 3], "安德烈乌斯：进阶、3 颗心")
	for key in P07ExpeditionBags.ADVANCED_NEEDS:
		var row: Array = P07ExpeditionBags.ADVANCED_TEXT[key]
		var has := lines.has(String(row[0]))
		t.eq(has, ResourceLoader.exists(String(P07ExpeditionBags.ADVANCED_NEEDS[key])), "「%s」只在玩法接进来时写" % row[0])
	t.eq(P07ExpeditionBags.advanced_lines(_ch(c, &"brutus")), [] as Array[String], "布鲁图斯：不是进阶角色")
	t.eq([P07ExpeditionBags.on(true, ch, false), P07ExpeditionBags.on(false, ch, false), P07ExpeditionBags.on(true, ch, true)], [true, false, false],
		"开关开着才给、教程章不给")
