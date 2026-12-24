## STRAP-01 穿带工艺：一条接缝、两处相接、L 形、两件；没系时哪个包都不算；只按主包算件数、重量、孤王、留白；
## 和折角、衬板、配重互斥；拿起包先提示、不丢东西；存读、科技、改包窗
extends RefCounted

const Fold := preload("res://tests/ui/test_tech_fold_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const EMPTY := GridInventory.EMPTY_UID


static func _item(cells: Array, id: String = "pole", w: int = 4) -> ItemInstance:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.new()
	d.shape.cells.assign(cells.map(func(c: Array) -> Vector2i: return Vector2i(c[0], c[1])))
	d.weight = w
	return ItemInstance.create(d)


## 两只 3×3 皮包左右贴着：[棋盘, 左包 (0,0), 右包 (3,0)]
static func _pair(left: StringName = &"bag_leather", right: StringName = &"bag_leather") -> Array:
	var got := Fold._board(Fold._db(), left, Vector2i.ZERO)
	var r := ItemInstance.create(Fold._db().get_def(right))
	(got[0] as GridInventory).place(r, Vector2i(3, 0), 0)
	return got + [r]


static func _homes(g: GridInventory, it: ItemInstance) -> Array:
	return [g.bag_of(it.uid), g.whole_in(it.uid)]


static func run_one(t: TestCase) -> void:
	t.begin("穿带Ⅰ · 长条跨一条接缝：没系时哪个包都不算；系上算主包的；L 形、方块、没跨的都说原因")
	var p := _pair()
	var g: GridInventory = p[0]
	var a: ItemInstance = p[1]
	var b: ItemInstance = p[2]
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	t.check(g.place(pole, Vector2i(1, 0), 0), "跨着放，照旧免费")
	t.eq([_homes(g, pole), g.contents_of(a.uid), g.contents_of(b.uid)], [[EMPTY, EMPTY], [] as Array[int], [] as Array[int]], "没系：哪个包都不算")
	t.check(BagStrap.apply(g, a, pole, 1)["ok"], "系给左边")
	t.eq([g.bag_of(pole.uid), g.contents_of(a.uid), g.contents_of(b.uid)], [a.uid, [pole.uid] as Array[int], [] as Array[int]], "只算左包的")
	t.eq([g.packed_in(a.uid), g.straddlers_of(a.uid), g.straddlers_of(b.uid)], [[] as Array[int], [pole.uid] as Array[int], [pole.uid] as Array[int]], "格子上它还是跨着的")
	t.eq(g.cell_uid(Vector2i(3, 0)), pole.uid, "右包被压的格照样占着")
	t.check(BagStrap.apply(g, b, pole, 1)["ok"], "改系给右边")
	t.eq([g.bag_of(pole.uid), BagStrap.is_main(a), BagStrap.is_main(b)], [b.uid, false, true], "主包换了")
	BagTune.clear(g, a)
	t.eq([g.bag_of(pole.uid), BagTune.kind_of(a), BagTune.kind_of(b), pole.state.has(BagStrap.KEY)], [EMPTY, "", "", false], "从哪只包上解都解干净")
	var ell := _item([[0, 0], [1, 0], [2, 0], [2, 1]], "ell")
	g.place(ell, Vector2i(1, 1), 0)
	t.eq(BagStrap.why_not(g, a, ell, 1), BagStrap.X_BEND, "Ⅰ 系不了 L 形")
	var inner := _item([[0, 0]], "dot")
	g.place(inner, Vector2i(0, 0), 0)
	t.eq(BagStrap.why_not(g, a, inner, 3), BagStrap.X_SPAN, "没跨着")
	g.remove(ell.uid)
	var block := _item([[0, 0], [1, 0], [0, 1], [1, 1]], "block")
	g.place(block, Vector2i(2, 1), 0)
	t.eq(BagStrap.why_not(g, a, block, 3), BagStrap.X_SHAPE, "方块不行")


static func run_bend(t: TestCase) -> void:
	t.begin("穿带Ⅱ · L 形；两处相接可以；三只包、三处相接不行；转着放也一样")
	for rot in 4:
		var p := _pair()
		var g: GridInventory = p[0]
		var ell := _item([[0, 0], [0, 1], [1, 1]], "ell")
		t.check(g.place(ell, Vector2i(2, 0), rot), "朝向 %d 放得下" % rot)
		var n := BagStrap.seams(g, ell, (p[1] as ItemInstance).uid).size()
		t.eq([BagStrap.form_of(ell), n], [2, 1], "朝向 %d：L 形，一处相接" % rot)
		t.eq([BagStrap.why_not(g, p[1], ell, 1), BagStrap.apply(g, p[1], ell, 2)["ok"], g.bag_of(ell.uid)], [BagStrap.X_BEND, true, (p[1] as ItemInstance).uid], "Ⅱ 才行")
	# 上下两只包错开一列
	var g2 := GridInventory.new(Vector2i(8, 8), 1, true)
	var db := Fold._db()
	var top := ItemInstance.create(db.get_def(&"sack"))
	var low := ItemInstance.create(db.get_def(&"sack"))
	g2.place(top, Vector2i(0, 0), 0)
	var h := top.def.shape.size_rotated(0).y
	g2.place(low, Vector2i(1, h), 0)
	var hook := _item([[0, 0], [1, 0], [1, 1]], "hook")
	t.check(g2.place(hook, Vector2i(0, h - 1), 0), "钩子放在错开的两只包上")
	t.eq(BagStrap.seams(g2, hook, top.uid).size(), 1, "错开的包，一处相接")
	t.check(BagStrap.apply(g2, low, hook, 2)["ok"] and g2.bag_of(hook.uid) == low.uid, "系给下面那只")
	# 两处相接：长条两头在凹形的包里，中间穿过嵌在凹口的一格包
	var g3 := GridInventory.new(Vector2i(8, 8), 1, true)
	var u := ItemDef.new()
	u.id = &"u_bag"
	u.is_bag = true
	u.shape = ItemShape.new()
	u.shape.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)] as Array[Vector2i]
	var cup := ItemInstance.create(u)
	g3.place(cup, Vector2i(0, 0), 0)
	var core := ItemDef.new()
	core.id = &"core_bag"
	core.is_bag = true
	core.shape = ItemShape.new()
	core.shape.cells = [Vector2i(0, 0)] as Array[Vector2i]
	var plug := ItemInstance.create(core)
	g3.place(plug, Vector2i(0, 1), 0)
	var pole := _item([[0, 0], [0, 1], [0, 2]])
	t.check(g3.place(pole, Vector2i(0, 0), 0), "长条穿过夹在中间的一格包")
	t.eq(BagStrap.seams(g3, pole, cup.uid).size(), 2, "两处相接")
	t.eq([BagStrap.why_not(g3, cup, pole, 1), BagStrap.why_not(g3, cup, pole, 2)], [BagStrap.X_TOUCH, ""], "Ⅰ 只许一处，Ⅱ 许两处")
	# 三只包
	var p3 := _pair()
	var g4: GridInventory = p3[0]
	var third := ItemInstance.create(db.get_def(&"bag_small"))
	g4.place(third, Vector2i(6, 0), 0)
	var long := _item([[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]], "long")
	t.check(g4.place(long, Vector2i(2, 0), 0), "跨三只包")
	t.eq(BagStrap.why_not(g4, p3[1], long, 3), BagStrap.X_SPAN, "三只包不行")


