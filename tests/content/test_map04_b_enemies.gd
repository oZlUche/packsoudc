## MAP04-B（docs/plans/2026-12-23-map-04-sunken-mine.md「普通敌人」）：石壳蟹、孢子飘囊、塌方矿工。
## 数据与天生武器、蟹甲破后格挡归零且甲不回来、三套行装各打 100 场时三名敌人的胜率排序不同。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const ENEMIES := ["shell_crab", "spore_drifter", "collapse_miner"]
## 三套行装：破甲 / 解毒 / 高格挡（都是现成道具）
const KITS := {
	"pierce": [["armor_piercer", Vector2i(0, 0)], ["armor_piercer", Vector2i(1, 0)]],
	"antidote": [["shortsword", Vector2i(0, 0)], ["knife", Vector2i(1, 0)], ["antidote_kit", Vector2i(2, 0)]],
	"block": [["shortsword", Vector2i(0, 0)], ["round_shield", Vector2i(1, 0)]],
}
## 对照（设计线程 12-23）：同一套短剑圆盾加一件现成护甲再打矿工 —— 矿工考生命和护甲，格挡挡不住这一镐是故意的
const EXTRA_KITS := {
	"block_armor": [["shortsword", Vector2i(0, 0)], ["round_shield", Vector2i(1, 0)], ["studded_leather", Vector2i(3, 0)]],
}
const PLAYER_HP := 300.0
const FIGHTS := 100


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", [])


static func _player(db: ItemDatabase, kit: String) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(6, 4), 1, false)
	var rows: Array = KITS[kit] if KITS.has(kit) else EXTRA_KITS[kit]
	for row in rows:
		g.place(ItemInstance.create(db.get_def(StringName(row[0]))), row[1], 0)
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(PLAYER_HP)
	return spec


