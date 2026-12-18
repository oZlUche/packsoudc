extends RefCounted
## MOD-132：篝火烤肉预览与确认（真实单件、整包混放、同名替换、缺产物、原位放不回、离开篝火、关闭再重开、存读档重放）。

const M := preload("res://tests/run/test_mod_07_run.gd")


static func _fire(s: RunState) -> int:
	for id in s.map.node_ids():
		if NodeEvents.effective_type(s.map.get_node(id)) == &"rest":
			return id
	return -1


static func _not_fire(s: RunState) -> int:
	for id in s.map.node_ids():
		if NodeEvents.effective_type(s.map.get_node(id)) != &"rest":
			return id
	return -1


static func _raws(c: TestSupport.Content) -> Array:
	var out: Array = []
	var ids: Array = c.items.ids(true)
	ids.sort()
	for id in ids:
		var d := c.items.get_def(id)
		if d != null and Roast.is_raw_meat(d) and d.cell_count() == 1:
			out.append(d)
	return out


## 开局并站到篝火上；[param flags] 为开关
static func _at_fire(c: TestSupport.Content, flags: Dictionary) -> RunState:
	var s := M._start(c, flags)
	if s == null:
		return null
	var f := _fire(s)
	if f < 0:
		s.dispose()
		return null
	s.travel.current_id = f
	return s


static func _put(s: RunState, def: ItemDef) -> ItemInstance:
	var inst := ItemInstance.create(def)
	return inst if s.board.try_add(inst, true) else null


static func _filler(c: TestSupport.Content) -> ItemDef:
	return M._def_where(c, func(d): return d.cell_count() == 1 and not Roast.is_raw_meat(d) and not FoodModule.is_edible(d) and not d.is_bag)


static func run_single(t: TestCase) -> void:
	t.begin("MOD-132 · 单件：预览不分配 UID，确认烤一次、原位落下，同号重放不再烤")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	t.not_null(s, "开局并站到篝火")
	if s == null:
		return
	var raws := _raws(c)
	t.check(not raws.is_empty(), "有一格生肉")
	if raws.is_empty():
		s.dispose()
		return
	var meat := _put(s, raws[0])
	t.not_null(meat, "生肉上棋盘")
	var r := Mod132Run.attach(s)
	var uid_before := ItemInstance._next_uid
	var lk := r.look([meat.uid])
	t.eq(ItemInstance._next_uid, uid_before, "预览不分配真实 UID")
	t.eq(String(lk["why"]), "", "可烤")
	t.eq(int(lk["fire"]), s.travel.current_id, "预览列出当前篝火")
	t.eq((lk["rows"] as Array).size(), 1, "一件")
	var row: Dictionary = (lk["rows"] as Array)[0]
	t.eq(int(row["uid"]), meat.uid, "原物 UID")
	t.eq(String(row["product"]), String(Roast.roast_id(meat.def)), "产物按稀有度")
	t.eq(String(row["land"]), Mod132Roast.LAND_ORIGIN, "预计原位")
	t.check(not row.has("product_uid"), "预览没有产物 UID")
	var n0 := s.board.item_count()
	var res := r.roast("a1", lk["ticket"])
	t.check(bool(res["ok"]), "确认成功：%s" % str(res))
	var done: Array = res.get("done", [])
	t.eq(done.size(), 1, "回执一件")
	if done.size() == 1:
		var d0: Dictionary = done[0]
		t.eq(String(d0["land"]), Mod132Roast.LAND_ORIGIN, "原位落下")
		var prod := s.board.get_item(int(d0["product_uid"]))
		t.not_null(prod, "产物在棋盘上")
		if prod != null:
			t.eq(prod.origin, meat.origin, "就在生肉原位")
			t.eq(String(prod.def.id), String(Roast.roast_id(meat.def)), "产物定义")
	t.is_null(s.board.get_item(meat.uid), "生肉没了")
	t.eq(s.board.item_count(), n0, "一换一")
	var uid_mid := ItemInstance._next_uid
	var again := r.roast("a1", lk["ticket"])
	t.check(bool(again.get("replay", false)) and bool(again["ok"]), "同号回放")
	t.eq(ItemInstance._next_uid, uid_mid, "回放不再烤（不新建实例）")
	t.eq(s.board.item_count(), n0, "回放棋盘不变")
	var other := r.roast("a2", lk["ticket"])
	t.eq(String(other["why"]), Mod132Roast.WHY_STALE, "新号拿旧凭据 = stale（生肉已经没了）")
	s.dispose()


