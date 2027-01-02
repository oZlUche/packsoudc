## FUSE-01（docs/plans/2026-12-24-two-become-one.md）：八件两件合一的成品 —— 各合一次、各打一场或走一步，两件的脾气都在，拆了卖了都不赚
extends RefCounted

const U := preload("res://tests/battle/test_unique_01.gd")
const F := preload("res://tests/inventory/test_fusion_279.gd")
const G := preload("res://tests/battle/test_glove_01.gd")
const PREFIX := "user://test_fuse_01"

## 成品 → [原料, 原料, 占几格]
const MADE := {
	&"bell_hammer": [&"beat_hammer", &"cracked_bell", 5], &"anchor_shield": [&"belaying_pin", &"crab_shield", 6],
	&"lamp_hook": [&"miners_lamp", &"long_hook", 4], &"sand_glass_blade": [&"slow_sand", &"pendulum_blade", 4],
	&"rain_boots": [&"felt_boots", &"oilskin_umbrella", 4], &"echo_gloves": [&"left_glove", &"falconer_glove", 3],
	&"sap_blade": [&"tapping_knife", &"glazed_knife", 3], &"twin_mirror": [&"mirror_shield", &"turned_mirror", 6],
}


static func _spec(b: GridInventory, stamina: float = 5000.0) -> CombatantSpec:
	return U._spec(b, 100000.0, stamina)


static func _times(r: BattleResult, effect: String, uid: int) -> Array:
	return U._effect(r, effect).filter(func(e: BattleEvent) -> bool: return e.side == 0 and e.get_int(&"uid") == uid) \
		.map(func(e: BattleEvent) -> float: return snappedf(StatMath.to_float(e.time), 0.01))


## 这件自己打中的时刻
static func _hits(r: BattleResult, uid: int) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid) \
		.map(func(e: BattleEvent) -> float: return snappedf(StatMath.to_float(e.time), 0.01))


#region 合成
static func run_make(t: TestCase) -> void:
	t.begin("FUSE-01 · 八件各合一次：两件换一件；说明留空、只能合出来；稀有度高一档；占格不比两件加起来多；卖价、尘值不超过两件之和")
	var s := F._run()
	var cm := CraftingModule.of(s)
	var pool := s.items.ids()
	for id: StringName in MADE:
		var row: Array = MADE[id]
		s.board = GridInventory.new(Vector2i(6, 5), 1, false)     # 钟摆刃五格高
		var a := F._put(s.board, s.items, row[0], Vector2i(0, 0))
		var b := F._put(s.board, s.items, row[1], Vector2i(4, 0))
		var parts := ItemValue.of_instance(a) + ItemValue.of_instance(b)
		t.check(bool(cm.fuse(a.uid, b.uid)["ok"]) and s.board.item_count() == 1, "%s 合出来了" % id)
		var out := s.board.items()[0] as ItemInstance
		var d := out.def
		t.eq([d.id, d.cell_count(), d.description, d.is_no_random_source(), pool.has(id)], [id, row[2], "", true, false], String(id))
		t.eq(d.rarity, mini(4, maxi(a.def.rarity, b.def.rarity) + 1), "%s 高一档" % id)
		t.check(d.cell_count() <= a.def.cell_count() + b.def.cell_count(), "%s 占格" % id)
		t.check(ItemValue.of_instance(out) <= parts and Alchemy.dust_value(d) <= parts, "%s 卖掉、化成尘都不赚（%d / %d）" % [id, ItemValue.of_instance(out), parts])


static func run_clue(t: TestCase) -> void:
	t.begin("FUSE-01 · 图鉴线索：只见过一件原料就给半句，没见过的写成问号")
	var db := U._db()
	var book := Encyclopedia.new()
	book.items = db
	for id: StringName in MADE:
		var row: Array = MADE[id]
		var one: Array[RecipeDef] = [RecipeDef.find(RecipeDef.load_all(), row[0], row[1])]
		book.recipes = one
		book.lit = func(x: StringName) -> bool: return x == row[0]
		var line := book.recipe_lines()[-1]
		t.check(line.contains(Names.of(db.get_def(row[0]))) and line.contains(UiText.t("codex.unknown")) \
			and not line.contains(Names.of(db.get_def(row[1]))) and not line.contains(Names.of(db.get_def(id))), "%s：%s" % [id, line])
