## COLLECTOR-07 收藏家的策展和避战牌：轻装布展、策展手册、巡回展览、实物演示、扩柜三张、贵宾通行证和常客
extends RefCounted

const X := preload("res://core/run/roles/collector_exhibit.gd")
const Cat := preload("res://core/run/roles/collector_catalog.gd")
const Cur := preload("res://core/run/roles/collector_curation.gd")
const Case := preload("res://core/run/roles/collector_case.gd")
const Geometry := preload("res://core/inventory/case_geometry.gd")
const CatTest := preload("res://tests/run/test_collector_catalog.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _begin(t: TestCase) -> Array:
	return CatTest._begin(t, [] as Array[StringName])


static func _take(rs: RunState, key: String, n: int = 1) -> void:
	LevelModule.of(rs).taken["card_collector_" + key] = n


static func _put(rs: RunState, id: StringName, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(rs.items.get_def(id))
	return inst if rs.board.place(inst, at) else null


static func _done(rs: RunState) -> void:
	rs.dispose()
	Support.cleanup(CatTest.PREFIX)


static func run_cards(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 九张牌的条件：基础三张不看信仰，质变和次生改信就不出；手册三级、巡回两级、常客三级选满退池")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	var lv := LevelModule.of(rs)
	for key in ["light", "handbook", "tour", "annex", "pass"]:
		t.check(lv.eligible(StringName("card_collector_" + key)), "%s 开局能出" % key)
	for key in ["column", "row", "demo", "regular"]:
		t.check(not lv.eligible(StringName("card_collector_" + key)), "%s 要先拿前置" % key)
	for pair in [["light", 3], ["handbook", 3], ["tour", 2]]:
		_take(rs, pair[0], pair[1])
		t.check(not lv.eligible(StringName("card_collector_" + pair[0])), "%s 选满 %d 级就不出" % pair)
	for key in ["opening", "annex", "pass"]:
		_take(rs, key)
	for key in ["column", "row", "demo", "regular"]:
		t.check(lv.eligible(StringName("card_collector_" + key)), "%s：有前置就能出" % key)
	_take(rs, "column", 1)
	t.check(not lv.eligible(&"card_collector_column") and lv.eligible(&"card_collector_row"), "宽到了棋盘的 8 格：加开一列退池，增设一排照出")
	lv.taken.clear()
	rs.select_faith(&"nature")
	t.check(lv.eligible(&"card_collector_handbook") and lv.eligible(&"card_collector_light"), "奉神后基础牌照出")
	t.check(not lv.eligible(&"card_collector_annex") and not lv.eligible(&"card_collector_pass"), "奉神后质变不出")
	_done(rs)


static func run_recipes(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 策展手册、巡回展览：五条新组合逐级开，加成照表")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	var x := 0
	for id in [&"wooden_buckler", &"knife", &"brass_gear", &"brass_gear", &"copper_ore", &"copper_ore"]:
		if rs.items.get_def(id) != null and rs.board.try_add(ItemInstance.create(rs.items.get_def(id)), true):
			x += 1
	var tags := {}
	for inst in X.exhibits(rs.board):
		for tag in inst.def.tags:
			tags[tag] = int(tags.get(tag, 0)) + 1
	t.check(int(tags.get(&"weapon", 0)) >= 1 and int(tags.get(&"component", 0)) >= 2, "【前提】柜里有武器、两件零件（放进 %d 件）" % x)
	var base: Array = X.preview(rs).combos
	t.check(not base.has("workshop") and not base.has("armory"), "没拿牌：新组合不亮")
	_take(rs, "handbook", 1)
	t.check(not X.preview(rs).combos.has("workshop"), "手册一级：百工展还没开")
	_take(rs, "handbook", 2)
	t.check(X.preview(rs).combos.has("workshop"), "手册二级：百工展亮")
	rs.select_faith(&"nature")
	t.check(X.preview(rs).combos.has("workshop"), "奉神后经济展览照常")
	var want := {"armory": [20, 0, "handbook", 1], "workshop": [15, 15, "handbook", 2], "nature": [0, 30, "handbook", 3], "voyage": [20, 0, "tour", 1], "quarry": [15, 10, "tour", 2]}
	for r in X.RECIPES:
		if want.has(r.id):
			t.eq([r.gold, r.xp, r.card, r.at], want[r.id], "%s 照表" % X.recipe_name(r.id))
			_take(rs, r.card, r.at)
			t.check(X.recipe_open(r, rs), "%s 到级就开" % r.id)
			_take(rs, r.card, r.at - 1)
			t.check(not X.recipe_open(r, rs), "%s 差一级不开" % r.id)
	_done(rs)


static func run_light(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 轻装布展：柜内合计减半再向上取整；柜外不变；取出恢复")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	var sack := _put(rs, &"sack", Vector2i(6, 0))
	t.not_null(sack, "柜外摆一只麻袋")
	var ore := _put(rs, &"copper_ore", Vector2i(0, 0))
	var knife := _put(rs, &"knife", Vector2i(6, 0))
	t.check(ore != null and knife != null, "柜里一块矿、柜外一把刀")
	if ore == null or knife == null:
		return
	var inside := ItemWeight.of_in(ore, rs.board)
	var full := rs.carry_weight()
	for lv in [1, 2, 3]:
		_take(rs, "light", lv)
		var keep := ceili(inside * (100 - [0, 50, 75, 100][lv]) / 100.0)
		t.eq(rs.carry_weight(), full - inside + keep, "%d 级：柜内 %d → %d" % [lv, inside, keep])
	_take(rs, "light", 1)
	rs.board.remove(ore.uid)
	rs.board.remove(knife.uid)
	t.check(rs.board.place(ore, Vector2i(6, 0)), "矿挪到柜外的麻袋")
	t.eq(rs.carry_weight(), ItemWeight.of_in(ore, rs.board), "取到柜外恢复原重")
	_done(rs)


static func run_demo(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 实物演示：柜外的剑补上材质、照常参战、不进估值；不参战的不算；改信暂停")
	var got := _begin(t)
	var rs := got[2] as RunState
	if rs == null:
		return
	_put(rs, &"sack", Vector2i(6, 0))
	for at in [Vector2i(0, 0), Vector2i(0, 2)]:
		t.not_null(_put(rs, &"wooden_stick", at), "柜里放木棍")
	t.not_null(_put(rs, &"copper_ore", Vector2i(3, 0)), "柜里放铜矿")
	var knife := _put(rs, &"knife", Vector2i(6, 0))
	t.not_null(knife, "柜外放一把金属刀")
	if knife == null:
		return
	_take(rs, "opening")
	t.check(not CollectorBattle.lit(rs.compile_player()).has("crossbow"), "一金两木：连弩台差一件")
	var worth := int(X.preview(rs).value)
	_take(rs, "demo")
	var spec := rs.compile_player()
	t.check(CollectorBattle.lit(spec).has("crossbow"), "柜外的刀补上金属：连弩台成立")
	t.check(spec.item_of(knife.uid) != null, "刀照常参战")
	t.eq(int(X.preview(rs).value), worth, "不进估值")
	t.check(not X.close_out(rs.board, 0).delivered.has(knife.uid), "不算交付")
	knife.set_benched(true)
	t.check(not CollectorBattle.lit(rs.compile_player()).has("crossbow"), "标了不参战：不算")
	knife.set_benched(false)
	rs.select_faith(&"nature")
	t.check(CollectorBattle.lit(rs.compile_player()).is_empty(), "改信：暂停")
	_done(rs)


static func run_resize(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 改展柜大小：预览不动东西；压到的包连内容、缩小后跨界的整件落地；一件不丢；存读还在；改信不能再扩")
	var got := _begin(t)
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	var sack := _put(rs, &"sack", Vector2i(6, 0))
	var knife := _put(rs, &"knife", Vector2i(6, 0))
	var ore := _put(rs, &"copper_ore", Vector2i(0, 0))
	t.check(sack != null and knife != null and ore != null, "【前提】柜外麻袋里一把刀、柜里一块矿")
	if sack == null or knife == null or ore == null:
		return
	t.check(not Case.adjustable(rs) and Case.plan(rs, Vector2i(7, 7)).is_empty(), "没拿扩建展馆：调不了")
	_take(rs, "annex")
	t.eq(Case.limit(rs), Vector2i(7, 7), "扩建展馆：到 7×7")
	t.check(Case.plan(rs, Vector2i(8, 7)).is_empty(), "宽还没开到 8")
	var before := JSON.stringify(rs.board.to_dict())
	var plan := Case.plan(rs, Vector2i(7, 6))
	var both := [sack.uid, knife.uid]
	both.sort()
	t.eq(plan.get("drops"), both, "预览：麻袋和里面的刀会落地")
	t.eq(JSON.stringify(rs.board.to_dict()), before, "只预览（或取消）：背包一点没变")
	var total := rs.board.items().size() + rs.storage.items().size()
	t.check(Case.commit(rs, Vector2i(7, 6)), "确认：改成 7×6")
	t.eq(Geometry.dims(Case.box_of(rs)), Vector2i(7, 6), "柜子变宽")
	t.eq(rs.board.items().size() + rs.storage.items().size(), total, "一件不多一件不少")
	t.check(rs.storage.has_item(sack.uid) and rs.storage.has_item(knife.uid), "麻袋和刀在地上")
	t.check(rs.board.get_item(ore.uid) == ore and ore.origin == Vector2i.ZERO, "柜里的矿没动")
	t.eq(rs.board.bag_at(Vector2i(6, 5)), Case.box_of(rs).uid, "第七列归柜子")
	# 跨在新边上的一件：缩小时整件落地
	var edge := _put(rs, &"wooden_stick", Vector2i(6, 0))
	t.not_null(edge, "第七列放一根木棍")
	var content := got[1] as TestSupport.Content
	var again := RunSave.from_text(RunSave.to_text(rs), rs.items, content.enemies)
	t.not_null(again, "整局存读")
	if again != null:
		t.eq(Geometry.dims(Case.box_of(again)), Vector2i(7, 6), "存读后尺寸还在")
	var twin := GridInventory.from_dict(JSON.parse_string(JSON.stringify(rs.board.to_dict())), rs.items)
	t.eq(twin.items().size(), rs.board.items().size(), "棋盘存读：东西都放得回去")
	t.eq(Geometry.dims(twin.get_item(Case.box_of(rs).uid)), Vector2i(7, 6), "棋盘存读：尺寸还在")
	if edge != null:
		t.eq(Case.plan(rs, Vector2i(6, 6)).get("drops"), [edge.uid], "缩回去：第七列那件会落地")
	_take(rs, "column", 1)
	_take(rs, "row", 1)
	t.check(Case.commit(rs, Vector2i(8, 8)), "铺满 8×8 棋盘")
	t.check(not LevelModule.of(rs).eligible(&"card_collector_row"), "到边了：不再出")
	rs.select_faith(&"nature")
	t.eq(Case.unlocked(rs), Vector2i(6, 6), "改信：扩展暂停")
	t.check(Case.commit(rs, Vector2i(6, 6)), "已经扩出去的可以收回来")
	t.check(Case.plan(rs, Vector2i(7, 7)).is_empty(), "收回来就不能再扩")
	if edge != null:
		t.check(rs.storage.has_item(edge.uid), "收回时第七列那件落地")
	# 离场：柜子是配发物，不带走
	t.check(not RunResult.estimate(rs).carried.any(func(i: ItemInstance) -> bool: return i.def.bag_exhibit), "展柜不带出")
	t.eq((rs.items.get_def(X.CASE) as ItemDef).shape.cells.size(), 36, "定义没被改：下一趟照旧 6×6")
	t.not_null(flow, "流程还在")
	_done(rs)


static func run_pass(t: TestCase) -> void:
	t.begin("COLLECTOR-07 · 贵宾通行证：弹获得、落地；放柜外才生效；付钱绕开后敌人留着、没有战利品和击杀；首领不行；常客打折；离场收回")
	var got := _begin(t)
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	var lv := LevelModule.of(rs)
	var gifts: Array = []
	lv.gifted.connect(func(i: ItemInstance, ground: bool) -> void: gifts.append([i.def.id, ground]))
	_take(rs, "pass")
	lv._apply_now(&"card_collector_pass")
	t.eq(gifts, [[Cur.PASS, true]], "弹「获得」，说落在地上")
	var card: ItemInstance = null
	for raw in rs.storage.items():
		if (raw as ItemInstance).def.id == Cur.PASS:
			card = raw
	t.not_null(card, "通行证在地上")
	if card == null:
		return
	t.eq([card.def.cell_count(), ItemWeight.of(card.def), card.def.description], [1, 1, ""], "一格、重 1、说明留空")
	t.eq(flow.open_private_shop(), "", "叫商人")
	t.check(rs.events.current_shop.refuse_reason(card) != "", "不能卖")
	rs.events.current_shop.leave()
	t.check(SafeModule.of(rs).courier_plan(card.uid)["why"] != "", "不能托付")
	t.check(not X.eligible(card), "放进柜子也不算钱")
	_put(rs, &"sack", Vector2i(6, 0))
	_hold(rs, card, Vector2i(6, 0))
	var end := RunResult.estimate(rs)
	t.check(end.reclaimed_items.has(card) and not end.carried.has(card), "离场收回，不带出")
	var fought := rs.tally.duplicate(true)
	for type in [&"battle", &"elite"]:
		var id := -1
		for nid in rs.map.node_ids():
			var n := rs.map.get_node(nid)
			if n.type == type and EnemyKit.has_enemy(n.content) and nid != rs.travel.current_id:
				id = nid
				break
		t.check(id >= 0, "【前提】图上有 %s" % type)
		if id < 0:
			continue
		rs.events.pause_before_battle = true
		rs.relocate(MoveIntent.teleport(rs.travel.current_id, id, 0))
		var fee: int = Cur.FEES[type]
		rs.wallet.spend(rs.wallet.balance, &"test")
		t.check(Cur.detour_offered(rs), "%s：摆出绕行键" % type)
		t.eq(Cur.detour_fee(rs), fee, "%s：%d 金" % [type, fee])
		_hold(rs, card, Vector2i(0, 0))
		t.check(not Cur.pass_ready(rs) and flow.collector_detour() != "", "%s：证在柜里不生效" % type)
		_hold(rs, card, Vector2i(6, 0))
		t.check(flow.collector_detour() != "" and not rs.events.pending_battle.is_empty(), "%s：没钱绕不了，什么都没动" % type)
		rs.wallet.earn(fee + 5, &"test")
		var enemy: Variant = rs.map.get_node(id).content.get("enemy")
		var xp := lv.xp
		var ground := rs.storage.items().size()
		t.eq(flow.collector_detour(), "", "%s：绕开" % type)
		t.eq(rs.wallet.balance, 5, "%s：扣了 %d" % [type, fee])
		t.check(rs.events.pending_battle.is_empty() and rs.travel.current_id == id, "%s：人留在点上" % type)
		t.eq(rs.map.get_node(id).content.get("enemy"), enemy, "%s：敌人还在" % type)
		t.eq([lv.xp, rs.storage.items().size()], [xp, ground], "%s：没有经验和战利品" % type)
	t.eq(rs.tally, fought, "没有击杀记录")
	rs.events.pending_battle = {"node": rs.travel.current_id, "type": "battle", "content": {}, "kind": "hunter", "loss_cost": 0}
	t.check(not Cur.detour_offered(rs), "猎手绕不开")
	rs.events.pending_battle = {}
	for nid in rs.map.goal_ids:
		if rs.map.get_node(nid).type == &"core":
			rs.events.pending_battle = {"node": nid, "type": "core", "content": {}, "kind": "node", "loss_cost": 0}
			t.check(not Cur.detour_offered(rs), "首领绕不开")
			rs.events.pending_battle = {}
	for row in [[0, 60, 180], [1, 51, 153], [2, 42, 126], [3, 33, 99]]:
		_take(rs, "regular", row[0])
		for i in 2:
			var type: StringName = [&"battle", &"elite"][i]
			var node: MapNode = null
			for nid in rs.map.node_ids():
				if rs.map.get_node(nid).type == type:
					node = rs.map.get_node(nid)
			if node != null:
				rs.events.pending_battle = {"node": node.id, "type": String(type), "content": {}, "kind": "node", "loss_cost": 0}
				t.eq(Cur.detour_fee(rs), row[i + 1], "常客 %d 级 %s" % [row[0], type])
	rs.select_faith(&"nature")
	t.check(not Cur.detour_offered(rs), "改信：暂停")
	rs.events.pending_battle = {}
	_done(rs)


static func _hold(rs: RunState, inst: ItemInstance, at: Vector2i) -> void:
	var home := rs.holder_of(inst.uid)
	if home != null:
		home.remove(inst.uid)
	rs.board.place(inst, at)
