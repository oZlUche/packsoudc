## MOD-245 法杖多轮出手与晶石生效顺序（[Mod245Config] [Mod245Tap] [Mod245Cycle] [Mod245Run]）：真实魔法杖 + 火 / 冰 / 雷晶石，
## 原编译（loaded、fed_uids）+ 原 BattleSim.run_context；两种摆法各打满两轮、轮接缝的间隔与施印；空杖、一颗、三颗、旋转、
## 寒冷、未命中、耐力不够跳过；供给按场记一次；读回重编一致；关明细战果相同。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const C := preload("res://tests/battle/test_staff_cycle_175.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _board(db: ItemDatabase, left: StringName, right: StringName) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var staff := ItemInstance.create(db.get_def(&"magic_staff"))
	g.place(staff, Vector2i(2, 0), 0)
	var out := {"board": g, "staff": staff.uid}
	for pair in [[left, Vector2i(0, 0), "left"], [right, Vector2i(3, 0), "right"]]:
		if pair[0] != &"":
			var c := ItemInstance.create(db.get_def(pair[0]))
			g.place(c, pair[1], 0)
			out[pair[2]] = c.uid
	return out


static func _baseline(stamina: float = 1000.0) -> CombatantBaseline:
	var b := CombatantBaseline.with_hp(4000.0)
	b.base_stats["max_stamina"] = stamina
	b.base_stats["regen_stamina"] = 0.0
	return b


static func _spec(g: GridInventory, staff: int, stamina: float = 1000.0) -> CombatantSpec:
	var spec := BattleCompiler.compile_board(g, _baseline(stamina))
	spec.item_of(staff).stats.ensure(BattleStats.CRIT_CHANCE).base = 0
	return spec


static func _ctx(spec: CombatantSpec, foe_items: Array = []) -> BattleContext:
	var foe: CombatantSpec
	if foe_items.is_empty():
		var fi := CompileInput.new()
		fi.baseline = CombatantBaseline.with_hp(4000.0)
		foe = BattleCompiler.compile(null, fi)
	else:
		foe = H._spec(4000.0, foe_items)
	var ctx := H._battle(spec, foe, 7)
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx


## 打一场：{plan, rows, tap, ctx, spec}
static func _run(g: GridInventory, staff: int, sec: float = 6.5, stamina: float = 1000.0, foe_items: Array = [], prep: Callable = Callable(), cfg: Mod245Config = null) -> Dictionary:
	var spec := _spec(g, staff, stamina)
	var p := Mod245Cycle.plan(spec, staff)
	var ctx := _ctx(spec, foe_items)
	if prep.is_valid():
		prep.call(ctx)
	var out := Mod245Cycle.fight(ctx, sec, [[0, staff, p]], cfg)
	var tap: Mod245Tap = out["tap"]
	return {"plan": p, "rows": Mod245Cycle.of_staff(tap, 0, staff) if tap != null else [], "tap": tap, "ctx": ctx, "spec": spec}


static func _types(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String((r["damage"] as Dictionary)["type"]) if r["damage"] != null else "")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-245 · 开关：缺省开，关 / 非布尔只停明细，未知键留着，存读")
	t.eq(Mod245Config.from({}).why(), "", "缺省开")
	t.eq(Mod245Config.from({"wand.detail": false}).why(), "off", "关")
	t.eq(Mod245Config.from({"wand.detail": 1}).why(), "invalid", "非布尔")
	t.eq(Mod245Run.restore(Mod245Run.save(Mod245Config.from({"wand.detail": false}))).why(), "off", "存读")
	t.eq(Mod245Run.restore({}).why(), "", "旧档：开")


