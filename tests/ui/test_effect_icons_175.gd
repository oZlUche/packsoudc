## 175 补 5.5：效果栏图标 —— 每个 buff、每条轴正负、两个系统格都取得到图；被动条目与缺图回首字；
## 着色（元素状态 / 反应产物用关键词色，其余按组）；保底的中毒 / 流血换彩色成品；图标格 28×28、层数单独取
extends RefCounted


static func run_coverage(t: TestCase) -> void:
	t.begin("175 补 5.5 · 图标齐：内容库每个 buff、十三条轴正负、鏖战与格挡各有一张；被动条目没有")
	EffectIcons.clear_cache()
	var missing: Array = []
	for id in ContentLibrary.buffs():
		if EffectIcons.of(String(id), 1) == null:
			missing.append(id)
	for axis in StatAxes.ORDER:
		for v in [1, -1]:
			if EffectIcons.of(CombatantPanel.AXIS_PREFIX + String(axis), v) == null:
				missing.append("%s %d" % [axis, v])
	for id in [CombatantPanel.OVERTIME_CHIP, CombatantPanel.BLOCK_CHIP]:
		if EffectIcons.of(id, 1) == null:
			missing.append(id)
	t.check(missing.is_empty(), "缺图：%s" % [missing])
	t.eq(EffectIcons.of("passive:0", 3), null, "被动条目永远首字")
	t.eq(EffectIcons.file_of("axis:attack_speed", 2), "axis_attack_speed_pos", "正层取 pos")
	t.eq(EffectIcons.file_of("axis:attack_speed", -2), "axis_attack_speed_neg", "负层取 neg")
	t.eq(EffectIcons.file_of("axis:damage_taken", 2), "axis_damage_taken_neg", "易伤是减益：取 neg")
	t.eq(EffectIcons.file_of("axis:damage_taken", -2), "axis_damage_taken_pos", "坚韧是增益：取 pos")
	t.eq(EffectIcons.file_of("system:block", 5), "system_block", "系统格")
	var tex := EffectIcons.of("scorch", 1)
	t.eq(tex.get_size() if tex != null else Vector2.ZERO, Vector2(56, 56), "源图 56（按 28 显示）")


static func run_tint(t: TestCase) -> void:
	t.begin("175 补 5.5 · 着色：元素状态与反应产物用补 5.4 的关键词色，其余按组；保底的中毒 / 流血换彩色成品")
	var lib := ContentLibrary.buffs()
	t.eq(EffectIcons.tint_of("scorch", lib.get(&"scorch"), 1), Color("ff8a4c"), "灼伤")
	t.eq(EffectIcons.tint_of("chill", lib.get(&"chill"), 1), Color("8fdcff"), "寒冷")
	t.eq(EffectIcons.tint_of("numb", lib.get(&"numb"), 1), Color("ffe45c"), "麻痹用 shock 色")
	t.eq(EffectIcons.tint_of("poison", lib.get(&"poison"), 1), Color("8fe060"), "中毒")
	t.eq(EffectIcons.tint_of("bleed", lib.get(&"bleed"), 1), Color("ff4f72"), "流血")
	t.eq(EffectIcons.tint_of("scorched_blood", lib.get(&"scorched_blood"), 1), Color("ff8a4c"), "燃血跟灼伤")
	t.eq(EffectIcons.tint_of("virulent", lib.get(&"virulent"), 1), Color("8fe060"), "剧毒跟中毒")
	t.eq(EffectIcons.tint_of("fungal_blood", lib.get(&"fungal_blood"), 1), Color("8fe060"), "菌血跟中毒")
	t.eq(EffectIcons.tint_of("system:overtime", null, 0), CombatantPanel.SYSTEM_COLOR, "系统琥珀")
	t.eq(EffectIcons.tint_of("axis:damage_dealt", null, 1), UiPalette.HP, "减益红")
	t.eq(EffectIcons.tint_of("blood_rage", lib.get(&"blood_rage"), 2), UiPalette.ARMOR, "增益蓝")

	t.check(EffectIcons.of("poison", 3, 2) != EffectIcons.of("poison", 3, 0), "中毒带保底：换整张")
	t.check(EffectIcons.is_guard_art("poison", 3, 2) and EffectIcons.is_guard_art("bleed", 3, 1), "中毒 / 流血有保底成品")
	t.check(not EffectIcons.is_guard_art("poison", 3, 0), "没保底不换")
	t.check(not EffectIcons.is_guard_art("scorch", 3, 2), "别的状态没有保底成品，照旧着色")


static func run_fallback(t: TestCase) -> void:
	t.begin("175 补 5.5 · 缺图回首字：目录指到别处取不到图，格子照旧写「首字 ×层数」；层数单独取")
	var saved := EffectIcons.art_dir
	EffectIcons.art_dir = "res://nowhere/"
	EffectIcons.clear_cache()
	t.eq(EffectIcons.of("poison", 3), null, "取不到 null，不报错")
	EffectIcons.art_dir = saved
	EffectIcons.clear_cache()

	var panel := CombatantPanel.new()
	panel.buff_defs = ContentLibrary.buffs()
	panel.set_stacks("poison", 4)
	panel.set_axis("attack_speed", -3)
	t.eq(panel.chip_count("poison"), "4", "层数")
	t.eq(panel.chip_count("axis:attack_speed"), "3", "轴格画绝对值")
	t.check(panel.icon_texture("poison") != null and panel.icon_texture("axis:attack_speed") != null, "有图")
	t.eq(panel.chip_text("poison"), "中 ×4", "首字退路的字不变")
	panel.free()


