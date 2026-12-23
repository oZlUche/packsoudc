## ARMOR-01：六件护甲、两面盾 —— 数值与设计稿一致、能搜到买到；自回护甲、护甲归零、挨打掉甲、全体武器急速、对远程格挡、格挡五次反击
extends RefCounted

## id → [占格, 稀有度, 重量, 材质, 属性]
const SHEET := {
	"quilted_coat": [6, 1, 3, "cloth", {"max_armor": 98, "regen_stamina": 3}],
	"bark_vest": [4, 1, 3, "wood", {"max_armor": 88}],
	"bone_harness": [6, 2, 5, "bone", {"max_armor": 130}],
	"glazed_scale": [6, 2, 7, "clay", {"max_armor": 200}],
	"runecloth_robe": [6, 3, 2, "cloth", {"max_armor": 145}],
	"stone_mantle": [8, 3, 14, "stone", {"max_armor": 320}],
	"wicker_shield": [4, 1, 2, "wood", {"block": 4, "block_ranged": 4}],
	"mirror_shield": [4, 3, 5, "gem", {"block": 6}],
}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _board(db: ItemDatabase, ids: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(12, 6), 1, false)
	for id: String in ids:
		if not g.try_add(ItemInstance.create(db.get_def(StringName(id))), true):
			push_error("摆不下 %s" % id)
	return g


static func _uid(g: GridInventory, id: String) -> int:
	for raw in g.items():
		if String((raw as ItemInstance).def.id) == id:
			return (raw as ItemInstance).uid
	return 0


static func _haste(g: GridInventory, id: String) -> float:
	return StatMath.to_float(BattleCompiler.compile_board(g).stats_of(_uid(g, id)).total_of(BattleStats.HASTE, StatMath.ONE))


static func _fight(mine: GridInventory, theirs: GridInventory, sec: float) -> BattleResult:
	var a := BattleCompiler.compile_board(mine)
	var b := BattleCompiler.compile_board(theirs)
	a.max_hp = StatMath.from_float(4000.0)
	b.max_hp = StatMath.from_float(4000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return BattleSim.run(a, b, rng, sec)


static func _hits(res: BattleResult, side: int, uid: int) -> Array:
	return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == side and e.get_int(&"uid") == uid)


## [param side] 的护甲变化里，由 [param uid] 那件引起的 [时刻, 点数]
static func _armor_moves(res: BattleResult, side: int, uid: int) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_int(&"uid") == uid and int(e.payload.get("target_side", -1)) == side and String(e.payload.get("key", "")) == "armor":
			out.append([snappedf(StatMath.to_float(e.time), 0.01), roundi(StatMath.to_float(e.get_int(&"amount")))])
	return out


static func run_sheet(t: TestCase) -> void:
	t.begin("ARMOR-01 · 八件的占格、稀有度、重量、材质和数值；说明留空；不标「不进随机来源」")
	var db := _db()
	for id: String in SHEET:
		var d := db.get_def(StringName(id))
		t.not_null(d, id)
		if d == null:
			continue
		var want: Array = SHEET[id]
		t.eq([d.cell_count(), d.rarity, ItemWeight.of(d), d.material], want.slice(0, 4), id)
		for key: String in want[4]:
			t.eq(float(d.combat.base_stats.get(key, 0.0)), float(want[4][key]), "%s 的 %s" % [id, key])
		t.eq([d.description, d.has_tag(&"no_random_source"), d.has_effect()], ["", false, true], "%s：说明空、能随机出" % id)


static func run_sources(t: TestCase) -> void:
	t.begin("ARMOR-01 · 八件都在搜索的随机池里，有估价（搜索、商店都从这份候选里抽）")
	var db := _db()
	var pool := db.ids_where(func(d: ItemDef) -> bool: return SHEET.has(String(d.id)))
	t.eq(pool.size(), SHEET.size(), "随机来源的候选里八件都在：%s" % [pool])
	for id: String in SHEET:
		t.check(ItemValue.of(db.get_def(StringName(id))) > 0, "%s 有估价" % id)


static func run_bark(t: TestCase) -> void:
	t.begin("ARMOR-01 · 树皮背心每 5 秒补 8 点护甲，不超过上限")
	var db := _db()
	var g := _board(db, ["bark_vest"])
	var moves := _armor_moves(_fight(g, _board(db, ["shortsword"]), 11.0), 0, _uid(g, "bark_vest"))
	t.eq(moves, [[5.0, 8], [10.0, 8]], "5 秒、10 秒各补一次")
	t.eq(_armor_moves(_fight(g, _board(db, []), 11.0), 0, _uid(g, "bark_vest")), [], "没掉护甲：不补")


