## HUNTER-03：缠根林海的下套子的、搁浅船骸的捞货的 —— 套哪把、慢多少、空几格加几点，战前写的和标的就是打的；试用台各打一场。
## 只在自己那张图出现、存读不换人在 test_hunter_02_locals
extends RefCounted

const Locals := preload("res://tests/enemies/test_hunter_02_locals.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "user://test_hunter_03"


static func _uid_at(board: GridInventory, at: Vector2i) -> int:
	return board.cell_uid(at)


static func run_which(t: TestCase) -> void:
	t.begin("HUNTER-03 · 套伤害最高的那把；一样高取最靠上、再取最靠左；没有会出手的武器就没得套")
	var c := Locals._c()
	var pick := func(rows: Array) -> Vector2i:
		var board := Bosses._board(t, c, rows)
		var uid := FoePrepare.strongest_uid(board, Bosses._compile(board, 500.0))
		return board.get_item(uid).origin if uid > 0 else Vector2i(-1, -1)
	t.eq(pick.call([["knife", Vector2i(0, 0)], ["warhammer", Vector2i(3, 1)]]), Vector2i(3, 1), "重的那把")
	t.eq(pick.call([["knife", Vector2i(0, 3)], ["knife", Vector2i(5, 0)]]), Vector2i(5, 0), "一样高：靠上的")
	t.eq(pick.call([["knife", Vector2i(5, 1)], ["knife", Vector2i(2, 1)]]), Vector2i(2, 1), "一样高一样平：靠左的")
	t.eq([pick.call([]), pick.call([["leather_armor", Vector2i(0, 0)]])], [Vector2i(-1, -1), Vector2i(-1, -1)], "空背包、只有护甲")


static func run_slow(t: TestCase) -> void:
	t.begin("HUNTER-03 · 下套子的：被套的那把每出手一次冷却多 0.3 秒，最多多 1.5 秒；另一把一点不变；没套到也打得完")
	var c := Locals._c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["knife", Vector2i(3, 0)]])
	var me := Bosses._compile(board, 90000.0)
	var foe := Locals._foe(c, &"snare_setter")
	foe.max_hp = StatMath.from_float(90000.0)
	var free := BattleSim.run(me, foe, Trio._rng(1), 20.0)
	t.eq(Locals._notes(free).size(), 0, "没得套：什么都不发生")
	var caught := _uid_at(board, Vector2i(0, 0))
	var other := _uid_at(board, Vector2i(3, 0))
	foe.trick_uids = [caught] as Array[int]
	var r := BattleSim.run(me, foe, Trio._rng(1), 20.0)
	var gaps := func(b: BattleResult, uid: int) -> Array:
		var at := Locals._fires(b, 0, uid)
		return range(1, at.size()).map(func(i: int) -> float: return snappedf(at[i] - at[i - 1], 0.01))
	var base: float = gaps.call(free, caught)[0]
	t.eq((gaps.call(r, caught) as Array).slice(0, 6).map(func(g: float) -> float: return snappedf(g - base, 0.01)), [0.3, 0.6, 0.9, 1.2, 1.5, 1.5], "一次比一次慢，到 1.5 为止")
	t.eq(gaps.call(r, other)[0], base, "另一把不变")
	t.eq(Locals._notes(r).size(), 5, "收紧一次记一条")
	t.check(FoeTrick.message(Locals._notes(r)[4], func(_u: int) -> String: return "小刀").contains("小刀的冷却多 1.5 秒"), "战记写得出")


static func run_hollow(t: TestCase) -> void:
	t.begin("HUNTER-03 · 捞货的：空一格多 1 点，最多 10 点；船歪着时和放平一样多；空格数 = 背包里还能放东西的格")
	var c := Locals._c()
	t.eq([0, 3, 10, 25].map(HollowPack.bonus_of), [0, 3, 10, 10], "封顶")
	var foe := Locals._foe(c, &"wreck_salvor")
	var uid := Locals._weapon(foe, &"salvage_fork")
	var hits: Array = []
	for v in [0, 7]:
		foe.trick_value = v
		hits.append(Locals._first_hit(BattleSim.run(Trio._player(c, [], 9000.0), foe, Trio._rng(4), 6.0), uid))
	t.eq(hits[1] - hits[0], 7.0, "多 7 点：%s" % [hits])


