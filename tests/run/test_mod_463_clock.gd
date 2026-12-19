extends RefCounted
## MOD-463：原地重新置入与存档序号续接。网格 4×1，每件 1 格；观察者按段数 changed / placed，格表核原地不移格。

const K := preload("res://core/run/mod_463/mod463_keys.gd")
const C := preload("res://core/run/mod_463/mod463_clock.gd")


static func _def() -> ItemDef:
	var d := ItemDef.new()
	d.id = &"m463_a"
	d.display_name = "m463_a"
	d.shape = ItemShape.from_ascii(["1"])
	return d


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.register(_def())
	return db


## 网格 4×1（容器号 1）里依次放 [param n] 件（每件都是从外面进来的：序号 1..n）
static func _env(n: int) -> Dictionary:
	var g := GridInventory.new(Vector2i(4, 1), 1)
	var d := _def()
	var uids: Array = []
	for i in n:
		var it := ItemInstance.create(d)
		g.place(it, Vector2i(i, 0))
		uids.append(it.uid)
	return {"g": g, "w": C.watch(g), "uids": uids}


## 原地置新一次：模型 vs 实际
static func _reseat(t: TestCase, label: String, e: Dictionary, uid: int) -> Dictionary:
	var w: Mod463Clock = e["w"]
	var g: GridInventory = e["g"]
	var m := C.reseat_model(C.shot(g), uid)
	var r := w.step(func() -> bool: return g.reseat(uid))
	var item := int(r["after"]["by_uid"].get(uid, -1))
	t.eq([r["ok"], r["after"]["seq"], item, r["changed"], r["placed"], r["moved"]], [m["ok"], m["seq"], m["item"], m["changed"], m["placed"], false],
		label + "：结果、全局序号、这件的序号、发信与模型一致，格表不动")
	return r


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-463 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "1"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var e := _env(1)
	var g: GridInventory = e["g"]
	var m := C.restore_model(g.to_dict())
	t.eq(C.detail(m, C.shot(g), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(C.detail(m, C.shot(g))["same"], true, "缺键：照常出明细")


static func run_reseat(t: TestCase) -> void:
	t.begin("MOD-463 · 未找到、连续置新、两件轮换")
	var e := _env(2)
	var a: int = e["uids"][0]
	var b: int = e["uids"][1]
	var miss := _reseat(t, "未找到", e, 999999)
	t.eq([miss["ok"], miss["changed"], miss["after"]["seq"]], [false, 0, 2], "找不到：返回假，不发信，全局仍是 2")
	_reseat(t, "第一件置新", e, a)
	var again := _reseat(t, "同一件再置新", e, a)
	t.eq(again["after"]["by_uid"], {a: 4, b: 2}, "连续两次：这件 3 → 4，另一件不变")
	_reseat(t, "轮到第二件", e, b)
	var back := _reseat(t, "再轮回第一件", e, a)
	t.eq([back["after"]["seq"], back["after"]["by_uid"]], [6, {a: 6, b: 5}], "两件轮换：每次 +1，最新的那件序号最大")


static func run_place(t: TestCase) -> void:
	t.begin("MOD-463 · 实际放入、同容器挪位、移除最新件")
	var e := _env(2)
	var w: Mod463Clock = e["w"]
	var g: GridInventory = e["g"]
	var b: int = e["uids"][1]
	var newcomer := ItemInstance.create(_def())
	var arrive := w.step(func() -> bool: return g.place(newcomer, Vector2i(2, 0)))
	t.eq([arrive["changed"], arrive["placed"], arrive["after"]["seq"], newcomer.placed_seq], [1, 1, 3, 3], "从外面放入：changed、placed 各一次，序号 3")
	var moved := w.step(func() -> bool:
		var it := g.remove(b)
		it.container_id = g.id
		return g.place(it, Vector2i(3, 0)))
	t.eq([moved["changed"], moved["placed"], moved["after"]["seq"], moved["after"]["by_uid"][b], moved["moved"]], [2, 0, 3, 2, true],
		"同容器挪位（拿起后把归属设回本容器再放）：格动了，不盖序号、不发 placed")
	var drop := w.step(func() -> bool: return g.remove(newcomer.uid) != null)
	t.eq([drop["after"]["seq"], drop["placed"]], [3, 0], "移除最新那件：全局序号不回拨，仍是 3")
	var next := _reseat(t, "移除后再置新", e, b)
	t.eq(next["after"]["by_uid"][b], 4, "之后置新拿到 4，不复用被移走那件的 3")


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-463 · 读回：全局序号来源与下一笔接续")
	var db := _db()
	var e := _env(3)
	var g: GridInventory = e["g"]
	g.reseat(e["uids"][0])
	var d := g.to_dict()
	var m := C.restore_model(d)
	var back := GridInventory.from_dict(d, db)
	t.eq([C.shot(back)["seq"], C.shot(back)["by_uid"], C.shot(back)["occ"]], [m["seq"], m["by_uid"], C.shot(g)["occ"]], "原样读回：全局 4、各件序号同存档、格表同原样（读回时临时放置盖的号被存档值覆盖）")
	back.reseat(e["uids"][1])
	t.eq(C.shot(back)["by_uid"][e["uids"][1]], m["next"], "读回后下一笔 = 5")
	var cases := [["缺全局", null, 4, "items"], ["全局高于各件", 10, 10, "saved"], ["全局低于各件", 2, 4, "items"]]
	for c in cases:
		var dd := d.duplicate(true)
		if c[1] == null:
			dd.erase("place_seq")
		else:
			dd["place_seq"] = c[1]
		var mm := C.restore_model(dd)
		var bb := GridInventory.from_dict(dd, db)
		t.eq([bb.place_seq, mm["seq"], mm["source"]], [c[2], c[2], c[3]], "%s：全局取 %d（来源 %s）" % [c[0], c[2], c[3]])
		bb.reseat(e["uids"][2])
		t.eq(C.shot(bb)["by_uid"][e["uids"][2]], c[2] + 1, "%s：下一笔 %d" % [c[0], c[2] + 1])
	var shuffled := d.duplicate(true)
	var items: Array = shuffled["items"]
	items.reverse()
	var sb := GridInventory.from_dict(shuffled, db)
	t.eq([C.shot(sb)["seq"], C.shot(sb)["by_uid"], C.shot(sb)["occ"]], [m["seq"], m["by_uid"], C.shot(g)["occ"]], "存档里各件倒序排列：读回的序号、全局与格表都相同")
	var text_back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(d)), db)
	t.eq(JSON.stringify(text_back.to_dict()), JSON.stringify(d), "JSON 往返：再存出来逐字节相同")