static func _enemy(c: TestSupport.Content, id: String, seed_: int) -> CombatantSpec:
	var def := c.enemies.enemy(StringName(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var content: Dictionary = EnemyPlacer.build_content(def, c.pool, c.items, def.strength, rng)["content"]
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


## [胜率, 赢下的场次平均剩几成血]。排序按胜率，胜率一样时比剩血（同样全赢，赢得轻松的排前）
static func score(c: TestSupport.Content, kit: String, id: String, n: int = FIGHTS) -> Array:
	var wins := 0
	var left := 0.0
	for i in n:
		var ctx := BattleContext.create(CombatantRuntime.from_spec(_player(c.items, kit), 0),
			CombatantRuntime.from_spec(_enemy(c, id, 900 + i), 1), _rng(7000 + i))
		ctx.overtime = OvertimeRules.or_default(null)
		var r := BattleSim.run_context(ctx)
		if r.winner == 0:
			wins += 1
			var me := ctx.sides[0]
			left += float(me.resources.current(&"hp")) / float(maxi(1, me.resources.maximum(&"hp")))
	return [float(wins) / float(n), left / float(maxi(1, wins))]


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func order_of(scores: Dictionary) -> Array:
	var order := ENEMIES.duplicate()
	order.sort_custom(func(a, b):
		var x: Array = scores[a]
		var y: Array = scores[b]
		return x[0] > y[0] or (x[0] == y[0] and x[1] > y[1]))
	return order


static func run_data(t: TestCase) -> void:
	t.begin("MAP04-B · 三名敌人与天生武器的数据")
	var c := _content()
	var crab := c.enemies.enemy(&"shell_crab")
	var drift := c.enemies.enemy(&"spore_drifter")
	var miner := c.enemies.enemy(&"collapse_miner")
	t.not_null(crab, "石壳蟹")
	t.not_null(drift, "孢子飘囊")
	t.not_null(miner, "塌方矿工")
	if crab == null or drift == null or miner == null:
		return
	t.eq(crab.species, &"beast", "石壳蟹是野兽")
	t.eq(drift.species, &"beast", "孢子飘囊是野兽")
	t.check(miner.species != &"beast", "塌方矿工是人")
	var shell := c.items.get_def(&"crab_shell")
	var pick := c.items.get_def(&"collapse_pick")
	t.not_null(shell, "石蟹壳")
	t.not_null(pick, "塌方镐")
	for id in ["crab_pincer", "crab_shell", "spore_sac", "collapse_pick"]:
		var d := c.items.get_def(StringName(id))
		t.check(d != null and d.description == "", "%s 说明留空" % id)
	var spec := _enemy(c, "shell_crab", 1)
	t.eq(StatMath.to_float(spec.baseline.total_of(BattleStats.BLOCK)), 3.0, "蟹开战格挡 3")
	var spec_d := _enemy(c, "spore_drifter", 1)
	t.eq(StatMath.to_float(spec_d.baseline.total_of(BattleStats.BLOCK)), 0.0, "飘囊没有格挡")


static func run_crab_armor(t: TestCase) -> void:
	t.begin("MAP04-B · 石壳蟹：开战 90 护甲，破了以后格挡归零，护甲不再回来")
	var c := _content()
	var ctx := H._battle(_player(c.items, "block"), _enemy(c, "shell_crab", 3), 5)
	var crab := ctx.sides[1]
	var start_armor := StatMath.to_float(crab.resources.current(BattleStats.RES_ARMOR))
	t.check(start_armor >= 90.0, "开战护甲至少 90（%.0f）" % start_armor)
	t.eq(crab.axis_stacks(StatAxes.BLOCK), 0, "开战没有破绽")
	var broke_at := -1.0
	var back := false
	var tt := 0.0
	while tt < 40.0 and ctx.sides[0].resources.current(&"hp") > 0 and crab.resources.current(&"hp") > 0:
		tt += 0.25
		H._advance_to(ctx, tt)
		var armor := crab.resources.current(BattleStats.RES_ARMOR)
		if broke_at < 0.0 and armor <= 0:
			broke_at = tt
		elif broke_at >= 0.0 and armor > 0:
			back = true
	t.check(broke_at > 0.0, "短剑把蟹甲打破了（%.2f 秒）" % broke_at)
	t.check(not back, "破了以后护甲没再回来")
	t.eq(crab.axis_stacks(StatAxes.BLOCK), -3, "破甲后【破绽】×3，格挡归零（只触发一次）")


static func run_orders(t: TestCase) -> void:
	t.begin("MAP04-B · 破甲、解毒、高格挡三套行装各打 100 场，三名敌人的胜率排序不同")
	var c := _content()
	var orders := {}
	var all_scores := {}
	for kit in KITS:
		var scores := {}
		for id in ENEMIES:
			scores[id] = score(c, kit, id)
		all_scores[kit] = scores
		orders[kit] = order_of(scores)
		print("MAP04-B %s: %s -> %s" % [kit, scores, orders[kit]])
		t.check(true, "%s：%s → %s" % [kit, scores, orders[kit]])
	t.check(orders["pierce"] != orders["antidote"] or orders["antidote"] != orders["block"] or orders["pierce"] != orders["block"], "三套行装的排序不全相同")
	t.check(float(all_scores["pierce"]["shell_crab"][1]) > float(all_scores["antidote"]["shell_crab"][1]) \
		and float(all_scores["pierce"]["shell_crab"][1]) > float(all_scores["block"]["shell_crab"][1]), "破甲行装打蟹最轻松")
	t.check(float(all_scores["antidote"]["spore_drifter"][1]) > float(all_scores["block"]["spore_drifter"][1]) + 0.3, "带解毒打飘囊比只带盾轻松得多")


static func run_miner_armor(t: TestCase) -> void:
	t.begin("MAP04-B · 对照：短剑圆盾打矿工几乎赢不了，加一件镶钉皮甲后胜率明显抬起来")
	var c := _content()
	var bare: Array = score(c, "block", "collapse_miner")
	var armored: Array = score(c, "block_armor", "collapse_miner")
	print("MAP04-B miner: block %s / block+armor %s" % [bare, armored])
	t.check(float(armored[0]) >= 0.3, "加镶钉皮甲后打矿工胜率 ≥ 30%%（%.0f%%）" % (float(armored[0]) * 100.0))
	t.check(float(armored[0]) > float(bare[0]) + 0.25, "比不带护甲高出一截（%.0f%% → %.0f%%）" % [float(bare[0]) * 100.0, float(armored[0]) * 100.0])
