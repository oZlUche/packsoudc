## MOD-328：神殿拜访占用机会与结算解锁 —— 按声望节点和引导委托对账（所得、在访占用、永久解锁、最早可完成委托）；
## 未到来、机会不足、已解锁、尚未开放、同时两份委托、拜访中重选；中途存读后分别撤离和战败，重复结算核余额、选择、委托和通知次数；
## 直接 unlock 与玩家路径分开
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const V := preload("res://core/meta/mod_328/mod328_temple_visit.gd")
const PREFIX := "mod_328"


static func _new_flow(c: TestSupport.Content, keep := false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	if not keep:
		f.meta = GameFlow.new_meta(f.meta_rules)
		Support.pass_tutorials(f)
	return f


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", PackedStringArray(["faiths", "characters"]))


static func _arrive(f: GameFlow, rep: int) -> void:
	f.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	f.meta.commissions.rep[String(Pantheon.FACTION)] = rep
	f.sync_commissions()


static func _copy(f: GameFlow, c: TestSupport.Content) -> MetaState:
	return MetaState.from_dict(f.meta.to_dict(), c.items, GameFlow.load_meta_rules())


## 每座神殿：账上的原因与 Pantheon.can_unlock 同真同假
static func _agree(t: TestCase, meta: MetaState, tag: String) -> void:
	var bad: Array[String] = []
	for g in Pantheon.gods():
		if (V.why(meta, g) == "") != Pantheon.can_unlock(meta, g):
			bad.append(String(g))
	t.eq(bad, [] as Array[String], "%s：原因和能不能点一致" % tag)


## 一座牌表写好了的神殿（[param skip] 里的不要）
static func _ready_god(skip: Array) -> StringName:
	for g in Pantheon.gods():
		if Pantheon.temple_ready(g) and not skip.has(g):
			return g
	return &""


static func run_states(t: TestCase) -> void:
	t.begin("MOD-328 · 逐项：未到来、机会不足、已解锁、尚未开放、拜访中重选")
	ItemInstance.reset_uid_counter()
	var c := _content()
	var f := _new_flow(c)
	var led := V.ledger(f.meta)
	t.eq([led["arrived"], led["earned"], led["chances"], led["sources"].size()], [false, 0, 0, 0], "未到来：没有机会、没有来路")
	t.check(led["gods"].all(func(r: Dictionary) -> bool: return r["why"] == V.WHY_NOT_ARRIVED), "未到来：每座都写「未到来」")
	_agree(t, f.meta, "未到来")
	_arrive(f, 5)
	led = V.ledger(f.meta)
	t.eq([led["earned"], led["chances"], led["occupied"]], [1, 1, 0], "到来（5 点）：0 点节点给一次")
	t.eq((led["sources"] as Array).map(func(r: Dictionary) -> String: return "%s:%s" % [r["kind"], r["id"]]), ["node:temple_1"], "来路是声望节点 temple_1")
	t.eq((led["waiting"] as Array).size(), 5, "五份引导委托都还没挣到")
	_agree(t, f.meta, "到来")
	var shut: StringName = &""
	for g in Pantheon.gods():
		if not Pantheon.temple_ready(g):
			shut = g
	if shut != &"":
		t.eq(V.why(f.meta, shut), V.WHY_NOT_READY, "牌表没写好：尚未开放")
	else:
		t.check(true, "所有神殿都落成了（没有尚未开放的可查）")
	t.eq(V.why(f.meta, &"no_such_god"), V.WHY_UNKNOWN, "不在神殿页上的神")
	var a := _ready_god([])
	var b := _ready_god([a])
	t.check(a != &"" and b != &"", "至少两座落成的神殿")
	t.check(Pantheon.visit(f.meta, a), "拜访 A")
	led = V.ledger(f.meta)
	t.eq([led["visiting"], led["occupied"], led["chances"], (led["unlocked"] as Array).size()], [String(a), 1, 0, 0], "拜访中：占用一次，还没永久解锁")
	t.eq([V.why(f.meta, a), V.why(f.meta, b)], [V.WHY_VISITING, V.WHY_BUSY], "拜访中：这座写「拜访中」，别的写「手上有拜访」")
	_agree(t, f.meta, "拜访中")
	var before := V.snap(f.meta)
	t.check(not Pantheon.choose(f.meta, b) and not Pantheon.choose(f.meta, &""), "拜访中重选：改不了别的神，也改不成无信者")
	t.check(Pantheon.choose(f.meta, a), "重选同一座：可以")
	t.eq(V.diff(before, V.snap(f.meta)), [] as Array[String], "重选后账上什么都没变")
	t.check(not Pantheon.visit(f.meta, b) and not Pantheon.unlock(f.meta, b), "拜访中：不能再拜访、也不能直接解锁另一座")
	t.eq(Pantheon.finish_visit(f.meta), a, "打完")
	led = V.ledger(f.meta)
	t.eq([led["visiting"], led["occupied"], led["chances"], led["unlocked"]], ["", 0, 0, [String(a)]], "打完：A 永久解锁，机会用完")
	t.eq(V.why(f.meta, b), V.WHY_NO_CHANCE, "机会不足")
	f.meta.commissions.rep[String(Pantheon.FACTION)] = 25
	f.sync_commissions()
	t.eq([V.why(f.meta, a), V.why(f.meta, b)], [V.WHY_UNLOCKED, ""], "25 点委托接上：A 已解锁，B 能点")
	_agree(t, f.meta, "25 点")
	t.eq(Pantheon.finish_visit(f.meta), &"", "没在拜访：打完什么也不记")
	Support.cleanup(PREFIX)


static func run_two_commissions(t: TestCase) -> void:
	t.begin("MOD-328 · 同时两份引导委托：都算机会，拜访打完只记最早那份；直接 unlock 不记委托")
	ItemInstance.reset_uid_counter()
	var c := _content()
	var f := _new_flow(c)
	_arrive(f, 50)
	var book := f.meta.commissions
	t.eq([book.state_of(&"pantheon_temple_25"), book.state_of(&"pantheon_temple_50")], [CommissionBook.TAKEN, CommissionBook.TAKEN], "25 和 50 两份同时接着")
	var led := V.ledger(f.meta)
	var kinds := (led["sources"] as Array).map(func(r: Dictionary) -> String: return String(r["kind"]))
	t.eq([kinds.count(V.SRC_NODE), kinds.count(V.SRC_COMMISSION)], [1, 2], "来路：一个节点 + 两份委托")
	t.eq([led["earned"], led["chances"], led["earliest"]], [3, 3, "pantheon_temple_25"], "三次机会；最早可完成的是 25")
	var a := _ready_god([])
	var b := _ready_god([a])
	var direct := V.route(_copy(f, c), a, V.PATH_DIRECT)
	t.check(direct["ok"] and direct["credit"] == "", "直接 unlock：成了，不记委托")
	t.eq(direct["diff"], ["chances", "temples"] as Array[String], "直接 unlock 只动机会和解锁")
	t.eq((direct["after"]["states"] as Dictionary)["pantheon_temple_25"], CommissionBook.TAKEN, "直接 unlock：25 还接着")
	var player := V.route(_copy(f, c), a, V.PATH_PLAYER)
	t.check(player["ok"] and player["credit"] == "pantheon_temple_25", "玩家路径：记上 25")
	var st: Dictionary = player["after"]["states"]
	t.eq([st["pantheon_temple_25"], st["pantheon_temple_50"]], [CommissionBook.READY, CommissionBook.TAKEN], "25 办成等点完成，50 还接着")
	t.eq(int(player["after"]["receipts"]) - int(player["before"]["receipts"]), 1, "通知一条")
	t.eq([player["after"]["funds"], player["after"]["rep"]], [player["before"]["funds"], player["before"]["rep"]], "点完成之前不发钱、不加声望")
	t.eq(player["after"]["chances"], 2, "机会：3 − 1 解锁 = 2（办成不退机会）")
	var m := _copy(f, c)
	V.route(m, a, V.PATH_PLAYER)
	t.eq(V.earliest(m), &"pantheon_temple_50", "25 办成后：最早可完成的换成 50")
	var second := V.route(m, b, V.PATH_PLAYER)
	t.check(second["ok"] and second["credit"] == "pantheon_temple_50" and (second["after"]["states"] as Dictionary)["pantheon_temple_50"] == CommissionBook.READY, "再拜访一座：记上 50")
	t.eq(V.route(_copy(f, c), &"no_such_god", V.PATH_PLAYER)["ok"], false, "拜访不了的：路径不成、不记")
	Support.cleanup(PREFIX)


## 开一局（奉拜访着的神），走一步，存档 + 局外落盘
static func _start_and_save(t: TestCase, f: GameFlow, c: TestSupport.Content, seed_: int) -> RunState:
	f.result = null
	f._settled = false
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		return null
	if s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	var moves := s.travel.available_moves()
	if not moves.is_empty():
		s.travel.step_to(moves[0])
	s.phase = RunState.Phase.ON_MAP
	t.check(f.save_meta() and f.save(), "局中存档")
	return s


static func _resume(c: TestSupport.Content) -> GameFlow:
	var g := _new_flow(c, true)
	return g if g.continue_run() else null


static func _settle_case(t: TestCase, extract: bool) -> void:
	var tag := "撤离" if extract else "战败"
	ItemInstance.reset_uid_counter()
	var c := _content()
	var f := _new_flow(c)
	_arrive(f, 30)
	var a := _ready_god([])
	t.check(Pantheon.visit(f.meta, a), "%s：拜访" % tag)
	var s := _start_and_save(t, f, c, 81 if extract else 82)
	if s == null:
		t.check(false, "%s：开局" % tag)
		Support.cleanup(PREFIX)
		return
	t.eq(s.selected_faith, a, "%s：这一局奉拜访着的神" % tag)
	var run_copy := FileAccess.get_file_as_string(String(Support.paths(PREFIX)["run"]))
	var g := _resume(c)
	t.check(g != null and g.run != null, "%s：读档接着走" % tag)
	if g == null or g.run == null:
		Support.cleanup(PREFIX)
		return
	t.eq([V.ledger(g.meta)["visiting"], V.ledger(g.meta)["occupied"]], [String(a), 1], "%s：读档后还在拜访、占着一次" % tag)
	t.eq(V.quote_finish(g.meta, g.run.faith_enabled), {"runs": true, "god": String(a), "credit": "pantheon_temple_25"}, "%s：结算会打完拜访、记 25" % tag)
	var before := V.snap(g.meta)
	if extract:
		g.run.force_extract()
	else:
		g.run.fail(&"time_out")
	g._settle_run()
	var after := V.snap(g.meta)
	t.eq([after["visiting"], after["temples"], g.last_visited], ["", [String(a)], a], "%s：拜访打完，永久解锁" % tag)
	t.eq((after["states"] as Dictionary)["pantheon_temple_25"], CommissionBook.READY, "%s：25 办成等点完成" % tag)
	t.eq(int(after["receipts"]) - int(before["receipts"]), 1, "%s：委托通知一条" % tag)
	t.eq(after["choice"], String(a), "%s：下一局还选着这位（已解锁）" % tag)
	# 重复结算一：同一个 GameFlow 再结算
	g._settle_run()
	t.eq(V.diff(after, V.snap(g.meta)), [] as Array[String], "%s：同一份再结算，账不动" % tag)
	# 重复结算二：拿局中那份档从磁盘再读一次、再结算（absorb 认出这一局记过）
	var p := FileAccess.open(String(Support.paths(PREFIX)["run"]), FileAccess.WRITE)
	p.store_string(run_copy)
	p.close()
	var h := _new_flow(c, true)
	var disk := V.snap(h.meta)
	t.eq(V.diff(after, disk), [] as Array[String], "%s：磁盘上的局外和结算后一致" % tag)
	t.check(not h.continue_run() and h.run == null, "%s：结算过的旧档读不回来（删档不再继续）" % tag)
	t.eq(V.diff(disk, V.snap(h.meta)), [] as Array[String], "%s：旧档再进一次 —— 余额、选择、委托、通知次数都不变" % tag)
	t.check(h.last_visited == &"" and not FileAccess.file_exists(String(Support.paths(PREFIX)["run"])), "%s：不再报解锁，旧档删掉" % tag)
	Support.cleanup(PREFIX)


static func run_settle_extract(t: TestCase) -> void:
	t.begin("MOD-328 · 拜访中存读档后撤离，再重复结算")
	_settle_case(t, true)


static func run_settle_fail(t: TestCase) -> void:
	t.begin("MOD-328 · 拜访中存读档后战败，再重复结算")
	_settle_case(t, false)
