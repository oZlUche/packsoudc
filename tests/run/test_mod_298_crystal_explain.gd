## MOD-298：魔晶石掉落品级和剩余次数的逐件解释（真物品库；赐福版和异形同家族是在独立物品库里造的，真库没有），
## 逐种子对照 EnemyPlacer.roll_crystals、CrystalRoll.reroll_ids / roll_charges_of，以及开战棋盘 / 尸体读回。
extends RefCounted

const Q := preload("res://core/run/mod_298/mod298_crystal_explain.gd")

static var _db: ItemDatabase = null


static func db() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


## 另起一份物品库，加两件造的：火家族的赐福版 fire_crystal_mod298（blessed_of = fire_crystal）、
## 火家族里形状 1×1 的 fire_crystal_dot298（真库同家族全是 1×2，造它看「形状不同不换」）
static func odd_db() -> ItemDatabase:
	var d := ItemDatabase.new()
	d.load_dir()
	var b := d.get_def(&"fire_crystal").duplicate(true) as ItemDef
	b.id = &"fire_crystal_mod298"
	b.blessed_of = &"fire_crystal"
	d.register(b)
	var dot := d.get_def(&"fire_crystal_low").duplicate(true) as ItemDef
	dot.id = &"fire_crystal_dot298"
	dot.shape = d.get_def(&"raw_amber").shape
	d.register(dot)
	return d


static func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func entry(id: String, x: int, y: int) -> Dictionary:
	return {"id": id, "at": [x, y], "rot": 0}


static func mixed() -> Array:
	return [entry("fire_crystal", 0, 0), entry("ice_crystal_low", 0, 1), entry("fire_crystal", 0, 2), entry("quartz_cluster", 2, 0),
		entry("raw_amber", 2, 1), entry("heart_of_guoguo", 3, 1), entry("knife", 2, 2), entry("no_such_item_298", 3, 3)]


static func run_enemy(t: TestCase) -> void:
	t.begin("MOD-298 · 敌人持物一路：同家族有上限 / 无上限 / 全被过滤、写死、无家族、无耐久、不是魔晶石、同名多件 × 40 种子逐组对照原函数（条目、之后的下一个随机值）")
	var fails := 0
	var runs := 0
	for cap in [-1, 2, 3, 4, 1]:
		for fx in [[] as Array[StringName], [&"fire_crystal"] as Array[StringName]]:
			for sd in range(1, 41):
				var c := Q.check_enemy(mixed(), db(), rng(sd), fx, cap)
				runs += 1
				if not bool(c["ok"]):
					fails += 1
	t.eq(fails, 0, "%d 组全一致" % runs)
	var src := mixed()
	var before := JSON.stringify(src)
	var e := Q.explain_enemy(src, db(), rng(5), [] as Array[StringName], 3)
	t.eq(JSON.stringify(src), before, "传入的条目不动")
	var rows: Array = e["rows"]
	t.check(rows[0]["why"] == &"" and (rows[0]["cands"] as Array).size() == 2 and not (rows[0]["cands"] as Array).has(&"fire_crystal_high"), "上限 3：火家族只剩下品、中品 %s" % [rows[0]["cands"]])
	t.check(int(rows[0]["max"]) == db().get_def(rows[0]["out"]).wear.max_charges and int(rows[0]["charges"]) >= 1 and int(rows[0]["charges"]) <= int(rows[0]["max"]), "次数按换后的定义：1～%d 抽到 %d" % [rows[0]["max"], rows[0]["charges"]])
	t.check(rows[2]["id"] == rows[0]["id"] and int(rows[2]["at"]) == 2, "同名多件各自一行、各抽各的")
	t.check(rows[3]["keep_why"] == &"no_family" and int(rows[3]["charges"]) >= 1, "清明：无家族不换品、照样抽次数")
	t.check(rows[4]["keep_why"] == &"no_family" and rows[4]["out"] == &"raw_amber", "琥珀：无家族不换品")
	t.eq(rows[5]["why"], &"no_wear", "果果之心：没耐久，不滚")
	t.eq(rows[6]["why"], &"not_crystal", "小刀：不是魔晶石")
	t.eq(rows[7]["why"], &"not_found", "没这件")
	t.check(not (e["entries"][6] as Dictionary).has(CrystalRoll.CHARGES), "不滚的不记次数")
	var low := Q.explain_enemy(mixed(), db(), rng(5), [] as Array[StringName], 1)
	var r0: Dictionary = (low["rows"] as Array)[0]
	t.check(r0["keep_why"] == &"capped_empty" and r0["out"] == &"fire_crystal" and int(r0["pick"]) == -1 and int(r0["charges"]) >= 1, "上限 1：家族全被过滤，不换、不取换品随机，照样抽次数")
	var fx := Q.explain_enemy(mixed(), db(), rng(5), [&"fire_crystal"] as Array[StringName], -1)
	t.check(bool((fx["rows"] as Array)[0]["fixed"]) and (fx["rows"] as Array)[0]["out"] == &"fire_crystal", "写死的不换品")
	t.eq(int(fx["draws"]), 6, "写死两颗火只抽次数：冰换品 1 + 5 颗次数 = 6 次随机")