static func run_all_mixed(t: TestCase) -> void:
	t.begin("MOD-132 · 整包混放：按原顺序全烤，非生肉不动，每件唯一去向")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	t.not_null(s, "开局")
	if s == null:
		return
	var raws := _raws(c)
	var fill := _filler(c)
	t.not_null(fill, "有一格杂物")
	var meats: Array = []
	for i in 3:
		var m := _put(s, raws[i % raws.size()])
		if m != null:
			meats.append(m)
	var junk := _put(s, fill) if fill != null else null
	t.eq(meats.size(), 3, "三件生肉上棋盘")
	t.not_null(junk, "一件杂物上棋盘")
	var r := Mod132Run.attach(s)
	var lk := r.look()
	t.eq(String(lk["mode"]), Mod132Roast.MODE_ALL, "全部烤")
	t.eq(int(lk["roast"]), 3, "预计烤三件")
	var res := r.roast("all1", lk["ticket"])
	t.check(bool(res["ok"]), "确认成功：%s" % str(res))
	var done: Array = res.get("done", [])
	t.eq(done.size(), 3, "回执三件")
	var seen := {}
	for d in done:
		var dd: Dictionary = d
		t.check(not seen.has(int(dd["product_uid"])), "产物 UID 不重复")
		seen[int(dd["product_uid"])] = true
		t.not_null(s.board.get_item(int(dd["product_uid"])), "产物 %d 在棋盘" % int(dd["product_uid"]))
		t.is_null(s.board.get_item(int(dd["uid"])), "原物 %d 没了" % int(dd["uid"]))
	if junk != null:
		t.not_null(s.board.get_item(junk.uid), "杂物不动")
	var lk2 := r.look()
	t.eq(String(lk2["why"]), Mod132Roast.WHY_NOTHING, "再看没东西可烤")
	s.dispose()


static func run_same_name_swap(t: TestCase) -> void:
	t.begin("MOD-132 · 同名替换：预览后换成同定义另一件 = stale，交回新预览，换上的那件不动")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	if s == null:
		t.check(false, "开局")
		return
	var raws := _raws(c)
	var a := _put(s, raws[0])
	var r := Mod132Run.attach(s)
	var lk := r.look([a.uid])
	var at := a.origin
	s.board.remove(a.uid)
	var b := ItemInstance.create(raws[0])
	t.check(s.board.place(b, at), "同名另一件放回原位")
	var res := r.roast("s1", lk["ticket"])
	t.eq(String(res["why"]), Mod132Roast.WHY_STALE, "stale")
	t.check(res.has("look"), "交回新预览")
	t.not_null(s.board.get_item(b.uid), "换上的那件没被烤")
	t.check(not r.book.has("s1"), "stale 不记账")
	# 整盘模式也一样：预览后多放一件
	var lk_all := r.look()
	_put(s, raws[0])
	t.eq(String(r.roast("s2", lk_all["ticket"])["why"]), Mod132Roast.WHY_STALE, "全部烤：预览后多一件 = stale")
	var lk3 := r.look([b.uid])
	t.check(bool(r.roast("s3", lk3["ticket"])["ok"]), "新预览可确认")
	s.dispose()


