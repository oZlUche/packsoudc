## P04-3 · 孤王行囊、词条生效、大地守护分层（A4、A5 的编译部分）。正式编译走 [BattleCompiler.compile]，与试摆共用
extends RefCounted

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Trial := preload("res://core/run/layout_trial.gd")


static func _board(size: Vector2i = Vector2i(6, 4)) -> GridInventory:
	return GridInventory.new(size, 1, true)


static func _block(board: GridInventory, uid: int, faith: StringName = &"") -> int:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(faith)     # 与 RunState.compile_player 一致：编译输入里是对象标签
	var it := BattleCompiler.compile(board, inp).item_of(uid)
	return roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK))) if it != null else -999


static func _stat(board: GridInventory, uid: int, key: StringName) -> int:
	var it := BattleCompiler.compile(board, CompileInput.new()).item_of(uid)
	return it.stats.total_of(key) if it != null else -999


static func _fighters(board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if not board.acts_as_bag(inst.def) and not inst.is_benched():
			out.append(inst.uid)
	out.sort()
	return out


static func run_lone_math(t: TestCase) -> void:
	t.begin("P04-3 · A4 手算：孤王 4→8→4→8，铆钉挎包 6→6")
	var db := Bags._db()
	var lone_def := db.get_def(&"lone_king_pack")
	t.not_null(lone_def, "孤王行囊已导入")
	if lone_def == null:
		return
	t.eq(lone_def.shape.size_rotated(0), Vector2i(3, 2), "3×2")
	t.eq(lone_def.rarity, 2, "蓝档")
	t.eq(lone_def.description, "", "说明留空给作者")
	var board := _board()
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	t.eq(BuildLayers.free_cells(board, lone.uid), 4, "6 格包占 2 空 4")
	t.eq(_block(board, buckler.uid), 8, "4 + 4 = 8")
	var gauze := Bags._put(board, db, &"bandage", Vector2i(2, 0))
	t.not_null(gauze, "放进纱布")
	t.eq(_block(board, buckler.uid), 4, "第二件进包变回 4")
	t.eq(BuildLayers.solo_of(board, lone.uid, [buckler.uid, gauze.uid] as Array[int]).get("why"), "crowded", "原因：不止一件")
	board.remove(gauze.uid)
	t.eq(_block(board, buckler.uid), 8, "移走恢复 8")
	board.remove(buckler.uid)
	board.remove(lone.uid)
	t.check(not board.has_item(lone.uid), "拿走孤王")
	Bags._put(board, db, &"studded_satchel", Vector2i.ZERO)
	buckler = Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	t.eq(_block(board, buckler.uid), 6, "铆钉挎包 6")
	Bags._put(board, db, &"bandage", Vector2i(1, 0))
	t.eq(_block(board, buckler.uid), 6, "加纱布仍 6")


static func run_lone_edges(t: TestCase) -> void:
	t.begin("P04-3 · 孤王：跨包、停用物、清单外、零空格、旋转、多格只算一件")
	var db := Bags._db()
	var board := _board()
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	Bags._put(board, db, &"bag_small", Vector2i(3, 0))
	var plating := Bags._put(board, db, &"brass_plating", Vector2i(2, 0), 1)
	t.not_null(plating, "横放跨两包")
	if plating != null:
		t.check(board.straddlers_of(lone.uid).has(plating.uid), "是跨包件")
		t.eq(BuildLayers.solo_of(board, lone.uid, [plating.uid] as Array[int]).get("uid"), plating.uid, "两边各一格：算左边的孤王")
		t.eq(_block(board, plating.uid), 7, "本体 2，空五格 +5")
		board.remove(plating.uid)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	var gauze := Bags._put(board, db, &"bandage", Vector2i(2, 1))
	gauze.set_benched(true)
	t.eq(_block(board, buckler.uid), 4, "停用物占位不算空格，也不让小盾独占")
	board.remove(gauze.uid)
	buckler.set_benched(true)
	var got := BuildLayers.solo_of(board, lone.uid, [] as Array[int])
	t.eq(got.get("why"), "benched", "独占的那件不参战就不生效")
	buckler.set_benched(false)
	board.remove(buckler.uid)
	var alone := Bags._put(board, db, &"bandage", Vector2i.ZERO)
	t.eq(BuildLayers.solo_of(board, lone.uid, [alone.uid] as Array[int]).get("why"), "no_stat", "清单外只占格")
	board.remove(alone.uid)
	var armor := Bags._put(board, db, &"leather_armor", Vector2i.ZERO)
	t.not_null(armor, "皮甲 3×2 塞满")
	if armor != null:
		t.eq(BuildLayers.solo_of(board, lone.uid, [armor.uid] as Array[int]).get("why"), "no_room", "零空格无收益")
		t.eq(_stat(board, armor.uid, BattleStats.MAX_ARMOR), 105 * StatMath.ONE, "皮甲照旧 105")
		board.remove(armor.uid)
	var kite := Bags._put(board, db, &"kite_shield", Vector2i.ZERO, 1)
	t.not_null(kite, "鸢盾横放 3×2？")
	if kite != null:
		var cells := kite.cells().size()
		t.eq(_block(board, kite.uid), 9 + (6 - cells), "多格只算一件，空格按实际")


static func run_affix_compile(t: TestCase) -> void:
	t.begin("P04-3 · 词条生效：固定、比例、贴边、留白；条件不满足只休眠")
	var db := Bags._db()
	var board := _board(Vector2i(7, 5))
	var bag := Bags._put(board, db, &"bag_leather", Vector2i(1, 1))
	var sword := Bags._put(board, db, &"scimitar", Vector2i(1, 1))
	t.not_null(sword, "弯刀在皮包里、不贴边")
	if sword == null:
		return
	var base_dmg := _stat(board, sword.uid, BattleStats.DAMAGE)
	sword.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 2, "rolls": [{"id": "flat", "value": 1}, {"id": "pct", "value": 5}]}
	var expect := StatSet.new()
	expect.set_base(BattleStats.DAMAGE, base_dmg)
	StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.ADD, 1).apply_to(expect, 1)
	StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, 5).apply_to(expect, 1)
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), expect.total_of(BattleStats.DAMAGE), "固定 +1 与 +5% 走既有修饰和定点舍入")
	sword.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 1, "rolls": [{"id": "edge", "value": 2}]}
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), base_dmg, "离边界一圈：贴边休眠")
	sword.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 1, "rolls": [{"id": "room", "value": 2}]}
	t.eq(BuildLayers.free_cells(board, bag.uid), 5, "9 格包占 4 空 5")
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), base_dmg + 2 * StatMath.ONE, "留白 +2")
	var fillers: Array[ItemInstance] = []
	for y in 3:
		for x in 3:
			var c := Vector2i(1 + x, 1 + y)
			if board.cell_uid(c) == GridInventory.EMPTY_UID and BuildLayers.free_cells(board, bag.uid) > 1:
				fillers.append(Bags._put(board, db, &"bandage", c))
	t.eq(BuildLayers.free_cells(board, bag.uid), 1, "只剩 1 格")
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), base_dmg, "不足 2 格：留白休眠")
	board.remove(fillers[0].uid)
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), base_dmg + 2 * StatMath.ONE, "空回 2 格恢复")
	for f in fillers:
		if board.has_item(f.uid):
			board.remove(f.uid)
	board.remove(sword.uid)
	board.remove(bag.uid)
	Bags._put(board, db, &"bag_leather", Vector2i.ZERO)
	t.check(board.place(sword, Vector2i.ZERO), "挪到边上")
	sword.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 1, "rolls": [{"id": "edge", "value": 2}]}
	t.eq(_stat(board, sword.uid, BattleStats.DAMAGE), base_dmg + 2 * StatMath.ONE, "贴边 +2")
	t.check(not (ItemAffixes.candidates(db.get_def(&"riposte_buckler"), db)["ok"] as Array).has(ItemAffixes.PCT), "格挡不出比例词条（305 只许整数加减）")


