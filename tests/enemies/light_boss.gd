## BOSS-TUNE-01：摆法有没有用、机关照不照规矩走，这些测试拿三四件东西的开局行装去打首领。
## 首领的强度是照「走完一张主图」的十二套行装定的（tools/sim/boss_sim.gd），开局行装打不动，也就比不出摆法的差别。
## 所以这类测试把首领换成这里的轻数值再打。正式的数值由 test_boss_tune_01.gd 管
extends RefCounted

## 首领 → [生命, 格挡, 主武器伤害]，都是核心点那一档的终值
const NUMBERS := {
	&"thunder_sovereign": [624.0, 0.0, 40.0],
	&"storm_matriarch": [560.0, 1.0, 17.0],
	&"elder_tree": [620.0, 3.0, 26.0],
	&"hive_bear": [560.0, 2.0, 30.0],
	&"anchor_warden": [640.0, 4.0, 32.0],
	&"tide_lady": [580.0, 1.0, 20.0],
}


## 照 [param content] 编译，首领换成轻数值；不在表里的敌人照旧
static func spec_of(content: Dictionary, c: TestSupport.Content) -> CombatantSpec:
	var id := StringName(String(content.get("enemy", "")))
	if not NUMBERS.has(id):
		return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
	var row: Array = NUMBERS[id]
	var light := content.duplicate(true)
	light["base_stats"] = {"max_hp": row[0], "block": row[1]}
	light[EnemyKit.DMG_MULT] = row[2] / main_damage(c, id)
	return EnemyKit.spec_of(light, c.enemies, c.pool, c.items)


## 首领手里那件主武器现在一下多少伤害
static func main_damage(c: TestSupport.Content, id: StringName) -> float:
	var def := c.enemies.enemy(id)
	var main := c.items.get_def(def.signature[0])
	var side := main.wild if def.is_wild() and main.wild != null else main.combat
	return float(side.base_stats["damage"]) * def.main_damage
