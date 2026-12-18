## MOD-232 多把法杖抢用同一晶石的实际装载（[Mod232Config] [Mod232Load] [Mod232Run]），真实物品库、原编译与原战斗：
## 一石双杖、转向失配（晶石竖放只压一把）、调整置入顺序、同序、破损、休眠、不参战；
## 对照映射与同种子实战首轮实际伤害类型，确认不双供；读回归属稳定；停明细不影响真实装载。
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 两把魔法杖竖放在第 0 列与第 3 列（装载槽：头顶那格左右），火焰晶石横放在 (1, 0)：压着左杖 (1, 0) 与右杖 (2, 0)
static func _two(db: ItemDatabase, cdef: ItemDef = null, left: ItemDef = null, right: ItemDef = null) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var a := ItemInstance.create(left if left != null else db.get_def(&"magic_staff"))
	g.place(a, Vector2i(0, 0), 0)
	var b := ItemInstance.create(right if right != null else db.get_def(&"magic_staff"))
	g.place(b, Vector2i(3, 0), 0)
	var c := ItemInstance.create(cdef if cdef != null else db.get_def(&"fire_crystal"))
	g.place(c, Vector2i(1, 0), 0)
	return {"board": g, "a": a, "b": b, "c": c}


static func _tab(g: GridInventory, cfg: Mod232Config = null) -> Dictionary:
	var spec := BattleCompiler.compile_board(g)
	return Mod232Load.table(g, spec, FaithState.board_tag(g), cfg)


static func _row(tab: Dictionary, crystal_uid: int) -> Dictionary:
	for r in tab["rows"]:
		if int((r as Dictionary)["crystal"]) == crystal_uid:
			return r
	return {}


static func _pair(row: Dictionary, staff: int) -> String:
	for p in row.get("pairs", []):
		if int((p as Dictionary)["staff"]) == staff:
			return String(p["why"])
	return "?"


## 同种子实战：每把法杖第一下打出的伤害类型（没出手 = ""）
static func _first_types(g: GridInventory, staves: Array) -> Dictionary:
	var me := BattleCompiler.compile_board(g, CombatantBaseline.with_hp(4000.0))
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(4000.0)
	var foe := BattleCompiler.compile(null, foe_in)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var res := BattleSim.run(me, foe, rng, 8.0)
	var out := {}
	for uid in staves:
		out[uid] = ""
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name != BattleEvent.DAMAGE or e.side != 1:
			continue
		var uid := int(e.payload.get("uid", -1))
		if out.has(uid) and String(out[uid]) == "":
			out[uid] = String(e.payload.get("type", ""))
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-232 · 开关：缺省开，关 / 非布尔只停明细，未知键留着，存读")
	t.eq(Mod232Config.from({}).why(), "", "缺省开")
	t.eq(Mod232Config.from({"load.detail": false}).why(), "off", "关")
	t.eq(Mod232Config.from({"load.detail": "no"}).why(), "invalid", "非布尔")
	t.eq(Mod232Config.from({"x.y": 2}).unknown, {"x.y": 2}, "未知键原样留")
	t.eq(Mod232Run.restore(Mod232Run.save(Mod232Config.from({"load.detail": false}))).why(), "off", "开关存读")
	t.eq(Mod232Run.restore({}).why(), "", "旧档：开")
	t.eq(Mod232Run.restore({"mod232": 3}).why(), "", "坏块：开")


static func run_one_two(t: TestCase) -> void:
	t.begin("MOD-232 · 一石双杖：候选两把，实际只给后放的右杖；左杖 lost:later；映射与原编译一致；实战只有右杖打火")
	var db := _db()
	var s := _two(db)
	var g: GridInventory = s["board"]
	var a: int = s["a"].uid
	var b: int = s["b"].uid
	var c: int = s["c"].uid
	var tab := _tab(g)
	var row := _row(tab, c)
	t.eq(row.get("claimants"), [a, b] as Array[int], "候选两把")
	t.eq(row.get("eligible"), [a, b] as Array[int], "两把都合格")
	t.eq(int(row.get("staff", -2)), b, "实际给右杖")
	t.eq(_pair(row, b), Mod232Load.P_LOADED, "右杖 loaded")
	t.eq(_pair(row, a), Mod232Load.P_LATER, "左杖 lost:later")
	t.eq(tab["map"], BattleCompiler.compile_board(g).loads, "映射 = 原编译 spec.loads")
	t.eq(tab["mismatch"], [], "本层逐对推算与原编译一致")
	t.eq(tab["staves"], {b: [c]}, "法杖 → 晶石")
	var ft := _first_types(g, [a, b])
	t.eq(ft[b], "fire", "实战：右杖第一下火焰")
	t.eq(ft[a], "physical", "实战：左杖第一下物理（不双供）")


