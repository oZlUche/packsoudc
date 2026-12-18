## MOD-87 卸货按实物身份绑定（[Mod87Bag] [Mod87Unload] [Mod87Run]），在 L2-10 原演练与原战斗上真打：
## 同件换位、另件移动仍合法并自动复核；同名替换、卸下、重复 uid、换趟、旧档缺证据只取消卸货，不换绑、不多占格；
## 单关卸货原盾、03P4照旧（开场、4 秒、6 秒）；战中不复核；查询接口；存读两轮；与原货键版（MOD-78）样例对照。
extends RefCounted

const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const U := preload("res://core/run/mod_87/mod87_unload.gd")
const B := preload("res://core/run/mod_87/mod87_bag.gd")
const U78 := preload("res://core/run/mod_78/mod78_unload.gd")


static func on() -> Mod78Config:
	return Mod78Config.from({})


static func off() -> Mod78Config:
	return Mod78Config.from({"guard.unload": false})


static func blocks(out: Dictionary) -> Array:
	var rows: Array = []
	for h in out["taken"]:
		rows.append([snappedf(StatMath.to_float(int(h["t"])), 0.01), StatMath.to_float(int(h["block"]))])
	return rows


static func _strip(out: Dictionary) -> String:
	var d := out.duplicate(true)
	for k in ["m78", "m87", "frozen"]:
		d.erase(k)
	return JSON.stringify(d)


## 背包里这件能挪去的另一处（从底行找）
static func _spot(bag: Mod87Bag, uid: int) -> Vector2i:
	var inst := bag.grid.get_item(uid)
	for y in range(Mod87Bag.SIZE.y - 1, -1, -1):
		for x in Mod87Bag.SIZE.x:
			var at := Vector2i(x, y)
			if at != inst.origin and bag.grid.can_place_item(inst, at, 0):
				return at
	return Vector2i(-1, -1)


static func _uid(bag: Mod87Bag, key: String) -> int:
	for r in bag.rows:
		if String(r["key"]) == key:
			return int(r["uid"])
	return -1


static func _setup(cards: Array = ["03S4"]) -> Array:
	var p := P.open(cards)
	var bag := B.open(p)
	var st := U.new_state()
	return [p, bag, st]


static func run_bag(t: TestCase) -> void:
	t.begin("MOD-87 · 样例背包：每件货一个实例、临时 uid 不动全局计数；查询给趟、章、版本、uid 与占格")
	var before := ItemInstance._next_uid
	var s := _setup()
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	t.eq(ItemInstance._next_uid, before, "全局 uid 计数不动")
	t.eq(bag.rows.size(), p.carried().size(), "携带几件就几个实例")
	var uids := {}
	for r in bag.rows:
		uids[int(r["uid"])] = true
	t.eq([uids.size(), int(bag.rows[0]["uid"]) >= Mod87Bag.UID_BASE], [bag.rows.size(), true], "uid 互不相同、在临时段")
	var q := bag.query(p, "steel")
	t.eq([q["trip"], q["chapter"], q["rev"], q["key"], q["rows"].size()], ["c1", 1, bag.rev, "steel", 1], "查询钢锭")
	t.eq(q["rows"][0]["cells"].size(), int(Mod87Bag.F.items().get_def(&"steel_ingot").cells_rotated(0).size()), "占格数 = 物品形状")
	t.eq(bag.query(p, "nothing")["rows"], [], "不在的货：空")


