## RACK-01 驮具作坊：从真实出征页租三种背架各走一趟。试摆、换一种、返回基地、换角色都不扣钱，出发只扣一次；
## 撤离、战败、丢下不管都收回本体，里面的东西和普通包里的一样；不能卖、托付、加工、折角；存读后还在；没租时这一局不变
extends RefCounted

const S := preload("res://tests/ui/test_faction_specialty.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://core/meta/rack_rental.gd")
const Patch := preload("res://core/run/scavenger_patch.gd")
const CARGO := &"iron_ore"


static func _open(root: Window, rep: int = 50) -> Array:
	var game = S._game(root, {"legion": rep})
	game.flow.meta.funds = 500
	var setup = S._setup(game)
	for i in setup._characters.size():
		if setup._characters[i].id == &"brutus":
			setup.choose_character(i)
	return [game, setup]


## 棋盘上自己的空包都收回包架，给背架让位
static func _clear(setup) -> void:
	for b in setup.board.bags():
		if not R.is_rack(b):
			setup.rack_bag(b.uid)


static func _keys(setup) -> Dictionary:
	return setup._rent_row.keys


## 租 [param id]、放一件铁矿石进去、出发。返回 [game, 局, 铁矿石 uid, 出发前的钱]
static func _trip(t: TestCase, root: Window, id: StringName) -> Array:
	var got := _open(root)
	var setup = got[1]
	_clear(setup)
	(_keys(setup)[id] as Button).pressed.emit()
	var rack := R.on_board(setup.board)
	t.check(rack != null and rack.def.id == id, "%s 摆上棋盘" % id)
	var ore: ItemInstance = S._bring(setup, CARGO)
	t.check(ore != null and rack != null and setup.board.bag_of(ore.uid) == rack.uid, "东西放得进背架")
	var had: int = setup.flow.meta.funds
	var run := S._depart(t, got[0], setup)
	t.eq(setup.flow.meta.funds if is_instance_valid(setup) else got[0].flow.meta.funds, had - R.FEE, "出发扣一次租金")
	return [got[0], run, had]


