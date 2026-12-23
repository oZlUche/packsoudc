## TRINKET-01：八件饰物 —— 数值与设计稿一致、能搜到买到；看摆法的五件挪一下马上重算，看时间的三件按时来去；敌人带着不出错
extends RefCounted

## id → [占格, 稀有度, 重量, 材质]
const SHEET := {
	"tuning_fork": [1, 2, 1, "metal"],
	"lead_bob": [1, 1, 6, "metal"],
	"blank_clasp": [1, 2, 1, "cloth"],
	"candle_stub": [1, 1, 1, "herb"],
	"slow_sand": [1, 2, 2, "clay"],
	"twin_knot": [2, 3, 1, "cloth"],
	"cracked_bell": [1, 2, 2, "metal"],
	"counting_rods": [3, 3, 1, "bone"],
}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## [param rows] = [id, 列, 行]（可带第四项朝向）
static func _board(db: ItemDatabase, rows: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(8, 6), 1, false)
	for r: Array in rows:
		if not g.place(ItemInstance.create(db.get_def(StringName(String(r[0])))), Vector2i(r[1], r[2]), int(r[3]) if r.size() > 3 else 0):
			push_error("摆不下 %s" % [r])
	return g


static func _uids(g: GridInventory, id: String) -> Array[int]:
	var out: Array[int] = []
	for raw in g.items():
		if String((raw as ItemInstance).def.id) == id:
			out.append((raw as ItemInstance).uid)
	return out


## 每一把 [param id] 的 [param stat] 比同一件单独摆多了百分之几
static func _gain(db: ItemDatabase, g: GridInventory, id: String, stat: StringName) -> Array[int]:
	var alone := _board(db, [[id, 0, 0]])
	var base := BattleCompiler.compile_board(alone).stats_of(_uids(alone, id)[0]).total_of(stat, StatMath.ONE)
	var out: Array[int] = []
	var spec := BattleCompiler.compile_board(g)
	for uid in _uids(g, id):
		out.append(roundi((float(spec.stats_of(uid).total_of(stat, StatMath.ONE)) / base - 1.0) * 100.0))
	return out


