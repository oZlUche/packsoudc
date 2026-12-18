extends RefCounted
## MOD-227：实物顶替摆放与被顶出物品归还。普通网格上：多格跨两件、旋转、扎根 / 钉住、缺格、同号、交回途中拒收、凭据过期；
## 对照原版在副本上的布局；核唯一归属、位置、摆放顺序与批量通知；成功列出交回的每件。

const K := preload("res://core/run/mod_227/mod227_keys.gd")
const M := preload("res://core/run/mod_227/mod227_displace.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


## 普通实物（不是包），占 n 格；[param oblong] = 要长条（转了会变形）
static func _def(db: ItemDatabase, n: int, oblong: bool = false) -> ItemDef:
	var ids: Array = db.ids_where(func(d: ItemDef) -> bool:
		if d.cells_rotated(0).size() != n or d.has_tag(&"bag"):
			return false
		var sz := d.shape.size_rotated(0)
		return (sz.x != sz.y) == oblong)
	ids.sort()
	return db.get_def(ids[0]) if not ids.is_empty() else null


static func _make(def: ItemDef) -> ItemInstance:
	return ItemInstance.create(def)


static func _owners(uids: Array, conts: Array) -> Array:
	var out: Array = []
	for u in uids:
		var n := 0
		for c in conts:
			if (c as ItemContainer).has_item(int(u)):
				n += 1
		out.append(n)
	return out


static func _orig(g: GridInventory, inst: ItemInstance, at: Vector2i, rot: int, db: ItemDatabase) -> Array:
	var c := M._copy(g, db)
	var ghost := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), db)
	ghost.uid = inst.uid
	ghost.container_id = 0
	var got: Variant = c.place_displacing(ghost, at, rot)
	var ids: Array = [] if got == null else (got as Array).map(func(v: ItemInstance) -> int: return v.uid)
	return [got != null, ids, M.layout(c)]


static func run_two_victims(t: TestCase) -> void:
	t.begin("MOD-227 · 多格跨两件：一次提交，交回两件；归属唯一、位置、顺序、批量通知")
	var db := _db()
	var one := _def(db, 1)
	var four := _def(db, 4)
	t.check(one != null and four != null, "有一格与四格的普通实物")
	if one == null or four == null:
		return
	var g := GridInventory.new(Vector2i(5, 5), 9201)
	var a := _make(one)
	var b := _make(one)
	g.place(a, Vector2i(0, 0))
	g.place(b, Vector2i(1, 1))
	var keep := _make(one)
	g.place(keep, Vector2i(4, 4))
	var big := _make(four)
	var at := Vector2i(0, 0)
	var cells := big.def.cells_rotated(0)
	t.check(cells.has(Vector2i(0, 0)) and cells.has(Vector2i(1, 1)), "四格那件盖得住 (0,0) 与 (1,1)")
	var o := _orig(g, big, at, 0, db)
	var p := M.plan(g, big, at, 0, db)
	t.eq([p["ok"], (p["victims"] as Array).map(func(v: Dictionary) -> int: return int(v["uid"]))], [o[0], o[1]], "预演与原版一致：顶出两件")
	var stash := ItemStash.new(9202)
	var r := M.commit(g, big, p, stash)
	t.check(bool(r["ok"]), "提交（%s）" % r["why"])
	t.eq((r["returned"] as Array).map(func(v: Dictionary) -> int: return int(v["uid"])), [a.uid, b.uid], "交回两件，按号排")
	t.eq(r["returned"][0]["from"], [0, 0], "列出原位")
	t.eq(M.layout(g).map(func(x: Array) -> Array: return x.slice(0, 4)), (o[2] as Array).map(func(x: Array) -> Array: return x.slice(0, 4)), "棋盘布局同原版")
	t.eq(_owners([a.uid, b.uid, big.uid, keep.uid], [g, stash]), [1, 1, 1, 1], "每件只在一个容器")
	t.eq([a.container_id, big.container_id], [stash.id, g.id], "归属号对")
	t.check(int(r["notices"]["grid"]) <= 1 and int(r["notices"]["to"]) <= 1, "批量通知：棋盘 %d、接收方 %d" % [r["notices"]["grid"], r["notices"]["to"]])
	t.eq(String(M.commit(g, big, p, stash)["why"]), "changed", "同一凭据再交：changed")