static func run_missing_product(t: TestCase) -> void:
	t.begin("MOD-132 · 缺产物定义：列为跳过、生肉留着，其余照烤")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	if s == null:
		t.check(false, "开局")
		return
	var raws := _raws(c)
	# 内容里一格生肉只有一个稀有度：第二件用同 id 的定义副本改稀有度（产物只看稀有度）
	var other: ItemDef = (raws[0] as ItemDef).duplicate()
	other.rarity = (other.rarity + 1) % Roast.TIERS.size()
	var two: Array = [raws[0], other]
	t.check(Roast.is_raw_meat(other) and Roast.roast_id(other) != Roast.roast_id(raws[0]), "两件生肉产物不同")
	var a := _put(s, two[0])
	var b := _put(s, two[1])
	var gone_id := Roast.roast_id(two[0])
	var keep: ItemDef = s.items._defs[gone_id]
	s.items._defs.erase(gone_id)
	var r := Mod132Run.attach(s)
	var one := r.look([a.uid])
	t.eq(String(one["why"]), Mod132Roast.WHY_NOTHING, "单件：没东西可烤")
	t.eq(String(((one["skipped"] as Array)[0] as Dictionary)["why"]), Mod132Roast.WHY_NO_PRODUCT, "跳过原因 = 缺产物")
	var res1 := r.roast("m1", one["ticket"])
	t.check(not bool(res1["ok"]), "单件拒绝")
	t.not_null(s.board.get_item(a.uid), "生肉留着（不吞料）")
	var lk := r.look()
	t.eq(int(lk["roast"]), 1, "全部烤：一件可烤")
	t.eq((lk["skipped"] as Array).size(), 1, "一件跳过")
	var res := r.roast("m2", lk["ticket"])
	t.check(bool(res["ok"]), "确认成功：%s" % str(res))
	t.not_null(s.board.get_item(a.uid), "缺产物那件还在")
	t.is_null(s.board.get_item(b.uid), "另一件烤了")
	s.items._defs[gone_id] = keep
	s.dispose()


static func run_no_room(t: TestCase) -> void:
	t.begin("MOD-132 · 原位放不回：另放 / 落地照原顺序；地面收不下整单拒绝")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	if s == null:
		t.check(false, "开局")
		return
	var raws := _raws(c)
	var fill := _filler(c)
	var pid := Roast.roast_id(raws[0])
	var keep: ItemDef = s.items._defs[pid]
	# 产物换成一条横 5 格的长条：原位一格放不下
	var big: ItemDef = keep.duplicate()
	var sh := ItemShape.new()
	sh.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)] as Array[Vector2i]
	big.shape = sh
	s.items._defs[pid] = big
	var a := _put(s, raws[0])
	var r := Mod132Run.attach(s)
	var lk := r.look([a.uid])
	var land := String(((lk["rows"] as Array)[0] as Dictionary)["land"])
	t.check(land != Mod132Roast.LAND_ORIGIN, "预计不在原位（%s）" % land)
	var res := r.roast("n1", lk["ticket"])
	t.check(bool(res["ok"]), "另放/落地如预计：%s" % str(res))
	# 塞满棋盘 → 落地
	while fill != null and _put(s, fill) != null:
		pass
	var a2 := _put(s, raws[0])
	if a2 == null:
		# 棋盘满了：腾一格放生肉
		for it in s.board.items():
			if (it as ItemInstance).def == fill:
				var at := (it as ItemInstance).origin
				s.board.remove((it as ItemInstance).uid)
				a2 = ItemInstance.create(raws[0])
				s.board.place(a2, at)
				break
	t.not_null(a2, "满盘里一件生肉")
	var g0 := s.storage.item_count()
	var lk2 := r.look([a2.uid])
	t.eq(String(((lk2["rows"] as Array)[0] as Dictionary)["land"]), Mod132Roast.LAND_GROUND, "预计落地")
	# 地面收不下
	s.storage.capacity = g0
	var lk3 := r.look([a2.uid])
	t.eq(String(lk3["why"]), Mod132Roast.WHY_GROUND_FULL, "地面满 = 拒绝")
	t.eq(String(r.roast("n2", lk3["ticket"])["why"]), Mod132Roast.WHY_GROUND_FULL, "确认也拒绝")
	t.not_null(s.board.get_item(a2.uid), "生肉没被吞")
	s.storage.capacity = 0
	var lk4 := r.look([a2.uid])
	var res4 := r.roast("n3", lk4["ticket"])
	t.check(bool(res4["ok"]), "落地成功：%s" % str(res4))
	t.eq(s.storage.item_count(), g0 + 1, "地上多一件")
	t.eq(String(((res4["done"] as Array)[0] as Dictionary)["land"]), Mod132Roast.LAND_GROUND, "回执 = 落地")
	s.items._defs[pid] = keep
	s.dispose()


