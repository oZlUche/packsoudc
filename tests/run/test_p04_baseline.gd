## P04-0 · 动手前固定现状：跨容器实物编号与字段、两个「魔法废墟」的配置、反击小盾与铆钉挎包的手算基准、
## 旧赐福派生与额外出手的既有规则。后续 P04 改动只能按任务单改变这里列出的行为。
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")

## 任务单 P04 §1 的 20 件，按用途分组
const AFFIX_ITEMS := {
	&"plain": [&"knife", &"shortsword"],
	&"damage": [&"scimitar", &"cleaver", &"twin_blades", &"quenched_dagger", &"broadsword", &"battle_axe", &"bone_spear", &"bone_broadsword", &"grand_magus_staff"],
	&"block": [&"round_shield", &"tower_shield", &"kite_shield", &"steel_round_shield", &"riposte_buckler", &"brass_plating"],
	&"max_armor": [&"leather_armor", &"chain_mail", &"knight_plate"],
}


static func _rules(kind: String, id: StringName) -> Resource:
	return load(ContentPaths.asset_file(kind, String(id)))


static func run_two_ruins(t: TestCase) -> void:
	t.begin("P04-0 · 两个「魔法废墟」的现有配置（Q-P04-1 的事实依据）")
	var slice := _rules("chapters", &"slice_ruins") as ChapterDef
	var formal := _rules("chapters", &"free_mode") as ChapterDef
	t.not_null(slice, "切片章节")
	t.not_null(formal, "正式章节")
	if slice == null or formal == null:
		return
	t.eq(slice.profile, SliceProfile.SLICE, "slice_ruins 只在试玩切片档列出")
	t.check(not slice.allow_carry_in, "切片不许从仓库带入")
	t.eq(slice.bag_pool, &"", "切片没有包池")
	t.eq(slice.drop_rule, &"slice_ruins", "切片掉落规则")
	var slice_drop := _rules("drop_rules", slice.drop_rule) as DropRule
	t.eq(slice_drop.bless_chance, 0.0, "切片战利品不换赐福版")
	var slice_nodes := _rules("node_rules", slice.node_rules) as NodeRules
	t.check(not slice_nodes.search.include_bags, "切片搜索不出包")
	t.eq(slice_nodes.search.bless_chance, 0.0, "切片搜索不换赐福版")
	t.eq(formal.profile, &"", "free_mode 是正式版的魔法废墟")
	t.eq(formal.main_role, &"entry", "正式首图")
	t.check(formal.allow_carry_in, "正式废墟允许带入")
	t.eq(formal.bag_pool, &"standard", "正式废墟用标准包池")
	var pool := _rules("bag_pools", formal.bag_pool) as BagPool
	var satchel := false
	for e in pool.entries:
		satchel = satchel or (e as BagPoolEntry).bag == &"studded_satchel"
	t.check(satchel, "标准包池含铆钉挎包")
	var formal_drop := _rules("drop_rules", formal.drop_rule) as DropRule
	t.check(formal_drop.bless_chance > 0.0, "正式废墟与沙漏共用的掉落规则会换赐福版")


static func run_affix_items(t: TestCase) -> void:
	t.begin("P04-0 · 词条清单 20 件都存在，主属性与旧赐福资格")
	var db := Bags._db()
	var seen := 0
	for group in AFFIX_ITEMS:
		for id in AFFIX_ITEMS[group]:
			var d := db.get_def(id)
			t.not_null(d, "定义 %s" % id)
			if d == null:
				continue
			seen += 1
			t.check(not d.is_bag and not d.is_unique(), "%s 不是包也不独有" % id)
			t.check(Blessings.eligible(d), "%s 现在能走旧赐福派生" % id)
			var stats := d.combat.base_stats if d.combat != null else {}
			match group:
				&"damage", &"plain":
					t.check(int(stats.get("damage", 0)) > 0, "%s 有伤害" % id)
				&"block":
					t.check(int(stats.get("block", 0)) > 0 or d.id == &"brass_plating", "%s 有格挡" % id)
				&"max_armor":
					t.check(int(stats.get("max_armor", 0)) > 0, "%s 有护甲" % id)
	t.eq(seen, 20, "清单 20 件")
	t.is_null(db.get_def(&"lone_king_pack"), "孤王行囊尚不存在")