static func run_move(t: TestCase) -> void:
	t.begin("MOD-87 · 同件换位、另件移动：原件仍合法，开场自动复核通过，与原货键版逐字一致")
	var s := _setup()
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	var st: Dictionary = s[2]
	var steel := _uid(bag, "steel")
	var got := U.choose(p, on(), bag, st, steel)
	t.eq([got["ok"], got["bind"]["uid"], got["bind"]["key"], got["bind"]["trip"]], [true, steel, "steel", "c1"], "按实例绑定")
	var cells := bag.used_cells()
	t.check(bag.move(steel, _spot(bag, steel)), "同件换位")
	t.eq(U.check(p, on(), bag, st)["why"], U.OK, "换位后仍通过")
	var ore := _uid(bag, "ore")
	t.check(bag.move(ore, _spot(bag, ore)), "另一件移动")
	t.eq(U.check(p, on(), bag, st)["why"], U.OK, "另件移动后仍通过")
	t.eq(bag.used_cells(), cells, "占格总数不变")
	var st78 := U78.new_state()
	U78.choose(p, on(), st78, "steel")
	var a := U.fight(p, on(), bag, st, "a2_unload")
	var b := U78.fight(p, on(), st78, "a2_unload")
	t.eq([a["m87"]["uid"], a["m87"]["why"], a["m78"]["s4"]], [steel, U.OK, "steel"], "卸的是那一件")
	t.eq(_strip(a), _strip(b), "与 MOD-78 货键版逐字一致")
	t.eq(blocks(a).slice(0, 2), [[1.5, 7.0], [3.15, 7.0]], "开场额外格挡 2")


static func run_cancel(t: TestCase) -> void:
	t.begin("MOD-87 · 同名替换、卸下、同名捡回、重复 uid、换趟、旧档：只取消卸货，不换绑、不多占格，照常开战")
	var none := U78.fight(P.open(["03S4"]), on(), U78.new_state(), "a2_unload")
	var cases := ["replace", "drop", "pickback", "dup", "trip"]
	var want := {"replace": U.REPLACED, "drop": U.GONE, "pickback": U.REPLACED, "dup": U.DUP, "trip": U.TRIP}
	for c in cases:
		var s := _setup()
		var p: P07BrutusLoadPractice = s[0]
		var bag: Mod87Bag = s[1]
		var st: Dictionary = s[2]
		var steel := _uid(bag, "steel")
		U.choose(p, on(), bag, st, steel)
		var cells := bag.used_cells()
		match c:
			"replace":
				bag.replace_same(steel)
			"drop":
				bag.drop(p, steel)
			"pickback":
				bag.drop(p, steel)
				bag.pick(p, "steel")
			"dup":
				var d := bag.to_dict()
				(d["rows"] as Array).append((d["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == steel)[0])
				bag = Mod87Bag.from_dict(JSON.parse_string(JSON.stringify(d)))
			"trip":
				p.next_chapter()
		var plan := U.start(p, on(), bag, st)
		t.eq([plan["m87"]["why"], plan["m87"]["uid"], plan["m78"]["s4"], plan["s4_block"]], [want[c], -1, "", 0], "%s：%s，不卸" % [c, want[c]])
		if c != "drop":
			t.eq(bag.used_cells(), cells, "%s：占格不多一格" % c)
		t.eq(st["bind"]["uid"], steel, "%s：绑定不换" % c)
		if c in ["replace", "dup"]:
			t.eq(_strip(U.fight(p, on(), bag, st, "a2_unload")), _strip(none), "%s：与没选一样开战" % c)
	var s2 := _setup()
	var old := Mod87Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(s2[0], on(), U78.new_state()))))
	t.eq([U.check(old[0], old[1], old[2], old[3])["why"], (old[2] as Mod87Bag).rows.size()], [U.NO_EVIDENCE, 11], "旧档：没有实例证据 = 没选")
	var st78 := U78.new_state()
	U78.choose(s2[0], on(), st78, "steel")
	var old2 := Mod87Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(s2[0], on(), st78))))
	t.eq(U.start(old2[0], old2[1], old2[2], old2[3])["m87"]["why"], U.NO_EVIDENCE, "旧档带 MOD-78 货键绑定：不拿货键去猜配")


static func run_choose(t: TestCase) -> void:
	t.begin("MOD-87 · 选定：只读拒绝（不在、重复、原规则不认、关着）")
	var s := _setup()
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	var st: Dictionary = s[2]
	var before := JSON.stringify(st)
	t.eq(U.choose(p, on(), bag, st, 42)["why"], U.GONE, "不在背包")
	t.eq(U.choose(p, on(), bag, st, _uid(bag, "tower"))["why"], R_FIGHT(), "塔盾：原规则 fight")
	t.eq(U.choose(p, off(), bag, st, _uid(bag, "steel"))["why"], "disabled", "关着不收")
	t.eq(U.choose(P.open([]), on(), Mod87Bag.open(P.open([])), st, Mod87Bag.UID_BASE)["why"], "not_held", "没持 03S4")
	t.eq(JSON.stringify(st), before, "拒绝什么也不写")