static func run_leave_fire(t: TestCase) -> void:
	t.begin("MOD-132 · 离开篝火：预览说明原因，旧凭据 stale，一件不动")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, _raws(c)[0])
	var r := Mod132Run.attach(s)
	var lk := r.look([a.uid])
	var away := _not_fire(s)
	t.check(away >= 0, "有非篝火点")
	s.travel.current_id = away
	t.eq(String(r.look([a.uid])["why"]), Mod132Roast.WHY_NOT_AT_FIRE, "预览：不在篝火")
	t.eq(int(r.look([a.uid])["fire"]), -1, "当前篝火 = 无")
	t.eq(String(r.roast("l1", lk["ticket"])["why"]), Mod132Roast.WHY_STALE, "旧凭据 stale")
	t.not_null(s.board.get_item(a.uid), "生肉不动")
	s.dispose()


static func run_off_on(t: TestCase) -> void:
	t.begin("MOD-132 · 关烤制再重开；关烤制仍按原规则生食，关进食不误关烤制")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {"run.roast": false})
	if s == null:
		t.check(false, "开局")
		return
	var raw: ItemDef = _raws(c)[0]
	var a := _put(s, raw)
	var r := Mod132Run.attach(s)
	var lk := r.look([a.uid])
	t.eq(String(lk["why"]), Mod132Roast.WHY_OFF, "关：预览说明")
	t.eq(String(r.roast("o1", lk["ticket"])["why"]), Mod132Roast.WHY_OFF, "关：确认拒绝")
	t.not_null(s.board.get_item(a.uid), "生肉不动")
	var on := _at_fire(c, {})
	var a_on := _put(on, raw)
	t.eq(FoodModule.can_eat(s, a), FoodModule.can_eat(on, a_on), "关烤制：生肉能不能吃与开着一样")
	on.dispose()
	s.mod07 = Mod07Config.from({})
	var lk2 := r.look([a.uid])
	t.eq(String(lk2["why"]), "", "重开：可烤")
	t.eq(String(r.roast("o1", lk["ticket"])["why"]), Mod132Roast.WHY_STALE, "关时的凭据重开后 stale")
	t.check(bool(r.roast("o2", lk2["ticket"])["ok"]), "重开后烤成")
	var nofood := _at_fire(c, {"food": false})
	if nofood != null:
		t.check(FoodModule.of(nofood) == null, "进食关")
		var b := _put(nofood, raw)
		var rn := Mod132Run.attach(nofood)
		var lkn := rn.look([b.uid])
		t.eq(String(lkn["why"]), "", "关进食：仍可烤")
		t.check(bool(rn.roast("f1", lkn["ticket"])["ok"]), "关进食：烤成")
		nofood.dispose()
	var bad := _at_fire(c, {"run.roast": "no"})
	if bad != null:
		t.eq(String(bad.mod07.query(Mod07Keys.ROAST)["reason"]), "invalid", "非布尔 = invalid")
		bad.dispose()
	s.dispose()


static func run_save_replay(t: TestCase) -> void:
	t.begin("MOD-132 · 存读档：回执随档，读档后同号只回放，不再烤")
	var c := TestSupport.load_content("free_mode")
	var s := _at_fire(c, {})
	if s == null:
		t.check(false, "开局")
		return
	var a := _put(s, _raws(c)[0])
	var r := Mod132Run.attach(s)
	var lk := r.look([a.uid])
	var res := r.roast("s1", lk["ticket"])
	t.check(bool(res["ok"]), "烤成")
	var saved: Variant = JSON.parse_string(JSON.stringify(r.to_dict()))
	var r2 := Mod132Run.attach(s, saved)
	var n0 := ItemInstance._next_uid
	var again := r2.roast("s1", lk["ticket"])
	t.check(bool(again.get("replay", false)), "读档后同号回放")
	t.eq(ItemInstance._next_uid, n0, "不再烤")
	t.eq(int(((again["done"] as Array)[0] as Dictionary)["product_uid"]), int(((res["done"] as Array)[0] as Dictionary)["product_uid"]), "回执产物 UID 为整数且一致")
	var old := Mod132Run.attach(s, {})
	t.check(old.book.is_empty(), "旧档（无本层）= 空账")
	var junk := Mod132Run.attach(s, {"book": [], "order": 3})
	t.check(junk.book.is_empty() and junk.order.is_empty(), "坏档不崩")
	s.dispose()
