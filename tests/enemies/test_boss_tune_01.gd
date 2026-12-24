## BOSS-TUNE-01：各图首领的数值。强度照十二套走完一张主图的行装定（表在 docs/reports/testing/，脚本 tools/sim/boss_sim.gd）
extends RefCounted

const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
## 首领 → [核心点的生命, 主武器一下的伤害]
const NUMBERS := {
	&"core_guardian": [840.0, 38.0],
	&"great_clock": [900.0, 36.0],
	&"pendulum_foreman": [864.0, 36.0],
	&"thunder_sovereign": [2204.0, 40.0],     # 身上那件锁甲带 20 点生命
	&"storm_matriarch": [1968.0, 17.0],
	&"mycelium_mother": [1668.0, 36.0],
	&"counterweight_colossus": [1524.0, 81.0],
	&"white_elk": [1680.0, 95.0],
	&"frost_crown": [2184.0, 68.0],
	&"elder_tree": [2160.0, 70.0],
	&"hive_bear": [1728.0, 74.0],
	&"anchor_warden": [2376.0, 83.2],
	&"tide_lady": [2172.0, 56.0],
}
const TIER := 3


static func _spec(c: TestSupport.Content, id: StringName, extra: Dictionary = {}) -> CombatantSpec:
	var content: Dictionary = Trio._build(c, id, TIER, 0)["content"]
	content.merge(extra, true)
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


static func _damage(spec: CombatantSpec, id: StringName) -> float:
	for it in spec.items:
		if it.def_id == id:
			return snappedf(StatMath.to_float(it.stats.total_of(BattleStats.DAMAGE)), 0.1)
	return 0.0


static func run_numbers(t: TestCase) -> void:
	t.begin("BOSS-TUNE-01 · 十三名首领的生命和主武器伤害")
	var c := TestSupport.load_content("free_mode", ["carry"])
	for id: StringName in NUMBERS:
		var spec := _spec(c, id)
		var main := c.enemies.enemy(id).signature[0]
		t.eq([snappedf(StatMath.to_float(spec.max_hp), 1.0), _damage(spec, main)], NUMBERS[id], String(id))


static func run_own_hand_only(t: TestCase) -> void:
	t.begin("BOSS-TUNE-01 · 船锚和潮鞭只在首领手里更重：玩家拿到的还是原来的数；和难度的伤害倍率相乘；别的敌人都没有这个倍率")
	var c := TestSupport.load_content("free_mode", ["carry"])
	for row: Array in [[&"anchor_warden", &"ship_anchor", 32.0], [&"tide_lady", &"tide_whip", 20.0]]:
		var board := GridInventory.new(Vector2i(8, 7), 0, false)
		t.check(board.try_add(ItemInstance.create(c.items.get_def(row[1]))), "%s 摆得下" % row[1])
		t.eq(_damage(BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.default_baseline())), row[1]), row[2], "玩家手里的 %s" % row[1])
		t.eq(_damage(_spec(c, row[0], {EnemyKit.DMG_MULT: 2.0}), row[1]), snappedf(NUMBERS[row[0]][1] * 2.0, 0.1), "难度再乘二")
	var others: Array[StringName] = c.enemies.enemy_ids().filter(func(id: StringName) -> bool: return c.enemies.enemy(id).main_damage != 1.0)
	others.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	t.eq(others.map(func(id: StringName) -> String: return String(id)), ["anchor_warden", "tide_lady"], "只有这两名")