static func run_buckler_math(t: TestCase) -> void:
	t.begin("P04-0 · 反击小盾手算基准：裸 4，铆钉挎包里 6，加纱布仍 6")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.not_null(s, "开局")
	if s == null:
		return
	s.board.clear()
	Bags._put(s.board, c.items, &"bag_small", Vector2i.ZERO)
	var buckler := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	t.eq(buckler.cells().size(), 2, "小盾占两格")
	var plain := s.compile_player().item_of(buckler.uid)
	t.not_null(plain, "小包里参战")
	if plain == null:
		return
	t.eq(plain.stats.total_of(BattleStats.BLOCK), 4 * StatMath.ONE, "普通小包里 4")
	s.board.clear()
	Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	buckler = Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	t.eq(s.compile_player().item_of(buckler.uid).stats.total_of(BattleStats.BLOCK), 6 * StatMath.ONE, "挎包 +2")
	Bags._put(s.board, c.items, &"bandage", Vector2i(1, 0))
	t.eq(s.compile_player().item_of(buckler.uid).stats.total_of(BattleStats.BLOCK), 6 * StatMath.ONE, "加纱布不变")
	s.dispose()


static func run_crossing(t: TestCase) -> void:
	t.begin("P04-0 · 仓库 → 局内 → 仓库：两次换编号，哪些字段跟着走")
	var c := Base._content()
	var f := Base._load(t, c, "packed")
	f.skip_prologue()
	var sword: ItemInstance
	for item in f.meta.warehouse.items():
		if item.def.id == &"shortsword" and item.quality() == 2:
			sword = item
	t.not_null(sword, "品质 2 短剑")
	if sword == null:
		return
	sword.set_locked(true)
	var home_uid := sword.uid
	var s := f.begin(c.chapter, null, 1202, [home_uid])
	t.not_null(s, "出征")
	if s == null:
		return
	var copy: ItemInstance = null
	for inst in s._owned_now():
		var row: Dictionary = s.item_sources.get(str(inst.uid), {})
		if row.get("source") == "warehouse" and int(row.get("source_uid", -1)) == home_uid:
			copy = inst
	t.not_null(copy, "局内副本按 source_uid 承接")
	if copy == null:
		return
	t.check(copy != sword, "局内是新实例")
	t.eq(copy.quality(), 2, "品质跟着进局")
	t.check(copy.is_locked_by_player(), "锁定跟着进局")
	t.check(not f.meta.warehouse.has_item(home_uid), "仓库原件已出库")
	# 回营：MetaState._adopt 是撤离与托付共用的入库口
	copy.set_benched(true)
	copy.set_stone(true)
	copy.set_basis(30)
	var run_uid := copy.uid
	var meta := f.meta
	var next_home := meta._next_uid
	t.check(meta._adopt(copy), "入库")
	t.eq(copy.uid, next_home, "回营重新编号")
	t.check(copy.uid != run_uid, "不沿用局内编号")
	t.eq(copy.quality(), 2, "品质留下")
	t.check(copy.state.has(ItemInstance.LOCKED_KEY), "锁定留下")
	t.check(not copy.is_benched(), "不参战摘掉")
	t.check(not copy.is_stone(), "基石摘掉")
	t.check(not copy.has_basis(), "本金摘掉")
	s.dispose()
	Base.S.cleanup(Base.SLOT)


static func run_legacy_blessing(t: TestCase) -> void:
	t.begin("P04-0 · 旧赐福走派生定义：换 def、不改实例字段")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var earth := c.faiths.get(&"earth") as FaithDef
	t.not_null(earth, "大地之神")
	if earth == null:
		return
	Blessings.derive_all(c.items, c.faiths)
	var base_id := &""
	var blessed_ids: Array[StringName] = []
	for id in AFFIX_ITEMS[&"block"] + AFFIX_ITEMS[&"max_armor"]:
		if Blessings.variant_of(c.items, id, earth.id) != null:
			blessed_ids.append(id)
	t.check(not blessed_ids.is_empty(), "大地对清单里的大件盾甲有旧赐福模板（≥5 格）：%s" % [blessed_ids])
	if blessed_ids.is_empty():
		return
	base_id = blessed_ids[0]
	var shield := ItemInstance.create(c.items.get_def(base_id))
	var state_before := shield.state.duplicate(true)
	var uid := shield.uid
	t.not_null(Blessings.bless_instance(shield, c.items, earth.id), "派生")
	t.eq(shield.def.id, Blessings.variant_id(base_id, earth.id), "换成派生定义")
	t.eq(shield.def.blessed_of, base_id, "记得本体")
	t.eq(shield.uid, uid, "编号不变")
	t.eq(shield.state, state_before, "实例字段不变")
	t.check(not Blessings.eligible(shield.def), "已赐福的不再派生")