static func _earth_board(db: ItemDatabase) -> GridInventory:
	# 7×5：最外一圈是大地，第二圈支柱，正中一行（深度 2）穹顶
	var board := _board(Vector2i(7, 5))
	Bags._put(board, db, &"bag_leather", Vector2i(0, 0))
	Bags._put(board, db, &"bag_leather", Vector2i(3, 0))
	Bags._put(board, db, &"bag_long", Vector2i(3, 3))
	Bags._put(board, db, &"bag_long", Vector2i(3, 4))
	return board


static func run_earth_guard(t: TestCase) -> void:
	t.begin("P04-3 · A5 大地守护：大地 2、支柱 1+1、穹顶 0；不奉大地不生效")
	var db := Bags._db()
	var board := _earth_board(db)
	var guard := Bags._put(board, db, &"brass_plating", Vector2i(0, 0))
	t.not_null(guard, "护板放在大地")
	if guard == null:
		return
	guard.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	t.eq(_block(board, guard.uid, &"earth"), 4, "大地：2 + 2")
	t.eq(_block(board, guard.uid, &""), 2, "不奉大地不生效")
	t.eq(_block(board, guard.uid, &"sun"), 2, "奉别的神不生效")
	board.remove(guard.uid)
	t.check(board.place(guard, Vector2i(1, 1)), "挪到支柱")
	var roles := EarthHeaven.roles(board, true)
	t.eq(roles.get(guard.uid), EarthHeaven.PILLAR, "支柱")
	t.eq(_block(board, guard.uid, &"earth"), 3, "支柱无邻盾：只给自身 +1")
	var near := Bags._put(board, db, &"riposte_buckler", Vector2i(2, 1))
	var far := Bags._put(board, db, &"brass_plating", Vector2i(0, 1))
	t.not_null(near, "右邻小盾")
	t.not_null(far, "左邻护板")
	if near == null or far == null:
		return
	var total := 0
	for g in BuildLayers.earth_guard_grants(board, _fighters(board)):
		total += int(g["amount"])
	t.eq(total, 2, "支柱额外格挡合计 2（自身 1 + 邻盾 1）")
	t.eq(_block(board, far.uid, &"earth"), 3, "同一行、列小的左邻先得 +1")
	t.eq(_block(board, near.uid, &"earth"), 4, "右邻没有")
	far.set_benched(true)
	t.eq(_block(board, near.uid, &"earth"), 5, "左邻停用 → 右邻得")
	far.set_benched(false)
	board.remove(guard.uid)
	board.remove(near.uid)
	board.remove(far.uid)
	t.check(board.place(guard, Vector2i(3, 2)), "挪到穹顶")
	t.eq(EarthHeaven.roles(board, true).get(guard.uid), EarthHeaven.DOME, "穹顶")
	t.eq(_block(board, guard.uid, &"earth"), 2, "穹顶没有额外增益")
	board.remove(guard.uid)
	guard.rotation = 1
	t.check(board.place(guard, Vector2i(1, 1), 1), "横放支柱，两格贴同一面盾")
	var wide := Bags._put(board, db, &"riposte_buckler", Vector2i(1, 2), 1)
	if wide != null:
		t.eq(_block(board, wide.uid, &"earth"), 5, "接触多格不重复：只 +1")


