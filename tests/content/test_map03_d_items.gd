## MAP03-D：雷击木、岩羊角、雷殿核、避雷针（docs/plans/2026-12-23-map-03-thunder-ridge.md「本图材料与道具」）
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const IDS := ["struck_timber", "ram_horn", "storm_core", "lightning_rod"]


static func _def(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func run_items(t: TestCase) -> void:
	t.begin("MAP03-D · 四件入库：品质、种类、材质，说明留空")
	var want := {
		"struck_timber": [2, "wood", "material"], "ram_horn": [2, "bone", "material"],
		"storm_core": [3, "gem", "material"], "lightning_rod": [2, "metal", "component"],
	}
	for id in IDS:
		var d := _def(id)
		t.check(d != null, "%s 存在" % id)
		if d == null:
			continue
		t.eq(d.rarity, int(want[id][0]), "%s 稀有度" % id)
		t.eq(String(d.material), String(want[id][1]), "%s 材质" % id)
		t.check(d.has_tag(StringName(want[id][2])), "%s 种类 %s" % [id, want[id][2]])
		t.eq(d.description, "", "%s 中文说明留空" % id)
		t.eq(String(d.descriptions.get("en", "")), "", "%s 英文说明留空" % id)
	t.check(_def("struck_timber").has_tag(&"nature") and _def("ram_horn").has_tag(&"nature"), "雷击木、岩羊角是自然材料")
	t.check(_def("storm_core").has_tag(&"magic"), "雷殿核是魔法材料")
	var rod := _def("lightning_rod")
	t.eq(rod.cell_count(), 3, "避雷针 1×3")
	t.eq(rod.shape.size_rotated(0), Vector2i(1, 3), "默认竖放（一列三行）")


static func run_ram_horn_bone_slot(t: TestCase) -> void:
	t.begin("MAP03-D · 岩羊角放得进现有按材质收料的骨类槽，没有单开规则")
	var horn := _def("ram_horn")
	var hits := 0
	for r in SmithRecipeDef.load_all():
		for slot in r.slots():
			if String(slot.get("material", "")) == "bone":
				t.check(SmithRecipeDef.slot_fits(slot, horn), "%s 的骨类槽收岩羊角" % r.id)
				hits += 1
	t.check(hits > 0, "现有配方里有骨类槽")


static func run_rod_recipe(t: TestCase) -> void:
	t.begin("MAP03-D · 避雷针的铁匠铺配方：雷击木 ×1 + 铜锭或钢锭 ×1，放在「零件」类")
	var recipe: SmithRecipeDef = null
	for r in SmithRecipeDef.load_all():
		if r.id == &"smith_lightning_rod":
			recipe = r
	t.check(recipe != null, "配方存在")
	if recipe == null:
		return
	t.eq(String(recipe.output), "lightning_rod", "产物")
	t.eq(int(recipe.inputs.get(&"struck_timber", recipe.inputs.get("struck_timber", 0))), 1, "雷击木 ×1")
	t.eq(recipe.group, "part", "零件类")
	t.check(SmithRecipeDef.GROUPS.has("part"), "铁匠铺左列有零件类")
	var slot: Dictionary = recipe.slots()[0]
	t.check(SmithRecipeDef.slot_fits(slot, _def("copper_ingot")), "铜锭能顶金属格")
	t.check(SmithRecipeDef.slot_fits(slot, _def("steel_ingot")), "钢锭能顶金属格")
	t.check(not SmithRecipeDef.slot_fits(slot, _def("struck_timber")), "木料顶不了金属格")
	# 经济循环：打出来卖掉拿回的不超过投入的 90%（最便宜的金属锭算）
	var cost := ItemValue.of(_def("struck_timber")) + ItemValue.of(_def("copper_ingot")) + recipe.funds
	var back := MetaState.sell_price_of(ItemInstance.create(_def("lightning_rod"), 0), MetaRules.new().sell_ratio)
	t.check(back <= floori(cost * 0.9), "卖避雷针拿回 %d ≤ 投入 %d 的 90%%" % [back, cost])


## 避雷针放在 (1, 0) 竖着，几把小刀贴着它的受益格；对面每秒一下雷电（或物理）
static func _rod_battle(type: StringName, knives: int) -> int:
	var db := ItemDatabase.new()
	db.load_dir()
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(3, 3), 1, false)
	var rod := ItemInstance.create(db.get_def(&"lightning_rod"))
	g.place(rod, Vector2i(1, 0), 0)
	var spots := [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2)]
	for i in knives:
		g.place(ItemInstance.create(db.get_def(&"knife")), spots[i], 0)
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(1000.0)
	var hit := H._damage(5.0)
	hit.damage_type = type
	var foe := H._compiled(900, "zapper", {}, [H._rule(OnSchedule.new(), H._cooldown(1.0), [hit])])
	var ctx := H._battle(spec, H._spec(1000.0, [foe]))
	H._advance_to(ctx, 3.5)
	return ctx.sides[0].axis_stacks(StatAxes.ATTACK_SPEED)


static func run_rod_battle(t: TestCase) -> void:
	t.begin("MAP03-D · 避雷针：受到雷电伤害时，每贴着它的一格武器给【加速】×1；不挨武器不加，物理不算")
	t.eq(_rod_battle(DamageTypes.LIGHTNING, 0), 0, "旁边没武器：挨雷电也不加速")
	t.eq(_rod_battle(DamageTypes.LIGHTNING, 1), 3, "贴一把小刀、挨 3 下雷电：【加速】×3")
	t.eq(_rod_battle(DamageTypes.LIGHTNING, 2), 6, "贴两把：×6")
	t.eq(_rod_battle(DamageTypes.PHYSICAL, 2), 0, "挨物理：不加速")
