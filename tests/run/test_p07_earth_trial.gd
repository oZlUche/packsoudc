## P07-0 大地免费试摆（Codex docs/collaboration/推进/P07-0-earth.md）· 核心：
## E1 三种摆法与替代位置（贴边大地 32 护甲 → 支柱 1 次 × 5 层 → 穹顶 20 真实伤害）、关掉示例牌只去掉它那份、与真实编译对照、
## 缺格、旋转、窄棋盘没有支柱、不参战件；E2 撤销、重置、非法落点；E3 借用不动真实编号与随机数。
## 预期数照执行单手抄（钢圆盾 2×2、磐石 8 / 格、天光 5 / 格、支柱 5 层），不从 [EarthTrial] 生成
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")


static func _items() -> ItemDatabase:
	var items := ItemDatabase.new()
	items.load_dir()
	return items


static func _role(t: EarthTrial, target: GridInventory = null) -> StringName:
	var got: Dictionary = t.measure(target if target != null else t.board)["roles"]
	return got.get(t.shield_uid(), &"")


static func _gains(t: EarthTrial, target: GridInventory = null) -> Array:
	var m := t.measure(target if target != null else t.board)
	return [m["armor"], m["pillars"] * (1 if int(m["stacks"]) > 0 else 0), m["stacks"], m["sky"]]


static func run_layouts(t: TestCase) -> void:
	t.begin("P07-0 · E1 执行单三种摆法：(0,1) 大地 32 护甲 → (1,1) 支柱 1 次 × 5 层 → (2,2) 穹顶 20 真实伤害；撤销回上一步；另一侧内圈也能当支柱")
	var items := _items()
	if not EarthTrial.available(items):
		t.check(false, "钢圆盾与三张示例牌都在内容里")
		return
	var et := EarthTrial.new(items)
	var uid := et.shield_uid()
	t.eq([et.board.size, et.board.get_item(uid).origin, et.board.get_item(uid).def.id], [Vector2i(7, 7), Vector2i(0, 1), &"steel_round_shield"], "7×7 练习棋盘，钢圆盾贴左边 (0,1)")
	t.eq(_role(et), EarthHeaven.GROUND, "(0,1) 贴边：大地")
	t.eq(_gains(et), [32, 0, 5, 0], "磐石 4 格 × 8 = 32 护甲；没有支柱、穹顶")
	t.check(et.move(uid, Vector2i(1, 1), 0), "移到 (1,1)")
	t.eq(_role(et), EarthHeaven.PILLAR, "(1,1)：支柱")
	t.eq(_gains(et), [0, 1, 5, 0], "失去 32 护甲，换成 1 次随机增益、5 层")
	t.check(et.move(uid, Vector2i(2, 2), 0), "移到 (2,2) 覆盖中心")
	t.eq(_role(et), EarthHeaven.DOME, "(2,2)：穹顶")
	t.eq(_gains(et), [0, 0, 5, 20], "失去支柱那次增益，天光 4 格 × 5 = 20 真实伤害")
	t.check(et.undo(), "撤销")
	t.eq([et.board.get_item(uid).origin, _role(et)], [Vector2i(1, 1), EarthHeaven.PILLAR], "撤销回 (1,1) 支柱")
	t.check(et.move(uid, Vector2i(4, 4), 0), "换到另一侧内圈 (4,4)")
	t.eq([_role(et), _gains(et)], [EarthHeaven.PILLAR, [0, 1, 5, 0]], "(4,4) 也是支柱：没有唯一正确格")
	t.check(et.move(uid, Vector2i(3, 3), 0) and _role(et) == EarthHeaven.DOME, "(3,3) 也碰到正中：穹顶")
	t.check(et.move(uid, Vector2i(5, 3), 0) and _role(et) == EarthHeaven.GROUND, "(5,3) 贴右边：大地")


static func run_cards(t: TestCase) -> void:
	t.begin("P07-0 · E1 关掉示例牌只去掉它那一份：分层照样认得出；盾自己的格挡不进比较")
	var et := EarthTrial.new(_items())
	var uid := et.shield_uid()
	et.set_card(EarthHeavenPerk.ROCK, false)
	t.eq([_role(et), _gains(et)], [EarthHeaven.GROUND, [0, 0, 5, 0]], "没带磐石：还是大地，但没有护甲")
	et.set_card(EarthHeavenPerk.ROCK, true)
	t.eq(_gains(et)[0], 32, "带回磐石：32")
	et.move(uid, Vector2i(1, 1), 0)
	et.set_card(EarthHeavenPerk.PILLAR, false)
	t.eq([_role(et), _gains(et)], [EarthHeaven.PILLAR, [0, 0, 0, 0]], "没带支柱：区域照样是支柱，没有增益")
	et.set_card(EarthHeavenPerk.PILLAR, true)
	et.move(uid, Vector2i(2, 2), 0)
	et.set_card(EarthHeavenPerk.SKY, false)
	t.eq([_role(et), _gains(et)], [EarthHeaven.DOME, [0, 0, 5, 0]], "没带天光：还是穹顶，没有真实伤害")
	t.check(not et.has_card(EarthHeavenPerk.SKY) and et.has_card(EarthHeavenPerk.ROCK), "开关只动那一张")
	t.check(not et.measure().has("block"), "比较里没有盾自己的格挡")


