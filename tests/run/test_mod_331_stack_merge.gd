## MOD-331：可堆叠物合并前后的实例与总量（真物品库里的 earth_crystal，独立的棋盘容器；包倍率用真包 hunting_bag / treasure_satchel）。
extends RefCounted

const Q := preload("res://core/run/mod_331/mod331_stack_merge.gd")

static var _db: ItemDatabase = null


static func db() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func crystal(n: int, state := {}) -> ItemInstance:
	var inst := ItemInstance.create(db().get_def(&"earth_crystal"))
	inst.set_stack(n)
	for k in state:
		inst.state[k] = state[k]
	return inst


static func board(w := 4, h := 3) -> GridInventory:
	return GridInventory.new(Vector2i(w, h), 0, false)


static func put(c: GridInventory, inst: ItemInstance) -> ItemInstance:
	return inst if c.try_add(inst) else null


static func run_basic(t: TestCase) -> void:
	t.begin("MOD-331 · 多件并多件：同容器 / 跨容器 —— 保留目标 UID、拿走来源，件数相加，总价值、总重量不变，两边各通知；存读一样；重复提交不再加")
	t.check(db().get_def(&"earth_crystal") != null and db().get_def(&"earth_crystal").stackable, "真库里的 earth_crystal 可堆叠")
	for cross in [false, true]:
		var ha := board()
		var hb := board() if cross else ha
		var a := put(ha, crystal(3))
		var b := put(hb, crystal(2))
		var m := Q.new()
		var l := m.look(a, ha, b, hb, db())
		var tag := "跨容器" if cross else "同容器"
		t.check(bool(l["ok"]) and int(l["count_after"]) == 5 and int(l["keep_uid"]) == b.uid and int(l["gone_uid"]) == a.uid, "%s：能叠，叠后 5 个，留 %d、拿走 %d" % [tag, b.uid, a.uid])
		t.eq(l["after"], l["before"], "%s：预演前后总价值、总重量一样 %s" % [tag, l["before"]])
		t.check(ha.has_item(a.uid) and b.stack_count() == 2, "%s：预演不动原物" % tag)
		var r := m.submit(a, ha, b, hb, db(), l["ticket"], "r")
		t.check(bool(r["ok"]) and b.stack_count() == 5 and not ha.has_item(a.uid) and hb.has_item(b.uid), "%s：真叠了" % tag)
		t.eq(r["after"], l["after"], "%s：实际总量 = 预演" % tag)
		t.eq([int(r["notes_a"]), int(r["notes_b"])], [1, 1] if cross else [2, 2], "%s：通知次数（来源拿走一次、目标改数一次）" % tag)
		var back := GridInventory.from_dict(hb.to_dict(), db())
		var bb := back.get_item(b.uid)
		t.check(bb != null and bb.stack_count() == 5 and ItemValue.of_instance(bb) == ItemValue.of_instance(b), "%s：存读回来还是 UID %d、5 个、同价值" % [tag, b.uid])
		var again := m.submit(a, ha, b, hb, db(), l["ticket"], "r")
		t.check(bool(again["replayed"]) and b.stack_count() == 5, "%s：同一请求号再交照回执，不再加" % tag)
		var raw := m.submit(a, ha, b, hb, db(), l["ticket"], "")
		t.check(raw["code"] == Q.SOURCE_MISSING and b.stack_count() == 5, "%s：不带请求号再交：来源已经没了，拒" % tag)
		t.check(not ItemStack.merge(a, ha, b, hb) and b.stack_count() == 5, "%s：原函数直接再叠也拒（来源不在容器里）" % tag)


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-331 · 拒绝：同实例、同 ID 不同状态（价值 / 提炼加重 / 宝石化倍率）、不可堆叠、来源已移除、凭据过期；都和原函数一致、什么都不动")
	var h := board()
	var a := put(h, crystal(2))
	var b := put(h, crystal(2))
	var m := Q.new()
	t.eq(m.look(a, h, a, h, db())["code"], Q.SAME_INSTANCE, "同实例")
	t.check(not ItemStack.can_merge(a, a), "原函数同样不叠")
	for st in [{"value": 9}, {ItemInstance.WEIGHT_ADD_KEY: 1}, {ItemWeight.WEIGHT_MULT_KEY: 2.0}]:
		var c := put(h, crystal(1, st))
		t.eq(m.look(c, h, b, h, db())["code"], Q.DIFF_STATE, "同 ID 不同状态 %s" % [st])
		t.check(not ItemStack.can_merge(c, b), "原函数同样不叠 %s" % [st])
		h.remove(c.uid)
	var knife := put(h, ItemInstance.create(db().get_def(&"knife")))
	t.eq(m.look(knife, h, b, h, db())["code"], Q.NOT_STACKABLE, "不可堆叠")
	var gone := crystal(1)
	t.eq(m.look(gone, h, b, h, db())["code"], Q.SOURCE_MISSING, "来源不在容器里")
	var l := m.look(a, h, b, h, db())
	var stale: Dictionary = (l["ticket"] as Dictionary).duplicate()
	stale["na"] = 99
	var before := JSON.stringify(h.to_dict())
	t.eq(m.submit(a, h, b, h, db(), stale, "")["code"], Q.STALE, "凭据过期")
	t.eq(JSON.stringify(h.to_dict()), before, "拒后容器不动")
	t.eq(Q.merge_why(null, b), Q.NULL_ITEM, "空")