static func run_trial_shares(t: TestCase) -> void:
	t.begin("P04-3 · 试摆、正式编译共用规则：孤王空格变化在预览里同样出现")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.not_null(s, "开局")
	if s == null:
		return
	s.board.clear()
	Bags._put(s.board, c.items, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	var gauze := ItemInstance.create(c.items.get_def(&"bandage"))
	t.check(s.storage.admit(gauze), "纱布在地面")
	t.eq(s.compile_player().item_of(buckler.uid).stats.total_of(BattleStats.BLOCK), 8 * StatMath.ONE, "正式编译 8")
	var trial := Trial.new(s)
	t.eq(trial.original.values[buckler.uid][BattleStats.BLOCK], 8 * StatMath.ONE, "试摆起点 8")
	t.check(trial.move(gauze.uid, Vector2i(2, 0), 0), "试放纱布")
	t.eq(trial.measure().values[buckler.uid][BattleStats.BLOCK], 4 * StatMath.ONE, "预览变 4")
	t.check(trial.undo(), "撤销")
	t.eq(trial.measure().values[buckler.uid][BattleStats.BLOCK], 8 * StatMath.ONE, "撤销回 8")
	t.eq(s.compile_player().item_of(buckler.uid).stats.total_of(BattleStats.BLOCK), 8 * StatMath.ONE, "未确认不改实物")
	s.dispose()
