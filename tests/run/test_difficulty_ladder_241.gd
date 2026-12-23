## 241（作者 10-22）：进阶一拆成三级，每级只管一样、只写一行 —— Ⅰ 体力上限 −1、Ⅱ 加侵蚀、Ⅲ 再加猎手；
## 一局只挂一个难度，所以每级的数据带齐到自己为止；Ⅰ 由成就「满载而归」解锁，Ⅱ、Ⅲ 各由在上一级撤离一次解锁
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _by_id(list: Array, id: StringName) -> DifficultyDef:
	for d in list:
		if (d as DifficultyDef).id == id:
			return d
	return null


static func _kinds(d: DifficultyDef) -> Array:
	var out: Array = []
	for m in d.mechanics:
		out.append("erosion" if m is ErosionMechanic else ("hunters" if m is HunterMechanic else "?"))
	return out


static func run_ladder_data(t: TestCase) -> void:
	t.begin("241 · 三级的数据：一级一样东西、机制带齐到本级；解锁链 Ⅰ → Ⅱ → Ⅲ → Ⅳ")
	var all := GameFlow.load_difficulties()
	var one := _by_id(all, &"ascension_1")
	var two := _by_id(all, &"ascension_2")
	var three := _by_id(all, &"ascension_3")
	t.check(one != null and two != null and three != null, "三级都在")
	if one == null or two == null or three == null:
		return
	t.eq([one.level, two.level, three.level], [1, 2, 3], "档位 1 / 2 / 3")
	t.eq([_kinds(one), _kinds(two), _kinds(three)], [[], ["erosion"], ["erosion", "hunters"]], "Ⅰ 无机制、Ⅱ 侵蚀、Ⅲ 侵蚀 + 猎手")
	for d: DifficultyDef in [one, two, three]:
		var fx: Array[RunEffect] = d.run_effects()
		t.check(fx.is_empty() and d.enemy_hp_percent == 10 * d.level and d.gear_cap_battle > 0, "%s：体力上限 −1 不回来；配装变好；454 起敌人生命每级 +10%%" % d.id)
		t.check(not d.challenge.contains("；") and d.challenge.length() <= 10, "%s：中文一行（%s）" % [d.id, d.challenge])
		t.check(String(d.challenges.get("en", "")) != "", "%s：有英文" % d.id)
	t.eq([one.requires_unlock, two.requires_unlock, three.requires_unlock], [&"ascension_1", &"ascension_2", &"ascension_3"], "各要各的解锁")
	t.eq([one.grants_unlock, two.grants_unlock, three.grants_unlock], [&"ascension_2", &"ascension_3", &"ascension_4"], "Ⅰ 发 Ⅱ、Ⅱ 发 Ⅲ、Ⅲ 发 Ⅳ（320）")
	t.eq(three.hunter_bracket_steps(), [0, 5, 10, 20] as Array[int], "猎手段位表原数")
	var em := two.mechanics[0] as ErosionMechanic
	t.eq(em.effects.size(), 2, "侵蚀两条：扣体力、掉钱（关着）；损坏道具拆了（320 A，作者 11-14）")
	t.check(not em.effects.any(func(e: ErosionEffect) -> bool: return e is ErodeDamageItem), "没有损坏道具")


static func frame_rows_fit_one_line(t: TestCase, root: Window) -> void:
	t.begin("241 · 纸卷上三级各占一行（中英都不折行）")
	var all := GameFlow.load_difficulties()
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var scroll := ChallengeScroll.new()
		root.add_child(scroll)
		var lines: Array = []
		for id in [&"ascension_1", &"ascension_2", &"ascension_3"]:
			var d := _by_id(all, id)
			if d != null:
				lines.append([d.level, Names.pick(d.challenges, d.challenge)])
		scroll.set_lines(lines, false)
		for row in scroll.rows():
			t.eq(float(row["h"]), ChallengeScroll.ROW_MIN_H, "%s：%s 一行高" % [lang, row["text"]])
		root.remove_child(scroll)
		scroll.free()
	UiText.lang = was


static func frame_extract_unlocks_next(t: TestCase, _root: Window) -> void:
	t.begin("241 → 466 · 撤离记下最高契约点数、开铜板（旧进阶局按对应选择折算）；不再逐档发解锁")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var all := GameFlow.load_difficulties()
	for case in [["ascension_1", 2], ["pact14", 14]]:
		var f := Support.flow(c, "ladder241")
		f.difficulties = all
		var d: DifficultyDef = _by_id(all, &"ascension_1") if case[0] == "ascension_1" else Pact.compose(Pact.legacy(6))
		var opened: bool = case[0] != "ascension_1"
		f.meta.grant_unlock(&"ascension_1" if not opened else Pact.UNLOCK)     # 旧进阶局（迁移前开的）/ 契约局要铜板开着
		var run := f.begin(c.chapter, kit, 5, [] as Array[int], null, [], d)
		t.check(run != null and run.difficulty == d, "%s 开局" % case[0])
		if run == null:
			continue
		if opened:     # 读档续局：内容里没有 pact 这一份，按规则快照拿回合成的难度
			var back := run.resolve_difficulty(f.difficulty_of(run.difficulty_id))
			t.check(back != null and back.id == Pact.ID and back.points == 14 and back.enemy_hp_percent == 60 and back.pact == d.pact, "续局按快照拿回 14 点的契约难度")
		f.pick_spawn(run.map.entry_ids[0])
		var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
		var there := int(near["id"]) >= 0 and Support.walk_to(f, int(near["id"]), GameFlow.Screen.EVENT)
		t.check(there and not run.is_over(), "%s：走到撤离点" % case[0])
		t.check(f.meta.has_unlock(Pact.UNLOCK) == opened and f.meta.pact_best == 0, "撤离前没有最高点数")
		if there and not run.is_over():
			t.check(f.extract(), "撤离")
			t.check(f.meta.has_unlock(Pact.UNLOCK), "%s 撤离 → 铜板开" % case[0])
			t.eq(f.meta.pact_best, int(case[1]), "%s 撤离 → 最高 %d 点" % [case[0], case[1]])
			t.check(not f.meta.has_unlock(&"ascension_2"), "不再发下一档的旧解锁")
			var row: Dictionary = f.meta.history[0] if not f.meta.history.is_empty() else {}
			if case[0] == "pact14":
				t.eq(int(row.get("pact_points", -1)), 14, "战绩记下 14 点")
				t.eq(row.get("difficulty", ""), "pact", "战绩的难度 id = pact")
				t.check(absf(float((row.get("score_parts", {}) as Dictionary).get("mult", 0.0)) - 1.5) < 0.0001, "计分系数 1.5（和旧进阶六一样）")
			else:
				t.check(not row.has("pact_points"), "旧进阶局的战绩不加点数（显示原名）")
		Support.cleanup("ladder241")