static func run_odd(t: TestCase) -> void:
	t.begin("MOD-298 · 造的两件：已赐福不换品（保留赐福）、照所得定义抽次数；挑到形状不同的不换、次数按原件；同样对照原函数")
	var d := odd_db()
	var list := [entry("fire_crystal_mod298", 0, 0), entry("fire_crystal", 0, 1), entry("fire_crystal", 0, 2)]
	var fails := 0
	var shape_seen := false
	for sd in range(1, 61):
		var c := Q.check_enemy(list, d, rng(sd))
		fails += 0 if bool(c["ok"]) else 1
		var e := Q.explain_enemy(list, d, rng(sd))
		for r in e["rows"]:
			if not bool(r["shape_kept"]) and not shape_seen:
				shape_seen = true
				t.check(r["picked"] == &"fire_crystal_dot298" and r["out"] == r["id"], "种子 %d：挑到 1×1 的不换，仍是 %s" % [sd, r["out"]])
	t.eq(fails, 0, "60 组全一致")
	t.check(shape_seen, "形状不同的情形出现过")
	var b := Q.explain_enemy(list, d, rng(3))
	var r0: Dictionary = (b["rows"] as Array)[0]
	t.check(r0["keep_why"] == &"blessed" and r0["out"] == &"fire_crystal_mod298" and int(r0["charges"]) >= 1, "赐福版不换品、照样抽次数")
	t.check(not (Q.explain_enemy(list, d, rng(3))["rows"][1]["cands"] as Array).has(&"fire_crystal_mod298"), "家族候选不含赐福版")
	var ids: Array[StringName] = [&"fire_crystal_mod298", &"fire_crystal"]
	t.check(bool(Q.check_search(ids, d, rng(4))["ok"]), "搜索一路同样一致")