#endregion


#region 打架
static func run_bell(t: TestCase) -> void:
	t.begin("报时锤 · 每命中四下响一次，对手武器停 1 秒，一场两次；护甲见底那一下照旧")
	var db := U._db()
	var b := U._board()
	var it := U._put(b, db, &"bell_hammer", Vector2i(0, 0))
	var foe := U._board()
	U._put(foe, db, &"knife", Vector2i(0, 0))
	var r := U._fight(_spec(b), _spec(foe), 40.0)
	var hits := _hits(r, it.uid)
	t.eq(_times(r, StaggerWeapons.EFFECT, it.uid), [hits[3], hits[7]], "第 4、第 8 下")
	U._put(b, db, &"leather_armor", Vector2i(5, 0))
	r = U._fight(_spec(b), _spec(foe), 40.0)
	var holds := U._effect(r, StaggerWeapons.EFFECT).map(func(e: BattleEvent) -> float: return StatMath.to_float(e.get_int(&"amount")))
	holds.sort()
	t.eq(holds, [1.0, 1.0, 2.5], "护甲打空时再停 2.5 秒")


static func run_anchor(t: TestCase) -> void:
	t.begin("锚盾 · 最重的那件每重 8 格挡 +1，最多 +4；自己也砸人、不耗耐；护甲见底再 +3")
	var db := U._db()
	var b := U._board()
	var it := U._put(b, db, &"anchor_shield", Vector2i(0, 0))
	var block := func() -> float: return StatMath.to_float(_spec(b).item_of(it.uid).stats.total_of(BattleStats.BLOCK))
	t.eq([TwoInOne.heaviest(b), block.call()], [it, 6.0], "只有它自己（重 10）：5 + 1")
	var heavy := U._put(b, db, &"greatsword", Vector2i(3, 0))
	t.eq(block.call(), 5.0 + mini(4, int(ItemWeight.of(heavy.def) / 8.0)), "双手剑重 %d" % ItemWeight.of(heavy.def))
	heavy.state[ItemWeight.WEIGHT_MULT_KEY] = 10.0
	t.eq(block.call(), 9.0, "再重也只加到 4")
	t.check("".join(TwoInOne.tip_lines(it, b)).contains("8"), "写得出来")
	b.remove(heavy.uid)
	U._put(b, db, &"leather_armor", Vector2i(3, 0))
	var foe := U._board()
	U._put(foe, db, &"greatsword", Vector2i(0, 0))
	var r := U._fight(_spec(b), _spec(foe), 30.0)
	t.check(_hits(r, it.uid).size() >= 20, "砸了 %d 下" % _hits(r, it.uid).size())
	t.eq(_times(r, RaiseOwnBlock.EFFECT, it.uid).size(), 1, "护甲打空时加一次")


static func run_lamp(t: TestCase) -> void:
	t.begin("灯钩 · 指着的那格空着才有矿灯的护甲和去毒；每空一格伤害 +8%，最多三格；指着东西只剩长钩")
	var db := U._db()
	for row: Array in [[0, 0], [1, 1], [2, 2]]:     # 竖着放，原点在第几行 = 头顶空几格
		var b := U._board()
		var it := U._put(b, db, &"lamp_hook", Vector2i(2, row[0]))
		var st := _spec(b).item_of(it.uid)
		t.eq([st.stats.total_of(BattleStats.DAMAGE), StatMath.to_float(st.stats.total_of(BattleStats.MAX_ARMOR)), st.rules.size()],
			[StatMath.mul(StatMath.from_float(18.0), StatMath.from_float(1.0 + 0.08 * row[1])), 12.0 if row[1] > 0 else 0.0, 2 if row[1] > 0 else 1], "头顶空 %d 格" % row[1])
	var flat := U._board()
	var lying := U._put(flat, db, &"lamp_hook", Vector2i(0, 3), 1)
	t.eq(_spec(flat).item_of(lying.uid).stats.total_of(BattleStats.DAMAGE), StatMath.mul(StatMath.from_float(18.0), StatMath.from_float(1.24)), "转一下朝右：右边空着，也只算三格")
	U._put(flat, db, &"knife", Vector2i(4, 2))
	t.eq(_spec(flat).item_of(lying.uid).rules.size(), 1, "朝右的那格被占：灯不亮")
	var foe := U._board()
	U._put(foe, db, &"poisoned_knife", Vector2i(0, 0))
	var b2 := U._board()
	U._put(b2, db, &"lamp_hook", Vector2i(2, 2))
	var r := U._fight(_spec(b2), _spec(foe), 12.0)
	t.check(r.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_UNSTACKED and e.side == 0 and e.get_name(&"buff") == &"poison"), "去过毒")


