## MOD-260 地面物品落点恢复与腾位（[Mod260Config] [Mod260Ground] [Mod260Run]）：真实物品库的异形件（L 形、长条）与两把同名长剑，
## 原 ItemStash（next_free_spot / insert / from_dict / spot_entry）；预览与实放一致、旋转、两件同名、禁放面板、全满回退、拾走再放、
## 旧档缺 spots、中间缺定义不串位、两轮 JSON 读写的位置与角度精度；预览不动原件、不耗 UID；关提示不限制放下与拾取。
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 一件异形（格数 < 包围盒、转 90° 包围盒变）
static func _odd(db: ItemDatabase) -> ItemDef:
	var ids := db.ids(true)
	Ids.sort(ids)
	for id in ids:
		var d := db.get_def(id)
		if d == null or d.shape == null:
			continue
		var c0 := d.cells_rotated(0)
		var hi := Vector2i.ZERO
		for c in c0:
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		if hi.x != hi.y and c0.size() < (hi.x + 1) * (hi.y + 1):
			return d
	return null


static func _next_uid() -> int:
	return ItemInstance._next_uid


static func _snap(v: Vector2) -> String:
	return "%.6f,%.6f" % [v.x, v.y]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-260 · 开关：缺省开，关 / 非布尔只停提示，未知键留着，存读")
	t.eq(Mod260Config.from({}).why(), "", "缺省开")
	t.eq(Mod260Config.from({"ground.layout_hint": false}).why(), "off", "关")
	t.eq(Mod260Config.from({"ground.layout_hint": 0}).why(), "invalid", "非布尔")
	t.eq(Mod260Config.from({"ground.layout_hint": true, "z": 1}).unknown, {"z": 1}, "未知键留着")
	t.eq(Mod260Run.restore(Mod260Run.save(Mod260Config.from({"ground.layout_hint": false}))).why(), "off", "存读")
	t.eq(Mod260Run.restore({}).why(), "", "旧档：开")


static func run_preview_matches(t: TestCase) -> void:
	t.begin("MOD-260 · 预览与实放一致：地上已有两把同名长剑，再放异形件（不转 / 转 90°）—— 预览落点 = 真放下去的落点；旋转后占地宽高对调；不动原件、不耗 UID")
	var db := _db()
	var odd := _odd(db)
	t.not_null(odd, "库里有异形件：%s" % (String(odd.id) if odd != null else "—"))
	var g := ItemStash.new()
	var a := ItemInstance.create(db.get_def(&"longsword"))
	var b := ItemInstance.create(db.get_def(&"longsword"))
	g.insert(a)
	g.insert(b)
	t.check(a.uid != b.uid and g.spot_of(a.uid) != g.spot_of(b.uid), "两把同名：UID 不同、落点不同")
	t.eq(Mod260Ground.layout(g).map(func(r: Dictionary) -> Array: return r["overlaps"]), [[], []], "两把不重叠")
	var keep := [_snap(g.spot_of(a.uid)), _snap(g.spot_of(b.uid))]
	var uid0 := _next_uid()
	var pv := Mod260Ground.preview(g, [{"def": odd, "rot": 0}, {"def": odd, "rot": 1}])
	t.eq([_snap(g.spot_of(a.uid)), _snap(g.spot_of(b.uid)), g.item_count(), _next_uid()], keep + [2, uid0], "原件没动、地上还是两件、UID 计数没动")
	var r0: Dictionary = pv["rows"][0]
	var r1: Dictionary = pv["rows"][1]
	t.eq([int(r0["uid"]), int(r1["uid"]), int(r0["rot"]), int(r1["rot"])], [-1, -2, 0, 1], "替身号为负，朝向照给")
	var s0 := Vector2i(((r0["rect"] as Rect2).size / g.cell_norm).round())
	var s1 := Vector2i(((r1["rect"] as Rect2).size / g.cell_norm).round())
	t.check(s0 == Vector2i(s1.y, s1.x) and s0.x != s0.y, "转 90°：占地格数宽高对调（%s → %s；屏幕归一化下一格宽高不同）" % [str(s0), str(s1)])
	var c0 := ItemInstance.create(odd, 0)
	var c1 := ItemInstance.create(odd, 1)
	g.insert(c0)
	g.insert(c1)
	t.eq([_snap(g.spot_of(c0.uid)), _snap(g.spot_of(c1.uid))], [_snap(r0["spot"]), _snap(r1["spot"])], "真放下去：落点与预览一样")
	t.eq(Mod260Ground.check(g), [], "对账无错")


