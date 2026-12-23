## GEAR-01：七件新装备和同稀有度、同占格的现有装备比 —— 同一套配装只换这一件，第一张图十种普通敌人各打 10 场，合计 100 场
extends RefCounted

const FOES := ["raider", "marksman", "butcher", "brute", "flame_wolf", "frost_toad", "shock_eel", "pit_viper", "ragpicker", "smuggler"]
const HP := 195.0


## [param kit]：[[道具 id, 左上角], ...]，摆在 [param size] 的整块棋盘上
static func _spec(c: TestSupport.Content, kit: Array, size: Vector2i = Vector2i(8, 5)) -> CombatantSpec:
	var g := GridInventory.new(size, 1, false)
	for row: Array in kit:
		var it := ItemInstance.create(c.items.get_def(StringName(String(row[0]))))
		assert(g.place(it, row[1], 0), "摆不下 %s" % row[0])
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(HP)
	return spec


static func _foe(c: TestSupport.Content, id: String, s: int) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var def := c.enemies.enemy(StringName(id))
	var content: Dictionary = EnemyPlacer.build_content(def, c.pool, c.items, def.strength, rng)["content"]
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


static func wins(c: TestSupport.Content, kit: Array) -> int:
	var spec := _spec(c, kit)
	var n := 0
	for id in FOES:
		for i in 10:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5000 + i
			var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(_foe(c, id, 300 + i), 1), rng)
			ctx.overtime = OvertimeRules.or_default(null)
			if BattleSim.run_context(ctx).winner == 0:
				n += 1
	return n
