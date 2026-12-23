## GEAR-01：七件新装备和同稀有度、同占格的现有装备比 —— 同一套配装只换这一件，第一张图十种普通敌人各打 10 场，合计 100 场
extends RefCounted

const FOES := ["raider", "marksman", "butcher", "brute", "flame_wolf", "frost_toad", "shock_eel", "pit_viper", "ragpicker", "smuggler"]
const HP := 195.0


## [param kit]：[[道具 id, 左上角], ...]，摆在 [param size] 的整块棋盘上；左上角写 null = 找第一处空位
static func _spec(c: TestSupport.Content, kit: Array, size: Vector2i = Vector2i(8, 5)) -> CombatantSpec:
	var g := GridInventory.new(size, 1, false)
	for row: Array in kit:
		var it := ItemInstance.create(c.items.get_def(StringName(String(row[0]))))
		var ok := g.try_add(it, true) if row[1] == null else g.place(it, row[1], 0)
		if not ok:
			push_error("摆不下 %s" % row[0])
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(HP)
	return spec


static func _foe(c: TestSupport.Content, id: String, s: int) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var def := c.enemies.enemy(StringName(id))
	var content: Dictionary = EnemyPlacer.build_content(def, c.pool, c.items, def.strength, rng)["content"]
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


## 每种敌人打 [param per] 场，合计赢几场
static func wins(c: TestSupport.Content, kit: Array, per: int = 10) -> int:
	var spec := _spec(c, kit)
	var n := 0
	for id in FOES:
		for i in per:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5000 + i
			var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(_foe(c, id, 300 + i), 1), rng)
			ctx.overtime = OvertimeRules.or_default(null)
			if BattleSim.run_context(ctx).winner == 0:
				n += 1
	return n


static func _darts(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(["swift_darts", Vector2i(i % 8, floori(i / 8.0))])
	return out


static func run_conditions_help(t: TestCase) -> void:
	t.begin("GEAR-01 · 十种普通敌人：弓右边空着、锤占着最上一行，胜场不比没满足时少")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var base := [["shortsword", Vector2i(0, 2)]]
	var at := Vector2i(3, 1)
	var clear := wins(c, base + [["ram_horn_bow", at]], 5)
	var blocked := wins(c, base + [["ram_horn_bow", at], ["rope_coil", Vector2i(7, 1)]], 5)
	t.check(clear >= blocked, "弓：右边空着 %d 胜，挡着 %d 胜（各 50 场）" % [clear, blocked])
	var top := wins(c, base + [["storm_maul", Vector2i(3, 0)]], 5)
	var low := wins(c, base + [["storm_maul", Vector2i(3, 2)]], 5)
	t.check(top >= low, "锤：最上一行 %d 胜，下面 %d 胜（各 50 场）" % [top, low])


static func run_darts_do_not_replace_a_build(t: TestCase) -> void:
	t.begin("GEAR-01 · 燕喙镖塞满 8×5 整块棋盘，赢不过一套正经的稀有配装")
	var c := TestSupport.load_content("free_mode", ["carry"])
	var full := wins(c, _darts(40), 5)
	var build := wins(c, [["steel_axe", null], ["round_shield", null], ["leather_armor", null], ["shortsword", null]], 5)
	t.check(full < build, "塞满 %d 胜，正经配装 %d 胜（各 50 场）" % [full, build])