static func run_search(t: TestCase) -> void:
	t.begin("MOD-298 · 搜索一路：派生流换品 + 新进实例抽次数 × 40 种子对照原函数；派生流不消耗主流")
	var ids: Array[StringName] = [&"fire_crystal", &"ice_crystal_high", &"fire_crystal", &"quartz_cluster", &"raw_amber", &"heart_of_guoguo", &"knife"]
	var fails := 0
	for sd in range(1, 41):
		var main := rng(sd)
		var c := Q.check_search(ids, db(), Q.search_stream(main, sd % 3))
		fails += 0 if bool(c["ok"]) else 1
	t.eq(fails, 0, "40 组全一致（换品、次数、下一个随机值）")
	var m1 := rng(9)
	var m2 := rng(9)
	var s := Q.search_stream(m1, 0)
	Q.explain_search_ids(ids, db(), s)
	t.eq(m1.randf(), m2.randf(), "主流下一个值不变")
	var s2 := Q.search_stream(rng(9), 0)
	var s3 := Q.search_stream(rng(9), 1)
	t.check(s2.seed != s3.seed, "第几次搜索不同，派生流不同")
	var e := Q.explain_search_ids(ids, db(), Q.search_stream(rng(9), 0))
	var rows: Array = e["rows"]
	t.check((rows[1]["cands"] as Array).size() == 3, "搜索一路不设稀有度上限：冰家族三品都在")
	t.check(rows[5]["why"] == &"no_wear" and rows[6]["why"] == &"not_crystal", "果果之心、小刀原样")


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-298 · 读回：旧记录缺次数 = 满（= 商店新货）、越界夹回 0～满、开战棋盘和尸体两次读回都一样不重抽、同名多件按先后对上")
	var fire := db().get_def(&"fire_crystal")
	var full := ItemInstance.create_preview(fire, 0, 1)
	var miss := Q.restore_view(fire, {"id": "fire_crystal"})
	t.check(not bool(miss["has"]) and int(miss["got"]) == fire.wear.max_charges and full.charges() == fire.wear.max_charges, "缺次数 = 满 %d = 新建实例（商店卖的满货）" % fire.wear.max_charges)
	var hi := Q.restore_view(fire, {CrystalRoll.CHARGES: 99})
	t.check(int(hi["got"]) == fire.wear.max_charges and bool(hi["clamped"]), "99 → 夹到满")
	var lo := Q.restore_view(fire, {CrystalRoll.CHARGES: -4})
	t.check(int(lo["got"]) == 0 and bool(lo["clamped"]), "-4 → 夹到 0")
	var fl := Q.restore_view(fire, {CrystalRoll.CHARGES: 5.0})
	t.check(int(fl["got"]) == 5 and not bool(fl["clamped"]), "JSON 读回的 5.0 → 5")
	for v in [99, -4, 5]:
		var inst := ItemInstance.create_preview(fire, 0, 2)
		CrystalRoll.restore(inst, {CrystalRoll.CHARGES: v})
		t.eq(inst.charges(), int(Q.restore_view(fire, {CrystalRoll.CHARGES: v})["got"]), "原 restore 一致（%d）" % v)
	var placed := Q.explain_enemy([entry("fire_crystal", 0, 0), entry("fire_crystal", 0, 1), entry("knife", 2, 0)], db(), rng(12), [&"fire_crystal"] as Array[StringName])["entries"] as Array
	var content := {"board": [4, 3], "items": placed}
	var a := _charges(EnemyKit.board_of(content, db()))
	var b := _charges(EnemyKit.board_of(content, db()))
	t.eq(a, b, "开战棋盘读两次一样 %s" % [a])
	var want := [int(placed[0][CrystalRoll.CHARGES]), int(placed[1][CrystalRoll.CHARGES])]
	want.sort()
	var got: Array = a.get("fire_crystal", [])
	got.sort()
	t.eq(got, want, "同名两颗各自对上记的次数")
	var dropped: Array[StringName] = [&"fire_crystal", &"fire_crystal"]
	var corpse := DropResolver.corpse_of(content, {"dropped": dropped, "treasure": [] as Array[StringName]}, db())
	var cg: Array = _charges(corpse).get("fire_crystal", [])
	cg.sort()
	t.eq(cg, want, "尸体里两颗就是那两颗")
	var old := {"board": [4, 3], "items": [entry("fire_crystal", 0, 0)]}
	t.eq(_charges(EnemyKit.board_of(old, db())).get("fire_crystal", []), [fire.wear.max_charges], "旧记录缺次数：开战棋盘上是满的")


static func _charges(board: GridInventory) -> Dictionary:
	var out := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def.wear != null:
			(out.get_or_add(String(inst.def.id), []) as Array).append(inst.charges())
	return out
