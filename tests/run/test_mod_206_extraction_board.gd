extends RefCounted
## MOD-206：撤离实物回到棋盘时的去向核对。逐件对照真 absorb：同名异件、旋转、承载包、券、旧板未清、满板进仓库、旧板挤不下；
## 预览不动局外与带回的件；去向不全不提交；重复入账不重编；提示开关不影响保全。

const K := preload("res://core/run/mod_206/mod206_keys.gd")
const M := preload("res://core/run/mod_206/mod206_board.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _meta(c: TestSupport.Content) -> MetaState:
	var m := MetaState.new(c.meta_rules)
	m._next_uid = 500
	return m


static func _clone(m: MetaState, c: TestSupport.Content) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items, m.rules)


static func _item(c: TestSupport.Content, id: StringName, uid: int, at: Vector2i, rot: int = 0) -> ItemInstance:
	var i := ItemInstance.create(c.items.get_def(id), rot)
	i.uid = uid
	i.origin = at
	return i


static func _res(items: Array, size: Vector2i, run_id: String = "") -> RunResult:
	var r := RunResult.new()
	r.outcome = &"extracted"
	r.run_id = run_id
	r.board_size = size
	r.carried.assign(items)
	return r


static func _copy_res(r: RunResult, c: TestSupport.Content) -> RunResult:
	var items: Array = []
	for i in r.carried:
		items.append(ItemInstance.from_dict((i as ItemInstance).to_dict(), c.items))
	return _res(items, r.board_size, r.run_id)


## 一份局外的去处快照：棋盘 / 仓库 / 包架 / 券夹 / uid 游标
static func _where(m: MetaState) -> String:
	return JSON.stringify([m.board.to_dict() if m.board != null else {}, m.warehouse.to_dict(), m.rack.to_save(), m.tickets, m._next_uid])


## 同一份局外与结果：一份走原版 absorb，一份走 plan + commit；比去处
static func _both(t: TestCase, c: TestSupport.Content, m: MetaState, r: RunResult, tag: String) -> Dictionary:
	var real := _clone(m, c)
	real.absorb(_copy_res(r, c))
	var before := _where(m)
	var carried := JSON.stringify(r.carried.map(func(i: ItemInstance) -> Dictionary: return i.to_dict()))
	var p := M.plan(m, r, c.items)
	t.eq(_where(m), before, "%s：预览不动局外" % tag)
	t.eq(JSON.stringify(r.carried.map(func(i: ItemInstance) -> Dictionary: return i.to_dict())), carried, "%s：预览不动带回的件" % tag)
	var done := M.commit(m, r, p)
	return {"plan": p, "commit": done, "real": real}