static func run_reorder(t: TestCase) -> void:
	t.begin("MOD-232 · 调整置入顺序：左杖重新落下 → 归左杖；再落右杖 → 归右杖；每次实战只一把打火")
	var db := _db()
	var s := _two(db)
	var g: GridInventory = s["board"]
	var a: int = s["a"].uid
	var b: int = s["b"].uid
	var c: int = s["c"].uid
	for step in [[a, b], [b, a], [a, b]]:
		g.reseat(step[0])
		var tab := _tab(g)
		var row := _row(tab, c)
		t.eq(int(row["staff"]), step[0], "重落 %d：归它" % step[0])
		t.eq(_pair(row, step[1]), Mod232Load.P_LATER, "另一把 lost:later")
		t.eq(tab["mismatch"], [], "与原编译一致")
		var ft := _first_types(g, [a, b])
		t.eq([ft[step[0]], ft[step[1]]], ["fire", "physical"], "实战只一把打火")


static func run_same_seq(t: TestCase) -> void:
	t.begin("MOD-232 · 同序：placed_seq 相同按 uid 大的那把；小的 lost:same_seq_uid")
	var db := _db()
	var s := _two(db)
	var g: GridInventory = s["board"]
	var a := s["a"] as ItemInstance
	var b := s["b"] as ItemInstance
	a.placed_seq = 5
	b.placed_seq = 5
	var row := _row(_tab(g), s["c"].uid)
	t.eq(int(row["staff"]), b.uid, "uid 大的右杖")
	t.eq(_pair(row, a.uid), Mod232Load.P_SAME_SEQ, "左杖 lost:same_seq_uid")
	t.eq(_pair(row, b.uid), Mod232Load.P_LOADED, "右杖 loaded")


static func run_turn(t: TestCase) -> void:
	t.begin("MOD-232 · 转向失配：晶石竖放只压左杖 (1, 0)；右杖不是候选；归左杖")
	var db := _db()
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var a := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(a, Vector2i(0, 0), 0)
	var b := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(b, Vector2i(3, 0), 0)
	var c := ItemInstance.create(db.get_def(&"fire_crystal"))
	t.check(g.place(c, Vector2i(1, 0), 1), "晶石竖放在第 1 列")
	var row := _row(_tab(g), c.uid)
	t.eq(row["claimants"], [a.uid] as Array[int], "只压左杖")
	t.eq(int(row["staff"]), a.uid, "归左杖（右杖虽后放）")
	var ft := _first_types(g, [a.uid, b.uid])
	t.eq([ft[a.uid], ft[b.uid]], ["fire", "physical"], "实战：左杖打火")
	# 晶石挪走：闲置
	g.remove(c.uid)
	t.check(g.place(c, Vector2i(1, 2), 0), "挪到底行")
	var idle := _row(_tab(g), c.uid)
	t.eq(idle["why"], Mod232Load.W_IDLE, "没压任何装载格：idle")
	t.eq(int(idle["staff"]), -1, "没装")