static func run_intel_is_real(t: TestCase) -> void:
	t.begin("HUNTER-03 · 遇到时写的、标的 = 真打的；放下一件立刻变")
	var wood := Locals._met(&"tangled_wood", true)
	var h := Locals._hunter(wood, true)
	var marked := LocalHunter.snared(wood, h.uid)
	t.check(marked > 0 and LocalHunter.intel(wood, h.uid).contains("现在会套住" + Names.of_item(wood.board.get_item(marked))), LocalHunter.intel(wood, h.uid))
	wood.hunters.fight(wood.current_node(), h.uid, null)
	t.eq((wood.events.last_battle["enemy"] as CombatantSpec).trick_uids, [marked] as Array[int], "套的就是标的那把")
	wood.dispose()
	var hulk := Locals._met(&"stranded_hulk", true)
	h = Locals._hunter(hulk, true)
	t.eq(LocalHunter.snared(hulk, h.uid), -1, "捞货的不套东西")
	var free := hulk.board.free_cell_count()
	var cells := 0
	for y in hulk.board.size.y:
		for x in hulk.board.size.x:
			var at := Vector2i(x, y)
			cells += 1 if hulk.board.is_covered(at) and hulk.board.cell_uid(at) == GridInventory.EMPTY_UID else 0
	t.eq(free, cells, "空格数和背包页画的一致")
	t.check(LocalHunter.intel(hulk, h.uid).contains("现在多 %d" % mini(10, free)), LocalHunter.intel(hulk, h.uid))
	while hulk.board.free_cell_count() > 4 and hulk.board.try_add(ItemInstance.create(hulk.items.get_def(&"salve"))):
		pass
	var left := hulk.board.free_cell_count()
	t.check(left < free and LocalHunter.intel(hulk, h.uid).contains("现在多 %d" % mini(10, left)), "放满一点立刻少：%s" % LocalHunter.intel(hulk, h.uid))
	for low in [BoardSlide.LEFT, BoardSlide.RIGHT]:
		t.eq(hulk.battle_board(low).free_cell_count(), left, "船歪过去也一样多")
	hulk.hunters.fight(hulk.current_node(), h.uid, null)
	t.eq((hulk.events.last_battle["enemy"] as CombatantSpec).trick_value, mini(10, left), "打的就是这个数")
	hulk.dispose()


static func frame_trial(t: TestCase, root: Window) -> void:
	t.begin("HUNTER-03 · 用试用台各打一场：战前标的就是被套的，打得完")
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	game.save_path = PREFIX + "_run.json"
	game.meta_path = PREFIX + "_meta.json"
	game.settings_path = PREFIX + "_settings.json"
	root.add_child(game)
	var f: GameFlow = game.flow
	for row: Array in [["snare_setter", "tangled_wood"], ["wreck_salvor", "stranded_hulk"]]:
		t.eq(NodeTrial.enter(f, {"kind": "battle", "id": row[0], "chapter": row[1], "items": "shortsword,knife"}), "", "%s 进得去" % row[0])
		var view: InventoryView = game.overlay()._inv.board_view
		var spec := f.run.events.pending_battle_spec()
		t.eq(view.snare_uid, spec.trick_uids[0] if row[0] == "snare_setter" else -1, "%s 的标记" % row[0])
		if row[0] == "snare_setter":
			t.eq([view.snare_key, f.run.board.get_item(view.snare_uid).def.id], ["trick.loop_mark", &"shortsword"], "短剑伤害高，牌上写「套住」")
		else:
			t.eq(spec.trick_value, mini(10, f.run.board.free_cell_count()), "空几格加几点")
		var fought: Array[BattleResult] = []
		f.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _ok: bool) -> void: fought.append(r))
		f.start_battle()
		var notes := Locals._notes(fought[0])
		if row[0] == "snare_setter":
			t.check(not notes.is_empty() and notes.all(func(e: BattleEvent) -> bool: return e.get_int(&"snared") == spec.trick_uids[0]), "被套的就是标的那把")
		t.check(fought[0].winner >= 0, "%s 打完了" % row[0])
	NodeTrial.leave(f)
	game.queue_free()


static func frame_meet(t: TestCase, root: Window) -> void:
	t.begin("HUNTER-03 · 遇到下套子的、整理背包：会被套住的那把描着，拿走它就换一把")
	var game = preload("res://tests/ui/test_setup_180.gd")._game(root, "hunter_03_meet")
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:tangled_wood")
	f.hunter_defs = HunterSystem.load_all()
	var h: Hunter = null
	for run_seed in range(1, 60):
		f.new_run()
		var rs := f.begin(f.chapter_of(&"tangled_wood"), null, run_seed, [] as Array[int], null, [], Locals.Hunt._diff())
		f.pick_spawn(rs.map.entry_ids[0])
		if not rs.hunters.has_spawned:
			rs.hunters.spawn()
		h = Locals._hunter(rs, true)
		if h != null:
			break
	var board := f.run.board
	board.clear()
	for id: StringName in [&"bag_leather", &"shortsword", &"knife"]:
		board.try_add(ItemInstance.create(f.run.items.get_def(id)))
	h.node_id = f.run.travel.current_id
	h.cooldown = 0
	t.check(f.run.hunters.check_engagement(), "撞上了")
	f.resume()
	var screen = game.overlay() if game.overlay() != null else game.base()
	screen.toggle_bag()
	var view: InventoryView = screen.bag_panel().board_view
	t.eq([board.get_item(view.snare_uid).def.id, view.snare_key], [&"shortsword", "trick.loop_mark"], "描着短剑，牌上写「套住」")
	board.remove(view.snare_uid)
	t.eq(board.get_item(view.snare_uid).def.id, &"knife", "拿走短剑：换成匕首")
	game.queue_free()
	S.cleanup("hunter_03_meet")