static func run_sand(t: TestCase) -> void:
	t.begin("沙漏刃 · 流沙从第 10 秒起往前挪，每命中一次早 0.5 秒，只来一次；来了以后打得更快")
	var db := U._db()
	var b := U._board()
	var it := U._put(b, db, &"sand_glass_blade", Vector2i(0, 0))
	var r := U._fight(_spec(b), U._dummy(), 25.0)
	var on := r.log.filter(func(e: BattleEvent) -> bool: return e.name in [BattleEvent.STATUS_APPLIED, BattleEvent.STATUS_STACKED] and e.side == 0 and e.get_name(&"buff") == &"slow_sand")
	t.eq(on.size(), 1, "一场一次")
	var at := StatMath.to_float((on[0] as BattleEvent).time)
	var hits := _hits(r, it.uid)
	var early := hits.filter(func(x: float) -> bool: return x < at).size()
	t.check(absf(at - (10.0 - 0.5 * early)) < 0.02, "打中 %d 下，第 %.2f 秒" % [early, at])
	var late := hits.filter(func(x: float) -> bool: return x > at)
	t.check(late[2] - late[1] < hits[1] - hits[0] - 0.3, "打得更快")
	var idle := U._fight(_spec(b, 0.0), U._dummy(), 25.0)
	on = idle.log.filter(func(e: BattleEvent) -> bool: return e.name in [BattleEvent.STATUS_APPLIED, BattleEvent.STATUS_STACKED] and e.side == 0 and e.get_name(&"buff") == &"slow_sand")
	t.eq(on.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [10.0], "一下都没打出来：就在第 10 秒")


static func run_echo(t: TestCase) -> void:
	t.begin("左右手 · 两只手套的效果都在；增益槽里两把轮流出手，另一把提前；只有一把就没有")
	var db := U._db()
	var b := U._board()
	var left := U._put(b, db, &"hand_axe", Vector2i(1, 1))
	var glove := U._put(b, db, &"echo_gloves", Vector2i(b.get_item(left.uid).origin.x + left.def.shape.size_rotated(0).x, 1))
	var r := U._fight(_spec(b), U._dummy(), 30.0)
	t.eq([Gloves.two_of(b, glove), Gloves.pairs(b), U._effect(r, "echo_gloves").size()], [[] as Array[int], {glove.uid: left.uid}, 0], "右边空着")
	t.check(U._effect(r, "left_glove").size() > 0, "左手的手套：再出一次")
	t.eq(U._effect(r, "falconer_glove").size(), 0, "没有宠物")
	var right := U._put(b, db, &"hand_axe", glove.origin + Vector2i(2, 0))
	var pup := U._put(b, db, &"pet_ember_pup", glove.origin + Vector2i(0, 2))
	t.not_null(pup, "手套下面放得下宠物")
	r = U._fight(_spec(b), U._dummy(), 30.0)
	t.eq(Gloves.two_of(b, glove), [left.uid, right.uid] as Array[int], "增益槽里两把")
	t.check(U._effect(r, "falconer_glove").size() > 0, "架鹰手套：叫宠物")
	var quick := U._effect(r, "echo_gloves")
	t.check(quick.size() >= 10 and quick.any(func(e: BattleEvent) -> bool: return e.get_int(&"target") == left.uid) \
		and quick.any(func(e: BattleEvent) -> bool: return e.get_int(&"target") == right.uid), "两把都提前过，共 %d 次" % quick.size())
	b.remove(glove.uid)
	var bare := U._fight(_spec(b), U._dummy(), 30.0)
	t.check(_hits(r, right.uid).size() > _hits(bare, right.uid).size(), "右边那把打得更多：%d / %d" % [_hits(r, right.uid).size(), _hits(bare, right.uid).size()])