static func run_harness(t: TestCase) -> void:
	t.begin("ARMOR-01 · 骨片甲：护甲第一次被打空时给对手 8 层流血，只有一次")
	var db := _db()
	var g := _board(db, ["bone_harness", "bark_vest"])     # 树皮背心把护甲补回来，好让它再空一次
	var res := _fight(g, _board(db, ["steel_greatsword", "steel_greatsword"]), 40.0)
	var bleeds := res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.payload.get("buff", e.payload.get("id", ""))) == "bleed")
	t.eq(bleeds.size(), 1, "只施加一次")
	var empties := res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and String(e.payload.get("key", "")) == "armor" and int(e.payload["current"]) == 0)
	t.check(empties.size() >= 2, "护甲空了 %d 次" % empties.size())
	if not bleeds.is_empty() and not empties.is_empty():
		t.eq((bleeds[0] as BattleEvent).time, (empties[0] as BattleEvent).time, "就在第一次空的那一刻")


static func run_glazed(t: TestCase) -> void:
	t.begin("ARMOR-01 · 釉片甲：每挨一下攻击另掉 3 点护甲，流血这类不算")
	var db := _db()
	var g := _board(db, ["glazed_scale"])
	var foe := _board(db, ["knife"])
	var res := _fight(g, foe, 6.0)
	var hits := _hits(res, 0, _uid(foe, "knife"))
	var moves := _armor_moves(res, 0, _uid(g, "glazed_scale"))
	t.check(hits.size() >= 3, "挨了 %d 下" % hits.size())
	t.eq(moves.map(func(m: Array) -> int: return m[1]), hits.map(func(_h: BattleEvent) -> int: return -3), "一下一次")


static func run_auras(t: TestCase) -> void:
	t.begin("ARMOR-01 · 石板披甲：每把武器急速 −10%；符线长袍：法杖和带元素的武器急速 +15%，另加耐力回复 6；拿走就没有，不影响别的东西")
	var db := _db()
	var kit := ["shortsword", "flame_fang", "magic_staff", "bandage"]
	var none := kit.map(func(id: String) -> float: return _haste(_board(db, kit), id))
	var stone := kit.map(func(id: String) -> float: return _haste(_board(db, kit + ["stone_mantle"]), id))
	var robe := kit.map(func(id: String) -> float: return _haste(_board(db, kit + ["runecloth_robe"]), id))
	var diff := func(a: Array, b: Array) -> Array: return range(a.size()).map(func(i: int) -> int: return roundi((float(a[i]) - float(b[i])) * 100.0))
	t.eq(diff.call(stone, none), [-10, -10, -10, 0], "石板披甲")
	t.eq(diff.call(robe, none), [0, 15, 15, 0], "符线长袍：短剑没有元素，不加")
	var regen := _fight(_board(db, ["runecloth_robe"]), _board(db, ["bandage"]), 1.0).log.filter(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.AXIS_SHIFTED and e.side == 0 and String(e.payload.get("axis", "")) == "regen_stamina")
	t.eq(regen.map(func(e: BattleEvent) -> int: return e.get_int(&"delta")), [6], "符线长袍：开战耐力回复 +6")
	var lines := String(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"stone_mantle"))).body)
	t.check(lines.contains("你的全部武器"), "悬浮窗写出给谁")


static func run_wicker(t: TestCase) -> void:
	t.begin("ARMOR-01 · 藤牌：挨弓弩时格挡 8，挨刀剑时 4；和别的盾只算最高的一面，挡的是哪面记对")
	var db := _db()
	var blocked := func(mine: Array, weapon: String) -> Array:
		var g := _board(db, mine)
		var foe := _board(db, [weapon])
		var hits := _hits(_fight(g, foe, 12.0), 0, _uid(foe, weapon))
		var e := hits[0] as BattleEvent
		var by := g.get_item(e.get_int(DamageResolver.BLOCK_UID))
		return [roundi(StatMath.to_float(e.get_int(&"block"))), String(by.def.id) if by != null else ""]
	t.eq(blocked.call(["wicker_shield"], "longbow"), [8, "wicker_shield"], "长弓")
	t.eq(blocked.call(["wicker_shield"], "steel_greatsword"), [4, "wicker_shield"], "双手大剑")
	t.eq(blocked.call(["wicker_shield", "round_shield"], "longbow"), [8, "wicker_shield"], "和圆盾一起，挨弓：藤牌高")
	t.eq(blocked.call(["wicker_shield", "round_shield"], "steel_greatsword"), [5, "round_shield"], "挨剑：圆盾高")
	t.eq(blocked.call(["wicker_shield", "legion_tower_shield"], "longbow"), [12, "legion_tower_shield"], "塔盾更高：照塔盾")


static func run_mirror(t: TestCase) -> void:
	t.begin("ARMOR-01 · 镜面盾：每格挡 5 次，给对手 12 点伤害")
	var db := _db()
	var g := _board(db, ["mirror_shield"])
	var foe := _board(db, ["shortsword", "shortsword"])
	var res := _fight(g, foe, 30.0)
	var taken := res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") > 0).size()
	var back := _hits(res, 1, _uid(g, "mirror_shield"))
	t.check(taken >= 10, "格挡了 %d 次" % taken)
	t.eq(back.size(), floori(taken / 5.0), "五次一下")
	t.eq(roundi(StatMath.to_float((back[0] as BattleEvent).get_int(&"raw"))) if not back.is_empty() else 0, 12, "12 点")
