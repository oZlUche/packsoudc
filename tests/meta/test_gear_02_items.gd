## GEAR-02：渡口材料打的五件装备 —— 雪绒背心、鹿角枪、鹿角护手、霜杖、炭盒。
## 数据与配方照设计稿；背心开战清 3 层【寒冷】；枪打还有护甲的对手多一半；护手只管左右相邻的近战武器；
## 霜杖每层寒冷 +1、到 10 封顶；炭盒只管正下方那一件；带回材料才出现配方，打出来能上场
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const Ford := preload("res://tests/meta/test_map05_e_items.gd")
const Balance := preload("res://tests/run/test_gear_01_balance.gd")
const PREFIX := "gear_02"
const VEST := &"down_vest"
const PIKE := &"antler_pike"
const GUARD := &"antler_guard"
const WAND := &"frost_wand"
const BOX := &"ember_box"
const IDS: Array[StringName] = [VEST, PIKE, GUARD, WAND, BOX]
const RECIPES := {
	VEST: [{&"snow_down": 3, &"linen_bolt": 1}, "armor"],
	PIKE: [{&"white_antler": 1, &"hardwood_plank": 1}, "blade"],
	GUARD: [{&"white_antler": 1, &"steel_ingot": 1}, "shield"],
	WAND: [{&"crown_shard": 1, &"silver_ingot": 1}, "staff"],
	BOX: [{&"slowburn_wood": 2, &"copper_ingot": 1}, "trinket"],
}


static func run_def(t: TestCase) -> void:
	t.begin("GEAR-02 · 数据：五件都在、不进随机来源、说明留空；占格、重量、稀有度照设计稿")
	var db := T110._db()
	var want := {VEST: [["11", "11"], 3, 1], PIKE: [["1", "1", "1", "1"], 8, 3], GUARD: [["11", "10"], 5, 3], WAND: [["1", "1", "1"], 3, 3], BOX: [["1"], 2, 2]}
	for id in IDS:
		var d: ItemDef = db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), ItemWeight.of(d), d.rarity], ["".join(want[id][0]).count("1"), want[id][1], want[id][2]], "%s：格数、重量、稀有度" % id)
		t.check(d.is_no_random_source() and not db.ids().has(id), "%s 不在随机池" % id)
		t.eq(d.description + String(d.descriptions.get("en", "")), "", "%s 说明留空" % id)


static func run_vest(t: TestCase) -> void:
	t.begin("GEAR-02 · 雪绒背心：寒意给的开战【寒冷】先挂上，再减 3 层；不够 3 层就清光")
	var db := T110._db()
	for row: Array in [[5, 2], [3, 0], [2, 0], [0, 0]]:
		t.eq(_opening_chill(db, true, row[0]), row[1], "开战 %d 层：剩 %d 层" % row)
		t.eq(_opening_chill(db, false, row[0]), row[0], "没穿背心：%d 层都在" % row[0])


static func run_pike(t: TestCase) -> void:
	t.begin("GEAR-02 · 鹿角枪：对手还有【护甲】时 +50%，护甲没了回到原数；同一边别的武器不沾光")
	var db := T110._db()
	var r := _fight(db, [[PIKE, Vector2i(0, 0)], [&"shortsword", Vector2i(2, 0)]], 100, 14.0)
	var pike := _hits(r, 0)
	t.check(pike.size() >= 3, "打中 3 次以上（%d）" % pike.size())
	var armor := 100.0
	var seen := {}
	for e: BattleEvent in r.log:
		if e.name != BattleEvent.DAMAGE or e.side != 1:
			continue
		var base := _base_of(e)
		var from_pike: bool = e.get_int(&"uid") == r.get_meta("uids")[0]
		if from_pike:
			t.eq(_dmg(e), base * (1.5 if armor >= 1.0 else 1.0), "护甲 %.0f：这一下 %.0f" % [armor, _dmg(e)])
			seen[armor >= 1.0] = true
		else:
			t.eq(_dmg(e), base, "短剑不加")
		armor -= StatMath.to_float(e.get_int(&"absorbed"))
	t.eq(seen.size(), 2, "有护甲和没护甲都打到了")


