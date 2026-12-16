## retype-enemy-keys (line 2 report, L2-07): NodeEvents.retype (altar reshape, earth camp) cleared enemy / strength /
## board / items / bags / bag but kept the spoils, build and beast flag EnemyPlacer writes. Retyping a beast's battle
## node away and back left the old spoils for a new enemy without any (it dropped the beast's meat and organs), and the
## beast flag made the new enemy's items read as beast-held. Now every key of EnemyPlacer.CONTENT_KEYS and the stamps go
extends RefCounted

const W := preload("res://tests/run/test_node_events.gd")


## The node as a beast left it: spoils, build, beast flag and the A-level stamps on top of its own enemy keys
static func _as_beast(node: MapNode) -> void:
	node.content["spoils"] = ["beast_meat_stale"]
	node.content["build"] = "stale_build"
	node.content["wild"] = true
	node.content[EnemyKit.HP_MULT] = 1.3
	node.content[EnemyKit.STAMINA_MULT] = 1.3


static func _left(node: MapNode) -> Array:
	var out: Array = []
	var keys: Array = []
	keys.append_array(EnemyPlacer.CONTENT_KEYS)
	keys.append_array([EnemyKit.HP_MULT, EnemyKit.STAMINA_MULT, "bags", "bag"])
	for key in keys:
		if node.content.has(key):
			out.append(key)
	return out


static func run_retype_clears(t: TestCase) -> void:
	t.begin("retype-enemy-keys · 战斗点（带魔兽的战利品、套路、魔兽标记与倍率）改成休息：敌人写进内容的键全清；再改回战斗：内容与新造的敌人一致，没有旧战利品")
	var w := W._world()
	var node := w.graph.get_node(int(w.ids[&"battle"]))
	t.check(EnemyKit.has_enemy(node.content), "战斗点生成时有敌人")
	_as_beast(node)
	w.events.retype(node, &"rest")
	t.eq(_left(node), [], "改成休息：enemy、strength、board、items、spoils、build、wild 与两项倍率都不留")
	t.eq(String(node.content.get("resolved_type", "")), "rest", "算休息点")
	_as_beast(node)     # a node that was a beast before the change and is now made a battle again
	w.events.retype(node, &"battle")
	var fresh := w.events._enemy_for(node, &"battle", w.events._rng_for(node, "retype"))
	t.check(not fresh.is_empty(), "同一个点同一条随机数能再造一个敌人做对照")
	var got := {}
	var want := {}
	for key in EnemyPlacer.CONTENT_KEYS:
		got[key] = node.content.get(key, null)
		want[key] = fresh.get(key, null)
	t.eq(JSON.stringify(got), JSON.stringify(want), "改回战斗：敌人那几项和新造的一模一样（旧战利品、套路、魔兽标记都不在）")
	var def := w.enemies.enemy(StringName(String(node.content.get("enemy", ""))))
	t.eq([node.content.has("spoils") and (node.content["spoils"] as Array).has("beast_meat_stale"), bool(node.content.get("wild", false)) == (def != null and def.is_wild())],
		[false, true], "打赢不会掉旧魔兽的东西；魔兽标记只跟新敌人本身走")


static func run_keys_cover_builder(t: TestCase) -> void:
	t.begin("retype-enemy-keys · CONTENT_KEYS 盖住敌人生成写的每一个键（普通敌人与魔兽各造一个）")
	var w := W._world()
	var seen := {}
	var beasts := 0
	for e in w.enemies._enemies.values():
		var def := e as EnemyDef
		if def == null:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var built := EnemyPlacer.build_content(def, w.pool, w.items, 1, rng)
		for key in built.get("content", {}):
			seen[key] = true
		if def.is_wild():
			beasts += 1
	var missing: Array = []
	for key in seen:
		if not EnemyPlacer.CONTENT_KEYS.has(String(key)):
			missing.append(key)
	t.check(beasts > 0, "敌人库里有魔兽（造出来带 wild）")
	t.eq(missing, [], "生成写的键都在 CONTENT_KEYS 里")