static func frame_entry(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 入口：49 声望没有，50 有；三种都是 8 格、重 3")
	var got := _open(root, 49)
	t.check(not got[1]._rent_row.visible and not got[1].rent_rack(R.RACKS[0]), "49：不露，也租不了")
	S._close(got[0])
	got = _open(root)
	var setup = got[1]
	t.check(setup._rent_row.visible and _keys(setup).size() == 3, "50：一行三颗键")
	for id in R.RACKS:
		var it := R.make(setup.flow.items.get_def(id), 900001)
		t.eq([it.def.cell_count(), ItemWeight.of_in(it, null), it.def.is_no_random_source()], [8, 3, true], "%s" % id)
	S._close(got[0])


static func frame_try_is_free(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 试摆、换一种、不租、换角色、返回基地都不扣钱")
	var got := _open(root)
	var setup = got[1]
	var flow: GameFlow = got[0].flow
	_clear(setup)
	t.check(setup.rent_rack(&"rent_rack_wide"), "租宽板架")
	var ore: ItemInstance = S._bring(setup, CARGO)
	t.eq(setup.cash_cap(), 475, "带入现金的上限先留出租金")
	t.check(setup.rent_rack(&"rent_rack_pouch"), "里面有东西也能换")
	t.eq([R.on_board(setup.board).def.id, setup.board.bags().size()], [&"rent_rack_pouch", 1], "只剩新的那只")
	t.check(setup.board.has_item(ore.uid) and setup.board.bag_of(ore.uid) == R.on_board(setup.board).uid, "东西跟着进新架子")
	t.check(setup.rent_rack(&"rent_rack_pouch"), "再按一次 = 不租了")
	t.check(R.on_board(setup.board) == null and setup.rented == &"", "棋盘上没有了")
	t.check(flow.meta.warehouse.get_item(ore.uid) != null, "没地方放的回仓库")
	setup.rent_rack(&"rent_rack_wide")
	var rack := R.on_board(setup.board)
	t.check(not setup.rack_bag(rack.uid) and not setup._allow_drop(rack, flow.meta.rack) and not setup._allow_drop(rack, flow.meta.warehouse), "进不了包架和仓库")
	setup.choose_character(0)
	t.eq([flow.meta.funds, flow.meta.rack.items().any(R.is_rack)], [500, false], "换角色：没扣钱，背架没进包架")
	setup.cancel()
	t.eq([flow.meta.funds, flow.meta.rack.items().any(R.is_rack)], [500, false], "返回基地：也没有")
	S._close(got[0])


static func frame_refuse(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 钱不够、放不下时棋盘不动；没资格的布局开不了局")
	var got := _open(root)
	var setup = got[1]
	var flow: GameFlow = got[0].flow
	_clear(setup)
	flow.meta.funds = 24
	t.check(not setup.rent_rack(&"rent_rack_long") and R.on_board(setup.board) == null, "24 金租不起")
	flow.meta.funds = 25
	t.check(setup.rent_rack(&"rent_rack_long"), "25 金正好")
	flow.meta.funds = 24
	t.check(setup.preset_poor() and setup.can_depart() != "", "摆上以后钱没了：出发不了")
	flow.meta.funds = 500
	setup.rent_rack(&"rent_rack_long")
	var n := 0
	while n < 20 and setup.board.try_add(ItemInstance.create(flow.items.get_def(&"bag_leather")), true):
		n += 1
	while n < 60 and setup.board.try_add(ItemInstance.create(flow.items.get_def(&"bag_small")), true):
		n += 1
	var before: int = setup.board.item_count()
	t.check(not setup.rent_rack(&"rent_rack_wide") and setup.rented == &"" and setup.board.item_count() == before, "占满了：不动")
	var row := {"id": "rent_rack_wide", "state": {ItemInstance.LOAN_KEY: R.TAG}}
	t.eq(flow.start_refusal(setup.chapter(), [row], null), "", "有资格")
	t.check(flow.start_refusal(setup.chapter(), [row, row], null) != "", "两只不行")
	flow.meta.commissions.rep["legion"] = 49
	t.check(flow.start_refusal(setup.chapter(), [row], null) != "", "声望不够不行")
	S._close(got[0])


static func frame_extract(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 宽板架走一趟：局内不能动它，存读后还在，撤离收回、东西带回")
	var got := _trip(t, root, &"rent_rack_wide")
	var flow: GameFlow = got[0].flow
	var run: RunState = got[1]
	var rack := R.on_board(run.board)
	t.check(rack != null and S._first(run, CARGO) != null, "背架和东西进了局")
	t.check(ItemActions.sell(rack, 10, Callable()).reason != "", "不能卖")
	t.check(BagFold.bag_why(rack) != "" and not MetaState.keeps(rack.def), "不能折角，也托付不了")
	t.check(not EventContext.takeable(rack, true), "事件拿不走")
	var linen := ItemInstance.create(flow.items.get_def(&"linen_bolt"))
	run.board.try_add(linen, true)
	var edges := Patch.edges(run.board, rack)
	t.check(not edges.is_empty() and not Patch.commit(run.board, rack, edges[0], linen), "不能打补丁")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.check(R.on_board(back.board) != null and back.board.bag_of(S._first(back, CARGO).uid) == R.on_board(back.board).uid, "存读后还在，东西还在里面")
	var uid := rack.uid
	var res := S._end(t, got[0], true)
	t.eq(String(res.destinations[uid]["target"]), RunResult.TARGET_RECLAIMED, "本体回收")
	t.check(not res.carried.any(R.is_rack) and res.carried.any(func(i: ItemInstance) -> bool: return i.def.id == CARGO), "带回的只有东西")
	t.check(not flow.meta.rack.items().any(R.is_rack) and not flow.meta.codex.has("rent_rack_wide"), "不进包架、不点图鉴")
	t.check(_home(flow, CARGO), "铁矿石回来了")
	S._close(got[0])


static func _home(flow: GameFlow, id: StringName) -> bool:
	var there := flow.meta.warehouse.items()
	if flow.meta.board != null:
		there.append_array(flow.meta.board.items())
	return there.any(func(i: ItemInstance) -> bool: return i.def.id == id) and not there.any(R.is_rack)


static func frame_lose(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 长条架战败、方兜放弃：本体都收回，东西和普通包里的一样丢了")
	for row in [[&"rent_rack_long", false], [&"rent_rack_pouch", true]]:
		var got := _trip(t, root, row[0])
		var flow: GameFlow = got[0].flow
		var uid := R.on_board(flow.run.board).uid
		var res: RunResult
		if row[1]:
			flow.to_main_menu()     # 游戏里没有【放弃】键：丢下这一局不管，直接开新的
			var next = S._setup(got[0])
			t.check(R.on_board(next.board) == null and next.rented == &"", "新开一局：没有自带背架")
		else:
			res = S._end(t, got[0], false)
		if res != null:
			t.eq(String(res.destinations[uid]["target"]), RunResult.TARGET_RECLAIMED, "%s 本体回收" % row[0])
			t.check(res.lost_items.any(func(i: ItemInstance) -> bool: return i.def.id == CARGO) and not res.lost_items.any(R.is_rack), "东西丢了，背架不算丢")
		t.check(not _home(flow, CARGO) and not flow.meta.rack.items().any(R.is_rack), "哪儿都没有背架")
		t.eq(flow.meta.funds, int(got[2]) - R.FEE, "没有再扣，也没有退")
		S._close(got[0])


static func frame_not_rented(t: TestCase, root: Window) -> void:
	t.begin("RACK-01 · 有资格但没租：这一局和没资格时逐字节相同")
	var texts: Array[String] = []
	for rep in [49, 50]:
		var got := _open(root, rep)
		var run := S._depart(t, got[0], got[1])
		var d := run.to_dict()
		for k in ["run_id", "started", "started_at"]:
			d.erase(k)
		(d.get("battle_receipt", {}) as Dictionary).erase("run_key")
		texts.append(JSON.stringify(d).replace(run.run_id, "ID"))
		t.eq(got[0].flow.meta.funds, 500, "没扣钱")
		S._close(got[0])
	t.eq(texts[0], texts[1], "一样")