static func run_two(t: TestCase) -> void:
	t.begin("穿带Ⅲ · 两件，各用不同的包；没到 Ⅲ 只能一件；松开的不占名额，也凑不出第三件")
	var p := _pair()
	var g: GridInventory = p[0]
	var db := Fold._db()
	var c := ItemInstance.create(db.get_def(&"bag_leather"))
	var d := ItemInstance.create(db.get_def(&"bag_leather"))
	g.place(c, Vector2i(0, 4), 0)
	g.place(d, Vector2i(3, 4), 0)
	var one := _item([[0, 0], [1, 0]], "one")
	var two := _item([[0, 0], [1, 0]], "two")
	g.place(one, Vector2i(2, 0), 0)
	g.place(two, Vector2i(2, 4), 0)
	BagStrap.apply(g, p[1], one, 1)
	t.eq(BagStrap.apply(g, c, two, 2)["why"], BagStrap.X_BUSY, "Ⅱ 只能一件")
	t.check(BagStrap.apply(g, c, two, 3)["ok"], "Ⅲ 能系第二件")
	t.eq([g.bag_of(one.uid), g.bag_of(two.uid)], [(p[1] as ItemInstance).uid, c.uid], "各算各的")
	var extra := _item([[0, 0], [1, 0]], "extra")
	g.place(extra, Vector2i(2, 1), 0)
	t.check(BagStrap.apply(g, p[2], extra, 3)["ok"], "同一对包换一件系")
	t.eq([g.bag_of(one.uid), g.bag_of(extra.uid), g.bag_of(two.uid)], [EMPTY, (p[2] as ItemInstance).uid, c.uid], "一对包只系一件：原来那件松了")
	# 松着的不留着：拿走 two，在别处系一件，two 放回来不再生效
	BagTune.clear(g, p[1])
	g.remove(two.uid)
	t.check(BagStrap.apply(g, p[1], one, 1)["ok"], "那件不在：Ⅰ 级能系别的")
	g.place(two, Vector2i(2, 4), 0)
	t.eq([g.bag_of(two.uid), g.bag_of(one.uid)], [EMPTY, (p[1] as ItemInstance).uid], "放回来也不会变成两件")


