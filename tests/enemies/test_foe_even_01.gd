## FOE-EVEN-01：敌人自己的伤害倍数（[member EnemyDef.damage_scale]）—— 只乘他手里的，写死了数的教程敌人不变，
## 战前停在他的武器上看到的伤害就是真打的那一下；改过的敌人都在说好的幅度里
extends RefCounted

const SLOT := "user://foe_even_01"


static func run_scale(t: TestCase) -> void:
	t.begin("FOE-EVEN-01 · 伤害倍数：只乘武器那一下，写了 base_stats 的教程敌人不变")
	var c := TestSupport.load_content("free_mode")
	var def := c.enemies.enemy(&"raider")
	var content := {"enemy": "raider", "strength": 1, "board": [5, 4], "items": [{"id": "knife"}, {"id": "leather_armor"}]}
	var was := def.damage_scale
	def.damage_scale = 1.0
	var plain := EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
	def.damage_scale = 0.5
	var half := EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
	var fixed := content.duplicate()
	fixed["base_stats"] = {"max_hp": 60}
	var tutor := EnemyKit.spec_of(fixed, c.enemies, c.pool, c.items)
	def.damage_scale = was
	t.check(_hit(plain) > 0.0, "小刀有伤害")
	t.check(absf(_hit(half) - _hit(plain) * 0.5) < 0.01, "伤害 %.2f → %.2f" % [_hit(plain), _hit(half)])
	t.eq(half.max_hp_int(), plain.max_hp_int(), "生命不动")
	t.check(absf(_hit(tutor) - _hit(plain)) < 0.01, "教程敌人照旧")


static func run_shown(t: TestCase) -> void:
	t.begin("FOE-EVEN-01 · 战前停在对手的武器上，写的伤害和真打的一样")
	var flow := NodeTrial.new_flow(SLOT)
	var def := flow.enemies.enemy(&"tusk_boar")
	var was := def.damage_scale
	def.damage_scale = 0.5
	t.eq(NodeTrial.enter(flow, {"kind": "battle", "id": "tusk_boar", "chapter": "thunder_ridge"}), "", "进得去")
	var board := flow.run.events.pending_battle_board()
	var foe := flow.run.events.pending_battle_spec()
	t.eq(float(board.get_meta(EnemyKit.HIT_META, 1.0)), 0.5, "棋盘上记着倍数")
	var real: Array = foe.items.map(_of)
	var told: Array = board.items().map(func(i: ItemInstance) -> float: return _of(ItemTooltip.compiled_for(i, board)))
	def.damage_scale = was
	for list: Array in [real, told]:
		list.sort()
	real = real.filter(func(v: float) -> bool: return v > 0.0)
	told = told.filter(func(v: float) -> bool: return v > 0.0)
	t.check(not real.is_empty(), "至少有一件武器")
	t.eq(told, real, "写的和打的一样")
	NodeTrial.leave(flow)


static func run_bounds(t: TestCase) -> void:
	t.begin("FOE-EVEN-01 · 三轮、每轮最多两成：伤害倍数都在 0.51～1.73 之间，首领一个没动")
	var enemies := {}
	for def: EnemyDef in ContentPaths.load_typed("res://data/enemies", EnemyDef):
		enemies[def.id] = def
	var moved := 0
	for id: StringName in enemies:
		var def: EnemyDef = enemies[id]
		moved += int(def.damage_scale != 1.0)
		t.check(def.damage_scale >= 0.51 and def.damage_scale <= 1.73, "%s ×%s" % [id, def.damage_scale])
	t.check(moved > 0, "有改过的")
	for pool: EnemyPool in ContentPaths.load_typed("res://data/enemy_pools", EnemyPool):
		for e: EnemyPoolEntry in pool.entries:
			if e.node_types.has(&"core"):
				t.eq((enemies[e.enemy] as EnemyDef).damage_scale, 1.0, "首领 %s 没动" % e.enemy)


static func _hit(spec: CombatantSpec) -> float:
	return spec.items.map(_of).max()


static func _of(it: CompiledItem) -> float:
	return snappedf(StatMath.to_float(it.stats.total_of(&"damage")), 0.01) if it != null and it.stats != null and it.stats.has(&"damage") else 0.0
