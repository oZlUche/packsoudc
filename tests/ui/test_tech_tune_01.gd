## TECH-TUNE-01 配重扣、转向衬板：减多少、为什么不平衡、抵一次超重；箭头怎么转、拿出来就失效、存读；三选一；改包窗
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Fold := preload("res://tests/ui/test_tech_fold_01.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content().items


## 一件测试用的材料：[param w] 重、1×1
static func _cargo(w: int, id: String) -> ItemInstance:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.new()
	d.shape.cells = [Vector2i.ZERO] as Array[Vector2i]
	d.tags = [&"material"] as Array[StringName]
	d.weight = w
	return ItemInstance.create(d)


static func _move(g: GridInventory, it: ItemInstance, to: Vector2i) -> void:
	g.remove(it.uid)
	g.place(it, to, 0)


static func run_ballast(t: TestCase) -> void:
	t.begin("配重扣 · 8 和 6 减 5，8 和 5 减 3 并说没到平衡；要贴着相对的两边；拿走一件马上没了；转了包也一样")
	var db := _db()
	for rot in 4:
		var got := Fold._board(db, &"bag_leather", Vector2i(2, 2), rot)
		var g: GridInventory = got[0]
		var bag: ItemInstance = got[1]
		var a := _cargo(8, "a")
		var b := _cargo(6, "b")
		var c := _cargo(5, "c")
		g.place(a, Vector2i(2, 3), 0)
		g.place(b, Vector2i(4, 3), 0)
		t.eq(HaulRelief.total(g), 0, "没装：不减")
		BagTune.set_ballast(g, bag, 2, false)
		t.eq([HaulRelief.total(g), BagTune.ballast_of(g, bag)["even"]], [5, true], "朝向 %d：8 和 6 减 5" % rot)
		_move(g, b, Vector2i(3, 3))
		t.eq([HaulRelief.total(g), BagTune.ballast_of(g, bag)["why"]], [0, BagTune.X_FEW], "朝向 %d：挪到中间就不算了" % rot)
		g.remove(b.uid)
		g.place(c, Vector2i(4, 4), 0)
		t.eq([HaulRelief.total(g), BagTune.ballast_of(g, bag)["why"]], [3, BagTune.X_TILT], "朝向 %d：8 和 5 只减 3，没平衡" % rot)
		g.remove(c.uid)
		t.eq(HaulRelief.total(g), 0, "朝向 %d：拿走一件马上没了" % rot)
	var g1 := Fold._board(db, &"bag_leather")
	(g1[0] as GridInventory).place(_cargo(8, "a"), Vector2i(2, 2), 0)
	(g1[0] as GridInventory).place(_cargo(6, "b"), Vector2i(4, 2), 0)
	t.eq([BagTune.weigh(g1[0], g1[1], 1)["cut"], BagTune.weigh(g1[0], g1[1], 1)["why"]], [3, ""], "Ⅰ 只有 25%")
	BagTune.set_ballast(g1[0], g1[1], 3, true)
	t.eq([HaulRelief.total(g1[0]), BagTune.spare_ready(g1[0])], [0, true], "Ⅲ 留着：不减重")
	BagTune.set_ballast(g1[0], g1[1], 2, true)
	t.check(not BagTune.spare_ready(g1[0]), "没到 Ⅲ 不能留着")


static func run_no_double(t: TestCase) -> void:
	t.begin("配重扣 · 肩带减过的那件不再当配重；读不懂的记号当没有")
	var db := _db()
	var got := Fold._board(db, &"bag_leather")
	var g: GridInventory = got[0]
	g.place(_cargo(8, "a"), Vector2i(2, 2), 0)
	g.place(_cargo(8, "b"), Vector2i(4, 2), 0)
	g.place(ItemInstance.create(db.get_def(&"slip_strap")), Vector2i(3, 2), 0)
	var before := HaulRelief.total(g)
	t.check(before > 0, "肩带在减")
	BagTune.set_ballast(g, got[1], 2, false)
	t.eq(HaulRelief.total(g), before, "同一件不减两回")
	for bad in ["x", {"kind": "ballast"}, {"kind": "ballast", "lv": 9}, {"kind": "zz", "lv": 1}, {"kind": "lining", "lv": 1}, {"kind": "ballast", "lv": 1.5}]:
		var it := ItemInstance.from_dict({"uid": 9, "def": "sack", "state": {"tune": bad}}, db)
		t.eq([it != null, it.state.has(BagTune.KEY)], [true, false], "%s 当没有" % str(bad))


static func run_lining(t: TestCase) -> void:
	t.begin("衬板 · 只转箭头：原方向失效、件不动；拿出来就是原来的，放回去又生效；存读和整块搬都不丢")
	var db := _db()
	var def := db.get_def(&"beast_claw")
	var was := def.adjacency.grant_cells.duplicate()
	t.eq(BagTune.turned_cells(def, 1), [Vector2i(0, -1), Vector2i(0, 2)] as Array[Vector2i], "1×2：左右转成上下")
	t.eq(BagTune.turns_for(def, 1), [1] as Array[int], "Ⅰ 只能顺时针")
	t.eq(BagTune.turns_for(def, 2), [1, 3] as Array[int], "左右对称的掉头没变化，不列")
	t.eq(BagTune.turns_for(db.get_def(&"pet_tusk_piglet"), 2), [1, 2, 3] as Array[int], "只朝一边的三种都行")
	for id: StringName in [&"molten_scale", &"permafrost_marrow", &"longbow", &"bag_leather", &"arrows"]:
		t.eq(BagTune.turns_for(db.get_def(id), 3), [] as Array[int], "%s 没有能转的" % id)
	var got := Fold._board(db, &"bag_leather")
	var g: GridInventory = got[0]
	var bag: ItemInstance = got[1]
	var claw := ItemInstance.create(def)
	g.place(claw, Vector2i(3, 3), 0)
	var cells := Fold._cells(claw)
	t.check(BagTune.set_lining(g, bag, claw, 1, 1)["ok"], "垫上")
	t.eq(claw.def.adjacency.grant_cells, BagTune.turned_cells(def, 1), "方向换了")
	t.eq(Fold._cells(claw), cells, "件没动")
	t.eq(def.adjacency.grant_cells, was, "道具库里的定义没改")
	var copy := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db)
	t.eq(copy.get_item(claw.uid).def.adjacency.grant_cells, claw.def.adjacency.grant_cells, "存读后还在")
	t.eq(JSON.stringify(copy.to_dict()), JSON.stringify(g.to_dict()), "存读逐字节一样")
	var pay := g.detach_bag(bag.uid)
	t.check(g.attach_bag(pay, Vector2i(4, 4), 0), "整只包搬走")
	t.eq(claw.def.adjacency.grant_cells, BagTune.turned_cells(def, 1), "搬完还是转过的")
	var other := ItemInstance.create(db.get_def(&"bag_small"))
	g.place(other, Vector2i(0, 0), 0)
	var back := claw.origin
	_move(g, claw, Vector2i(0, 0))
	t.eq(claw.def, def, "换到别的包里：原来的方向")
	_move(g, claw, back)
	t.eq(claw.def.adjacency.grant_cells, BagTune.turned_cells(def, 1), "放回去又生效")
	var two := ItemInstance.create(def)
	g.place(two, Vector2i(0, 0), 0)
	t.eq(BagTune.set_lining(g, other, two, 1, 2)["why"], BagTune.X_LIMIT, "Ⅱ 只能一只包")
	t.check(BagTune.set_lining(g, other, two, 1, 3)["ok"], "Ⅲ 能再垫一只")
	BagTune.clear(g, bag)
	t.eq([claw.def, claw.state.has(BagTune.LINING_KEY), BagTune.kind_of(bag)], [def, false, ""], "卸下：都回原样")