static func run_avoid(t: TestCase) -> void:
	t.begin("MOD-260 · 禁放面板：左下角一块面板 —— 预览避开它（与真放一样）；画满整屏 —— 找不到空处，回退到左下角、标出压着谁（核心层允许重叠）")
	var db := _db()
	var g := ItemStash.new()
	g.avoid = [Rect2(0.0, 0.5, 0.4, 0.5)] as Array[Rect2]
	var sword := db.get_def(&"longsword")
	var pv := Mod260Ground.preview(g, [{"def": sword, "rot": 0}])
	var r: Dictionary = pv["rows"][0]
	t.eq([bool(r["in_avoid"]), bool(r["fallback"])], [false, false], "避开面板")
	var real := ItemInstance.create(sword)
	g.insert(real)
	t.eq(_snap(g.spot_of(real.uid)), _snap(r["spot"]), "与真放一样")
	g.avoid = [Rect2(0.0, 0.0, 1.0, 1.0)] as Array[Rect2]
	var full := Mod260Ground.preview(g, [{"def": sword, "rot": 0}, {"def": sword, "rot": 0}])
	t.eq(full["fallback"], [-1, -2], "整屏都是面板：两件都回退")
	t.eq(_snap((full["rows"] as Array)[0]["spot"]), _snap((full["rows"] as Array)[1]["spot"]), "回退到同一个角（叠在一起）")
	t.check(((full["rows"] as Array)[1]["overlaps"] as Array).has(-1), "第二件标出压着第一件")
	var also := ItemInstance.create(sword)
	t.check(g.insert(also), "核心层照放（不拦）")
	t.eq(_snap(g.spot_of(also.uid)), _snap((full["rows"] as Array)[0]["spot"]), "真放也落在那个角")


static func run_full_capacity(t: TestCase) -> void:
	t.begin("MOD-260 · 有上限的地上：满了 —— 预览那件放不进（不列），原样拒")
	var db := _db()
	var g := ItemStash.new(0, 1)
	g.insert(ItemInstance.create(db.get_def(&"longsword")))
	var pv := Mod260Ground.preview(g, [{"def": db.get_def(&"longsword"), "rot": 0}])
	t.eq((pv["rows"] as Array).size(), 0, "满了：不列")
	t.check(not g.insert(ItemInstance.create(db.get_def(&"longsword"))), "原样也拒")


