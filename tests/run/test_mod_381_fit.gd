## MOD-381：食材仓和锅扩容后的物品去向。真物品库；食堂自造（Canteen.new + 原 GridInventory.place）；原 Canteen.fit 只在副本上调
extends RefCounted

const X := preload("res://core/run/mod_381/mod381_fit.gd")

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


## 第一件满足条件的食材（按 id 排序，可复现）
static func _ing(pred: Callable) -> ItemDef:
	var ids := _items().all_ids()
	ids.sort()
	for id in ids:
		var d := _items().get_def(id)
		if d != null and d.shape != null and Canteen.is_ingredient(d) and pred.call(d):
			return d
	return null


static func _w(d: ItemDef, rot: int) -> Vector2i:
	var mx := Vector2i.ZERO
	for c in d.cells_rotated(rot):
		mx = Vector2i(maxi(mx.x, c.x + 1), maxi(mx.y, c.y + 1))
	return mx


static func _one() -> ItemDef:
	return _ing(func(d: ItemDef): return d.cell_count() == 1)


## 横竖不一样长的（旋转后会变）
static func _long() -> ItemDef:
	return _ing(func(d: ItemDef): return _w(d, 0) != _w(d, 1) and d.cell_count() >= 2)


static var _uid := 7000


static func _put(g: GridInventory, d: ItemDef, at: Vector2i, rot: int = 0) -> ItemInstance:
	var i := ItemInstance.create(d, rot)
	_uid += 1
	i.uid = _uid
	if not g.place(i, at, rot):
		push_error("mod381 sample place failed")
	return i


## 仓 3×3、锅 2×2，摆几件（含旋转贴右下边的长件）
static func _sample() -> Canteen:
	var c := Canteen.new(Vector2i(3, 3), Vector2i(2, 2))
	var one := _one()
	var lg := _long()
	_put(c.store, one, Vector2i(0, 0))
	_put(c.store, one, Vector2i(2, 0))
	var r := 1 if _w(lg, 1).x <= 3 and _w(lg, 1).y <= 2 else 0
	var sz := _w(lg, r)
	_put(c.store, lg, Vector2i(3 - sz.x, 3 - sz.y), r)     # 贴右下
	_put(c.pot, one, Vector2i(1, 1))
	return c