static func run_one_kind(t: TestCase) -> void:
	t.begin("改包 · 一只包三选一：换一种先拆掉原来那种；折角折不回去就说是哪件，什么都不动")
	var db := _db()
	var got := Fold._board(db, &"bag_leather")
	var g: GridInventory = got[0]
	var bag: ItemInstance = got[1]
	BagFold.apply(g, bag, [[Vector2i.ZERO, Vector2i(1, -1)]], 3)
	t.eq(BagTune.kind_of(bag), BagTune.FOLD, "折着")
	var it := _cargo(3, "a")
	g.place(it, BagFold.board_cell(bag, Vector2i(1, -1)), 0)
	var sig := JSON.stringify(g.to_dict())
	var r := BagTune.set_ballast(g, bag, 1, false)
	t.eq([r["ok"], r["item"], JSON.stringify(g.to_dict()) == sig], [false, it, true], "折出去的格里有东西：先拿开")
	g.remove(it.uid)
	t.check(BagTune.set_ballast(g, bag, 1, false)["ok"], "拿开就能换")
	t.eq([BagTune.kind_of(bag), bag.state.has(BagFold.KEY), bag.def.shape.cell_count()], [BagTune.BALLAST, false, 9], "折角拆了")


static func run_spare(t: TestCase) -> void:
	t.begin("配重扣Ⅲ · 平衡着时下一次超重移动不多花，这一趟只一次；存读记得用过")
	var c := TestSupport.load_content()
	var run := RunState.start(c.chapter, 7, c.items, c.enemies)
	t.not_null(run, "开一局")
	if run == null:
		return
	run.pick_spawn(run.map.entry_ids[0])
	var here := run.travel.current_id
	var to := -1
	for e in MapNavigator.available_moves(run.map, here):
		to = int(e)
		break
	var intent := MapNavigator.resolve_step(run.map, here, to)
	run.board = Fold._board(c.items, &"bag_leather")[0]
	run.travel.step_mult = func(_i: MoveIntent) -> int: return 2
	run.travel.step_spare = run._step_spare
	run.travel.spare_spent = run._spend_spare
	var full := run.travel.cost_of(intent)
	run.board.place(_cargo(8, "a"), Vector2i(2, 2), 0)
	run.board.place(_cargo(7, "b"), Vector2i(4, 2), 0)
	BagTune.set_ballast(run.board, run.board.bags()[0], 3, true)
	t.eq(run.travel.cost_of(intent) * 2, full, "预览就按不加倍算")
	t.check(not run.ballast_spent, "看预览不用掉")
	var back := ActionPreview.of(run, [to, here, to] as Array[int])
	t.eq(int(back[ActionPreview.ACTIONS]), intent.action_cost * 5, "CHK-1225-61 · 连着三步：只抵头一步，从脚下再出发也不再抵")
	t.check(run.travel.apply(intent), "走一步")
	t.eq([run.travel.last_cost * 2, run.ballast_spent], [full, true], "真走时抵掉，记下用过")
	var next := MapNavigator.resolve_step(run.map, run.travel.current_id, here)
	t.eq(run.travel.cost_of(next), next.action_cost * 2, "第二次照常加倍")
	t.check(run.to_dict().get("ballast_spent", false), "存档记得")