static func _dest(p: Dictionary, uid: int) -> Dictionary:
	for r in p["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func run_basic(t: TestCase) -> void:
	t.begin("MOD-206 · 同名异件、旋转、承载包：按原顺序重新编号、包先铺、各回原位；逐件与原版 absorb 一致")
	var c := _content()
	var m := _meta(c)
	var bag := _item(c, &"war_pack", 11, Vector2i(0, 0))
	var k1 := _item(c, &"knife", 12, Vector2i(0, 0))
	var k2 := _item(c, &"knife", 13, Vector2i(1, 0), 1)
	var r := _res([k1, k2, bag], Vector2i(6, 4))
	var b := _both(t, c, m, r, "基本")
	t.check(bool(b["plan"]["complete"]) and bool(b["commit"]["ok"]), "去向齐全，提交与预览一致")
	t.eq([_dest(b["plan"], 12)["new_uid"], _dest(b["plan"], 13)["new_uid"], _dest(b["plan"], 11)["new_uid"]], [500, 501, 502], "按带回顺序重新编号")
	t.eq(_dest(b["plan"], 13)["to_rot"], 1, "转过的刀保持旋转")
	t.eq(_where(m), _where(b["real"]), "去处同原版")


static func run_ticket_and_old_board(t: TestCase) -> void:
	t.begin("MOD-206 · 券进券夹不编号；旧板没清：并进新板，一件不丢；同原版")
	var c := _content()
	var ticket := &"ticket_standard"
	t.check(c.items.get_def(ticket) != null and c.items.get_def(ticket).is_ticket(), "有券")
	var m := _meta(c)
	m.board = GridInventory.new(Vector2i(6, 4), MetaState.BOARD_ID, false)
	var old := ItemInstance.create(c.items.get_def(&"bandage"))
	old.uid = 400
	m.board.try_add(old, true)
	var r := _res([_item(c, ticket, 21, Vector2i(0, 0)), _item(c, &"knife", 22, Vector2i(0, 0))], Vector2i(6, 4))
	var b := _both(t, c, m, r, "券与旧板")
	t.eq(_dest(b["plan"], 21)["dest"], "ticket", "券：ticket")
	t.eq(_dest(b["plan"], 21)["new_uid"], -1, "券不编号")
	t.eq(b["plan"]["old"].map(func(o: Dictionary) -> String: return o["dest"]), ["old_merged"], "旧板那件并进新板")
	t.check(bool(b["commit"]["ok"]), "提交")
	t.eq(_where(m), _where(b["real"]), "去处同原版")


static func run_full(t: TestCase) -> void:
	t.begin("MOD-206 · 带回的棋盘放不下：改位 → 仓库救援（加页）；同原版")
	var c := _content()
	var m := _meta(c)
	var items: Array = []
	for i in 6:
		items.append(_item(c, &"knife", 30 + i, Vector2i(0, 0)))
	var r := _res(items, Vector2i(2, 2))
	var b := _both(t, c, m, r, "满板")
	var dests: Array = b["plan"]["rows"].map(func(x: Dictionary) -> String: return x["dest"])
	t.check(dests.has("origin") and dests.has("warehouse"), "有回原位的，有进仓库的：%s" % [dests])
	t.check(bool(b["plan"]["complete"]) and bool(b["commit"]["ok"]), "去向齐全")
	t.eq(_where(m), _where(b["real"]), "去处同原版")


static func run_old_lost(t: TestCase) -> void:
	t.begin("MOD-206 · 旧板挤不进新板：原版把挤不下的旧件丢了；候选列为 old_lost、去向不全、不提交、局外不动")
	var c := _content()
	var m := _meta(c)
	m.board = GridInventory.new(Vector2i(2, 2), MetaState.BOARD_ID, false)
	for i in 4:
		var o := ItemInstance.create(c.items.get_def(&"bandage"))
		o.uid = 410 + i
		m.board.try_add(o, true)
	var n_old := m.board.item_count()
	var items: Array = []
	for i in 4:
		items.append(_item(c, &"bandage", 40 + i, Vector2i(i % 2, 1 if i >= 2 else 0)))
	var r := _res(items, Vector2i(2, 2))
	var before := _where(m)
	var b := _both(t, c, m, r, "旧板挤不下")
	t.check(not bool(b["plan"]["complete"]) and int(b["plan"]["lost"]) > 0, "去向不全：%d 件 old_lost" % int(b["plan"]["lost"]))
	t.eq(String(b["commit"]["why"]), "incomplete", "不提交")
	t.eq(_where(m), before, "局外原样")
	var real: MetaState = b["real"]
	var have := (real.board.item_count() if real.board != null else 0) + real.warehouse.item_count()
	t.check(have < n_old + 4, "（对照）原版 absorb 后只剩 %d / %d 件" % [have, n_old + 4])


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-206 · 重复入账：同一份预览再交 changed；记了结算局后 duplicate，不重编已接收件")
	var c := _content()
	var m := _meta(c)
	var r := _res([_item(c, &"knife", 51, Vector2i(0, 0))], Vector2i(6, 4), "run-206")
	var p := M.plan(m, r, c.items)
	t.check(bool(M.commit(m, r, p)["ok"]), "第一次入账")
	var uid := (r.carried[0] as ItemInstance).uid
	t.eq(String(M.commit(m, r, p)["why"]), "changed", "同一份预览再交：changed")
	m.settled_runs.append("run-206")
	var again := M.plan(m, r, c.items)
	t.check(bool(again["duplicate"]) and String(M.commit(m, r, again)["why"]) == "duplicate", "结算过：duplicate")
	t.eq((r.carried[0] as ItemInstance).uid, uid, "已接收件的编号没再变")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-206 · 去向提示开关：关 / 坏值只去提示；去向与保全不变")
	var c := _content()
	var items: Array = []
	for i in 6:
		items.append(_item(c, &"knife", 60 + i, Vector2i(0, 0)))
	var on := M.plan(_meta(c), _res(items, Vector2i(2, 2)), c.items)
	var off := M.plan(_meta(c), _res(items, Vector2i(2, 2)), c.items, {K.KEY: false})
	var bad := M.plan(_meta(c), _res(items, Vector2i(2, 2)), c.items, {K.KEY: []})
	t.check((on["notice"] as Array).size() > 0, "开：有改位 / 进仓库提示")
	t.eq([off["notice"], off["rows"], off["complete"]], [[], on["rows"], on["complete"]], "关：没提示，去向一样")
	t.eq([bad["assist"], bad["assist_why"]], [false, "bad_value"], "坏值：只停提示")