static func frame_icon_chips(t: TestCase, root: Window) -> void:
	t.begin("175 补 5.5 · 对阵面板：有图的格子 28×28，被动条目照旧是首字格")
	var panel := CombatantPanel.new()
	panel.label_font = UiPalette.cjk_font()
	root.add_child(panel)
	panel.size = Vector2(360, 200)
	panel.buff_defs = ContentLibrary.buffs()
	panel.passives = [PassiveNote.make(&"faith:x", "信仰：自然之神", 3)]
	panel.reset({"resources": {"hp": [10, 10]}})
	panel.set_stacks("poison", 4)
	panel.guards["poison"] = 1
	panel.set_stacks("scorch", 2)
	panel.layout_chips()     # 不画，只排出图标的矩形（直接调 _draw 会报「只能在 _draw 里画」）
	var sizes := {}
	for c in panel._chips:
		sizes[String(c[1])] = (c[0] as Rect2).size
	t.eq(sizes.get("poison"), Vector2(28, 28), "中毒格 28×28")
	t.eq(sizes.get("scorch"), Vector2(28, 28), "灼伤格 28×28")
	t.check(sizes.has("passive:0") and (sizes["passive:0"] as Vector2).x > 28.0, "被动条目是首字格（%s）" % [sizes.get("passive:0")])
	panel.queue_free()


static func run_passive_icons(t: TestCase) -> void:
	t.begin("常驻格的图标（作者 12-05：开战带进来的加速 / 强攻……只写首字）：轴格按符号用轴的图、信仰格用神的徽记，别的常驻格照旧首字")
	EffectIcons.clear_cache()
	var haste := PassiveNote.make(&"axis:attack_speed", "加速", 6)
	haste.axis_stacks = 6
	var slow := PassiveNote.make(&"axis:attack_speed", "减速", 2)
	slow.axis_stacks = -2
	var hardy := PassiveNote.make(&"axis:damage_taken", "坚韧", 5)
	hardy.axis_stacks = -5
	var faith := PassiveNote.make(&"faith:earth", "信仰：大地之神", 1)
	var base := PassiveNote.make(&"base_bonus", "基础属性", 1)
	t.eq(EffectIcons.of_passive(haste), EffectIcons.of("axis:attack_speed", 6), "加速 ×6 用加速的增益图")
	t.eq(EffectIcons.of_passive(slow), EffectIcons.of("axis:attack_speed", -2), "减速用减益图")
	t.check(EffectIcons.of_passive(haste) != EffectIcons.of_passive(slow), "增益 / 减益两张不同")
	t.check(not EffectIcons.passive_is_bad(haste) and EffectIcons.passive_is_bad(slow) and not EffectIcons.passive_is_bad(hardy), "符号定增益 / 减益（坚韧是增益）")
	t.check(EffectIcons.of_passive(faith) != null and EffectIcons.passive_full_color(faith), "信仰格用神的徽记，不着色")
	t.check(EffectIcons.of_passive(base) != null, "基础属性用 passive_base_bonus")
	t.check(EffectIcons.of_passive(PassiveNote.make(&"encumbrance", "负重", 2)) != null, "负重用 passive_encumbrance")
	t.check(EffectIcons.passive_is_bad(PassiveNote.make(&"encumbrance", "负重", 2)), "负重按减益着色")
	t.eq(EffectIcons.of_passive(PassiveNote.make(&"set:x", "套装", 1)), null, "没图的常驻格照旧首字")
	for cid in ["god_earth_strive", "god_earth_vital", "god_earth_train_up", "god_earth_sisyphus", "god_earth_stone_up", "god_nature_food", "god_nature_herb", "god_nature_near_up"]:
		t.check(EffectIcons.of_passive(PassiveNote.make(StringName("card:" + cid), cid, 1)) != null, "神的牌有图：%s" % cid)
	t.check(not EffectIcons.passive_full_color(haste), "轴图照旧着色")
	t.check(EffectIcons.of_passive(PassiveNote.make(&"card:god_brute_exert", "竭力", 1)) != null, "神的牌有牌面图标就用")
	t.check(EffectIcons.of_passive(PassiveNote.make(&"run_buff:card_vitality", "x", 1)) != null, "一局 buff 有牌面图标就用")
	t.eq(EffectIcons.of_passive(PassiveNote.make(&"card:no_such_card", "x", 1)), null, "没有牌面图标照旧首字")

	var panel := CombatantPanel.new()
	panel.buff_defs = ContentLibrary.buffs()
	panel.passives = [faith, haste, slow, base]
	t.check(panel.icon_texture("passive:0") != null and panel.icon_texture("passive:1") != null, "面板：信仰格、轴格有图")
	t.check(panel.icon_texture("passive:3") != null, "面板：基础属性格有图")
	t.eq(panel.chip_count("passive:1"), "6", "层数照旧写在右下角")
	t.eq(panel._group_of("passive:2"), 1, "减速常驻格按减益着色")
	t.eq(panel._group_of("passive:1"), 2, "加速常驻格按增益着色")
	panel.free()


static func run_passive_axis_sign(t: TestCase) -> void:
	t.begin("常驻轴格记下带符号的层数（栏里按它取增益 / 减益图）")
	var run := RunState.new()
	var input := CompileInput.new()
	input.axes = {StatAxes.ATTACK_SPEED: 3, StatAxes.DAMAGE_DEALT: -2}
	var found := {}
	for n in BattlePassives.of(run, input):
		if String(n.id).begins_with("axis:"):
			found[String(n.id)] = n.axis_stacks
	t.eq(found.get("axis:attack_speed"), 3, "加速 +3")
	t.eq(found.get("axis:damage_dealt"), -2, "虚弱 -2")