static func run_guard(t: TestCase) -> void:
	t.begin("GEAR-02 · 鹿角护手：左右相邻的近战武器急速 +6%；上下、隔一格、远程和盾都不算")
	var db := T110._db()
	var at := Vector2i(3, 3)     # 占 (3,3) (4,3) (3,4)
	for row: Array in [
		[&"shortsword", Vector2i(2, 2), 1.06, "左边"], [&"shortsword", Vector2i(5, 1), 1.06, "右边"], [&"shortsword", Vector2i(4, 4), 1.06, "缺角那格（下排的右边）"],
		[&"shortsword", Vector2i(3, 0), 1.0, "上边"], [&"shortsword", Vector2i(3, 5), 1.0, "下边"], [&"shortsword", Vector2i(1, 2), 1.0, "隔一格"], [&"shortbow", Vector2i(5, 3), 1.0, "右边的弓"]]:
		var spec := _spec(db, [[GUARD, at], [row[0], row[1]]])
		var hasted := _item(spec, 1).stats.total_of(BattleStats.HASTE, StatMath.ONE)
		var plain := _item(_spec(db, [[row[0], row[1]]]), 0).stats.total_of(BattleStats.HASTE, StatMath.ONE)
		t.check(absf(float(hasted) / plain - float(row[2])) < 0.001, "%s：急速是原来的 %.2f 倍（要 %.2f）" % [row[3], float(hasted) / plain, row[2]])


static func run_wand(t: TestCase) -> void:
	t.begin("GEAR-02 · 霜杖：对手每层【寒冷】+1 点冰伤，到 10 封顶；自己身上的不算")
	var db := T110._db()
	for row: Array in [[0, 40], [1, 41], [6, 46], [10, 50], [25, 50]]:
		var hit := _first_wand_hit(db, row[0], 0)
		t.eq(hit, [row[1], "ice"], "对手 %d 层：%d 点冰伤" % row)
	t.eq(_first_wand_hit(db, 0, 8), [40, "ice"], "自己 8 层：不加")


static func run_box(t: TestCase) -> void:
	t.begin("GEAR-02 · 炭盒：正下方那件武器每次出手多 3 点火伤；左右、上面、下面第二件都没有")
	var db := T110._db()
	for row: Array in [[Vector2i(2, 2), true, "正下方"], [Vector2i(3, 1), false, "右边"], [Vector2i(1, 1), false, "左边"], [Vector2i(2, 3), false, "下面隔一格"]]:
		var r := _fight(db, [[&"shortsword", row[0]], [BOX, Vector2i(2, 1)]], 0, 8.0)
		var swings := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0).size()
		var fire := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_name(&"type") == DamageTypes.FIRE)
		t.check(swings >= 3, "%s：出手 %d 次" % [row[2], swings])
		t.eq(fire.size(), swings if row[1] else 0, "%s：火伤次数" % row[2])
		t.check(fire.all(func(e: BattleEvent) -> bool: return _dmg(e) == 3.0), "%s：每次 3 点" % row[2])
	var two := _fight(db, [[&"battle_axe", Vector2i(2, 1)], [&"shortsword", Vector2i(3, 1)], [BOX, Vector2i(2, 0)]], 0, 8.0)
	t.check(two.log.all(func(e: BattleEvent) -> bool: return e.name != BattleEvent.DAMAGE or e.get_name(&"type") != DamageTypes.FIRE or e.get_int(&"uid") == two.get_meta("uids")[0]), "两把并排：只有正下方那把带火")


static func run_text(t: TestCase) -> void:
	t.begin("GEAR-02 · 浮窗写得出加伤和封顶")
	var d: ItemDef = T110._db().get_def(WAND)
	var tip: Dictionary = preload("res://ui/inventory/item_tooltip.gd").describe_full(ItemInstance.create(d), null)
	t.check(String(tip["text"]).contains("最多 +10"), "霜杖的浮窗正文写出封顶")
	var line := Glossary.rule_text(d.combat.rules[0])
	t.check(line.contains("寒冷") and line.contains("+1") and line.contains("+10"), "霜杖：%s" % line)