static func run_sap(t: TestCase) -> void:
	t.begin("挂浆刀 · 命中八下之后的那一下带上挨着的药剂，一场一次；药剂自己的次数不少；没挨着就没有")
	var db := U._db()
	var b := U._board()
	var blade := U._put(b, db, &"sap_blade", Vector2i(1, 0))
	var potion := U._put(b, db, &"healing_draught", Vector2i(2, 0))
	var foe := U._board()
	U._put(foe, db, &"greatsword", Vector2i(0, 0))
	var r := U._fight(_spec(b), _spec(foe), 30.0)
	var hits := _hits(r, blade.uid)
	t.eq(_times(r, SipRemedy.EFFECT, blade.uid), [hits[8]], "第 9 下")
	var healed := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"key") == &"hp" and e.get_int(&"delta") > 50 * StatMath.ONE)
	t.eq(healed.size(), 1, "回了一口（生命没掉过半，药剂自己没喝）")
	t.eq(r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == potion.uid).size(), 0, "不算药剂出手")
	b.remove(potion.uid)
	b.place(potion, Vector2i(5, 0), 0)
	r = U._fight(_spec(b), _spec(foe), 30.0)
	t.eq(_times(r, SipRemedy.EFFECT, blade.uid), [], "没挨着")


static func run_twin(t: TestCase) -> void:
	t.begin("对镜 · 挡五下还 12 点；减益转给对手；紧挨着的两件算相邻，多了取贴得最长的两件；拿在手上也看得到")
	var db := U._db()
	var b := U._board()
	var stone := U._put(b, db, &"whetstone", Vector2i(0, 0))
	var mirror := U._put(b, db, &"twin_mirror", Vector2i(1, 0))
	var sword := U._put(b, db, &"greatsword", Vector2i(3, 0))     # 剑身贴着镜子右边两格
	t.eq(U._dmg(_spec(b), sword), 30.0, "双手剑隔着镜子吃到磨刀石：29 + 1")
	t.eq(RuleBreakers.bridge_links(b), [[stone.uid, sword.uid, "grant"]], "界面画的也是这一条")
	b.remove(mirror.uid)
	t.eq(U._dmg(_spec(b), sword), 29.0, "拿走就没有")
	t.eq(RuleBreakers.bridge_links(b, mirror.def, 0, Vector2i(1, 0)), [[stone.uid, sword.uid, "grant"]], "拿着镜子")
	b.place(mirror, Vector2i(1, 0), 0)
	var wide := U._put(b, db, &"round_shield", Vector2i(1, 2))     # 贴两格
	t.eq(RuleBreakers.twin_pair(b), [stone.uid, sword.uid] as Array[int], "都贴两格：靠上的两件")
	b.remove(stone.uid)
	t.eq(RuleBreakers.twin_pair(b), [sword.uid, wide.uid] as Array[int], "空出来就轮到盾")
	b.place(stone, Vector2i(0, 1), 0)     # 只贴一格
	t.eq(RuleBreakers.twin_pair(b), [sword.uid, wide.uid] as Array[int], "只贴一格的排在后面")
	t.eq(U._dmg(_spec(b), sword), 29.0, "没排上的磨刀石不连")
	var alone := U._board()
	var solo := U._put(alone, db, &"twin_mirror", Vector2i(0, 0))
	var foe := U._board()
	U._put(foe, db, &"bonefang_dagger", Vector2i(0, 0))
	var r := U._fight(_spec(alone), _spec(foe), 20.0)
	t.check(U._effect(r, "twin_mirror").size() >= 2, "减益转走 %d 次" % U._effect(r, "twin_mirror").size())
	t.check(_hits(r, solo.uid).size() >= 2, "还了 %d 下" % _hits(r, solo.uid).size())
	U._put(alone, db, &"turned_mirror", Vector2i(4, 0))
	t.eq(U._effect(U._fight(_spec(alone), _spec(foe), 20.0), "twin_mirror").size() \
		+ U._effect(U._fight(_spec(alone), _spec(foe), 20.0), "turned_mirror").size(), U._effect(r, "twin_mirror").size(), "再带一面反面镜也只有一份")