static func frame_window(t: TestCase, root: Window) -> void:
	t.begin("改包窗 · 研究了哪几种就有哪几页；配重页写两件和减重；衬板页点件、转箭头、确认；卸下")
	var db := _db()
	var host := Control.new()
	host.size = Vector2(1280, 800)
	root.add_child(host)
	var got := Fold._board(db, &"bag_leather")
	var g: GridInventory = got[0]
	var bag: ItemInstance = got[1]
	t.check(BagFoldBox.open(host, g, bag.uid, {"fold": 0, "ballast": 0, "lining": 0}, null) == null, "一项都没研究：开不了")
	var claw := ItemInstance.create(db.get_def(&"beast_claw"))
	g.place(claw, Vector2i(3, 3), 0)
	g.place(_cargo(8, "a"), Vector2i(2, 2), 0)
	g.place(_cargo(5, "b"), Vector2i(4, 2), 0)
	var lv := {"fold": 0, "ballast": 3, "lining": 2}
	var box := BagFoldBox.open(host, g, bag.uid, lv, null)
	t.eq(box.tab_keys.keys(), ["ballast", "lining"], "两页")
	t.eq(box.mode, "ballast", "从研究过的第一页看起")
	t.check(box.note.text.contains("减重 3") and box.note.text.contains("未达平衡"), "写着减几、为什么：" + box.note.text)
	t.check(box.confirm(), "装上配重扣")
	t.eq(HaulRelief.total(g), 3, "真减了")
	box = BagFoldBox.open(host, g, bag.uid, lv, null)
	box.turn_to("lining")
	box.press(Vector2i(2, 2))
	t.check(box.note.text.contains("没有可旋转的箭头") and box.ok_key.disabled, "点材料：说没有箭头")
	box.press(Vector2i(3, 3))
	t.eq([box.turn, box.ok_key.disabled], [1, false], "点兽爪：先顺时针")
	box.extra()
	t.eq(box.turn, 3, "再按：逆时针")
	t.eq(BagTune.kind_of(bag), "ballast", "确认之前没动")
	t.check(box.confirm(), "确认")
	t.eq([BagTune.kind_of(bag), BagTune.turn_of(claw), HaulRelief.total(g)], ["lining", 3, 0], "换成衬板，配重扣拆了")
	t.check(not ItemTooltip.haul_lines(claw, g).is_empty(), "悬浮窗写着垫了衬板")
	box = BagFoldBox.open(host, g, bag.uid, lv, null)
	t.eq([box.mode, box.lined], ["lining", claw.uid], "再开停在现在用的那页")
	box.reset()
	t.eq([BagTune.kind_of(bag), claw.def], ["", db.get_def(&"beast_claw")], "卸下")
	host.queue_free()


static func run_rack(t: TestCase) -> void:
	t.begin("改包 · 配重扣跟着包进包架、存读还在；衬板进包架就没了；没改过的存档不多写键；升级后照新级数")
	var c := TestSupport.load_content()
	var m := MetaState.new(GameFlow.load_meta_rules())
	t.check(not m.to_dict().has("bag_tunes"), "没改过：不写键")
	var a := ItemInstance.create(c.items.get_def(&"sack"))
	a.state[BagTune.KEY] = {"kind": "ballast", "lv": 1}
	var b := ItemInstance.create(c.items.get_def(&"sack"))
	b.state[BagTune.KEY] = {"kind": "lining", "lv": 1, "id": "1:2"}
	m.rack.insert(a)
	m.rack.insert(b)
	t.eq([BagTune.kind_of(a), BagTune.kind_of(b)], ["ballast", ""], "衬板没跟着")
	var kept := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items, GameFlow.load_meta_rules(), GameFlow.load_techs())
	t.eq(kept.rack.items().map(func(i: ItemInstance) -> String: return BagTune.kind_of(i)), ["ballast", ""], "存读后一样")
	kept.tech_levels["bag_ballast"] = 2
	TechService.derive(kept, GameFlow.load_techs())
	t.eq([kept.ballast_level, BagTune.level_of(kept.rack.items()[0])], [2, 2], "升到Ⅱ，装着的跟着升")
	Support.cleanup("tune01")