static func run_filters(t: TestCase) -> void:
	t.begin("MOD-232 · 标签与供给失配：不是晶石的供给件不进装载格；不认这把法杖的晶石不给；另一把照常拿到")
	var db := _db()
	var not_crystal := db.get_def(&"fire_crystal").duplicate(true) as ItemDef
	not_crystal.id = &"probe_feeder"
	not_crystal.tags = [&"magic", &"part"] as Array[StringName]
	var s := _two(db, not_crystal)
	var row := _row(_tab(s["board"]), s["c"].uid)
	t.eq(row["claimants"], [s["a"].uid, s["b"].uid] as Array[int], "两把都压着")
	t.eq(row["eligible"], [] as Array[int], "都不合格")
	t.eq(_pair(row, s["b"].uid), Mod232Load.P_TAG, "tag_mismatch")
	t.eq(row["why"], Mod232Load.W_NONE, "no_eligible")
	var odd := db.get_def(&"magic_staff").duplicate(true) as ItemDef
	odd.id = &"probe_rod"
	odd.tags = [&"weapon", &"melee", &"magic"] as Array[StringName]     # 没有【法杖】：晶石的供给不认
	var s2 := _two(db, null, null, odd)
	var tab := _tab(s2["board"])
	var row2 := _row(tab, s2["c"].uid)
	t.eq(_pair(row2, s2["b"].uid), Mod232Load.P_FILTER, "后放的那根不是法杖：filter_mismatch")
	t.eq(int(row2["staff"]), s2["a"].uid, "归先放的左杖")
	t.eq(tab["mismatch"], [], "与原编译一致")


static func run_broken(t: TestCase) -> void:
	t.begin("MOD-232 · 破损：用坏的晶石谁都不给（broken），实战两把都物理")
	var db := _db()
	var s := _two(db)
	(s["c"] as ItemInstance).state[WearProfile.CHARGES_KEY] = 0
	t.check((s["c"] as ItemInstance).is_broken(), "用坏了")
	var tab := _tab(s["board"])
	var row := _row(tab, s["c"].uid)
	t.eq(int(row["staff"]), -1, "没装")
	t.eq(row["why"], Mod232Load.W_BROKEN, "broken")
	t.eq(_pair(row, s["a"].uid), Mod232Load.P_BROKEN, "逐对 broken")
	t.eq(tab["map"], {}, "映射空")
	var ft := _first_types(s["board"], [s["a"].uid, s["b"].uid])
	t.eq([ft[s["a"].uid], ft[s["b"].uid]], ["physical", "physical"], "实战都物理")


static func run_dormant(t: TestCase) -> void:
	t.begin("MOD-232 · 休眠：奉大地的晶石在不奉神时整件休眠，谁都不给；奉大地给后放的；休眠法杖（留通用效果仍参战）不参与装载，归另一把")
	var db := _db()
	var earth_c := db.get_def(&"fire_crystal").duplicate(true) as ItemDef
	earth_c.id = &"probe_earth_crystal"
	earth_c.tags.append(&"faith:earth")
	var s := _two(db, earth_c)
	var g: GridInventory = s["board"]
	g.select_faith(&"")     # 显式不奉神（没记选择时棋盘按旧规则取最后置入的信物）
	var row := _row(_tab(g), s["c"].uid)
	t.eq(row["why"], Mod232Load.W_DORMANT, "不奉神：dormant")
	t.eq(_pair(row, s["b"].uid), Mod232Load.P_DORMANT, "逐对 dormant")
	g.select_faith(&"faith:earth")
	var on := _row(_tab(g), s["c"].uid)
	t.eq(int(on["staff"]), s["b"].uid, "奉大地：给右杖")
	# 法杖带信仰、不奉神：留着通用效果仍参战，原编译照样给它装
	var earth_s := db.get_def(&"magic_staff").duplicate(true) as ItemDef
	earth_s.id = &"probe_earth_staff"
	earth_s.tags.append(&"faith:earth")
	var s2 := _two(db, null, null, earth_s)
	(s2["board"] as GridInventory).select_faith(&"")
	var tab := _tab(s2["board"])
	var row2 := _row(tab, s2["c"].uid)
	t.eq(int(row2["staff"]), s2["a"].uid, "不奉神：休眠的右杖不装，归左杖")
	t.eq(_pair(row2, s2["b"].uid), Mod232Load.P_HOLDER_DORMANT, "右杖 holder_dormant")
	t.check(BattleCompiler.compile_board(s2["board"]).item_of(s2["b"].uid) != null, "右杖仍参战（通用效果）")
	t.eq(tab["mismatch"], [], "与原编译一致")