static func run_forge(t: TestCase) -> void:
	t.begin("GEAR-02 · 铁匠铺：没带回过渡口材料看不到配方、带回后能打，产物能摆上场；卖价不过料加工钱")
	var db := T110._db()
	var all := SmithRecipeDef.load_all()
	for id in IDS:
		var r := SmithRecipeDef.find(all, StringName("smith_%s" % id))
		t.not_null(r, "有 %s 的配方" % id)
		if r == null:
			continue
		t.eq([r.output, r.inputs, r.group], [id, RECIPES[id][0], RECIPES[id][1]], "%s：料和分类" % id)
		var meta := MetaState.new()
		meta.funds = 1000
		meta.facility_levels[Smithy.ID] = 3
		t.check(not Smithy.knows(meta, r) and Smithy.can_forge(meta, r, db) != "", "%s：没带回过，打不了" % id)
		var cost := r.funds
		for m: StringName in r.inputs:
			cost += ItemValue.of(db.get_def(m)) * int(r.inputs[m])
			for i in int(r.inputs[m]):
				t.check(meta.warehouse.try_add(ItemInstance.create(db.get_def(m))), "%s 进仓库" % m)
		t.check(ItemValue.of(db.get_def(id)) < cost, "%s：卖价 %d < 料和工钱 %d" % [id, ItemValue.of(db.get_def(id)), cost])
		t.eq(Smithy.can_forge(meta, r, db), "", "%s：带回了就能打" % id)


static func frame_carry_forge_wear(t: TestCase, root: Window) -> void:
	t.begin("GEAR-02 · 正式流程：渡口局里 → 材料撤离带回 → 铁匠铺打出五件 → 从仓库拿出来摆上棋盘开战")
	var game = Ford.open_ford(t, root, PREFIX)
	if game == null:
		return
	var flow: GameFlow = game.flow
	var run: RunState = flow.run
	for i in run.board.items().duplicate():
		if not (i as ItemInstance).def.is_bag:
			run.board.remove((i as ItemInstance).uid)
	run.board.try_add(ItemInstance.create(flow.items.get_def(&"bag_leather")))
	var haul := {&"white_antler": 2, &"slowburn_wood": 2, &"snow_down": 3, &"crown_shard": 1}
	for id: StringName in haul:
		for n in int(haul[id]):
			t.check(run.board.try_add(ItemInstance.create(flow.items.get_def(id))), "%s 摆上棋盘" % id)
	run.force_extract()
	flow.resume()
	flow.finish_result()
	flow.store_all()
	for id in [&"linen_bolt", &"hardwood_plank", &"steel_ingot", &"silver_ingot", &"copper_ingot"]:
		var stock := ItemInstance.create(flow.items.get_def(id))
		stock.uid = flow.meta.allocate_uid()
		t.check(flow.meta.warehouse.try_add(stock), "%s 仓库里本来就有" % id)
	flow.meta.funds += 2000
	for id in IDS:
		t.eq(flow.forge(StringName("smith_%s" % id)), "", "铁匠铺打出 %s" % id)
	var at := {VEST: Vector2i(5, 0), PIKE: Vector2i(0, 1), GUARD: Vector2i(1, 1), WAND: Vector2i(3, 1), BOX: Vector2i(0, 0)}
	var board := GridInventory.new(Vector2i(8, 6), 1, false)
	for id in IDS:
		var made: Array = flow.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id)
		t.eq(made.size(), 1, "%s 进了仓库" % id)
		if made.size() == 1:
			flow.meta.warehouse.remove((made[0] as ItemInstance).uid)
			t.check(board.place(made[0], at[id], 0), "%s 摆上棋盘" % id)
	var spec := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(500)))
	t.eq(spec.items.size(), 5, "五件都上场")
	var r := BattleSim.run(spec, _spec(T110._db(), [], 500), _rng(), 20.0)
	t.eq(r.winner, 0, "打赢靶子")
	Ford._close(game, PREFIX)


static func run_balance(t: TestCase) -> void:
	t.begin("GEAR-02 · 和同档现有装备只换这一件，十种普通敌人各 10 场：胜场差在 10 场以内")
	var c := preload("res://tests/ui/test_node_screens.gd")._content()
	for row: Array in PAIRS:
		var mine := Balance.wins(c, row[1])
		var peer := Balance.wins(c, row[2])
		t.check(absi(mine - peer) <= 10, "%s：%d 胜，对照 %d 胜" % [row[0], mine, peer])