static func run_repick(t: TestCase) -> void:
	t.begin("MOD-260 · 拾走再放：斜着的那件拿起来再自动放回 —— 斜度照原 remove 丢掉、落点重找；与在副本上真拿真放一样；原件不动")
	var db := _db()
	var g := ItemStash.new()
	var a := ItemInstance.create(db.get_def(&"longsword"))
	var b := ItemInstance.create(db.get_def(&"longsword"))
	g.insert(a)
	g.insert(b, -1, Vector2(0.5, 0.5))
	g.set_tilt(b.uid, deg_to_rad(20.0))
	var rp := Mod260Ground.repick(g, b.uid)
	t.eq([_snap(rp["before"]), snappedf(float(rp["before_tilt"]), 0.1), snappedf(float(rp["row"]["tilt_deg"]), 0.1)], [_snap(Vector2(0.5, 0.5)), 20.0, 0.0], "原来 (0.5, 0.5) 斜 20°；再放：不斜")
	var copy := ItemStash.from_dict(g.to_dict(), db)
	var moved := copy.remove(b.uid)
	copy.insert(moved)
	t.eq(_snap(rp["after"]), _snap(copy.spot_of(b.uid)), "与副本上真拿真放落点一样")
	t.eq([_snap(g.spot_of(b.uid)), snappedf(rad_to_deg(g.tilt_of(b.uid)), 0.1)], [_snap(Vector2(0.5, 0.5)), 20.0], "原件没动")
	t.eq(String(Mod260Ground.repick(g, 999)["why"]), "not_here", "不在地上：not_here")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-260 · 旧档缺 spots：三件按原顺序重铺；读回预览 = 原 from_dict 的落点；不抬 UID 计数")
	var db := _db()
	var g := ItemStash.new()
	for id in [&"longsword", &"longsword", &"knife"]:
		g.insert(ItemInstance.create(db.get_def(id)), -1, Vector2(0.3, 0.3))
	var d := g.to_dict()
	d.erase("spots")
	ItemInstance.reset_uid_counter()
	var uid0 := _next_uid()
	var pv := Mod260Ground.read(d, db)
	t.eq(_next_uid(), uid0, "读回预览不抬 UID 计数")
	t.eq((pv["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["from"])), ["rebuilt", "rebuilt", "rebuilt"], "三件都重铺")
	var real := ItemStash.from_dict(d, db)
	t.eq((pv["rows"] as Array).map(func(r: Dictionary) -> String: return _snap(r["spot"])), real.items().map(func(i: ItemInstance) -> String: return _snap(real.spot_of(i.uid))), "与原 from_dict 一样")
	t.eq(Mod260Ground.check(real), [], "对账无错")


static func run_missing_def(t: TestCase) -> void:
	t.begin("MOD-260 · 列表中间缺定义：第二行的定义没了 —— 那行丢掉（列在 missing），第三件取自己的 spots[2]，不串用第二行的落点；与原 from_dict 一样")
	var db := _db()
	var g := ItemStash.new()
	var spots := [Vector2(0.1, 0.8), Vector2(0.4, 0.6), Vector2(0.7, 0.2)]
	var insts: Array = []
	for i in 3:
		var it := ItemInstance.create(db.get_def(&"longsword"))
		g.insert(it, -1, spots[i])
		insts.append(it)
	var d := JSON.parse_string(JSON.stringify(g.to_dict())) as Dictionary
	(d["items"] as Array)[1]["def"] = "gone_mod260"
	var pv := Mod260Ground.read(d, db)
	t.eq((pv["missing"] as Array).map(func(m: Dictionary) -> int: return int(m["index"])), [1], "第二行缺定义")
	t.eq((pv["rows"] as Array).map(func(r: Dictionary) -> String: return "%d@%s" % [int(r["uid"]), _snap(r["spot"])]),
		["%d@%s" % [insts[0].uid, _snap(spots[0])], "%d@%s" % [insts[2].uid, _snap(spots[2])]], "第三件用自己的落点")
	var real := ItemStash.from_dict(d, db)
	t.eq(_snap(real.spot_of(insts[2].uid)), _snap(spots[2]), "原 from_dict 也是")


static func run_json_twice(t: TestCase) -> void:
	t.begin("MOD-260 · 两轮 JSON 读写：落点、斜角、朝向按 UID 对上；斜角按原 spot_entry 存到 0.1°（12.34° → 12.3°），第二轮不再变；落点误差列出来")
	var db := _db()
	var odd := _odd(db)
	var g := ItemStash.new()
	var a := ItemInstance.create(odd, 1)
	var b := ItemInstance.create(db.get_def(&"longsword"))
	g.insert(a, -1, Vector2(0.123456789, 0.654321987))
	g.insert(b, -1, Vector2(0.25, 0.75))
	g.set_tilt(a.uid, deg_to_rad(12.34))
	g.set_tilt(b.uid, deg_to_rad(-30.0))
	var one := ItemStash.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db)
	var two := ItemStash.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())), db)
	t.eq([one.get_item(a.uid).rotation, two.get_item(a.uid).rotation], [1, 1], "朝向两轮都在")
	t.eq([snappedf(rad_to_deg(one.tilt_of(a.uid)), 0.01), snappedf(rad_to_deg(two.tilt_of(a.uid)), 0.01), snappedf(rad_to_deg(two.tilt_of(b.uid)), 0.01)], [12.3, 12.3, -30.0], "斜角：一位小数，第二轮不变")
	var err1 := (one.spot_of(a.uid) - g.spot_of(a.uid)).length()
	var err2 := (two.spot_of(a.uid) - one.spot_of(a.uid)).length()
	t.check(err1 < 1e-6, "第一轮落点误差 %s（< 1e-6）" % str(err1))
	t.check(err2 == 0.0 or err2 < 1e-9, "第二轮不再变：%s" % str(err2))
	var pv := Mod260Ground.read(one.to_dict(), db)
	t.eq((pv["rows"] as Array).map(func(r: Dictionary) -> String: return "%d@%s@%.1f" % [int(r["uid"]), _snap(r["spot"]), float(r["tilt_deg"])]),
		["%d@%s@%.1f" % [a.uid, _snap(two.spot_of(a.uid)), 12.3], "%d@%s@%.1f" % [b.uid, _snap(two.spot_of(b.uid)), -30.0]], "读回预览按 UID 给出同样的落点与斜角")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-260 · 关 / 非布尔：只停提示（预览、拾走再放都不给），放下与拾取照原样")
	var db := _db()
	var g := ItemStash.new()
	var a := ItemInstance.create(db.get_def(&"longsword"))
	for v in [false, "x"]:
		var cfg := Mod260Config.from({"ground.layout_hint": v})
		t.eq((Mod260Ground.preview(g, [{"def": a.def, "rot": 0}], cfg)["rows"] as Array).size(), 0, "%s：不预览" % str(v))
		t.eq(Mod260Ground.repick(g, a.uid, cfg).has("after"), false, "%s：不给拾走再放" % str(v))
	t.check(g.insert(a), "照放")
	t.check(g.remove(a.uid) != null, "照拿")