static func run_benched(t: TestCase) -> void:
	t.begin("MOD-232 · 不参战：右杖标不参战 → 实际归左杖；界面不带参战集合时原函数仍答右杖（ui_diff）；晶石不参战谁都不给")
	var db := _db()
	var s := _two(db)
	var g: GridInventory = s["board"]
	(s["b"] as ItemInstance).set_benched(true)
	var tab := _tab(g)
	var row := _row(tab, s["c"].uid)
	t.eq(int(row["staff"]), s["a"].uid, "实际归左杖")
	t.eq(_pair(row, s["b"].uid), Mod232Load.P_HOLDER_OUT, "右杖 holder_out")
	t.eq(int(tab["ui_map"].get(s["c"].uid, -1)), s["b"].uid, "界面路径（无参战集合）仍答右杖")
	t.eq(tab["ui_diff"], [s["c"].uid], "ui_diff 列出这颗")
	var ft := _first_types(g, [s["a"].uid, s["b"].uid])
	t.eq(ft[s["a"].uid], "fire", "实战：左杖打火")
	t.eq(ft[s["b"].uid], "", "右杖不出手")
	(s["b"] as ItemInstance).set_benched(false)
	(s["c"] as ItemInstance).set_benched(true)
	var row2 := _row(_tab(g), s["c"].uid)
	t.eq(row2["why"], Mod232Load.W_OUT, "晶石不参战：crystal_out")
	t.eq(int(row2["staff"]), -1, "没装")
	var ft2 := _first_types(g, [s["a"].uid, s["b"].uid])
	t.eq([ft2[s["a"].uid], ft2[s["b"].uid]], ["physical", "physical"], "实战都物理")


static func run_two_crystals(t: TestCase) -> void:
	t.begin("MOD-232 · 两颗晶石三把杖：各归各的，每把最多按实际映射拿；映射 = 原编译")
	var db := _db()
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(7, 3), 1, false)
	var a := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(a, Vector2i(0, 0), 0)
	var b := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(b, Vector2i(3, 0), 0)
	var d := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(d, Vector2i(6, 0), 0)
	var c1 := ItemInstance.create(db.get_def(&"fire_crystal"))
	g.place(c1, Vector2i(1, 0), 0)
	var c2 := ItemInstance.create(db.get_def(&"ice_crystal"))
	g.place(c2, Vector2i(4, 0), 0)
	var tab := _tab(g)
	t.eq(tab["map"], BattleCompiler.compile_board(g).loads, "映射 = 原编译")
	t.eq(tab["mismatch"], [], "一致")
	var fed := {}
	for k in tab["map"]:
		fed[int(tab["map"][k])] = int(fed.get(int(tab["map"][k]), 0)) + 1
	t.eq(int(_row(tab, c1.uid)["staff"]), b.uid, "火晶给中杖（后放）")
	t.eq(int(_row(tab, c2.uid)["staff"]), d.uid, "冰晶给右杖（后放）")
	var ft := _first_types(g, [a.uid, b.uid, d.uid])
	t.eq([ft[a.uid], ft[b.uid], ft[d.uid]], ["physical", "fire", "ice"], "实战各打各的")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-232 · 读回：棋盘存读两轮，映射与逐对原因逐字一致；停明细只停明细，真实装载与映射不变")
	var db := _db()
	var s := _two(db)
	var g: GridInventory = s["board"]
	g.reseat(s["a"].uid)
	var before := _tab(g)
	var back := g
	for i in 2:
		back = GridInventory.from_dict(back.to_dict(), db)
		var tab := _tab(back)
		t.eq(Mod232Load.stamp(tab["map"]), Mod232Load.stamp(before["map"]), "第 %d 轮：映射一致（%s）" % [i, Mod232Load.stamp(tab["map"])])
		t.eq(str(tab["rows"]), str(before["rows"]), "第 %d 轮：逐对原因一致" % i)
	var off := _tab(g, Mod232Config.from({"load.detail": false}))
	t.eq(off["rows"], [], "停明细：不列")
	t.eq(off["map"], before["map"], "停明细：映射照给")
	t.eq(BattleCompiler.compile_board(g).loads, before["map"], "停明细：真实编译不变")
	var bad := _tab(g, Mod232Config.from({"load.detail": 1}))
	t.eq(bad["why"], "invalid", "非布尔：invalid")
	t.eq(bad["map"], before["map"], "非布尔：映射照给")
	var ft := _first_types(g, [s["a"].uid, s["b"].uid])
	t.eq([ft[s["a"].uid], ft[s["b"].uid]], ["fire", "physical"], "停明细后实战照旧")