static func run_target_home(t: TestCase) -> void:
	t.begin("MOD-331 · 目标容器：没传时原函数照叠但不通知目标所在的容器；传错（目标不在里面）原函数照叠、通知了错的容器；本卡标出 / 拒")
	var ha := board()
	var hb := board()
	var a := put(ha, crystal(1))
	var b := put(hb, crystal(1))
	var m := Q.new()
	var l := m.look(a, ha, b, null, db())
	t.check(bool(l["ok"]) and bool(l["no_target_home"]), "没传目标容器：能叠，标出 no_target_home")
	var nb := [0]
	hb.changed.connect(func(): nb[0] += 1)
	var r := m.submit(a, ha, b, null, db(), l["ticket"], "")
	t.check(bool(r["ok"]) and b.stack_count() == 2 and nb[0] == 0, "叠了，目标所在的容器一次通知都没收到")
	var hc := board()
	var c := put(hc, crystal(1))
	var d := put(hb, crystal(1))
	var wrong := board()
	t.eq(m.look(c, hc, d, wrong, db())["code"], Q.TARGET_MISSING, "传错目标容器：本卡拒")
	var nw := [0]
	wrong.changed.connect(func(): nw[0] += 1)
	t.check(ItemStack.merge(c, hc, d, wrong) and d.stack_count() == 2 and nw[0] == 1, "原函数照叠，通知的是错的那个容器")


static func run_bag_round(t: TestCase) -> void:
	t.begin("MOD-331 · 包的重量倍率按件四舍五入：两件各自取整再加，和叠成一摞后取整不一样，总重量会变；总价值不变")
	for bag_id in [&"hunting_bag", &"treasure_satchel"]:
		var bd := db().get_def(bag_id)
		if bd == null or bd.bag_weight_mult == 1.0:
			continue
		var h := GridInventory.new(Vector2i(6, 6), 0, true)
		var bag := ItemInstance.create(bd)
		if not h.place(bag, Vector2i.ZERO, 0):
			continue
		var a := crystal(1)
		var b := crystal(1)
		if not h.try_add(a) or not h.try_add(b) or ItemWeight.bag_def_of(a, h) == null or ItemWeight.bag_def_of(b, h) == null:
			continue
		var m := Q.new()
		var l := m.look(a, h, b, h, db())
		t.check(bool(l["ok"]), "%s 里的两件能叠" % bag_id)
		var w0 := int(l["before"]["weight"])
		var w1 := int(l["after"]["weight"])
		t.eq(int(l["after"]["value"]), int(l["before"]["value"]), "%s：总价值不变" % bag_id)
		var r := m.submit(a, h, b, h, db(), l["ticket"], "")
		t.eq(int(r["after"]["weight"]), w1, "%s：实际总重量 = 预演 %d（叠前 %d）" % [bag_id, w1, w0])
		t.check(w0 != w1, "%s：倍率 %s 下叠前 %d、叠后 %d，总重量变了（原行为）" % [bag_id, bd.bag_weight_mult, w0, w1])
		return
	t.skip("真包里放不进大地结晶，看不到包倍率的取整")