static func run_counts(t: TestCase) -> void:
	t.begin("穿带 · 件数、重量、孤王、留白、包的加成都只按主包算一处")
	var p := _pair(&"treasure_satchel", &"lone_king_pack")
	var g: GridInventory = p[0]
	var half: ItemInstance = p[1]
	var king: ItemInstance = p[2]
	var edge := half.def.shape.size_rotated(0).x
	g.remove(king.uid)
	g.place(king, Vector2i(edge, 0), 0)
	var blade := ItemInstance.create(Fold._db().get_def(&"shortsword"))
	t.check(g.place(blade, Vector2i(edge - 1, 0), 1) or g.place(blade, Vector2i(edge - 1, 0), 0), "短剑跨着两只包")
	t.eq(BagStrap.form_of(blade), 1, "短剑是长条")
	var full := ItemWeight.of_in(blade, g)
	var fighters: Array[int] = [blade.uid]
	t.eq(BuildLayers.solo_of(g, king.uid, fighters).get("why"), "straddle", "没系：孤王不给")
	t.check(not BuildLayers.room_ok(g, blade.uid, 1), "没系：留白不算")
	t.check(BagStrap.apply(g, half, blade, 1)["ok"], "系给百宝囊")
	t.eq(ItemWeight.of_in(blade, g), roundi(full * 0.5), "重量照百宝囊减半")
	t.eq(BuildLayers.solo_of(g, king.uid, fighters).get("why"), "straddle", "孤王那边仍然不给")
	t.check(BagStrap.apply(g, king, blade, 1)["ok"], "改系给孤王行囊")
	t.eq(ItemWeight.of_in(blade, g), full, "重量不再减")
	var got := BuildLayers.solo_of(g, king.uid, fighters)
	t.eq([got.get("uid"), got.get("free")], [blade.uid, BuildLayers.free_cells(g, king.uid)], "孤王给它，空格只数孤王里的")
	t.check(BuildLayers.room_ok(g, blade.uid, int(got["free"])) and not BuildLayers.room_ok(g, blade.uid, int(got["free"]) + 1), "留白只看主包空几格")
	var other := _item([[0, 0]], "dot")
	g.place(other, Vector2i(0, 1), 0)
	t.eq(BuildLayers.solo_of(g, king.uid, fighters).get("uid"), blade.uid, "另一只包里多一件，不影响孤王")