static func run_rotate_and_refusals(t: TestCase) -> void:
	t.begin("MOD-227 · 旋转、扎根、钉住、缺格、同号：拒时不移除")
	var db := _db()
	var one := _def(db, 1)
	var two := _def(db, 2, true)
	if one == null or two == null:
		t.check(false, "缺长条")
		return
	var g := GridInventory.new(Vector2i(4, 4), 9211)
	var a := _make(one)
	var b := _make(one)
	g.place(a, Vector2i(2, 0))
	g.place(b, Vector2i(2, 1))
	var stick := _make(two)
	var rot := 0 if two.shape.size_rotated(0).y == 2 else 1
	var p := M.plan(g, stick, Vector2i(2, 0), rot, db)
	t.eq([p["ok"], (p["victims"] as Array).size()], [true, 2], "竖放（转 %d）：顶出上下两件" % rot)
	var r := M.commit(g, stick, p, ItemStash.new(9212))
	t.check(bool(r["ok"]) and g.get_item(stick.uid).rotation == rot, "朝向照绑定的那个")
	var g2 := GridInventory.new(Vector2i(4, 4), 9213)
	var c := _make(one)
	g2.place(c, Vector2i(0, 0))
	c.set_pinned(true)
	var before := M.layout(g2)
	var n1 := _make(one)
	t.eq(M.plan(g2, n1, Vector2i(0, 0), 0, db)["why"], "locked", "钉死的随身之物：locked")
	c.set_pinned(true, true)
	t.eq(M.plan(g2, n1, Vector2i(0, 0), 0, db)["why"], "pinned", "可挪的随身之物：pinned")
	t.eq(_orig(g2, n1, Vector2i(0, 0), 0, db)[1], [c.uid], "（对照）原版会把可挪的随身之物顶出棋盘")
	t.eq(M.layout(g2), before, "拒了不移除")
	t.eq(M.plan(g2, _make(_def(db, 4)), Vector2i(3, 3), 0, db)["why"], "terrain", "缺格（越界）：terrain")
	var twin := _make(one)
	twin.uid = c.uid
	t.eq(M.plan(g2, twin, Vector2i(1, 1), 0, db)["why"], "same_uid", "同号换件：same_uid")
	t.eq(M.plan(g2, c, Vector2i(1, 1), 0, db)["why"], "same_uid", "棋盘上的那件自己：same_uid")
	t.eq(M.layout(g2), before, "都没动")


static func run_midway_refusal(t: TestCase) -> void:
	t.begin("MOD-227 · 交回途中拒收：整笔复原，位置与摆放顺序不变")
	var db := _db()
	var one := _def(db, 1)
	var four := _def(db, 4)
	var g := GridInventory.new(Vector2i(5, 5), 9221)
	var a := _make(one)
	var b := _make(one)
	g.place(a, Vector2i(0, 0))
	g.place(b, Vector2i(1, 1))
	var big := _make(four)
	var before := M.layout(g)
	var seq0 := g.place_seq
	var p := M.plan(g, big, Vector2i(0, 0), 0, db)
	var small := ItemStash.new(9222, 1)
	var r := M.commit(g, big, p, small)
	t.eq([r["ok"], r["why"]], [false, "return_failed"], "接收方只收一件：return_failed")
	t.eq([M.layout(g), g.place_seq], [before, seq0], "棋盘原样（含摆放顺序）")
	t.eq([big.container_id, small.item_count(), _owners([a.uid, b.uid], [g, small])], [0, 0, [1, 1]], "这件还在手上，接收方空，两件各在原处")
	var p2 := M.plan(g, big, Vector2i(0, 0), 0, db)
	g.remove(b.uid)
	t.eq(String(M.commit(g, big, p2, ItemStash.new(9223))["why"]), "changed", "预演后棋盘变了：changed，不动")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-227 · 明细开关：关 / 坏值只去明细，结果一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "on"}]:
		var db := _db()
		var g := GridInventory.new(Vector2i(5, 5), 9231)
		g.place(_make(_def(db, 1)), Vector2i(0, 0))
		var p := M.plan(g, _make(_def(db, 4)), Vector2i(0, 0), 0, db, cfg)
		res.append([(p["detail"] as Array).size(), p["ok"], p["assist_why"]])
	t.eq(res[0][0], 1, "开：一行明细")
	t.eq([res[1][0], res[2][0], res[2][2]], [0, 0, "bad_value"], "关 / 坏值：没明细")
	t.eq([res[1][1], res[2][1]], [res[0][1], res[0][1]], "结果一样")
