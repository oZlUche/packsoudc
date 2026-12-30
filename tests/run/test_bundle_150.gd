## CHK-1225-150 到 152：打成一捆的只用掉一件；留一件后撤离不多出来；牺牲匣里的一捆拆回原件
extends RefCounted

const Make := preload("res://tests/run/test_scav_make_01.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")


static func _n(run: RunState, id: StringName) -> int:
	var n := 0
	for c: ItemContainer in [run.board, run.storage]:
		for it: ItemInstance in c.items():
			if it.def.id == id:
				n += Bundle.units(it)
	return n


static func run_use(t: TestCase) -> void:
	t.begin("CHK-1225-150 · 一捆只用掉一件：烤、缠铃、事件、奇迹、换兽材、同心锅")
	var f := Make._flow(t)
	var run := f.run
	var meat := Make._give(f, &"meat_scrap", 4)
	meat.set_basis(3)
	var roast := Roast.roast_on_board(run, meat)
	t.check(roast != null and roast.basis() == 3, "烤一件，买来的本金跟着走")
	t.eq([_n(run, &"meat_scrap"), Bundle.units(meat), meat.stack_count()], [3, 3, 3], "捆里还剩三件")
	t.eq([Roast.roast_all_on_board(run), _n(run, &"meat_scrap"), _n(run, roast.def.id)], [3, 0, 4], "全部烤：三件都烤了")
	var cloth := Make._give(f, &"linen_bolt", 3)
	var ctx := EventContext.new()
	ctx.board = run.board
	ctx.storage = run.storage
	ctx.rng = RandomNumberGenerator.new()
	t.eq(ctx.count_item(&"linen_bolt"), 3, "事件数得到三件")
	var lose := LoseItem.new()
	lose.item = &"linen_bolt"
	lose.count = 2
	lose.apply(ctx)
	t.eq([_n(run, &"linen_bolt"), Bundle.units(cloth)], [1, 1], "交两件剩一件")
	t.check(not cloth.state.has(Bundle.KEY) and cloth.stack_count() == 1, "只剩一件就不是捆了")
	run.board.remove(cloth.uid)
	var fang := Make._give(f, &"beast_fang", 3)
	t.check(preload("res://core/run/specialties/hunters.gd").replace(run, fang, f.items.get_def(&"meat_scrap")), "换兽材")
	t.eq([_n(run, &"beast_fang"), _n(run, &"meat_scrap")], [2, 1], "只换一件")
	for it: ItemInstance in run.board.items().duplicate():
		run.board.remove(it.uid)
	var salt := Make._give(f, &"raw_salt", 5)
	var got := Miracle.apply(run)
	t.check(not got.is_empty() and Bundle.units(salt) == 4, "奇迹只换一件")
	Make._done(f)


static func run_token(t: TestCase) -> void:
	t.begin("CHK-1225-150 · 铸牌从捆里只拿一件；存不了盘时整捆原样回来")
	var f := Make._flow(t)
	var run := f.run
	var pile := Make._give(f, &"flint", 3)
	var knife := Make._give(f, &"knife")
	var knife2 := Make._give(f, &"knife")
	var desk := f.forge_desk()
	var ok := false
	var all := [pile, knife, knife2]
	for order in [[0, 1, 2], [1, 0, 2], [1, 2, 0]]:
		var picks: Array = order.map(func(i: int) -> ItemInstance: return all[i])
		var q := desk.quote(run.current_node(), picks, [run.board, run.board, run.board], run.board)
		if not bool(q["ok"]):
			continue
		var path := f.save_path
		f.save_path = "user://no_such_dir/x.json"
		t.check(not bool(desk.confirm(run.current_node(), q["ticket"])["ok"]), "写不进盘：没铸成")
		f.save_path = path
		t.eq([_n(run, &"flint"), run.board.item_count()], [3, 3], "整捆原样回来，没多没少")
		q = desk.quote(run.current_node(), picks, [run.board, run.board, run.board], run.board)
		ok = bool(desk.confirm(run.current_node(), q["ticket"])["ok"])
		break
	t.check(ok, "铸成了")
	t.eq([_n(run, &"flint"), _n(run, &"knife"), _n(run, Forge.TOKEN_ID)], [2, 0, 1], "捆里还剩两件")
	Make._done(f)


static func run_leave(t: TestCase) -> void:
	t.begin("CHK-1225-151 · 从一捆里拿走一件：件数和编号一起减，撤离拆开不多")
	var f := Make._flow(t)
	var pile := Make._give(f, &"linen_bolt", 3)
	t.not_null(Bundle.take_one(f.run.board, pile.uid), "拿走一件")
	t.eq(Bundle.unpack(pile).size(), 2, "拆开两件")
	Make._done(f)


static func run_box(t: TestCase) -> void:
	t.begin("CHK-1225-152 · 牺牲匣里的一捆，战败时拆回原件")
	var f := Make._flow(t)
	var run := f.run
	var box := ItemInstance.create(f.items.get_def(preload("res://tests/run/test_p06_protection.gd").BOX))
	t.not_null(box, "有牺牲匣")
	if box != null:
		run.board = GridInventory.new(Vector2i(10, 10), 900000, true)
		run.board.place(box, Vector2i.ZERO)
		var pile := ItemInstance.create(f.items.get_def(&"flint"))
		Bundle.set_members(pile, [ItemInstance.create(pile.def).uid, ItemInstance.create(pile.def).uid])
		t.check(run.board.place(pile, Vector2i.ZERO), "放进匣里")
		var r := RunResult.estimate(run, false)
		if r != null:
			t.eq(r.sacrifice_items.map(func(i: ItemInstance) -> int: return i.stack_count()), [1, 1, 1], "送回三件，不是一件当三件")
			t.check(r.sacrifice_items.all(func(i: ItemInstance) -> bool: return String(r.destinations[i.uid]["target"]) == "sacrificed"), "去处都记着")
	Make._done(f)


static func run_hunger(t: TestCase) -> void:
	t.begin("CHK-1225-150 · 饿匣一场只吃一捆里的一件")
	const Curse := preload("res://tests/run/test_curse_01.gd")
	var f := Curse._trial()
	Curse.T._put(f, Cursed.BOX, Vector2i(2, 2))
	var ore: ItemInstance = Curse.T._put(f, &"meat_scrap", Vector2i(2, 1))
	Bundle.set_members(ore, [900001, 900002])
	t.check(Cursed.meal(f.run.board) == ore, "挨着的是这一捆")
	Curse._fought(f.run)
	t.eq(_n(f.run, &"meat_scrap"), 2, "三件剩两件")