static func run_exclusive(t: TestCase) -> void:
	t.begin("穿带 · 和折角、配重扣、衬板不能在同一只包上，两只包都算；拆不掉就什么都不动")
	var p := _pair()
	var g: GridInventory = p[0]
	var a: ItemInstance = p[1]
	var b: ItemInstance = p[2]
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	g.place(pole, Vector2i(1, 1), 0)
	BagTune.set_ballast(g, b, 2, false)
	t.check(BagStrap.apply(g, a, pole, 1)["ok"], "系上")
	t.eq([BagTune.kind_of(a), BagTune.kind_of(b)], ["strap", "strap"], "另一只包上的配重扣拆了")
	BagTune.set_ballast(g, b, 2, false)
	t.eq([BagTune.kind_of(a), BagTune.kind_of(b), g.bag_of(pole.uid)], ["", "ballast", EMPTY], "另一只包换成配重扣：穿带整个解开")
	t.check(BagFold.apply(g, b, [[Vector2i(2, 0), Vector2i(1, 3)]], 3)["ok"], "折右包的角")
	BagTune.clear(g, b)
	t.check(BagFold.apply(g, b, [[Vector2i(2, 0), Vector2i(1, 3)]], 3)["ok"], "再折一次")
	var stuck := _item([[0, 0]], "dot")
	g.place(stuck, BagFold.board_cell(b, Vector2i(1, 3)), 0)
	var was := JSON.stringify(g.to_dict())
	var r := BagStrap.apply(g, a, pole, 1)
	t.eq([r["ok"], r["item"], JSON.stringify(g.to_dict()) == was], [false, stuck, true], "折出去的格里有东西：说是哪件，什么都不动")
	t.check(BagFoldBox.why_text(r).contains("dot"), "写成一句：" + BagFoldBox.why_text(r))
	g.remove(stuck.uid)
	t.check(BagStrap.apply(g, a, pole, 1)["ok"], "拿开就行")
	t.eq([b.state.has(BagFold.KEY), b.def.shape.cell_count()], [false, 9], "右包折回原样")
	for id: StringName in [&"mirror_pack", &"rift_bag", &"shuttle_case", &"gear_case", &"display_case", &"messenger_pack", &"twin_sack_2", &"escape_pack", &"scrap_launcher", &"travelers_old_pack"]:
		t.check(not BagStrap.bag_def_ok(Fold._db().get_def(id)), "%s 不能用" % id)
	for id: StringName in [&"sack", &"fanny_pack", &"quiver", &"treasure_satchel", &"lone_king_pack", &"war_pack", &"greed_pouch"]:
		t.check(BagStrap.bag_def_ok(Fold._db().get_def(id)), "%s 能用" % id)


static func run_apart(t: TestCase) -> void:
	t.begin("穿带 · 两包分开：先提示、再按才拿起；放回原处又系上；放到别处那件掉出来不丢；存读逐字节一样")
	var p := _pair()
	var g: GridInventory = p[0]
	var a: ItemInstance = p[1]
	var b: ItemInstance = p[2]
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	var real := _item([[0, 0]], "dot")
	g.place(pole, Vector2i(1, 0), 0)
	g.place(real, Vector2i(0, 2), 0)
	BagStrap.apply(g, a, pole, 1)
	t.check(DragLayer.refused_notice(g, a.uid).contains("pole") and DragLayer.refused_notice(g, b.uid).contains("pole"), "两只包都会提示：" + DragLayer.refused_notice(g, a.uid))
	var view := InventoryView.make(g, null, true)
	var drag := DragLayer.new()
	drag.register_view(view)
	var said: Array = []
	drag.grab_refused.connect(func(u: int) -> void: said.append(u))
	drag._on_grab_requested(view, a.uid, Vector2(4, 4) + view.cell_origin_px(Vector2i(0, 1)))
	t.eq([said, drag.is_dragging(), g.has_item(a.uid)], [[a.uid], false, true], "第一下：只提示")
	drag._on_grab_requested(view, a.uid, Vector2(4, 4) + view.cell_origin_px(Vector2i(0, 1)))
	t.eq([said.size(), drag.is_dragging(), g.has_item(a.uid)], [1, true, false], "第二下：拿起来了")
	drag.cancel()
	t.eq([drag.is_dragging(), g.bag_of(pole.uid), g.item_count()], [false, a.uid, 4], "取消：原样放回，又系上了")
	drag.free()
	view.free()
	var pay := g.detach_bag(a.uid)
	t.eq([(pay["contents"] as Array), (pay["straddlers"] as Array).size()], [[real], 1], "带着走的只有整件在里面的")
	var rep := g.attach_bag_shedding(pay, Vector2i(0, 4), 0)
	t.eq([rep["ok"], rep["fallen"]], [true, [pole]], "放到别处：那件掉出来，交还")
	t.eq(BagStrap.item_of(g, a), null, "松着")
	pay = g.detach_bag(a.uid)
	g.attach_bag(pay, Vector2i.ZERO, 0)
	g.place(pole, Vector2i(1, 0), 0)
	t.eq(g.bag_of(pole.uid), a.uid, "原样摆回去又系上")
	# 存读用库里的真东西
	var p2 := _pair(&"fanny_pack", &"bag_leather")
	var g2: GridInventory = p2[0]
	var edge := (p2[1] as ItemInstance).def.shape.size_rotated(0).x
	g2.remove((p2[2] as ItemInstance).uid)
	g2.place(p2[2], Vector2i(edge, 0), 0)
	var sword := ItemInstance.create(Fold._db().get_def(&"shortsword"))
	g2.place(sword, Vector2i(edge - 1, 0), 0 if sword.def.shape.size_rotated(0).y == 1 else 1)
	t.check(BagStrap.apply(g2, p2[1], sword, 1)["ok"], "短剑系给腰包")
	var copy := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g2.to_dict())), Fold._db())
	t.eq(copy.bag_of(sword.uid), (p2[1] as ItemInstance).uid, "存读后还系着")
	t.eq(JSON.stringify(copy.to_dict()), JSON.stringify(g2.to_dict()), "存读逐字节一样")
	t.eq(BattleCompiler.bag_fx_of(g2, sword.uid), (p2[1] as ItemInstance).def, "腰包的加成给它")
	BagTune.on_rack(p2[1])
	t.eq([BagTune.kind_of(p2[1]), g2.bag_of(sword.uid)], ["", EMPTY], "主包收进包架：不带着走")
	(p2[2] as ItemInstance).state[BagTune.KEY] = {"kind": "strap", "lv": 1}
	BagTune.normalize(p2[2])
	t.eq(BagTune.kind_of(p2[2]), "", "读不懂的记号去掉")


