## MOD-169：返营一键入库与食材分流（真实 GameFlow + 局外档；原入口 = GameFlow.store_all / MetaState.store_all）。
extends RefCounted

const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod169"


static func _flow(c: TestSupport.Content, canteen: bool = true, wh: Vector2i = Vector2i.ZERO) -> GameFlow:
	var rules: MetaRules = null
	if wh != Vector2i.ZERO:
		rules = MetaRules.new()
		rules.warehouse_size = wh
	var f := Support.flow(c, PREFIX, 10000.0, rules)
	if canteen:
		f.meta.commissions.grants[String(Canteen.ID)] = true
	f.meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	return f


static func _put(f: GameFlow, id: StringName, at: Vector2i = Vector2i(-1, -1)) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	var ok := f.meta.board.place(inst, at, 0) if at.x >= 0 else f.meta.board.try_add(inst, true)
	return inst if ok else null


static func _confirm(m: Mod169Run, rid: String) -> Dictionary:
	return m.confirm(rid, m.look()["ticket"])


static func _to(r: Dictionary) -> Dictionary:
	var out := {}
	for row in r.get("rows", []):
		out[int(row["uid"])] = String(row.get("got", row.get("to", "")))
	return out


static func run_split(t: TestCase) -> void:
	t.begin("MOD-169 · 食堂开、分流开：食材进食材仓、别的进主仓；预演去向 = 实收；搬到了记一次入库动作；不卖不扩页")
	var c := GF._content()
	var f := _flow(c)
	var berry := _put(f, &"wild_berry")
	var band := _put(f, &"bandage")
	t.check(berry != null and band != null, "带回一颗野莓、一卷纱布")
	var m := Mod169Run.attach(f)
	var lk := m.look()
	var want := {}
	for row in lk["rows"]:
		want[int(row["uid"])] = String(row["to"])
	t.eq(want[berry.uid], Mod169Store.TO_CANTEEN, "预演：野莓进食材仓")
	t.eq(want[band.uid], Mod169Store.TO_WAREHOUSE, "预演：纱布进主仓")
	var r := m.confirm("1", lk["ticket"])
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(_to(r), want, "实收 = 预演")
	t.check(bool(r["action"]) and f.action_done(GameFlow.ACTION_STORE), "记了入库动作")
	t.check(bool(r["saved"]), "局外档写了")
	t.check(bool(m.confirm("1", {}).get("replay", false)), "同号回放")
	Support.cleanup(PREFIX)


static func run_split_off(t: TestCase) -> void:
	t.begin("MOD-169 · 分流单关（含坏值）：食材按原仓库规则进主仓；食堂授予原样放回；坏值只停这一项并标出")
	var c := GF._content()
	for raw in [{Mod169Config.SPLIT: false}, {Mod169Config.SPLIT: "no"}]:
		var f := _flow(c)
		var berry := _put(f, &"wild_berry")
		var m := Mod169Run.attach(f, raw)
		var lk := m.look()
		t.eq(String(lk["rows"][0]["to"]), Mod169Store.TO_WAREHOUSE, "%s：预演进主仓" % str(raw))
		var r := m.confirm("1", lk["ticket"])
		t.check(bool(r["ok"]), "%s：核对通过 %s" % [str(raw), str(r.get("check", ""))])
		t.check(f.meta.warehouse.has_item(berry.uid), "%s：野莓在主仓" % str(raw))
		t.check(f.meta.canteen_open(), "%s：食堂授予放回" % str(raw))
		t.eq(lk["invalid"], [Mod169Config.SPLIT] if raw[Mod169Config.SPLIT] is String else [], "%s：坏值标出" % str(raw))
		Support.cleanup(PREFIX)


static func run_canteen_full(t: TestCase) -> void:
	t.begin("MOD-169 · 食材仓满：食材按原规则改进主仓；同名异件两颗各自去向；逐 UID 核")
	var c := GF._content()
	var f := _flow(c)
	var st := f.meta.canteen.store
	while true:
		var x := ItemInstance.create(f.items.get_def(&"wild_berry"), 0)
		x.uid = f.meta.allocate_uid()
		if not st.try_add(x, true):
			break
	var a := _put(f, &"wild_berry")
	var b := _put(f, &"wild_berry")
	var m := Mod169Run.attach(f)
	var r := _confirm(m, "1")
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(_to(r).get(a.uid, ""), Mod169Store.TO_WAREHOUSE, "第一颗进主仓")
	t.eq(_to(r).get(b.uid, ""), Mod169Store.TO_WAREHOUSE, "第二颗进主仓")
	Support.cleanup(PREFIX)


