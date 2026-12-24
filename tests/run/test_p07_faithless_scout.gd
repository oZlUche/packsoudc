## P07-1V the faithless Andreus's 01P3 Hiding Place and 01S3 Peek ([P07FaithlessScout]) on the 1T practice copy:
## the 2x2 gap (one bag, real cells and occupancy, cross-bag fakes and several gaps), the ledger (18 / 19, all taken by
## armour first, several hits at once, damage over time first or alone), Peek's rows (unseen vs unknown) and its
## no-luck context; the picks (either order, one only, generic only, other characters, undeclared, paused); Peek's
## price through the real map clock (quote, pay, again, a changed bag, load, next chapter, elite, walked, unknown foe,
## not next to you, short time, running out, an open ransom); the practice fight start (gap kept / filled, gear change,
## two fangs at once); ambush and item state untouched; the sample, uid counter, random stream and user:// untouched.
extends RefCounted

const S := preload("res://core/run/faith/p07_faithless_scout.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const TOOL := preload("res://tools/p07/p07_faithless_scout.gd")
const J := preload("res://tools/p07/earth_convert.gd")


static func _session(src: RunState, declared: bool = true) -> P07FaithlessScout:
	var s := S.new(src, declared)
	s.start()
	return s


## Advance to the next slot and take [param cid] there
static func _slot_take(s: P07FaithlessScout, cid: String) -> String:
	s.advance()
	return String(s.take_card(cid)["reason"])


static func _fx(sec: float) -> int:
	return StatMath.from_float(sec)


static func _hit(t: float, hp: float, dot: bool = false) -> Dictionary:
	return {"t": _fx(t), "hp": _fx(hp), "dot": dot, "uid": 0}


static func _move(b: GridInventory, uid: int, at: Vector2i) -> bool:
	var inst := b.get_item(uid)
	b.remove(uid)
	return b.place(inst, at, 0)


static func _spots(b: GridInventory) -> Array:
	return Array(S.hide_spots(b)).map(func(x: Dictionary) -> Array: return [int(x["bag"]), x["at"]])


static func run_rules(t: TestCase) -> void:
	t.begin("P07-1V · 藏身看背包：单包里连续 2×2 真空位才算，两包拼的不算，多处只算一次，占一格就没；记账：18 全挡、19 还扣 1、先被护甲挡成 0 的不算、同一刻多段只挡第一段、持续伤害不用它；探头三行：未见和未知分开；试演不发生任何随机")
	t.eq([S.HIDE, S.SCOUT, S.HIDE_CAP, S.SCOUT_COST, S.SCOUT_SEC], ["01P3", "01S3", 18, 1, 4.0], "卡面参数：藏身抵 18，探头花 1 点地图时间、看开场 4 秒")
	var src := TOOL.make_sample(S.CHAR, false)
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	var b := s.run.board
	var bl := b.bag_at(Vector2i(0, 0))
	var br := b.bag_at(Vector2i(3, 0))
	t.check(bl > 0 and br > 0 and bl != br and b.bag_at(Vector2i(6, 0)) == GridInventory.EMPTY_UID, "样例：左右两只 3×3 包，第 7 列不在包里")
	t.eq(_spots(b), [[bl, Vector2i(0, 0)], [bl, Vector2i(1, 0)], [bl, Vector2i(0, 1)], [bl, Vector2i(1, 1)], [br, Vector2i(3, 0)], [br, Vector2i(4, 0)],
		[br, Vector2i(3, 1)], [br, Vector2i(4, 1)]], "空包：每只包四处 2×2，按包再按行列")
	t.eq(S.cross_spots(b), [Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i], "空包：两只包拼出的 2×2 另列，不算")
	t.eq([S.block_owner(b, Vector2i(2, 0)), S.block_owner(b, Vector2i(5, 0)), S.block_owner(b, Vector2i(0, 2))], [-1, 0, 0],
		"跨包记 -1；伸到包外（第 7 列、第 4 行）记 0")
	t.eq(S.board_why(b), "", "空包：生效（多处只算一次）")
	s.close()
	src.dispose()
	src = TOOL.make_sample()
	s = _session(src)
	b = s.run.board
	bl = b.bag_at(Vector2i(0, 0))
	br = b.bag_at(Vector2i(3, 0))
	t.eq(_spots(b), [[bl, Vector2i(1, 0)], [bl, Vector2i(1, 1)]], "出生点（左包留 2×3）：左包两处 2×2")
	t.eq([S.board_why(b), S.cross_spots(b)], ["", [Vector2i(2, 0)] as Array[Vector2i]], "出生点：生效；跨包那处另列")
	var band := TOOL.kit_uid(s.run, &"bandage")
	t.eq(s.toggle_fill(band), "", "构造：绷带放进空位")
	t.check(b.get_item(band).origin == Vector2i(1, 1), "放在两处共用的格子上（1,1）")
	t.eq([_spots(b), S.board_why(b), S.cross_spots(b)], [[], S.HD_CROSS, [Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i]],
		"左包剩一列：没有单包 2×2，只有两包拼的，不生效（cross_only）")
	var ration := TOOL.kit_uid(s.run, &"ration")
	t.check(_move(b, ration, Vector2i(2, 1)), "构造：口粮挪到 (2,1)")
	t.eq([_spots(b), S.cross_spots(b), S.board_why(b)], [[], [] as Array[Vector2i], S.HD_NONE], "一处都没有：不生效（no_block）")
	t.check(_move(b, ration, Vector2i(5, 2)) and s.toggle_fill(band) == "" and b.get_item(band).origin == Vector2i(3, 2), "放回原处")
	var shield := TOOL.kit_uid(s.run, &"round_shield")
	var sh := b.get_item(shield)
	b.remove(shield)
	t.eq([_spots(b).size(), S.board_why(b)], [4, ""], "拿掉圆盾：两只包各有空位，仍只是「生效」一次")
	t.check(b.place(sh, Vector2i(2, 0), 0), "构造：圆盾跨在两只包上")
	t.eq([_spots(b), S.board_why(b)], [[[br, Vector2i(4, 0)]], ""], "圆盾跨包：左包只剩 1×3，右包空出一处，生效")
	var sig := S.layout_sig(b)
	b.remove(shield)
	b.place(sh, Vector2i(4, 0), 0)
	t.check(S.layout_sig(b) != sig, "摆法签名跟着摆法变")
	s.close()
	src.dispose()
	# the ledger
	var cases := [
		# name, hits, on -> used, cut, left, whole, dot_first, first_loss, first_loss_without, kept
		["18", [_hit(1.0, 18), _hit(2.0, 18)], true, [true, 18, 0, true, false, 2.0, 1.0, true]],
		["19", [_hit(1.0, 19), _hit(2.0, 18)], true, [true, 18, 1, false, false, 1.0, 1.0, false]],
		["护甲先挡成 0", [_hit(1.0, 0), _hit(2.0, 12)], true, [true, 12, 0, true, false, -1.0, 2.0, true]],
		["同一刻三段", [_hit(1.0, 7), _hit(1.0, 7), _hit(1.0, 7)], true, [true, 7, 0, true, false, 1.0, 1.0, true]],
		["持续伤害先到", [_hit(0.5, 3, true), _hit(1.5, 15)], true, [true, 15, 0, true, true, 0.5, 0.5, false]],
		["只有持续伤害", [_hit(0.5, 3, true), _hit(1.5, 3, true)], true, [false, 0, 0, false, true, 0.5, 0.5, false]],
		["没拿 / 不生效", [_hit(1.0, 15), _hit(2.0, 15)], false, [false, 0, 0, false, false, 1.0, 1.0, false]],
		["没有命中", [], true, [false, 0, 0, false, false, -1.0, -1.0, false]],
	]
	for c in cases:
		var led := S.hide_ledger(c[1], c[2])
		var want: Array = c[3]
		var fl := -1 if float(want[5]) < 0 else _fx(want[5])
		var fw := -1 if float(want[6]) < 0 else _fx(want[6])
		t.eq([led["used"], led["cut"], led["left"], led["whole"], led["dot_first"], led["first_loss"], led["first_loss_without"], led["kept"]],
			[want[0], _fx(want[1]), _fx(want[2]), want[3], want[4], fl, fw, want[7]], "记账 · %s" % c[0])
	var three := S.hide_ledger([_hit(1.0, 7), _hit(1.0, 7), _hit(1.0, 7)], true)
	t.eq((three["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["cut"])), [_fx(7), 0, 0], "同一刻三段：只挡第一段，后两段照扣")
	t.eq(int(S.hide_ledger([_hit(1.0, 30)], true)["cut"]), _fx(18), "一下 30：最多抵 18")
	# Peek's rows
	var me9 := {"uid": 1, "t": _fx(0.9)}
	var none := {"uid": 0, "t": -1}
	var rows := S.scout_rows({"me_first": me9, "foe_first": {"uid": 2, "t": _fx(1.0)}, "short": none, "loss": {"uid": 2, "t": _fx(1.0), "dot": false}, "left_out": 0})
	t.eq([rows["first"]["who"], rows["first"]["t"], rows["short"]["state"], rows["loss"]["state"], rows["loss"]["t"]], ["me", _fx(0.9), S.R_UNSEEN, S.R_SEEN, _fx(1.0)],
		"你先出手 0.9；没缺耐写「未见」；首次掉血 1.0")
	t.eq(S.scout_rows({"me_first": {"uid": 1, "t": _fx(1.0)}, "foe_first": {"uid": 2, "t": _fx(1.0)}})["first"]["who"], "both", "同一刻：双方同时")
	t.eq(S.scout_rows({"me_first": none, "foe_first": {"uid": 2, "t": _fx(2.0)}})["first"]["who"], "foe", "只有对手出手：对手先")
	var blank := S.scout_rows({"me_first": none, "foe_first": none, "short": none, "loss": {"uid": 0, "t": -1, "dot": false}, "left_out": 0})
	var lacks := S.scout_rows({"me_first": none, "foe_first": none, "short": none, "loss": {"uid": 0, "t": -1, "dot": false}, "left_out": 2})
	t.eq([blank["first"]["state"], blank["loss"]["state"], lacks["first"]["state"], lacks["loss"]["state"], lacks["short"]["state"]],
		[S.R_UNSEEN, S.R_UNSEEN, S.R_UNKNOWN, S.R_UNKNOWN, S.R_UNKNOWN],
		"窗口里没出现：「未见」；对手有东西没摆上：三行都写「未知」（QA-Faithless-Scout：它们可能打你、减速你、耗你的耐力）")
	# no luck in a try
	var calm := S.Calm.new()
	t.eq([calm.roll("crit", 0, 100, 30), calm.roll("pick", 0, 3), calm.roll("crit", 0, 100, 100), calm.rolls], [100, 0, 100, 2],
		"试演的随机：几率判定一律不中（暴击、闪避、概率效果不发生），挑选取第一项，记 2 次")


static func run_picks(t: TestCase) -> void:
	t.begin("P07-1V · 选牌：1T 的普通质变位上藏身和探头能演练；各占一位，先后都行，只拿一张或都不拿也行；谈判和讨个价不变；没明确选、别的角色、暂停都不行")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	t.eq(S.card_ids().filter(func(c): return S.new(null).playable(c)), ["01P2", "01P3", "01S2", "01S3"], "本卡能演练：谈判、藏身、讨个价、探头")
	t.eq(S.card_ids().filter(func(c): return S.wired(c)), ["01P2", "01S2"], "1T 自己的接线不变")
	var s := _session(src)
	t.eq([s.hide_why(), s.scout_why(TOOL.node_of(s.run, "marksman"))], [S.HD_NOT_HELD, S.X_NOT_HELD], "没拿：藏身不生效，探头不能用")
	s.advance()
	var open: Array = []
	for row in s.card_rows():
		if String(row["state"]) == F.C_OPEN:
			open.append(String(row["id"]))
	t.eq(open, ["01P2", "01P3", "01S2", "01S3"], "6 级质变位：四张能选，另外四张只看规则")
	var pv := s.preview(S.SCOUT)
	t.eq([pv["why"], s.preview(S.HIDE)["why"]], ["", ""], "探头不花偷袭：偷袭用完也不缺条件（12-16 版）")
	t.eq(s.take_card(S.HIDE)["reason"], "", "6 级拿藏身")
	t.eq([s.record.slots.size(), s.hide_why(), s.ambush_left()], [1, "", 3], "只占 6 级这一位；出生点的背包就生效；偷袭不动")
	t.eq(s.take_card(S.SCOUT)["reason"], F.X_NOT_SLOT, "同一位不能再拿")
	t.eq(_slot_take(s, S.HIDE), F.X_CARD, "12 级：藏身已选，不能再拿")
	t.eq(s.take_card(S.SCOUT)["reason"], "", "12 级拿探头")
	t.eq(s.record.chosen, ["01P3", "01S3"] as Array[String], "两张各占一位")
	s.close()
	var paths := [[["01P3", "01S3", "g"], ["01P3", "01S3"]], [["01S3", "01P3", "g"], ["01S3", "01P3"]], [["01S3", "g", "g"], ["01S3"]], [["g", "g", "g"], []]]
	for p in paths:
		var got := TOOL.path(src, p[0])
		var ps: P07FaithlessScout = got["session"]
		var peek: Dictionary = got["peek"]["marksman"]
		var fight: Dictionary = got["fight"]["marksman"]
		var has_scout := (p[1] as Array).has(S.SCOUT)
		var has_hide := (p[1] as Array).has(S.HIDE)
		t.eq(Array(ps.record.chosen), p[1], "路径 %s：选到 %s" % [p[0], p[1]])
		t.eq([String(peek["reason"]) == "", ps.run.travel.clock.total], [has_scout, 2 if has_scout else 0], "路径 %s：探头%s" % [p[0], "能用、两场各花 1" if has_scout else "不能用、不花时间"])
		t.eq([fight["why"], fight["with"]["used"]], ["" if has_hide else S.HD_NOT_HELD, has_hide], "路径 %s：开战演练藏身%s" % [p[0], "生效" if has_hide else "不生效"])
		t.eq(ps.ambush_left(), 3, "路径 %s：偷袭一次不花" % [p[0]])
		ps.close()
	var u := _session(src, false)
	u.advance()
	t.eq([u.take_card(S.HIDE)["reason"], u.slot_now()["reason"]], [F.X_CARD, F.F_UNDECLARED], "没明确选无信：照原样，不给专属牌")
	u.close()
	var p2 := _session(src)
	_slot_take(p2, S.HIDE)
	_slot_take(p2, S.SCOUT)
	p2.set_suspended(true)
	t.eq([p2.hide_why(), p2.scout_why(TOOL.node_of(p2.run, "marksman"))], [S.HD_PAUSED, S.X_PAUSED], "暂停（构造）：藏身、探头都不生效")
	p2.set_suspended(false)
	t.eq([p2.hide_why(), p2.scout_why(TOOL.node_of(p2.run, "marksman"))], ["", ""], "恢复：两张照常")
	p2.close()
	var m := TOOL.make_sample(&"marcus")
	t.check(m != null, "马库斯的真实新局开得出来")
	if m != null:
		var o := _session(m)
		o.advance()
		t.eq([o.take_card(S.HIDE)["reason"], o.take_card(S.SCOUT)["reason"], o.hide_why()], [F.X_CARD, F.X_CARD, S.HD_NOT_HELD], "马库斯：藏身、探头都拿不到")
		t.eq(o.card_rows().filter(func(r): return String(r["state"]) == F.C_HIDDEN).size(), 8, "马库斯：八张都隐藏")
		o.close()
		m.dispose()
	src.dispose()


static func run_scout(t: TestCase) -> void:
	t.begin("P07-1V · 探头：身边已知对手的普通战点；先看代价（只读），探头走真实的原地耗时扣 1 点地图时间；看开场 4 秒；同章同点只付一次，再看给原估算并说背包变没变；读档、换章、精英、走过、对手未知、不在身边、时间不足、到期、求饶等着时")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	_slot_take(s, S.SCOUT)
	var mark := TOOL.node_of(s.run, "marksman")
	var viper := TOOL.node_of(s.run, "pit_viper")
	var wolf := TOOL.node_of(s.run, "flame_wolf")
	t.check(mark >= 0 and viper >= 0 and wolf >= 0, "出生点身边：神射手、毒蛇两个普通战点，烈焰狼精英")
	t.eq(s.targets().map(func(r: Dictionary) -> Array: return [r["node"], r["state"]]), [[mark, S.T_OK], [wolf, S.T_NOT_NORMAL], [viper, S.T_OK]],
		"身边的战点：普通能探，精英只对普通战点")
	var cd := CountdownModule.of(s.run)
	var c0 := s.run.travel.clock.total
	var left0 := cd.left()
	var u0 := s.untouched_sig()
	var q := s.scout_quote(mark)
	t.eq([q["reason"], q["again"], q["left"], q["cost"], q["ends"], q["hunters"]], ["", false, left0, 1, false, []], "付钱前：倒计时 %d → %d，不会到期，没有猎手" % [left0, left0 - 1])
	t.eq([s.run.travel.clock.total, cd.left()], [c0, left0], "看代价不花时间（取消就是不付）")
	t.eq([s.scout_why(wolf), s.scout(wolf)["reason"], s.run.travel.clock.total], [S.X_NOT_NORMAL, S.X_NOT_NORMAL, c0], "精英：不能探，不花时间")
	var far := -1
	for id in s.run.map.node_ids():
		var n := s.run.map.get_node(id)
		if not s.run.map.neighbors(s.run.travel.current_id).has(id) and id != s.run.travel.current_id and n.type == &"battle":
			far = id
			break
	t.eq([far >= 0, s.scout_why(far), s.scout(far)["reason"], s.run.travel.clock.total], [true, S.X_NOT_NEAR, S.X_NOT_NEAR, c0], "不在身边的普通战点：不能探，不花时间")
	var got := s.scout(mark)
	var peek_try: Dictionary = got["try"]
	t.eq([got["reason"], got["again"], s.run.travel.clock.total, cd.left()], ["", false, c0 + 1, left0 - 1], "探头：走真实原地耗时，地图时间 +1、倒计时 -1")
	var rows := S.scout_rows(peek_try)
	t.eq([rows["first"]["who"], rows["first"]["t"], rows["short"]["state"], rows["loss"]["t"], rows["loss"]["dot"]], ["me", _fx(0.9), S.R_UNSEEN, _fx(1.0), false],
		"神射手开场 4 秒：你的手斧 0.9 秒先出手；4 秒内没缺耐；1.0 秒第一次掉血（直接命中）")
	t.eq([peek_try["seconds"], peek_try["left_out"], peek_try["ended"]], [S.SCOUT_SEC, 0, -1], "只看 4 秒，对手的东西都摆上了，没人倒下")
	t.check(int(peek_try["rolls"]) > 0, "试演里的随机一次都没发生（%d 次按不中）" % int(peek_try["rolls"]))
	t.eq(s.untouched_sig(), u0, "探头不花偷袭、不动物品状态（不加护盾、不扣耐久）")
	t.eq(s.targets().filter(func(r: Dictionary) -> bool: return int(r["node"]) == mark)[0]["state"], S.T_DONE, "神射手记「本章探过」")
	var again := s.scout(mark)
	t.eq([again["reason"], again["again"], again["changed"], s.run.travel.clock.total, JSON.stringify(again["try"]) == JSON.stringify(peek_try)], ["", true, false, c0 + 1, true],
		"再看一眼：免费，原来的估算，背包没变")
	t.eq(s.scout_quote(mark)["again"], true, "代价写「本章探过，再看不花时间」")
	s.toggle_fill(s.filler())
	t.eq([s.scout(mark)["changed"], s.run.travel.clock.total], [true, c0 + 1], "往空位放一件后再看：说背包变了，仍是原估算，不花时间")
	s.toggle_fill(s.filler())
	t.eq(s.scout(mark)["changed"], false, "放回原处：背包和当时一样")
	var d := s.save()
	var back := S.new(src)
	t.eq(back.load_save(d)["reason"], "", "存档往返")
	var b2 := back.scout(mark)
	t.eq([b2["again"], b2["changed"], back.run.travel.clock.total, JSON.stringify(b2["try"]) == JSON.stringify(peek_try)], [true, false, c0 + 1, true], "读档后再看：仍免费，同一份估算")
	back.close()
	var p2 := s.scout(viper)
	var vr := S.scout_rows(p2["try"])
	t.eq([s.run.travel.clock.total, vr["first"]["who"], vr["loss"]["t"], vr["loss"]["dot"]], [c0 + 2, "me", _fx(1.6), false], "毒蛇：另付 1；你先出手；1.6 秒毒牙第一次掉血")
	var node := s.run.map.get_node(viper)
	node.state = MapNode.State.VISITED
	t.eq([s.scout_why(viper), s.fight_trial(viper)["reason"]], [S.X_VISITED, S.X_VISITED], "走过的点（构造）：不能探，也不演开战")
	node.state = MapNode.State.UNVISITED
	var keep_type := node.type
	node.type = &"random"
	t.eq([s.scout_why(viper), s.scout(viper)["reason"], s.run.travel.clock.total], [S.X_UNKNOWN, S.X_UNKNOWN, c0 + 2], "对手未知（构造：改成随机点）：不能探，不花时间")
	node.type = keep_type
	s.change_chapter()
	t.eq([s.scout_why(mark), s.scout_quote(mark)["again"]], ["", false], "下一章（构造）：神射手可以再探一次，要再付")
	t.eq(s.scout(mark)["again"], false, "下一章探头：重新付、重新算")
	t.eq(s.open_event()["reason"], "", "开一场求饶")
	t.eq(s.scout_why(viper), F.X_EVENT_OPEN, "求饶等着答复：先答复")
	s.refuse()
	s.close()
	t.eq(s.scout_why(mark), F.X_NO_TRIP, "关掉以后：不能探")
	# short time and running out
	var e := _session(src)
	_slot_take(e, S.SCOUT)
	var ecd := CountdownModule.of(e.run)
	e.run.travel.clock.spend(ecd.left() - 1, &"test")
	var q2 := e.scout_quote(mark)
	t.eq([q2["left"], q2["cost"], q2["ends"]], [1, 1, true], "时间不足（构造：倒计时剩 1）：付钱前写清付了就到期")
	var c1 := e.run.travel.clock.total
	var ex := e.scout(mark)
	t.eq([ex["reason"], ex.has("try"), e.run.is_over(), String(e.run.end_reason), e.run.travel.clock.total], [S.X_EXPIRED, false, true, "time_out", c1 + 1],
		"照付：倒计时用完行动失败（真实倒计时的判定），没有估算")
	t.eq(e.scout_why(viper), S.X_OVER, "这一趟结束后：不能再探")
	e.close()
	src.dispose()


static func run_fight(t: TestCase) -> void:
	t.begin("P07-1V · 开战演练：按当时的背包看藏身；第一下会扣血的敌方直接命中最多抵 18；全挡时先手留着到下一次掉血；空位填上就不生效；换装后按新背包算；毒蛇两颗毒牙同一刻只挡第一颗；不花地图时间、不花偷袭")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	_slot_take(s, S.HIDE)
	var mark := TOOL.node_of(s.run, "marksman")
	var viper := TOOL.node_of(s.run, "pit_viper")
	var c0 := s.run.travel.clock.total
	var u0 := s.untouched_sig()
	var f := s.fight_trial(mark)
	var w: Dictionary = f["with"]
	var wo: Dictionary = f["without"]
	t.eq([f["reason"], f["why"], (f["spots"] as Array).size(), w["used"], w["cut"], w["left"], w["kept"]], ["", "", 2, true, _fx(4.62), 0, true],
		"神射手：藏身生效，他第一下 4.62（13 的 0.74 倍，减去格挡 5）全挡")
	t.eq([w["first_loss"], wo["first_loss"]], [_fx(2.0), _fx(1.0)], "首次实际掉血 2.0 秒（不算藏身是 1.0 秒）：给 L2-03 的先手样例")
	var foe_uids: Array = (f["try"]["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["uid"]))
	t.check(not foe_uids.is_empty() and foe_uids.all(func(u: int) -> bool: return u >= S.TRIAL_UID) and s.run.board.get_item(foe_uids[0]) == null,
		"对手的东西在演练编号段里新建（%s），不和你的物品撞号" % str(foe_uids.slice(0, 2)))
	t.eq([s.run.travel.clock.total, s.untouched_sig()], [c0, u0], "开战演练不花地图时间、不花偷袭、不动物品")
	var band := s.filler()
	t.eq(s.toggle_fill(band), "", "构造：空位放进一件")
	t.check(s.fight.is_empty(), "背包变了：上一次演练作废")
	var f2 := s.fight_trial(mark)
	t.eq([f2["why"], f2["with"]["used"], f2["with"]["first_loss"]], [S.HD_CROSS, false, _fx(1.0)], "空位填上（只剩两包拼的）：藏身不生效，1.0 秒就掉血")
	s.toggle_fill(band)
	var shield := TOOL.kit_uid(s.run, &"round_shield")
	var b := s.run.board
	var sh := b.get_item(shield)
	b.remove(shield)
	t.check(b.place(sh, Vector2i(1, 0), 0), "构造换装：圆盾挪进左包的空位")
	var f3 := s.fight_trial(mark)
	var br := b.bag_at(Vector2i(3, 0))
	t.eq([_spots(b), f3["spots"] == S.hide_spots(b), f3["why"], f3["with"]["used"]], [[[br, Vector2i(3, 0)], [br, Vector2i(4, 0)]], true, "", true],
		"换装后开战：按新背包重新看（左包填满，右包空出两处），照样生效")
	b.remove(shield)
	b.place(sh, Vector2i(4, 0), 0)
	var fv := s.fight_trial(viper)
	var vrows: Array = fv["with"]["rows"]
	t.eq(vrows.slice(0, 2).map(func(r: Dictionary) -> Array: return [r["t"], r["hp"], r["cut"]]), [[_fx(1.6), _fx(2.49), _fx(2.49)], [_fx(1.6), _fx(2.49), 0]],
		"毒蛇：1.6 秒两颗毒牙各 2.49，藏身只挡第一颗")
	t.eq([fv["with"]["first_loss"], fv["with"]["kept"]], [_fx(1.6), true], "第二颗同一刻照扣：首次实际掉血仍是 1.6 秒")
	var dots := vrows.filter(func(r: Dictionary) -> bool: return bool(r["dot"]))
	t.check(not dots.is_empty() and dots.all(func(r: Dictionary) -> bool: return int(r["cut"]) == 0), "之后的毒（持续伤害）藏身不管")
	t.eq(s.untouched_sig(), u0, "演练完：偷袭、物品状态都不动")
	var wolf := TOOL.node_of(s.run, "flame_wolf")
	t.eq(s.fight_trial(wolf)["reason"], "", "精英也能演开战（接口；窗里只列普通战点）")
	var one := S.trial(s.run, s.run.map.get_node(mark), 6.0)
	var two := S.trial(s.run, s.run.map.get_node(mark), 6.0)
	t.eq(JSON.stringify(one), JSON.stringify(two), "同一背包再试一次：结果一样（试演里没有随机）")
	s.close()
	src.dispose()


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1V · 隔离：两张都拿、探两场、演开战、填空位、存读、换章、到期，样例局、物品编号、全局随机流、user:// 都不动")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var sig := TOOL.sample_sig(src)
	var uid0 := ItemInstance._next_uid
	var files := J.user_files()
	seed(20261218)
	var r0 := randi()
	seed(20261218)
	var s := _session(src)
	_slot_take(s, S.HIDE)
	_slot_take(s, S.SCOUT)
	var mark := TOOL.node_of(s.run, "marksman")
	var viper := TOOL.node_of(s.run, "pit_viper")
	s.scout(mark)
	s.fight_trial(mark)
	s.toggle_fill(s.filler())
	s.scout(mark)
	s.fight_trial(viper)
	t.eq(s.load_save(s.save())["reason"], "", "存读")
	s.change_chapter()
	s.scout(viper)
	var cd := CountdownModule.of(s.run)
	s.run.travel.clock.spend(cd.left() - 1, &"test")
	s.scout(mark)
	t.check(s.run.is_over(), "演练副本里到期失败")
	s.close()
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(TOOL.sample_sig(src), sig, "样例局不动（等级、随机、种子、神、钱、体力、包和物品状态、偷袭、地图时间、站位）")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(J.user_files(), files, "user:// 下的文件不动")
	src.dispose()