static func R_FIGHT() -> String:
	return preload("res://core/run/faith/p07_brutus_load.gd").U_FIGHT


static func run_single_off(t: TestCase) -> void:
	t.begin("MOD-87 · 单关卸货：原盾、03P4照旧；开场、4 秒、6 秒；与货键版样例一致")
	var s := _setup(["03P4", "03S4"])
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	var st: Dictionary = s[2]
	U.choose(p, on(), bag, st, _uid(bag, "steel"))
	var e := U.fight(p, on(), bag, st, "a2_edges")
	var e0 := U.fight(p, off(), bag, st, "a2_edges")
	var st78 := U78.new_state()
	U78.choose(p, on(), st78, "steel")
	t.eq([_strip(e), _strip(e0)], [_strip(U78.fight(p, on(), st78, "a2_edges")), _strip(U78.fight(p, off(), st78, "a2_edges"))], "开、关都与货键版一致")
	var gap: Array = []
	for i in mini(blocks(e).size(), blocks(e0).size()):
		gap.append([blocks(e)[i][0], blocks(e)[i][1] - blocks(e0)[i][1]])
	t.eq(gap.slice(0, 3), [[2.0, 2.0], [4.2, 0.0], [6.4, 0.0]], "只差开场 4 秒前那下的 +2")
	t.eq([int(F.line(e0, E.A_OPEN)["p4"]), e0["frozen"]["p4_block"] > 0, e0["frozen"]["shield"]], [int(F.line(e, E.A_OPEN)["p4"]), true, e["frozen"]["shield"]], "03P4、原盾两边一样")
	t.eq([e0["m87"]["why"], e0["m78"]["skip"]], ["disabled", "disabled"], "关着记 disabled")


static func run_frozen(t: TestCase) -> void:
	t.begin("MOD-87 · 开场冻结：战中不复核、不要求确认；之后动背包不改这一份")
	var s := _setup()
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	var st: Dictionary = s[2]
	var steel := _uid(bag, "steel")
	U.choose(p, on(), bag, st, steel)
	var plan := U.start(p, on(), bag, st)
	var keep := JSON.stringify(plan)
	bag.replace_same(steel)
	t.eq(JSON.stringify(plan), keep, "替换后已冻结的一份不变")
	t.eq([plan["s4_block"], plan["m87"]["uid"]], [2, steel], "冻结的卸那一件")
	t.eq(U.start(p, on(), bag, st)["m87"]["why"], U.REPLACED, "下一场重新开场复核")
	t.check(not plan.has("confirm"), "计划里没有确认步骤")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-87 · 存读两轮：背包实例、uid、占格、绑定、复核与真打原样")
	var s := _setup()
	var p: P07BrutusLoadPractice = s[0]
	var bag: Mod87Bag = s[1]
	var st: Dictionary = s[2]
	var hide := _uid(bag, "hide")
	U.choose(p, on(), bag, st, hide)
	bag.move(hide, _spot(bag, hide))
	var cfg := Mod78Config.from({"guard.unload": true, "zz": 3})
	var want := U.fight(p, cfg, bag, st, "a2_both")
	var q := JSON.stringify(bag.query(p, "hide"))
	var cur := [p, cfg, bag, st]
	for i in 2:
		cur = Mod87Run.round_trip(cur[0], cur[1], cur[2], cur[3])
		t.eq([JSON.stringify((cur[2] as Mod87Bag).query(cur[0], "hide")), U.check(cur[0], cur[1], cur[2], cur[3])["why"], int((cur[1] as Mod78Config).unknown["zz"])],
			[q, U.OK, 3], "第 %d 轮：实例、占格、绑定仍通过" % (i + 1))
	t.eq(JSON.stringify(U.fight(cur[0], cur[1], cur[2], cur[3], "a2_both")), JSON.stringify(want), "读回后真打逐字一致")
	var h2 := _uid(cur[2], "hide")
	t.eq([(cur[2] as Mod87Bag).drop(cur[0], h2), U.check(cur[0], cur[1], cur[2], cur[3])["why"]], [P07BrutusLoadPractice.X_OK, U.GONE], "读回后卸下：gone")