static func run_tech(t: TestCase) -> void:
	t.begin("穿带工艺 · 要仓库扩建Ⅱ，不要求先拼接一次；三级见识 1/2/3；没系过的存档一个字不多")
	var defs := GameFlow.load_techs()
	var def: TechDef = null
	for d: TechDef in defs:
		if d.id == &"bag_strap":
			def = d
	t.not_null(def, "有这个节点")
	t.eq([def.needs, def.deed, def.tiers.map(func(x: Resource) -> int: return x.get("insight"))], [{"warehouse": 2}, &"", [1, 2, 3]], "条件和价钱")
	var m := MetaState.new(GameFlow.load_meta_rules())
	TechService.derive(m, defs)
	t.eq(m.strap_level, 0, "没研究")
	m.tech_levels["bag_strap"] = 2
	TechService.derive(m, defs)
	t.eq([m.strap_level, m.ballast_level, m.lining_level], [2, 0, 0], "只加穿带的级数")
	var p := _pair()
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	(p[0] as GridInventory).place(pole, Vector2i(1, 0), 0)
	t.check(not JSON.stringify((p[0] as GridInventory).to_dict()).contains("strap"), "没系：存档没有它")


static func frame_window(t: TestCase, root: Window) -> void:
	t.begin("改包窗 · 穿带页：只有一件能系就先点上；点方块说原因；确认、换主包、卸下；有加成的包只有这一页")
	var host := Control.new()
	host.size = Vector2(1280, 800)
	root.add_child(host)
	var p := _pair(&"fanny_pack")
	var g: GridInventory = p[0]
	var a: ItemInstance = p[1]
	var b: ItemInstance = p[2]
	g.remove(b.uid)
	var edge := a.def.shape.size_rotated(0).x
	g.place(b, Vector2i(edge, 0), 0)
	var pole := _item([[0, 0], [1, 0]])
	g.place(pole, Vector2i(edge - 1, 0), 0)
	var none := {"fold": 3, "ballast": 3, "lining": 3, "strap": 0}
	var lv := {"fold": 3, "ballast": 3, "lining": 3, "strap": 1}
	t.eq([BagFoldBox.offers(a.def, none), BagFoldBox.offers(a.def, lv), BagFoldBox.open(host, g, a.uid, none, null)], [false, true, null], "没研究穿带：有加成的包没有改包")
	t.eq([BagFoldBox.pages(a, lv), BagFoldBox.pages(b, lv)], [["strap"] as Array[String], ["fold", "ballast", "lining", "strap"] as Array[String]], "有加成的包一页，普通包四页")
	var box := BagFoldBox.open(host, g, a.uid, lv, null)
	t.eq([box.mode, box.lined, box.ok_key.disabled], ["strap", pole.uid, false], "只有一件能系：先点上")
	t.check(box.note.text.contains("pole") and box.note.text.contains(Names.of(a.def)), "写着算在哪只包里：" + box.note.text)
	t.eq(g.bag_of(pole.uid), EMPTY, "确认之前没动")
	t.check(box.confirm(), "确认")
	t.eq(g.bag_of(pole.uid), a.uid, "系上了")
	t.check("\n".join(ItemTooltip.haul_lines(a, g)).contains("pole") and "\n".join(ItemTooltip.haul_lines(pole, g)).contains(Names.of(a.def)), "包和那件的悬浮窗都写着")
	box = BagFoldBox.open(host, g, a.uid, lv, null)
	t.check(box.ok_key.disabled, "没改：确认是灰的")
	box.close()
	box = BagFoldBox.open(host, g, b.uid, lv, null)
	t.eq([box.mode, box.ok_key.disabled], ["strap", false], "从另一只包打开：能改系给它")
	box.confirm()
	t.eq(g.bag_of(pole.uid), b.uid, "换了主包")
	var block := _item([[0, 0], [1, 0], [0, 1], [1, 1]], "block")
	if g.place(block, Vector2i(edge - 1, 1), 0):
		box = BagFoldBox.open(host, g, b.uid, lv, null)
		box.press(Vector2i(edge, 1))
		t.check(box.note.text.contains("block") and box.ok_key.disabled, "点方块：" + box.note.text)
		box.close()
	box = BagFoldBox.open(host, g, b.uid, lv, null)
	box.reset()
	t.eq([g.bag_of(pole.uid), BagTune.kind_of(a), BagTune.kind_of(b)], [EMPTY, "", ""], "卸下")
	host.queue_free()