static func run_two_layouts(t: TestCase) -> void:
	t.begin("MOD-245 · 两颗两种摆法各打满两轮：读的晶石 = 编译表那颗；轮内走单次、轮末走总冷却；接缝间隔 = 末下的总冷却；施印跟晶石")
	var db := _db()
	for layout in [[&"fire_crystal", &"ice_crystal"], [&"ice_crystal", &"fire_crystal"]]:
		var b := _board(db, layout[0], layout[1])
		var r := _run(b["board"], b["staff"])
		var p: Dictionary = r["plan"]
		var rows: Array = r["rows"]
		var tag := "%s 左 / %s 右" % [layout[0], layout[1]]
		t.eq(p["loaded"].map(func(l: Dictionary) -> int: return int(l["uid"])), [b["right"], b["left"]], tag + "：编译表右先左后（顺时针）")
		t.eq(int(p["steps"]), 2, tag + "：一轮两下")
		t.check(Mod245Cycle.of_round(rows, 2).size() == 2, tag + "：打满两轮（%d 下）" % rows.size())
		t.eq(Mod245Cycle.check(rows, p), [], tag + "：逐下对账无差")
		t.eq(_types(rows.slice(0, 4)), [String(p["loaded"][0]["type"]), String(p["loaded"][1]["type"]), String(p["loaded"][0]["type"]), String(p["loaded"][1]["type"])], tag + "：类型按表轮")
		t.eq(rows.slice(0, 4).map(func(x: Dictionary) -> String: return String(x["cd_kind"])), ["step", "total", "step", "total"], tag + "：单次 / 总 交替")
		t.eq(int(rows[0]["cd"]), int(p["step_cd"]), tag + "：首下单次冷却 = 编译的 step_cd")
		var seams := Mod245Cycle.seams(rows)
		t.check(seams.size() >= 1, tag + "：有轮接缝")
		if seams.size() >= 1:
			t.eq(int(seams[0]["gap"]), int(rows[1]["cd"]), tag + "：接缝间隔 = 首轮末下的冷却")
			t.eq(String(seams[0]["cd_kind"]), "total", tag + "：接缝走总冷却")
		t.check(rows[0]["mark"] != null, tag + "：首下打中施印 %s" % [rows[0]["mark"]])
		if rows[0]["mark"] != null:
			t.eq(String(rows[0]["mark"]["buff"]), String(p["loaded"][0]["mark"]), tag + "：施的是这颗的元素")
		var fire_seq := int(rows[0]["fire_seq"])
		var ev: BattleEvent = null
		for e in (r["ctx"] as BattleContext).log:
			if (e as BattleEvent).seq == fire_seq:
				ev = e
		t.check(ev != null and ev.name == BattleEvent.ITEM_FIRED and ev.get_int(&"uid") == int(b["staff"]), tag + "：fire_seq 指向这一下的出手事件")
		t.eq(Mod245Cycle.at_fire(r["tap"], fire_seq), [rows[0]], tag + "：按出手查回")


static func run_empty_one(t: TestCase) -> void:
	t.begin("MOD-245 · 空杖（木棍）与一颗：一轮一下、每下都走总冷却；空杖不读晶石、不施印")
	var db := _db()
	var b := _board(db, &"", &"")
	var r := _run(b["board"], b["staff"], 4.5)
	var rows: Array = r["rows"]
	t.check(rows.size() >= 2, "木棍打了几下（%d）" % rows.size())
	t.eq(rows.filter(func(x: Dictionary) -> bool: return int(x["crystal"]) != 0 or x["mark"] != null or String(x["cd_kind"]) != "total"), [], "木棍：不读晶石、不施印、都是总冷却")
	t.eq(int(rows[0]["cd"]), int(r["plan"]["total_cd"]), "木棍：冷却 = 总冷却")
	t.eq(int(rows[1]["round"]), 2, "每下一轮")
	b = _board(db, &"fire_crystal", &"")
	r = _run(b["board"], b["staff"], 4.5)
	rows = r["rows"]
	t.eq(rows.filter(func(x: Dictionary) -> bool: return String(x["cd_kind"]) != "total" or int(x["crystal"]) != int(b["left"])), [], "一颗：每下都读它、都是总冷却")
	t.eq(Mod245Cycle.check(rows, r["plan"]), [], "一颗：对账无差")