static func _fight(mine: GridInventory, theirs: GridInventory, sec: float) -> BattleResult:
	var inp := CompileInput.new()
	inp.baseline_mods.append(StatModifier.make(&"regen_stamina", StatModifier.Mode.ADD, 50.0))     # 耐力管够，才看得出快慢
	var a := BattleCompiler.compile(mine, inp)
	var b := BattleCompiler.compile(theirs, inp)
	a.max_hp = StatMath.from_float(9000.0)
	b.max_hp = StatMath.from_float(9000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return BattleSim.run(a, b, rng, sec)


static func run_sheet(t: TestCase) -> void:
	t.begin("TRINKET-01 · 八件的占格、稀有度、重量、材质；说明留空；都在随机来源里、有估价")
	var db := _db()
	for id: String in SHEET:
		var d := db.get_def(StringName(id))
		t.not_null(d, id)
		if d == null:
			continue
		t.eq([d.cell_count(), d.rarity, ItemWeight.of(d), d.material], SHEET[id], id)
		t.eq([d.description, d.has_tag(&"trinket"), d.has_effect()], ["", true, true], id)
		t.check(ItemValue.of(d) > 0, "%s 有估价" % id)
	t.eq(db.ids_where(func(d: ItemDef) -> bool: return SHEET.has(String(d.id))).size(), SHEET.size(), "随机来源的候选里八件都在")


static func run_fork(t: TestCase) -> void:
	t.begin("TRINKET-01 · 音叉：两边原本间隔相近才给，挪开一把马上没有")
	var db := _db()
	var g := _board(db, [["knife", 0, 0], ["tuning_fork", 1, 0], ["knife", 2, 0]])
	t.eq(_gain(db, g, "knife", BattleStats.HASTE), [25, 25] as Array[int], "两把同速的都 +25%")
	var far := g.remove(_uids(g, "knife")[1])
	t.eq(_gain(db, g, "knife", BattleStats.HASTE), [0] as Array[int], "只剩一边：没有")
	g.place(far, Vector2i(5, 3))
	t.eq(_gain(db, g, "knife", BattleStats.HASTE), [0, 0] as Array[int], "另一把不挨着：没有")
	var odd := _board(db, [["knife", 0, 0], ["tuning_fork", 1, 0], ["greatsword", 2, 0]])
	t.check(absf(AdjacencyProfile.tempo_of(db.get_def(&"knife")) - AdjacencyProfile.tempo_of(db.get_def(&"greatsword"))) >= 0.3, "刀和大剑原本的间隔差得多")
	t.eq(_gain(db, odd, "knife", BattleStats.HASTE), [0] as Array[int], "一快一慢：没有")


static func run_knot(t: TestCase) -> void:
	t.begin("TRINKET-01 · 双股结：两头同名才给伤害；竖着放时看上下")
	var db := _db()
	t.eq(_gain(db, _board(db, [["knife", 0, 0], ["twin_knot", 1, 0], ["knife", 3, 0]]), "knife", BattleStats.DAMAGE), [30, 30] as Array[int], "两头同名 +30%")
	t.eq(_gain(db, _board(db, [["knife", 0, 0], ["twin_knot", 1, 0], ["shortsword", 3, 0]]), "knife", BattleStats.DAMAGE), [0] as Array[int], "两头不同名：没有")
	t.eq(_gain(db, _board(db, [["knife", 0, 0], ["twin_knot", 1, 0, 1], ["knife", 2, 0]]), "knife", BattleStats.DAMAGE), [0, 0] as Array[int], "结转成竖的，左右两把就不算")


static func run_bob(t: TestCase) -> void:
	t.begin("TRINKET-01 · 铅坠：正上方那把 +35% 伤害、−8% 急速，旁边的没有")
	var db := _db()
	var g := _board(db, [["knife", 2, 0], ["lead_bob", 2, 2], ["knife", 5, 0]])
	t.eq([_gain(db, g, "knife", BattleStats.DAMAGE), _gain(db, g, "knife", BattleStats.HASTE)], [[35, 0], [-8, 0]], "只有正上方那把")


static func run_clasp(t: TestCase) -> void:
	t.begin("TRINKET-01 · 留白扣：四周每空一格耐力回复 +1，棋盘外和占着的不算；说明写现在几格")
	var db := _db()
	var regen := func(g: GridInventory) -> float:
		return StatMath.to_float(BattleCompiler.compile_board(g).stats_of(_uids(g, "blank_clasp")[0]).total_of(&"regen_stamina"))
	var open := _board(db, [["blank_clasp", 3, 3]])
	t.eq(snappedf(regen.call(open), 0.1), 4.0, "四面全空")
	t.eq(snappedf(regen.call(_board(db, [["blank_clasp", 0, 0]])), 0.1), 2.0, "角上只有两面在棋盘里")
	t.eq(snappedf(regen.call(_board(db, [["blank_clasp", 3, 3], ["lead_bob", 2, 3]])), 0.1), 3.0, "占了一面")
	var line := db.get_def(&"blank_clasp").weapon_auras[0].describe(open, _uids(open, "blank_clasp")[0])
	t.check(line.contains("现在 4 格") and line.contains("+4"), "说明带现在的格数和合计：%s" % line)


static func run_rods(t: TestCase) -> void:
	t.begin("TRINKET-01 · 算筹：每种不同的材质全部武器 +5% 伤害，同材质只算一次")
	var db := _db()
	var one := _board(db, [["counting_rods", 0, 0], ["knife", 0, 1]])     # 骨、金属
	t.eq(_gain(db, one, "knife", BattleStats.DAMAGE), [10] as Array[int], "两种 +10%")
	one.place(ItemInstance.create(db.get_def(&"lead_bob")), Vector2i(7, 5))
	t.eq(_gain(db, one, "knife", BattleStats.DAMAGE), [10] as Array[int], "再来一件金属，不变")
	one.place(ItemInstance.create(db.get_def(&"slow_sand")), Vector2i(7, 4))
	t.eq(_gain(db, one, "knife", BattleStats.DAMAGE), [15] as Array[int], "多一种陶 +15%")


static func _spans(res: BattleResult, id: String) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.side == 0 and String(e.payload.get("buff", "")) == id and e.name in [BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED]:
			out.append([e.name == BattleEvent.STATUS_STACKED, snappedf(StatMath.to_float(e.time), 0.1)])
	return out


static func run_clock(t: TestCase) -> void:
	t.begin("TRINKET-01 · 蜡烛头亮 12 秒就灭，慢沙瓶 15 秒后一直快；只动武器")
	var db := _db()
	var foe := _board(db, [["leather_armor", 0, 0]])
	var knife := _board(db, [["knife", 0, 0]])
	var candle := _board(db, [["knife", 0, 0], ["candle_stub", 5, 5]])
	var res := _fight(candle, foe, 30.0)
	t.eq(_spans(res, "candle_light"), [[true, 0.0], [false, 12.0]], "开战亮、12 秒灭，只有一次")
	var hits := func(r: BattleResult, g: GridInventory, from: float, to: float) -> Array:
		return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == _uids(g, "knife")[0] and StatMath.to_float(e.time) > from and StatMath.to_float(e.time) <= to)
	var sand := _board(db, [["knife", 0, 0], ["slow_sand", 5, 5]])
	var slow := _fight(sand, foe, 60.0)
	var plain := _fight(knife, foe, 60.0)
	t.eq(_spans(slow, "slow_sand"), [[true, 15.0]], "15 秒来，不走")
	t.eq(hits.call(slow, sand, 0.0, 15.0).size(), hits.call(plain, knife, 0.0, 15.0).size(), "15 秒前一样快")
	t.check(hits.call(slow, sand, 15.0, 60.0).size() > hits.call(plain, knife, 15.0, 60.0).size(), "15 秒后出手更多")
	var buff := load("res://data/buffs/candle_light.tres") as BuffDef
	t.check(buff.weapons_only and Glossary.describe_buff(buff).contains("武器"), "说明写明只管武器：%s" % Glossary.describe_buff(buff))