static func _make(c: Canteen) -> Callable:
	return X.copier(c, _items())


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口在副本上扩；未知键留；存读回")
	var c := _sample()
	var off := X.look(_make(c), {"store": Vector2i(4, 3)}, {Mod381Config.KEY: false})
	t.check(String(off["why"]) == "off" and off["store"] == Vector2i(4, 3), "关：副本照扩到 4×3")
	t.eq(c.store.size, Vector2i(3, 3), "原件不动")
	t.eq(String(X.look(_make(c), {}, {Mod381Config.KEY: 0})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod381Config.from({Mod381Config.KEY: false, "q": 1})
	t.eq(cfg.unknown, {"q": 1}, "未知键原样留")
	t.eq(Mod381Run.restore(JSON.parse_string(JSON.stringify(Mod381Run.save(cfg)))).why(), "off", "存读回：关")


static func _all_stay(r: Dictionary) -> bool:
	for row in r["cmp"]["rows"]:
		if row["fate"] != "stay":
			return false
	return true


static func run_single_axis(t: TestCase) -> void:
	t.begin("单轴扩：仓 3×3 → 5×3；每件原点、朝向、placed_seq 都留着，没有余件")
	var c := _sample()
	var before := X.snap(c)
	var r := X.run(_make(c), {"store": Vector2i(5, 3)})
	t.check(bool(r["cmp"]["ok"]), "逐件对推算、守恒")
	t.check(_all_stay(r), "全部原位")
	t.eq(int(r["left_n"]), 0, "没有余件")
	t.eq(r["after"]["grids"]["store"]["size"], Vector2i(5, 3), "仓 5×3")
	t.check(bool(r["swapped"]["store"]) and not bool(r["swapped"]["pot"]), "只换了仓，锅没动")
	t.eq(X._key(X.snap(c)), X._key(before), "原食堂不动")


static func run_cross_axes(t: TestCase) -> void:
	t.begin("双轴反向：仓要 6×2（x 扩、y 缩）→ 取各轴大的 6×3；只缩不扩（2×2）不动")
	var c := _sample()
	var r := X.run(_make(c), {"store": Vector2i(6, 2)})
	t.eq(r["after"]["grids"]["store"]["size"], Vector2i(6, 3), "各轴取大：6×3，不缩")
	t.check(bool(r["cmp"]["ok"]) and _all_stay(r), "全部原位")
	var r2 := X.run(_make(c), {"store": Vector2i(2, 2), "pot": Vector2i(1, 1)})
	t.check(not bool(r2["swapped"]["store"]) and not bool(r2["swapped"]["pot"]), "只缩：两个盘都不换")


static func run_both(t: TestCase) -> void:
	t.begin("两处同时扩：仓 4×4、锅 3×3；余件合到一个列表；重复调用第二次不换盘")
	var c := _sample()
	var r := X.run(_make(c), {"store": Vector2i(4, 4), "pot": Vector2i(3, 3)})
	t.check(bool(r["swapped"]["store"]) and bool(r["swapped"]["pot"]), "两个都换")
	t.check(bool(r["cmp"]["ok"]) and _all_stay(r), "全部原位")
	var cc: Canteen = r["canteen"]
	var s1 := X.snap(cc)
	var store_ref := cc.store
	var again := cc.fit({"store": Vector2i(4, 4), "pot": Vector2i(3, 3)})
	t.check(again.is_empty() and cc.store == store_ref and X._key(X.snap(cc)) == X._key(s1), "重复调用：不换盘、不动件")


static func run_seq_counter(t: TestCase) -> void:
	t.begin("新盘的置入计数：原样放回不盖序号，但新盘 place_seq 从 0 起 —— 之后新放进来的序号比老的小")
	var c := _sample()
	var r := X.run(_make(c), {"store": Vector2i(4, 4)})
	var k: Dictionary = r["cmp"]["counters"]["store"]
	t.check(int(k["top_seq"]) >= 3, "老件最大序号 %d" % int(k["top_seq"]))
	t.eq(int(k["place_seq"]), 0, "新盘计数 0（没接上老盘的 %d）" % int(r["before"]["grids"]["store"]["place_seq"]))
	t.check(bool(k["behind"]), "计数落在老件后面")
	var cc: Canteen = r["canteen"]
	var fresh := ItemInstance.create(_one())
	fresh.uid = 7999
	t.check(cc.store.try_add(fresh, true), "再放一件新的")
	t.check(fresh.placed_seq < int(k["top_seq"]), "新放进来的序号 %d < 老件 %d（按序号重排会排到前面）" % [fresh.placed_seq, int(k["top_seq"])])
	var rt := X.roundtrip(cc, _items())
	t.check(bool(rt["ok"]), "两轮存读：位置 / 朝向 / 序号不漂")
	t.check(not bool(rt["counter_same"]) and String(rt["grids_one"]) == String(rt["grids_two"]), "计数读档后被补到最大序号（%s → %s），之后两轮一致" % [rt["grids_before"], rt["grids_one"]])


static func run_old_grid(t: TestCase) -> void:
	t.begin("换下来的旧盘：东西还挂在旧盘里（持旧引用的会看到两份）")
	var c := _sample()
	var r := X.run(_make(c), {"store": Vector2i(4, 3)})
	t.eq(int(r["stale_old"]["store"]), 3, "旧仓里还记着 3 件")


static func run_odd_layout(t: TestCase) -> void:
	t.begin("异常布局（构造）：仓里混进一件非食材 / 一件原点与占格不一致；扩容后余件、容器号，从原样重建再跑一致")
	var other: ItemDef = null
	var ids := _items().all_ids()
	ids.sort()
	for id in ids:
		var d := _items().get_def(id)
		if d != null and d.shape != null and d.cell_count() == 1 and not Canteen.is_ingredient(d) and not d.is_ticket():
			other = d
			break
	var make := func() -> Canteen:
		var c := Canteen.new(Vector2i(3, 3), Vector2i(2, 2))
		var keep := c.store.only_tags.duplicate()
		c.store.only_tags.clear()
		var o := ItemInstance.create(other)
		o.uid = 7101
		c.store.place(o, Vector2i(1, 1))
		c.store.only_tags.assign(keep)
		var a := ItemInstance.create(_one())
		a.uid = 7102
		c.store.place(a, Vector2i(0, 0))
		a.origin = Vector2i(1, 1)     # 原点字段被改得和占格不一致（与非食材那件撞位）
		return c
	var r := X.run(make, {"store": Vector2i(4, 4)})
	var fates := {}
	for row in r["cmp"]["rows"]:
		fates[int(row["uid"])] = row["fate"]
	t.eq(String(fates.get(7101, "")), "left", "非食材：原位放不进、也找不到位 → 余件")
	t.eq(String(fates.get(7102, "")), "reseated", "原点字段不一致那件：按字段的原点放回，实际占格从 (0,0) 挪到 (1,1)")
	t.check(bool(r["cmp"]["conserved"]), "实物 + 余件守恒")
	t.eq(int(r["cmp"]["left_cid"].get(7101, -1)), Canteen.STORE_ID, "余件身上的容器号已改成新仓的（实际不在里面）")
	t.check(bool(r.get("rerun_same", false)), "从原样重建再跑：结果一样")


static func run_rotated_edge(t: TestCase) -> void:
	t.begin("旋转贴边的大件：扩容后朝向不变、仍在原点（不会因为空间变大被转正）")
	var c := _sample()
	var lg := _long()
	var r := X.run(_make(c), {"store": Vector2i(6, 6)})
	var ok := false
	for row in r["cmp"]["rows"]:
		if String(row["id"]) == String(lg.id):
			ok = row["fate"] == "stay"
	t.check(ok, "长件原位原朝向")


static func run_conserve_roundtrip(t: TestCase) -> void:
	t.begin("扩容前后各存读两次：实物 + 余件守恒，序号不变")
	var c := _sample()
	var rt0 := X.roundtrip(c, _items())
	t.check(bool(rt0["ok"]), "扩容前两轮存读不漂")
	var r := X.run(_make(c), {"store": Vector2i(4, 5), "pot": Vector2i(2, 3)})
	t.check(bool(r["cmp"]["conserved"]), "扩容守恒")
	var rt := X.roundtrip(r["canteen"], _items())
	t.check(bool(rt["ok"]) and bool(rt["first"]), "扩容后两轮存读：逐件不漂")
	t.eq(String(rt["grids_one"]), String(rt["grids_two"]), "第一轮读档后计数稳定")
	t.eq((rt["after"]["rows"] as Dictionary).size(), (r["before"]["rows"] as Dictionary).size(), "件数同扩容前")