static func run_three_rotated(t: TestCase) -> void:
	t.begin("MOD-245 · 三颗、法杖旋转：表按占格方位顺时针（与旋转后的实际位置一致），三下一轮，两轮对账")
	var db := _db()
	for rot in [0, 1]:
		ItemInstance.reset_uid_counter()
		var g := GridInventory.new(Vector2i(7, 7), 1, false)
		var staff := ItemInstance.create(C._probe_staff(db))
		var at := Vector2i(2, 2)
		t.check(g.place(staff, at, rot), "rot %d：法杖放下" % rot)
		var slots: Array[Vector2i] = staff.absolute_cells(staff.def.adjacency.load_cells)
		var ids := [&"lightning_crystal", &"fire_crystal", &"ice_crystal"]
		var placed: Array = []
		for slot in slots:
			if placed.size() >= 3:
				break
			var c := ItemInstance.create(db.get_def(ids[placed.size()]))
			if g.place(c, slot, 0):
				placed.append([c.uid, slot])
		t.eq(placed.size(), 3, "rot %d：三颗放上" % rot)
		# 独立算顺时针：以法杖占格中心为原点，从 12 点起
		var cells: Array = staff.absolute_cells(staff.def.shape.cells)
		var cx := 0.0
		var cy := 0.0
		for c in cells:
			cx += (c as Vector2i).x + 0.5
			cy += (c as Vector2i).y + 0.5
		cx /= cells.size()
		cy /= cells.size()
		placed.sort_custom(func(a: Array, b2: Array) -> bool:
			var va := fposmod(atan2((a[1] as Vector2i).x + 0.5 - cx, -((a[1] as Vector2i).y + 0.5 - cy)), TAU)
			var vb := fposmod(atan2((b2[1] as Vector2i).x + 0.5 - cx, -((b2[1] as Vector2i).y + 0.5 - cy)), TAU)
			return va < vb)
		var r := _run(g, staff.uid, 8.0)
		t.eq(r["plan"]["loaded"].map(func(l: Dictionary) -> int: return int(l["uid"])), placed.map(func(x: Array) -> int: return int(x[0])), "rot %d：表 = 顺时针" % rot)
		var rows: Array = r["rows"]
		t.check(Mod245Cycle.of_round(rows, 2).size() == 3, "rot %d：两轮各三下（%d）" % [rot, rows.size()])
		t.eq(Mod245Cycle.check(rows, r["plan"]), [], "rot %d：对账无差" % rot)
		t.eq(rows.slice(0, 3).map(func(x: Dictionary) -> String: return String(x["cd_kind"])), ["step", "step", "total"], "rot %d：单次、单次、总" % rot)


static func run_chill(t: TestCase) -> void:
	t.begin("MOD-245 · 寒冷：开战前身上寒冷 → 头几下的冷却被拉长（单次、总都吃），种类不变；对账照样无差")
	var db := _db()
	var b := _board(db, &"fire_crystal", &"ice_crystal")
	var plain := _run(b["board"], b["staff"])
	var cold := _run(b["board"], b["staff"], 6.5, 1000.0, [], func(ctx: BattleContext) -> void:
		var rc := RuleContext.create(ctx, ctx.sides[1], null)
		ApplyStatus.give(rc, ctx.sides[0], ContentLibrary.buffs()[&"chill"], 3))
	var a: Array = plain["rows"]
	var c: Array = cold["rows"]
	t.check(int(c[0]["cd"]) > int(a[0]["cd"]), "首下单次冷却 %d > %d" % [int(c[0]["cd"]), int(a[0]["cd"])])
	t.eq(String(c[0]["cd_kind"]), "step", "种类仍是单次")
	t.check(int(c[1]["cd"]) >= int(a[1]["cd"]), "轮末总冷却也不短（%d ≥ %d）" % [int(c[1]["cd"]), int(a[1]["cd"])])
	t.eq(Mod245Cycle.check(c, cold["plan"]), [], "对账无差")