## [名字, 带新装备的一套, 带对照的一套]；位置写 null = 自己找地方（长枪横过来才放得下）
const PAIRS := [
	["雪绒背心 / 皮甲", [["long_spear", null], ["down_vest", Vector2i(3, 1)]], [["long_spear", null], ["leather_armor", Vector2i(3, 1)]]],
	["鹿角枪 / 决斗细剑", [["antler_pike", Vector2i.ZERO], ["round_shield", Vector2i(3, 0)]], [["duelist_rapier", Vector2i.ZERO], ["round_shield", Vector2i(3, 0)]]],
	["鹿角护手 / 反击小盾", [["shortsword", Vector2i.ZERO], ["antler_guard", Vector2i(1, 0)]], [["shortsword", Vector2i.ZERO], ["riposte_buckler", Vector2i(1, 0)]]],
	["霜杖 / 魔导杖", [["frost_wand", Vector2i.ZERO], ["round_shield", Vector2i(3, 0)]], [["magus_staff", Vector2i.ZERO], ["round_shield", Vector2i(3, 0)]]],
	["霜杖挨着寒泪 / 魔导杖挨着寒泪", [["frost_wand", Vector2i.ZERO], ["frigid_tear", Vector2i(1, 0)], ["round_shield", Vector2i(3, 0)]], [["magus_staff", Vector2i.ZERO], ["frigid_tear", Vector2i(1, 0)], ["round_shield", Vector2i(3, 0)]]],
	["炭盒 / 泄压阀", [["ember_box", Vector2i.ZERO], ["shortsword", Vector2i(0, 1)], ["round_shield", Vector2i(3, 0)]], [["relief_valve", Vector2i.ZERO], ["shortsword", Vector2i(0, 1)], ["round_shield", Vector2i(3, 0)]]],
]


## ---- 帮手 ----

static func _board(db: ItemDatabase, kit: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(8, 9), 1, false)
	for row: Array in kit:
		assert(g.place(ItemInstance.create(db.get_def(row[0])), row[1], 0), "摆不下 %s" % row[0])
	return g


static func _spec(db: ItemDatabase, kit: Array, hp: int = 3000) -> CombatantSpec:
	return BattleCompiler.compile(_board(db, kit), CompileInput.of(CombatantBaseline.with_hp(hp)))


## 第 [param i] 件的编译结果（uid 从小到大 = 摆的先后）
static func _item(spec: CombatantSpec, i: int) -> CompiledItem:
	var list := spec.items.duplicate()
	list.sort_custom(func(a: CompiledItem, b: CompiledItem) -> bool: return a.source_uid < b.source_uid)
	return list[i]


## 寒意那条开战规则（和 [ChillModule] 给的一样，没有来源道具）
static func _chill_rule(stacks: int) -> AbilityRule:
	var give := ApplyStatus.new()
	give.target = CombatEffect.Target.SELF
	give.buff = ContentLibrary.buffs().get(&"chill", null)
	give.stacks = stacks
	var r := AbilityRule.new()
	r.trigger = OnBattleStart.new()
	r.cadence = Always.new()
	r.effects.append(give)
	return r


static func _chilled(db: ItemDatabase, kit: Array, stacks: int) -> CombatantSpec:
	var input := CompileInput.of(CombatantBaseline.with_hp(3000))
	if stacks > 0:
		input.rules.append(_chill_rule(stacks))
	return BattleCompiler.compile(_board(db, kit), input)


static func _opening_chill(db: ItemDatabase, vest: bool, stacks: int) -> int:
	var kit := [[VEST, Vector2i.ZERO]] if vest else []
	var r := BattleSim.run(_chilled(db, kit, stacks), _spec(db, []), _rng(), 0.2)
	return int(r.final["sides"][0]["buffs"].get("chill", 0))


static func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


## 打一个空手的靶子（[param armor] 点护甲）
static func _fight(db: ItemDatabase, kit: Array, armor: int, sec: float) -> BattleResult:
	var foe := _spec(db, [])
	if armor > 0:
		foe.baseline.set_base(BattleStats.MAX_ARMOR, StatMath.from_float(armor))
	var spec := _spec(db, kit)
	var r := BattleSim.run(spec, foe, _rng(), sec)
	var uids := spec.items.map(func(c: CompiledItem) -> int: return c.source_uid)
	uids.sort()
	r.set_meta("uids", uids)
	return r


static func _hits(r: BattleResult, i: int) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == r.get_meta("uids")[i])


static func _dmg(e: BattleEvent) -> float:
	return StatMath.to_float(e.get_int(&"amount") + e.get_int(&"absorbed"))     # 落血的加上护甲挡掉的


## 不算枪的加成，这一下该多少
static func _base_of(e: BattleEvent) -> float:
	return StatMath.to_float(e.get_int(&"raw"))


static func _first_wand_hit(db: ItemDatabase, foe_chill: int, own_chill: int) -> Array:
	var r := BattleSim.run(_chilled(db, [[WAND, Vector2i.ZERO]], own_chill), _chilled(db, [], foe_chill), _rng(), 9.0)
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			return [roundi(_dmg(e) / (1.5 if e.get_bool(&"crit") else 1.0)), String(e.get_name(&"type"))]
	return []
