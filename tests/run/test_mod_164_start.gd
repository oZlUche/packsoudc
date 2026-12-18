## MOD-164：出征委托快照与任务物品发放（真实 GameFlow + 委托簿 + begin_direct；原入口 = commission_snapshot / _issue_commission_items）。
extends RefCounted

const W1 := preload("res://tests/run/test_commissions_w1_336.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod164"
const LETTER_ITEM := &"commission_letter"


static func _flow(c: TestSupport.Content, switches: Dictionary = {}) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = [c.chapter] as Array[ChapterDef]
	W1.unlock(f.meta.commissions)
	for k in switches:
		f.module_switches[k] = switches[k]
	return f


static func _letters(run: RunState) -> Array:
	var out: Array = []
	for cont in [run.board, run.storage]:
		for inst in cont.items():
			if (inst as ItemInstance).def.id == LETTER_ITEM:
				out.append(inst)
	return out


## 开局后把原发放给的信收回，回到「还没发」的样子
static func _start_bare(f: GameFlow, c: TestSupport.Content) -> RunState:
	var s := f.begin_direct(c.chapter, 23)
	if s == null:
		return null
	for inst in _letters(s):
		if s.board.has_item(inst.uid):
			s.board.remove(inst.uid)
		else:
			s.storage.remove(inst.uid)
	return s


static func run_snapshot(t: TestCase) -> void:
	t.begin("MOD-164 · 出征快照：逐份带 / 不带与原因；带的那几份与原 commission_snapshot 逐字一致（正常、章节不符、教程章、委托簿不露）")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	t.eq(f.take_commission(W1.TWO), "", "接《两条回路》")
	t.eq(f.take_commission(W1.LETTER), "", "接《无人署名的信》")
	var sn := Mod164Start.snapshot(f, c.chapter)
	t.eq(JSON.stringify(sn["tracked"]), JSON.stringify(f.commission_snapshot(c.chapter)), "正常：与原快照一致")
	t.eq((sn["tracked"] as Array).size(), 2, "两份都带")
	f.smith_recipes = SmithRecipeDef.load_all()
	var picks := f.commission_picks()
	t.eq(f.take_commission(W1.COPY, picks[0] if not picks.is_empty() else &""), "", "接纯营地单（选配方）")
	var sc := Mod164Start.snapshot(f, c.chapter)
	var wc := ""
	for r in sc["rows"]:
		if String(r["id"]) == String(W1.COPY):
			wc = String(r["why"])
	t.eq(wc, Mod164Start.WHY_CAMP_ONLY, "纯营地单：不带")
	t.eq(JSON.stringify(sc["tracked"]), JSON.stringify(f.commission_snapshot(c.chapter)), "纯营地单：与原快照一致")
	var other := ChapterDef.new()
	other.id = &"mod164_other"
	var so := Mod164Start.snapshot(f, other)
	t.eq(JSON.stringify(so["tracked"]), JSON.stringify(f.commission_snapshot(other)), "别的章：与原快照一致")
	var whys := {}
	for r in so["rows"]:
		whys[String(r["id"])] = String(r["why"])
	for id in whys:
		var d := Commissions.def(StringName(id))
		if d != null and not d.chapters.is_empty() and not d.chapters.has(other.id):
			t.eq(whys[id], Mod164Start.WHY_CHAPTER, "%s：章节不符" % id)
	var tut := ChapterDef.new()
	tut.id = &"mod164_tut"
	tut.hidden_by_unlock = &"mod164_done"
	f.chapters = [c.chapter, tut] as Array[ChapterDef]
	var sh := Mod164Start.snapshot(f, c.chapter)
	t.eq((sh["tracked"] as Array).size(), 0, "教程没走完：一份不带")
	t.eq(String((sh["rows"] as Array)[0]["why"]), Mod164Start.WHY_HIDDEN, "原因 hidden")
	t.eq(JSON.stringify(sh["tracked"]), JSON.stringify(f.commission_snapshot(c.chapter)), "与原快照一致（空）")
	f.meta.grant_unlock(&"mod164_done")
	var st := Mod164Start.snapshot(f, tut)
	t.eq(String((st["rows"] as Array)[0]["why"]), Mod164Start.WHY_TUTORIAL, "教程章：不带")
	t.eq(JSON.stringify(st["tracked"]), JSON.stringify(f.commission_snapshot(tut)), "与原快照一致（空）")
	Support.cleanup(PREFIX)


static func run_issue_once(t: TestCase) -> void:
	t.begin("MOD-164 · 发放：预演不分配 UID、落点 = 实发；同一局再进来 = 回放不再给；读档续玩不再发、UID 不变")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.take_commission(W1.LETTER)
	var s := _start_bare(f, c)
	t.not_null(s, "开局")
	if s == null:
		return
	t.eq(_letters(s).size(), 0, "信先收回")
	var counter := ItemInstance._next_uid
	var p := Mod164Start.plan(f, s)
	t.eq(ItemInstance._next_uid, counter, "预演不分配 UID")
	var at := String((p["rows"] as Array)[0]["at"])
	t.check(at in [Mod164Start.AT_BOARD, Mod164Start.AT_GROUND], "预演：有落点（%s）" % at)
	var m := Mod164Run.attach()
	var r := m.issue(f, s)
	t.check(bool(r["ok"]), "实发 = 预演 %s" % str(r.get("check", "")))
	t.eq(int(r["issued"]), 1, "发一件")
	var uid := int((r["rows"] as Array)[0].get("uid", -1))
	t.check(s.board.has_item(uid) if at == Mod164Start.AT_BOARD else s.storage.has_item(uid), "落在预演的那一处")
	var again := m.issue(f, s)
	t.check(bool(again.get("replay", false)), "同一局再进来 = 回放")
	t.eq(_letters(s).size(), 1, "没有第二封")
	var book: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var m2 := Mod164Run.attach(book)
	t.check(bool(m2.issue(f, s).get("replay", false)), "回执随档：读回后同一局仍回放")
	t.eq(String((r["rows"] as Array)[0].get("key", "")), "%d@%s@%s@0#1" % [f.slot, s.run_id, String(W1.LETTER)], "行键 = 档位@局@委托@阶段#第几单")
	var k0 := Mod164Run.key_of(f, s)
	f.slot += 1
	t.check(Mod164Run.key_of(f, s) != k0 and not Mod164Run.attach(book).book.has(Mod164Run.key_of(f, s)), "换档位同局号：不当成同一局")
	f.slot -= 1
	t.check(f.save(), "存档")
	var g := Support.flow(c, PREFIX, 10000.0, null, true)
	g.chapters = [c.chapter] as Array[ChapterDef]
	t.check(g.continue_run(), "正式续玩")
	if g.run != null:
		var back := _letters(g.run)
		t.eq(back.size(), 1, "续玩不再发")
		t.eq((back[0] as ItemInstance).uid if not back.is_empty() else -1, uid, "UID 前后一致")
	Support.cleanup(PREFIX)


static func run_same_name_and_missing(t: TestCase) -> void:
	t.begin("MOD-164 · 两份同名任务物各发一件；缺委托定义、缺物品定义、步数越界按原规则不发并标原因")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.take_commission(W1.LETTER)
	var s := _start_bare(f, c)
	var mod := CommissionModule.of(s)
	var one: Dictionary = mod.tracked[0].duplicate()
	mod.tracked = [one, one.duplicate(), {"id": "mod164_no_such", "stage": 0}, {"id": String(W1.LETTER), "stage": 99}] as Array[Dictionary]
	var p := Mod164Start.plan(f, s)
	var whys: Array = []
	for r in p["rows"]:
		whys.append(String(r["why"]))
	t.eq(whys, ["", "", Mod164Start.WHY_NO_DEF, Mod164Start.WHY_STAGE], "原因逐行")
	var r := Mod164Start.issue(f, s, p["ticket"])
	t.check(bool(r["ok"]), "两封同名信落点 = 预演 %s" % str(r.get("check", "")))
	t.eq(int(r["issued"]), 2, "发两件")
	var rows: Array = r["rows"]
	t.check(int(rows[0]["uid"]) != int(rows[1]["uid"]), "两件各自 UID")
	# 缺物品定义：临时把这一步的物品换成不存在的
	var d := Commissions.def(W1.LETTER)
	var st := int(one["stage"])
	var keep := d.stages[st].item
	d.stages[st].item = &"mod164_no_item"
	var s2 := _start_bare(f, c)
	var p2 := Mod164Start.plan(f, s2)
	t.eq(String((p2["rows"] as Array)[0]["why"]), Mod164Start.WHY_ITEM_DEF, "缺物品定义")
	var r2 := Mod164Start.issue(f, s2, p2["ticket"])
	t.check(bool(r2["ok"]) and int(r2["issued"]) == 0, "原发放也不发")
	d.stages[st].item = keep
	Support.cleanup(PREFIX)


## 背包塞满：用信本身占格，直到放不下
static func _fill_board(s: RunState, c: TestSupport.Content) -> void:
	var def := c.items.get_def(&"ration")
	for i in 200:
		var inst := ItemInstance.create(def, 0)
		if not s.board.try_add(inst, true):
			break


static func run_full(t: TestCase) -> void:
	t.begin("MOD-164 · 背包满转地面（带提示）；两处都满：原发放静默丢，本层报 unplaced、不算已发；不自动扩容")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.take_commission(W1.LETTER)
	var s := _start_bare(f, c)
	_fill_board(s, c)
	var size := s.board.size
	var p := Mod164Start.plan(f, s)
	t.eq(String((p["rows"] as Array)[0]["at"]), Mod164Start.AT_GROUND, "预演：转地面")
	var r := Mod164Start.issue(f, s, p["ticket"])
	t.check(bool(r["ok"]) and int(r["on_ground"]) == 1, "实发在地上")
	t.eq(int(r["notes"]), 1, "提示一句")
	var s2 := _start_bare(f, c)
	_fill_board(s2, c)
	s2.storage.capacity = maxi(1, s2.storage.items().size())
	while not s2.storage.is_full():
		s2.storage.admit(ItemInstance.create(c.items.get_def(&"ration"), 0))
	var p2 := Mod164Start.plan(f, s2)
	t.eq(String((p2["rows"] as Array)[0]["at"]), Mod164Start.AT_NONE, "预演：两处都满 = 未安置")
	var r2 := Mod164Start.issue(f, s2, p2["ticket"])
	t.check(bool(r2["ok"]), "核对通过")
	t.eq(int(r2["issued"]), 0, "不算已发")
	t.eq(r2["unplaced"], [String(W1.LETTER)], "标明未安置")
	t.eq(int(r2["notes"]), 0, "原发放没有提示（本层报出来）")
	t.eq(s2.board.size, size, "背包没扩容")
	Support.cleanup(PREFIX)


static func run_off_and_stale(t: TestCase) -> void:
	t.begin("MOD-164 · 关委托模块：不带、不发；凭据过期（预演后背包变了）不发")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, {"commission": false})
	f.take_commission(W1.LETTER)
	var s := f.begin_direct(c.chapter, 23)
	t.not_null(s, "开局")
	t.eq(_letters(s).size(), 0, "原流程：关委托不发信")
	t.eq(String(Mod164Start.plan(f, s)["why"]), Mod164Start.WHY_NO_MODULE, "本层：no_module")
	var g := _flow(c)
	g.take_commission(W1.LETTER)
	var s2 := _start_bare(g, c)
	var p := Mod164Start.plan(g, s2)
	s2.storage.admit(ItemInstance.create(c.items.get_def(&"ration"), 0))
	var r := Mod164Start.issue(g, s2, p["ticket"])
	t.eq(String(r["why"]), Mod164Start.WHY_STALE, "背包变了 = stale")
	t.eq(_letters(s2).size(), 0, "stale 不发")
	var p2 := Mod164Start.plan(g, s2)
	t.check(bool(Mod164Start.issue(g, s2, p2["ticket"])["ok"]), "重看后照发")
	Support.cleanup(PREFIX)