static func run_miss_and_skip(t: TestCase) -> void:
	t.begin("MOD-245 · 未命中不施印、不误报；耐力不够跳过的那下不记行（不误报命中），供给按场记一次")
	var db := _db()
	var b := _board(db, &"fire_crystal", &"ice_crystal")
	var tr_ := OnBeforeDamage.new()
	tr_.direction = DamageTrigger.Direction.TAKEN
	var md := ModifyDamage.new()
	md.cancel = true
	var wall := H._compiled(99, "wall", {}, [H._rule(tr_, Always.new(), [md])])
	var r := _run(b["board"], b["staff"], 6.5, 1000.0, [wall])
	var rows: Array = r["rows"]
	t.check(rows.size() >= 4, "照样出手（%d 下）" % rows.size())
	t.eq(rows.filter(func(x: Dictionary) -> bool: return Mod245Cycle.landed(x) or x["mark"] != null), [], "全被取消：没有命中、没有施印")
	t.eq(Mod245Cycle.check(rows, r["plan"]), [], "对账无差（不误报）")
	t.eq((r["ctx"] as BattleContext).sides[1].stacks_of(&"chill") + (r["ctx"] as BattleContext).sides[1].stacks_of(&"scorch"), 0, "对手身上没印")

	# 装着晶石的法杖不耗耐力（原 free_when_loaded）：跳过用木棍看
	var stick := _board(db, &"", &"")
	var poor := _run(stick["board"], stick["staff"], 6.5, 13.0)
	var prow: Array = poor["rows"]
	t.eq(prow.size(), 2, "耐力 13、每下 6：只出手两下")
	var skips := 0
	for e in (poor["ctx"] as BattleContext).log:
		if (e as BattleEvent).name == BattleEvent.ITEM_SKIPPED and (e as BattleEvent).side == 0:
			skips += 1
	t.check(skips >= 1, "之后是跳过（%d 次）" % skips)
	t.eq(Mod245Cycle.check(prow, poor["plan"]), [], "跳过的不进行、对账无差")
	t.eq(r["plan"]["fed"], [b["right"], b["left"]] if r["spec"].fed_uids[0] == b["right"] else [b["left"], b["right"]], "两颗都记 fed")
	t.eq((r["spec"] as CombatantSpec).fed_uids.size(), 2, "打了 %d 下，fed 仍各一次（按场）" % rows.size())


static func run_reload_off(t: TestCase) -> void:
	t.begin("MOD-245 · 读回重编：表、步数、冷却一致；关 / 非布尔：事件序列与战果与开着时相同，不挂旁听")
	var db := _db()
	var b := _board(db, &"fire_crystal", &"ice_crystal")
	var p0 := Mod245Cycle.plan(_spec(b["board"], b["staff"]), b["staff"])
	var back := GridInventory.from_dict((b["board"] as GridInventory).to_dict(), db)
	var p1 := Mod245Cycle.plan(_spec(back, b["staff"]), b["staff"])
	t.eq(JSON.stringify(p1), JSON.stringify(p0), "读回重编一致")
	var sigs: Array = []
	for cfg in [null, Mod245Config.from({"wand.detail": false}), Mod245Config.from({"wand.detail": "x"})]:
		var r := _run(b["board"], b["staff"], 6.5, 1000.0, [], Callable(), cfg)
		var ctx: BattleContext = r["ctx"]
		var s: Array = []
		for e in ctx.log:
			s.append([String((e as BattleEvent).name), (e as BattleEvent).time, JSON.stringify((e as BattleEvent).payload)])
		sigs.append([s, ctx.sides[0].resources.current(BattleStats.RES_HP), ctx.sides[1].resources.current(BattleStats.RES_HP), r["tap"] == null])
	t.eq(sigs[1].slice(0, 3), sigs[0].slice(0, 3), "关：日志与双方生命相同")
	t.eq(sigs[2].slice(0, 3), sigs[0].slice(0, 3), "非布尔：相同")
	t.eq([sigs[0][3], sigs[1][3], sigs[2][3]], [false, true, true], "关 / 非布尔不挂旁听")