static func run_words(t: TestCase) -> void:
	t.begin("FUSE-01 · 八件的悬浮窗中英都写得出来，没有漏掉的键和没填上的格子")
	var db := U._db()
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for id: StringName in MADE:
			var b := G._bag(db, [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)])
			var it := U._put(b, db, id, Vector2i(1, 1))
			U._put(b, db, &"bandage", Vector2i(0, 1))
			var text := ItemTooltip.describe(it, b)
			t.check(text != "" and ["tip.", "fx.", "place.", "%s", "%d", "%%"].all(func(x: String) -> bool: return not text.contains(x)), "%s %s：%s" % [lang, id, text])
	UiText.lang = was
#endregion


#region 走图
static func _flow(chapter: String) -> GameFlow:
	var f := G._trial({"kind": "event", "chapter": chapter}, &"felt_boots")
	var b := f.run.board
	for it: ItemInstance in b.items().duplicate():
		if not it.def.is_bag:
			b.remove(it.uid)
	var boots := ItemInstance.create(f.items.get_def(&"rain_boots"), 0)
	for x in b.size.x:
		if b.place(boots, Vector2i(x, Boots.bottom_row(b) - 1), 0):
			break
	return f


static func run_rain(t: TestCase) -> void:
	t.begin("踩水靴 · 头两次超重多付各少 1；矿井的水、山径的雷云头两次不算，别处的侵蚀照旧；待着不抵；存读记得")
	for row: Array in [["sunken_mine", 2], ["thunder_ridge", 2], ["free_mode", 0]]:
		var f := _flow(row[0])
		var run := f.run
		t.not_null(Boots.worn(run.board), "%s：穿上了" % row[0])
		t.eq([BootsRun.cuts_left(run), BootsRun.dry_left(run)], [2, row[1]], "%s：还能抵几次" % row[0])
		var field := run.travel.erosion
		if field == null:
			G._done(f)
			continue
		run.events.pending = {}
		field.eroded_bands = 99
		var node := run.map.get_node(run.travel.current_id)
		var hits := [0]
		field.applied.connect(func(_n: MapNode, _d: Dictionary) -> void: hits[0] += 1)
		field.settle(node, false)
		t.eq(int(run.boots.get("rain", 0)), 0, "待着不算遇到")
		var to := [NodeTrial.SPAWN] as Array[int]
		var before := ActionPreview.of(run, to)
		for i in 2:
			field.settle(node, true)
		t.eq(int(run.boots.get("rain", 0)), row[1], "%s：用掉 %d 次" % [row[0], row[1]])
		var after := ActionPreview.of(run, to)
		var cost := func(p: Dictionary) -> Array: return [p[ActionPreview.VITALITY], p[ActionPreview.VITALITY_MAYBE], p[ActionPreview.MONEY], p[ActionPreview.MONEY_MAYBE], p[ActionPreview.ITEM_LAYER]]
		t.eq(cost.call(before) == [0, 0, 0, 0, 0], row[1] > 0, "%s：走之前的预告：还能抵就什么都不扣 %s" % [row[0], cost.call(before)])
		t.check(cost.call(after) != [0, 0, 0, 0, 0], "%s：用完了就照旧 %s" % [row[0], cost.call(after)])
		t.eq(BootsRun.from_save(JSON.parse_string(JSON.stringify(run.to_dict().get("boots", {})))), run.boots, "存读记得")
		G._done(f)


static func run_chill(t: TestCase) -> void:
	t.begin("踩水靴 · 渡口的寒意头两次升级不算，预告一样；用完照旧升；脱了就没有")
	var f := _flow("frozen_ford")
	var run := f.run
	var chill := ChillModule.of(run)
	t.not_null(chill, "渡口有寒意")
	t.eq(chill.climb_forecast(3)["level"], 1, "连着三次：预告只升一级")
	t.eq(run.boots, {}, "看看不算用")
	for want: int in [0, 0, 1]:
		chill.climb()
		t.eq(chill.level, want, "寒意 %d 级" % want)
	t.eq(run.boots, {"rain": 2}, "用掉两次")
	run.boots = {}
	run.board.remove(Boots.worn(run.board).uid)
	chill.climb()
	t.eq(chill.level, 2, "脱了就照旧")
	G._done(f)
#endregion