static func run_full(t: TestCase) -> void:
	t.begin("MOD-169 · 满仓：放不下的留板标 full，后面的照放（部分成功保留）；包上的货没走完包也留着（carrying），不提前收包")
	var c := GF._content()
	var f := _flow(c, false, Vector2i(2, 1))
	f.meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)     # 带回来的真棋盘：东西摆在包上
	var bag := _put(f, &"bag_leather", Vector2i(0, 0))
	t.not_null(bag, "棋盘上一个皮包")
	var on_bag: Array = []
	for i in 3:
		var x := _put(f, &"bandage")
		if x != null and f.meta.board.contents_of(bag.uid).has(x.uid):
			on_bag.append(x.uid)
	var m := Mod169Run.attach(f)
	var lk := m.look()
	var r := m.confirm("1", lk["ticket"])
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(on_bag.size(), 3, "三卷纱布都摆在包上")
	t.eq(int(r["moved"]), 2, "主仓只放得下两件")
	var why := {}
	for row in r["rows"]:
		why[int(row["uid"])] = String(row["why"])
	t.eq(String(_to(r).get(bag.uid, "")), Mod169Store.TO_BOARD, "包留板")
	t.eq(why.get(bag.uid, ""), Mod169Store.WHY_CARRYING if f.meta.board.is_bag_with_contents(bag.uid) else Mod169Store.WHY_FULL, "包的原因")
	var left := 0
	for u in why:
		if String(why[u]) == Mod169Store.WHY_FULL:
			left += 1
	t.check(left >= 1, "放不下的标 full（%d 件）" % left)
	t.check(bool(r["action"]), "搬了两件：记动作")
	var again := _confirm(m, "2")
	t.check(bool(again["ok"]) and int(again["moved"]) == 0, "连续再按：一件没动")
	t.check(not bool(again["action"]), "没搬进：不记动作")
	Support.cleanup(PREFIX)


static func run_bag_after_cargo(t: TestCase) -> void:
	t.begin("MOD-169 · 包上多件、仓库够：货先走、包最后进包架；包进包架时它上面的货都已离板")
	var c := GF._content()
	var f := _flow(c, false)
	f.meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)
	var bag := _put(f, &"bag_leather", Vector2i(0, 0))
	for i in 3:
		t.not_null(_put(f, &"bandage"), "包上第 %d 卷" % (i + 1))
	t.check(f.meta.board.is_bag_with_contents(bag.uid), "包上有货")
	var m := Mod169Run.attach(f)
	var r := _confirm(m, "1")
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(_to(r).get(bag.uid, ""), Mod169Store.TO_RACK, "包进包架")
	t.eq(int(r["left"]), 0, "棋盘搬空")
	Support.cleanup(PREFIX)


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-169 · 预演后换位：凭据过期不搬；重看后照办")
	var c := GF._content()
	var f := _flow(c)
	var band := _put(f, &"bandage", Vector2i(0, 0))
	var m := Mod169Run.attach(f)
	var lk := m.look()
	f.meta.board.remove(band.uid)
	f.meta.board.place(band, Vector2i(3, 2), 0)
	var r := m.confirm("1", lk["ticket"])
	t.eq(String(r["why"]), Mod169Store.WHY_STALE, "stale")
	t.check(f.meta.board.has_item(band.uid), "没搬")
	t.check(bool(_confirm(m, "2")["ok"]), "重看后照办")
	Support.cleanup(PREFIX)


static func run_write_failed(t: TestCase) -> void:
	t.begin("MOD-169 · 局外档写不了（更新版本的存档只读）：原入口照搬、照记动作，本层如实报 write_failed，去向仍逐 UID 对上")
	var c := GF._content()
	var f := _flow(c)
	var band := _put(f, &"bandage")
	f.newer_slot = 1
	var m := Mod169Run.attach(f)
	var r := _confirm(m, "1")
	t.eq(String(r["why"]), Mod169Store.WRITE_FAILED, "write_failed")
	t.check(not bool(r["saved"]), "没写成")
	t.eq(_to(r).get(band.uid, ""), Mod169Store.TO_WAREHOUSE, "内存里已进主仓（原入口行为）")
	f.newer_slot = 0
	Support.cleanup(PREFIX)


static func run_empty_and_book(t: TestCase) -> void:
	t.begin("MOD-169 · 没带东西回来：no_board、不记动作；回执 JSON 往返仍回放")
	var c := GF._content()
	var f := _flow(c)
	var m := Mod169Run.attach(f)
	t.eq(String(m.look()["why"]), Mod169Store.WHY_NO_BOARD, "no_board")
	_put(f, &"bandage")
	_confirm(m, "1")
	var back := Mod169Run.attach(f, null, JSON.parse_string(JSON.stringify(m.to_dict())))
	t.check(bool(back.confirm("1", {}).get("replay", false)), "读回后同号回放")
	Support.cleanup(PREFIX)