static func run_bell(t: TestCase) -> void:
	t.begin("TRINKET-01 · 裂铃：护甲第一次归零，对手每把武器停 2.5 秒，一场一次")
	var db := _db()
	var mine := _board(db, [["leather_armor", 0, 0], ["cracked_bell", 7, 5]])
	var bare := _board(db, [["leather_armor", 0, 0]])
	var foe := _board(db, [["greatsword", 0, 0], ["knife", 5, 0], ["leather_armor", 0, 3]])
	var res := _fight(mine, foe, 60.0)
	var rings := res.log.filter(func(e: BattleEvent) -> bool: return String(e.payload.get("effect", "")) == StaggerWeapons.EFFECT)
	t.eq(rings.size(), 1, "只响一次")
	if rings.is_empty():
		return
	var ring := rings[0] as BattleEvent
	var held: Array = ring.payload["targets"]
	held.sort()
	var want := _uids(foe, "greatsword") + _uids(foe, "knife")
	want.sort()
	t.eq(held, want, "停的是两把武器，皮甲不算")
	var next := func(r: BattleResult) -> float:
		for raw in r.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == _uids(foe, "knife")[0] and e.time > ring.time:
				return StatMath.to_float(e.time)
		return -1.0
	t.eq(snappedf(float(next.call(res)) - float(next.call(_fight(bare, foe, 60.0))), 0.1), 2.5, "小刀的下一刀晚了 2.5 秒")


static func run_enemy(t: TestCase) -> void:
	t.begin("TRINKET-01 · 对手带着八件照样打得完，结果可复现")
	var db := _db()
	var rows: Array = [["knife", 0, 0], ["leather_armor", 5, 0]]
	var i := 0
	for id: String in SHEET:
		rows.append([id, (i % 2) * 4, 3 + i / 2] if i < 6 else [id, 1 + (i - 6) * 3 if i == 6 else 1, 1 if i == 6 else 2])
		i += 1
	var foe := _board(db, rows)
	for wild in [false, true]:
		var inp := CompileInput.new()
		inp.wild = wild
		var fights: Array = []
		for n in 2:
			var a := BattleCompiler.compile_board(_board(db, [["shortsword", 0, 0]]))
			var b := BattleCompiler.compile(foe, inp)
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			fights.append(BattleSim.run(a, b, rng, 90.0).log.size())
		t.check(fights[0] > 0 and fights[0] == fights[1], "魔兽持有 = %s：%s" % [wild, fights])


static func run_marks(t: TestCase) -> void:
	t.begin("TRINKET-01 · 摆的时候看得见成没成：凑成一对两格才亮")
	var db := _db()
	var view := InventoryView.new()
	view.inventory = _board(db, [["knife", 0, 0], ["tuning_fork", 1, 0], ["knife", 2, 0]])
	t.eq((view.link_marks()["marks"] as Dictionary).size(), 2, "同速：两格都亮")
	view.inventory = _board(db, [["knife", 0, 0], ["tuning_fork", 1, 0], ["greatsword", 2, 0]])
	t.eq((view.link_marks()["marks"] as Dictionary).size(), 0, "一快一慢：都不亮")
	view.free()
	for id in ["tuning_fork", "twin_knot"]:
		t.check(AdjacencyText.grant(db.get_def(StringName(id)).adjacency) != "", "%s 有说明" % id)