## 同一布局放进真正开局的一局（奉大地、拿着同三张牌）里编译，天地规则的护甲、真实伤害、支柱件数与试摆一致
static func run_compile(t: TestCase) -> void:
	t.begin("P07-0 · E1 与真实编译对照：同一块 7×7 棋盘放进奉大地的一局编译，天地规则的护甲 / 真实伤害 / 支柱件数与试摆一样")
	var items := _items()
	var et := EarthTrial.new(items)
	var uid := et.shield_uid()
	for at in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 2)]:
		et.move(uid, at, 0)
		var run := G._start(81, &"earth")
		if run == null or LevelModule.of(run) == null:
			t.check(false, "开一局奉大地")
			return
		var lv := LevelModule.of(run)
		for cid in EarthTrial.CARDS:
			lv.taken[String(cid)] = 1
		run.board = et.board.layout_copy()
		var spec := run.compile_player()
		var e: EarthHeaven = null
		for rr in spec.set_rules:
			if not (rr as AbilityRule).effects.is_empty() and (rr as AbilityRule).effects[0] is EarthHeaven:
				e = (rr as AbilityRule).effects[0]
		var m := et.measure()
		t.check(e != null and [e.armor_gain, e.sky_true, e.pillar, e.ground, e.dome] == [m["armor"], m["sky"], m["pillars"], 1 if _role(et) == EarthHeaven.GROUND else 0, 1 if _role(et) == EarthHeaven.DOME else 0],
			"%s：编译 %s 与试摆 %s 一致" % [at, str([e.armor_gain, e.sky_true, e.pillar]) if e != null else "缺", [m["armor"], m["sky"], m["pillars"]]])
		run.dispose()


static func run_shapes(t: TestCase) -> void:
	t.begin("P07-0 · E1 缺格、旋转、跨区优先、窄棋盘没有支柱、不参战件")
	var items := _items()
	var et := EarthTrial.new(items)
	var uid := et.shield_uid()
	# 缺格：挨着缺格也算贴边
	var holed := et.board.layout_copy()
	holed.remove(uid)
	holed.set_blocked(Vector2i(3, 2), true)
	var copy := et.item(uid).layout_copy()
	t.check(holed.place(copy, Vector2i(3, 3), 0), "(3,3) 放得下")
	t.eq(_role(et, holed), EarthHeaven.GROUND, "正中但挨着缺格 (3,2)：大地（贴边优先）")
	# 跨区：一格在最外圈、一格在内圈 → 只算大地一次
	var cross := et.board.layout_copy()
	cross.remove(uid)
	var c2 := et.item(uid).layout_copy()
	cross.place(c2, Vector2i(0, 2), 0)
	var got: Dictionary = et.measure(cross)["roles"]
	t.eq([got.size(), got.get(uid)], [1, EarthHeaven.GROUND], "跨大地与支柱：只算一次、算大地")
	# 旋转：长剑 1×3 横竖放，按实际占格
	var sword := ItemInstance.create(items.get_def(&"longsword"))
	sword.uid = EarthTrial.UID_BASE + 7
	var turn := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	t.check(turn.place(sword, Vector2i(3, 1), 1) or turn.place(sword, Vector2i(3, 1), 0), "长剑放进 (3,1)")
	var cells: Array = []
	for local in sword.cells():
		cells.append(sword.origin + local)
	var expect := EarthHeaven.GROUND if cells.any(func(c: Vector2i) -> bool: return c.x == 0 or c.y == 0 or c.x == 6 or c.y == 6) \
		else (EarthHeaven.DOME if cells.has(Vector2i(3, 3)) else EarthHeaven.PILLAR)
	t.eq((et.measure(turn)["roles"] as Dictionary).get(sword.uid), expect, "长剑朝向 %d 占 %s：按实际占格分层" % [sword.rotation, cells])
	# 窄棋盘 3×7：最深一圈就是正中那一列，里面的件都是穹顶，没有支柱
	var narrow := GridInventory.new(Vector2i(3, 7), RunState.BOARD_ID, false)
	var knife := ItemInstance.create(items.get_def(&"knife"))
	knife.uid = EarthTrial.UID_BASE + 8
	t.check(narrow.place(knife, Vector2i(1, 3), 0), "匕首放进窄棋盘正中")
	var m := et.measure(narrow)
	t.eq([(m["roles"] as Dictionary).get(knife.uid), m["pillars"]], [EarthHeaven.DOME, 0], "窄棋盘：正中是穹顶，没有支柱")
	# 不参战：不分层、不给牌的数
	var bench := et.board.layout_copy()
	bench.get_item(uid).set_benched(true)
	t.eq([(et.measure(bench)["roles"] as Dictionary).size(), et.measure(bench)["armor"]], [0, 0], "标了不参战：不分层、没有护甲")