static func frame_run(t: TestCase, root: Window) -> void:
	t.begin("穿带 · 开局屏系上 → 出发 → 局里还系着 → 撤离带回来还系着")
	var p := Support.paths("strap01")
	Support.cleanup("strap01")
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	flow.meta.tech_levels["bag_strap"] = 1
	flow.derive_techs()
	flow.new_run()
	var setup = game.base()
	for i in flow.characters.size():
		if flow.characters[i].id == &"brutus":
			setup.choose_character(i)
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.show_page(1)
	var board: GridInventory = setup.board
	var put := lay(board, flow)
	t.eq(put.size(), 3, "摆好两只包和一把短剑")
	if put.size() == 3:
		var bag: ItemInstance = put[0]
		var sword: ItemInstance = put[2]
		t.check(setup.item_actions(bag.uid, setup._board_view).any(func(a: ItemActions.Action) -> bool: return a.id == &"fold" and a.enabled), "腰包有「改包」")
		var box: BagFoldBox = setup.open_fold(bag.uid)
		t.check(box != null and box.confirm(), "系上")
		t.eq(board.bag_of(sword.uid), bag.uid, "算腰包的")
		flow.meta.briefing_seen.append(&"briefing_legion")
		t.check(Support.depart(setup), "出发")
		if flow.run != null:
			t.eq(_strapped(flow.run.board), [&"shortsword"], "局里还系着")
			flow.run.force_extract()
			flow.meta.absorb(RunResult.settle(flow.run))
			t.eq(_strapped(flow.meta.board), [&"shortsword"], "带回来还系着")
	game.queue_free()
	Support.cleanup("strap01")


## 清出棋盘，摆腰包、皮包和跨着的短剑（截图工具也用）
static func lay(board: GridInventory, flow: GameFlow) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for raw in board.items():
		if not board.acts_as_bag((raw as ItemInstance).def):
			board.remove((raw as ItemInstance).uid)
	for raw in board.bags():
		board.remove((raw as ItemInstance).uid)
	var fanny := ItemInstance.create(flow.items.get_def(&"fanny_pack"))
	var edge := fanny.def.shape.size_rotated(0).x
	var sword := ItemInstance.create(flow.items.get_def(&"shortsword"))
	var rot := 0 if sword.def.shape.size_rotated(0).y == 1 else 1
	for row: Array in [[fanny, Vector2i(0, 0), 0], [ItemInstance.create(flow.items.get_def(&"bag_leather")), Vector2i(edge, 0), 0], [sword, Vector2i(edge - 1, 0), rot]]:
		if board.place(row[0], row[1], row[2]):
			out.append(row[0])
	return out


static func _strapped(board: GridInventory) -> Array:
	return board.items().filter(func(i: ItemInstance) -> bool: return i.state.has(BagStrap.KEY) and board.bag_of(i.uid) != EMPTY).map(func(i: ItemInstance) -> StringName: return i.def.id)
