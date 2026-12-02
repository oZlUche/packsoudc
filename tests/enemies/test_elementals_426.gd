## 426 第二批：九只元素灵（身体是本属性的晶石）和三只软泥怪（身体是毒泥）—— 种族、元素之躯、只带招牌、
## 晶石 / 毒泥的 wild 面、敌人池的环、拟声字，每只打一场不报错；晶石在玩家手里那一面不变
extends RefCounted

const FX := preload("res://tests/battle/test_effect_system.gd")

const SPIRITS := {
	&"fire": [&"ember_wisp", &"blaze_spirit", &"inferno_giant"],
	&"ice": [&"frost_wisp", &"ice_spirit", &"glacier_giant"],
	&"lightning": [&"static_wisp", &"lightning_spirit", &"storm_giant"],
}
const OOZES: Array[StringName] = [&"small_ooze", &"ooze", &"giant_ooze"]
const RINGS := [["ruins", "depths"], ["depths", "core_ring", "inner"], ["core_ring", "inner"]]
const OOZE_RINGS := [["outskirts", "ruins"], ["ruins", "depths"], ["depths", "core_ring", "inner"]]


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _build(c: TestSupport.Content, enemy: StringName, strength: int, p_seed: int, extra: Array[StringName] = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	return EnemyPlacer.build_content(c.enemies.enemy(enemy), c.pool, c.items, strength, rng, c.carry, null, {}, extra)


static func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in SPIRITS:
		out.append_array(SPIRITS[e] as Array)
	out.append_array(OOZES)
	return out


static func run_defs(t: TestCase) -> void:
	t.begin("426 · 十二只的定义：种族、属性、只带招牌、没有包，都进了魔法废墟的池、环对得上")
	var c := _content()
	var entries := {}
	for e in c.pool.entries:
		entries[(e as EnemyPoolEntry).enemy] = e
	for el in SPIRITS:
		var tier := 0
		for id in SPIRITS[el]:
			var d := c.enemies.enemy(id)
			t.check(d != null, "%s 在" % id)
			if d == null:
				continue
			t.check(d.species == &"elemental" and d.bagless and d.is_wild() and d.signature_only, "%s：元素灵、没有包、只带招牌" % id)
			t.eq(d.element_body, el, "%s：%s之躯" % [id, el])
			t.eq(d.strength, tier + 1, "%s：档位" % id)
			for sid in d.signature:
				t.eq((c.items.get_def(sid) as ItemDef).crystal_family, {&"ice": &"frost"}.get(el, el), "%s 的身体 %s 是本属性晶石" % [id, sid])
			var pe: EnemyPoolEntry = entries.get(id, null)
			t.check(pe != null, "%s 在池里" % id)
			if pe != null:
				t.eq(Array(pe.kinds).map(func(k): return String(k)), RINGS[tier], "%s 的环" % id)
			tier += 1
	var nth := 0
	for id in OOZES:
		var d := c.enemies.enemy(id)
		t.check(d != null and d.species == &"ooze" and d.element_body == &"poison" and d.signature_only, "%s：软泥怪、毒素之躯" % id)
		if d != null:
			t.check(d.signature.all(func(s): return s == &"ooze_sludge"), "%s 的身体全是毒泥" % id)
			t.check(d.loot_filler.is_empty(), "%s 不掉晶石素材" % id)
		var pe: EnemyPoolEntry = entries.get(id, null)
		t.check(pe != null and Array(pe.kinds).map(func(x): return String(x)) == OOZE_RINGS[nth], "%s 在池里、环对得上" % id)
		nth += 1


static func run_assembly(t: TestCase) -> void:
	t.begin("426 · 组装：只带招牌（加替身的晶石素材），金色档多带一件；件数凑够")
	var c := _content()
	for id in _all():
		var d := c.enemies.enemy(id)
		for seed_ in 4:
			var built := _build(c, id, d.strength, 50 + seed_)
			t.eq(int(built["dropped"]), 0, "%s 种子 %d：件数凑够" % [id, seed_])
			var fight: Array[StringName] = []
			for raw in (built["content"] as Dictionary)["items"]:
				if not bool((raw as Dictionary).get("carried", false)):
					fight.append(StringName(String((raw as Dictionary).get("id", ""))))
			fight.sort()
			var want := d.signature.duplicate()
			want.sort()
			t.eq(fight, want, "%s 种子 %d：身上只有招牌" % [id, seed_])
		if not d.gold_signature.is_empty():
			var gold := _build(c, id, d.strength, 9, d.gold_signature)
			var ids: Array = ((gold["content"] as Dictionary)["items"] as Array).map(func(r): return StringName(String(r.get("id", ""))))
			t.check(ids.has(d.gold_signature[0]), "%s 金色档多带 %s" % [id, d.gold_signature[0]])
			t.eq(int(gold["dropped"]), 0, "%s 金色档件数凑够" % id)


static func run_fight(t: TestCase) -> void:
	t.begin("426 · 编译与开打：晶石 / 毒泥用 wild 面自己出手，带元素之躯；每只和木桩打一场不报错，打出来的是本属性")
	var c := _content()
	for id in _all():
		var d := c.enemies.enemy(id)
		var content: Dictionary = _build(c, id, d.strength, 21)["content"]
		var spec := EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
		t.not_null(spec, "%s 编得出来" % id)
		if spec == null:
			continue
		t.eq(spec.element_body, d.element_body, "%s 带元素之躯" % id)
		var firing := 0
		for it in spec.items:
			if not (it as CompiledItem).rules.is_empty() and d.signature.has((it as CompiledItem).def_id):
				firing += 1
		t.check(firing >= d.signature.size(), "%s：身体每一件都自己出手（%d）" % [id, firing])
		var foe := FX._spec(5000.0, [])
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var res := BattleSim.run(spec, foe, rng, 8.0)
		var hit_type := &""
		var statused := false
		for e in res.log:
			var ev := e as BattleEvent
			if ev.name == BattleEvent.DAMAGE and ev.side == 1 and hit_type == &"" and ev.get_int(&"amount") > 0:
				hit_type = ev.get_name(&"type")
			if ev.name == BattleEvent.STATUS_STACKED and ev.side == 1:
				statused = true
		var want := DamageTypes.PHYSICAL if d.species == &"ooze" else d.element_body
		t.eq(hit_type, want, "%s 打出 %s 伤害" % [id, want])
		t.check(statused, "%s 给对手挂上了状态" % id)


static func run_player_face_unchanged(t: TestCase) -> void:
	t.begin("426 · 晶石在玩家手里：编译照旧（wild 面只给不是人的用），毒泥在玩家手里没有 wild 规则")
	var c := _content()
	for el in [&"fire", &"ice", &"lightning"]:
		for suf in ["_low", "", "_high"]:
			var def := c.items.get_def(StringName("%s_crystal%s" % [el, suf]))
			t.check(def != null and def.wild != null, "%s 有 wild 面" % def.id)
			var board := GridInventory.new(Vector2i(3, 3))
			board.try_add(ItemInstance.create(def))
			var spec := BattleCompiler.compile(board, CompileInput.new())
			t.check(spec.items.size() == 1 and spec.items[0].rules.is_empty(), "%s 在玩家手里不自己出手" % def.id)


static func run_barks(t: TestCase) -> void:
	t.begin("426 · 十二只都有拟声字（427 的做法）")
	for id in _all():
		t.check(FileAccess.file_exists("res://data/authoring/barks/%s.json" % id), "%s 有拟声字" % id)