static func run_ops(t: TestCase) -> void:
	t.begin("P07-0 · E2 非法落点给原因不动、连续撤销、重置回借来时、没有「应用」")
	var et := EarthTrial.new(_items())
	var uid := et.shield_uid()
	t.check(not et.move(uid, Vector2i(6, 6), 0), "(6,6) 出界：放不下")
	t.eq([et.reason, et.board.get_item(uid).origin, et.can_undo()], ["trial.invalid", Vector2i(0, 1), false], "原因写放不下，盾没动，没记撤销")
	et.move(uid, Vector2i(1, 1), 0)
	et.move(uid, Vector2i(2, 2), 0)
	et.move(uid, Vector2i(4, 4), 0)
	t.check(et.undo() and et.undo() and et.board.get_item(uid).origin == Vector2i(1, 1), "连续撤销两步回到 (1,1)")
	et.set_card(EarthHeavenPerk.SKY, false)
	et.reset()
	t.eq([et.board.get_item(uid).origin, et.can_undo(), et.has_card(EarthHeavenPerk.SKY)], [Vector2i(0, 1), false, false], "重置：盾回 (0,1)、撤销清空，示例牌开关不动")
	t.check(not et.confirm() and et.reason == "trial.demo_refuse", "试摆不能提交")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-0 · E3 借用不动真实编号；草稿局不装地图、钱包、时钟；牌只在草稿局里")
	var items := _items()
	var before := ItemInstance._next_uid
	var et := EarthTrial.new(items)
	t.eq(ItemInstance._next_uid, before, "建完编号计数器拨回原值")
	t.check(et.shield_uid() >= EarthTrial.UID_BASE, "借来的盾编号在借用区 %d" % et.shield_uid())
	var scratch: RunState = et._run
	t.check(scratch.map == null and scratch.wallet == null and scratch.travel == null and scratch.rng == null, "草稿局没有地图、钱包、时钟、随机数")
	et.move(et.shield_uid(), Vector2i(1, 1), 0)
	et.set_card(EarthHeavenPerk.ROCK, false)
	t.eq(ItemInstance._next_uid, before, "摆来摆去也不动编号")
	var other := EarthTrial.new(items)
	t.check(other.has_card(EarthHeavenPerk.ROCK) and other.board.get_item(other.shield_uid()).origin == EarthTrial.START, "另开一次：从头来，不继承上次")


static func run_pool(t: TestCase) -> void:
	t.begin("P07-0 · E5 牌池基线：每张大地牌的原因与 eligible 一致；隐藏牌不进候选；升级版要原牌、擎天一柱要支柱、提炼要压缩；奉别的神全不出；BAN 范围空")
	const P := preload("res://tools/p07/earth_pool.gd")
	t.check(EarthPool.BAN_SCOPE.is_empty(), "试摆期间出征前 BAN 可写范围为空")
	for state in P.STATES:
		var run: RunState = P.make(state)
		if run == null:
			t.check(false, "%s：开局" % state)
			continue
		var lv := LevelModule.of(run)
		var bad: Array = []
		for row in EarthPool.table(lv):
			if bool(row["eligible"]) != (String(row["why"]) == ""):
				bad.append(row["id"])
			if row["group"] == "hidden" and bool(row["eligible"]):
				bad.append("hidden:" + String(row["id"]))
		t.eq(bad, [], "%s：原因与判定逐张一致、隐藏牌都不可抽" % state)
		var seen: Dictionary = P.sample(run)
		var hidden := []
		for kind in seen:
			for cid in seen[kind]:
				if bool(lv.rules().card(StringName(cid)).get("hidden", false)):
					hidden.append(cid)
		t.eq(hidden, [], "%s：抽 %d 次普通选牌和质变位，隐藏牌一次都没出" % [state, P.DRAWS])
		var why := {}
		for row in EarthPool.table(lv):
			why[String(row["id"])] = String(row["why"])
		match state:
			"default":
				t.eq([why["god_earth_pillar_sky"], why["god_earth_refine"], why["god_earth_rock_up"], why["god_earth_rock"]],
					["after:god_earth_pillar", "after:god_earth_compress", "base:god_earth_rock", ""], "默认：擎天一柱要支柱、提炼要压缩、升级版要原牌，磐石能出")
			"prereq":
				t.eq([why["god_earth_pillar_sky"], why["god_earth_refine"], why["god_earth_rock_up"], why["god_earth_rock"]], ["", "", "", "taken"], "前置拿了：解开，原牌拿过不再出")
			"all_quals":
				t.check(not lv.has_qual_pool() and not seen["qual"].keys().any(func(c) -> bool: return lv.rules().god_of(StringName(c)) == &"earth"), "质变全拿完：质变位改出通用牌，不出大地")
			"brute", "faithless":
				t.check(why.values().all(func(w: String) -> bool: return w == "other_god" or w == "hidden"), "%s：大地的牌一张都不出" % state)
		run.dispose()
