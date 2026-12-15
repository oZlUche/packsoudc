## P07-1G · 双盾试摆按需提示：点选来源盾看条件与现状（沿用 1A 的原因、目标和这件盾的贡献表），
## 「还差什么」只说当前差距（贴边、覆盖中心、仅对角、贴着的接不了、另一面在暂存或远处、没有别的盾），
## 「看一种摆法」只给一步就成的合法例子（换一个、收起），无单步方案只说本次没找到。
## 期望按布局手写（7×7 无缺格：最外一圈 0 圈，中心 (3,3) 是最深一圈）；每个示例另在练习副本上落子，
## 用正式编译核对受益者与格挡数。提示前后比对布局、撤销栈、发现、演练档、编号、随机流与下一次正式抽牌。
extends RefCounted

const D := preload("res://core/run/faith/p07_earth_demo.gd")
const H := preload("res://core/run/faith/p07_earth_hints.gd")
const W := preload("res://ui/game/p07_earth_demo_window.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const SAMPLE_A := Vector2i(1, 1)     # 1A 样例：A 左上 (1,1)，B (3,1)
const SAMPLE_B := Vector2i(3, 1)
const APART_B := Vector2i(3, 3)      # B 挪到这里：和 A 只在 (2,2)/(3,3) 对角相碰
## 只有对角相碰时（A (1,1)、B (3,3)）一步就成的全部摆法，手算：步数少的先、同步数来源盾先、再按行列
const DIAGONAL_FIXES := [["A", Vector2i(2, 1)], ["A", Vector2i(1, 2)], ["B", Vector2i(3, 2)], ["B", Vector2i(2, 3)],
	["A", Vector2i(3, 1)], ["A", Vector2i(1, 3)], ["B", Vector2i(3, 1)], ["B", Vector2i(1, 3)],
	["A", Vector2i(4, 1)], ["A", Vector2i(1, 4)], ["B", Vector2i(3, 0)], ["B", Vector2i(0, 3)]]
## 同一布局再把 (5,1) 设成缺格（中心 (3,3) 仍是最深一圈）：A (4,1) 压着它、A (3,1) 因它挨边变大地，这两种去掉
const BLOCKED_FIXES := [["A", Vector2i(2, 1)], ["A", Vector2i(1, 2)], ["B", Vector2i(3, 2)], ["B", Vector2i(2, 3)],
	["A", Vector2i(1, 3)], ["B", Vector2i(3, 1)], ["B", Vector2i(1, 3)], ["A", Vector2i(1, 4)], ["B", Vector2i(3, 0)], ["B", Vector2i(0, 3)]]
## 自造棋盘借用的编号（远离真实物品，也避开演示的 1_500_000_100 / 110）
const UID_BASE := 1_500_000_200


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 7×7 草稿盘：[param spots] 依次放钢圆盾（第一面带演示用大地守护），[param blocked] 设缺格。
## 借用编号后拨回真实计数。返回 [board, uids]
static func _board(db: ItemDatabase, spots: Array, blocked: Array = [], extra: Array = []) -> Array:
	var g := GridInventory.new(D.SIZE, RunState.BOARD_ID, false)
	for c in blocked:
		g.set_blocked(c, true)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var uids: Array[int] = []
	for i in spots.size():
		var inst := ItemInstance.create(db.get_def(D.SHIELD))
		if i == 0:
			inst.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": String(TempLayers.EARTH)}
		g.place(inst, spots[i], 0)
		uids.append(inst.uid)
	for pair in extra:     # [def id, spot]: other items (a weapon touching the source...)
		var inst := ItemInstance.create(db.get_def(pair[0]))
		g.place(inst, pair[1], 0)
		uids.append(inst.uid)
	ItemInstance._next_uid = saved
	return [g, uids]


## A spare (set-aside) copy of an item that is not on the board
static func _lift(g: GridInventory, uid: int) -> ItemInstance:
	return g.remove(uid)


## Block on [param board]: uid -> {body, extra, total} (the demo's own compile split, source = first shield)
static func _blocks(board: GridInventory, a: int, on: bool) -> Dictionary:
	return D.blocks(board, a, on)


## 正式编译（奉大地）里这面盾的格挡
static func _compiled(board: GridInventory, uid: int) -> int:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(TempLayers.EARTH)
	var it := BattleCompiler.compile(board, inp).item_of(uid)
	return roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK))) if it != null else -999


## [["A", spot], ...] of an example list, A / B = first / second shield
static func _plan(list: Array, a: int, b: int) -> Array:
	var out := []
	for e in list:
		out.append(["A" if int(e["uid"]) == a else ("B" if int(e["uid"]) == b else str(e["uid"])), e["at"]])
	return out


## 一个示例落到副本上复核：只动一件、在盘内、不压别人、不压缺格；正式试摆同一步得到同一份副本；
## 1A 在副本上答「可传」且目标一致；编译后来源 +1、目标 +1，开分担来源 0、目标 +2，奉大地编译 = 本体 + 额外
static func _example_ok(t: TestCase, board: GridInventory, e: Dictionary, a: int, trial, tag: String, pool: Array = []) -> void:
	var uid := int(e["uid"])
	var inst: ItemInstance = board.get_item(uid)
	for raw in pool:
		if inst == null and (raw as ItemInstance).uid == uid:
			inst = raw
	if inst == null and trial != null:
		inst = trial.item(uid)
	var copy := H.moved(board, inst, e["at"], int(e["rot"]))
	var cells_ok := true
	for c in e["cells"]:
		var cell := c as Vector2i
		var owner := board.cell_uid(cell)
		cells_ok = cells_ok and board.in_bounds(cell) and not board.is_blocked(cell) and (owner == GridInventory.EMPTY_UID or owner == uid)
	t.check(copy != null and cells_ok, "%s：%s 落到 %s 在盘内、不重叠、不压缺格" % [tag, uid, e["at"]])
	if copy == null:
		return
	if trial != null:
		var real = trial.preview(uid, e["at"], int(e["rot"]))
		t.check(real != null and JSON.stringify(real.to_dict()) == JSON.stringify(copy.to_dict()), "%s：正式试摆同一步得到同一份副本" % tag)
	var s := P07EarthShare.preview(copy, D.fighters_of(copy), {}, a, false)
	var tgt := int(e["target_uid"])
	t.eq([String(s["reason"]), int(s["target_uid"])], [P07EarthShare.REASON_DISABLED, tgt], "%s：1A 在副本上可传，目标一致" % tag)
	var off := _blocks(copy, a, false)
	var on := _blocks(copy, a, true)
	t.eq([int(off[a]["extra"]), int(off[tgt]["extra"]), int(on[a]["extra"]), int(on[tgt]["extra"])], [1, 1, 0, 2], "%s：原规则来源 +1、目标 +1；分担来源 0、目标 +2" % tag)
	t.eq([_compiled(copy, a), _compiled(copy, tgt)], [int(off[a]["total"]), int(off[tgt]["total"])], "%s：合计 = 正式编译（奉大地）" % tag)


static func run_status(t: TestCase) -> void:
	t.begin("P07-1G · 条件与现状：沿用 1A 的原因、目标和这件盾的贡献表；分清缺临时层、未参战、休眠、贴边、覆盖中心、无有效邻盾和已能传递")
	var db := _items()
	var made: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	var g: GridInventory = made[0]
	var a: int = made[1][0]
	var b: int = made[1][1]
	var st := H.status(g, {}, a)
	t.eq([st["reason"], st["ready"], st["target_uid"], st["role"]], [P07EarthShare.REASON_DISABLED, true, b, EarthHeaven.PILLAR], "1A 样例：A 支柱、已能传给 B")
	t.eq([st["before"], st["after"], st["loss"], st["gain"]], [{a: 1, b: 1}, {a: 0, b: 2}, 1, 1], "只比这件盾的贡献：A +1 B +1 → A 0 B +2，A 少 1、B 多 1")
	var one := P07EarthShare.preview(g, D.fighters_of(g), {}, a, false)
	t.eq([st["reason"], st["target_uid"], st["before"]], [one["reason"], one["target_uid"], one["before"]], "原因、目标、贡献表就是 1A 的")
	var cases := [
		["B 移到 (3,3)：支柱、无有效邻盾", [SAMPLE_A, APART_B], [], {}, P07EarthShare.REASON_NO_NEIGHBOUR, "A", {"A": 1}],
		["起手 A (0,0)：贴边算大地", [Vector2i(0, 0), Vector2i(0, 4)], [], {}, P07EarthShare.REASON_GROUND, "A", {"A": 2}],
		["A (2,2) 压中心：穹顶，没有贡献", [Vector2i(2, 2), Vector2i(4, 4)], [], {}, P07EarthShare.REASON_DOME, "A", {}],
		["A 旁边是缺格 (1,0)：也算大地", [SAMPLE_A, SAMPLE_B], [Vector2i(1, 0)], {}, P07EarthShare.REASON_GROUND, "A", {"A": 2}],
		["点 B：缺临时层", [SAMPLE_A, SAMPLE_B], [], {}, P07EarthShare.REASON_NO_LAYER, "B", {}],
		["A 休眠", [SAMPLE_A, SAMPLE_B], [], {"A": true}, P07EarthShare.REASON_DORMANT, "A", {}],
	]
	for c in cases:
		var m: Array = _board(db, c[1], c[2])
		var ids := {"A": m[1][0], "B": m[1][1]}
		var dormant := {}
		for k in c[3]:
			dormant[ids[k]] = true
		var want := {}
		for k in c[6]:
			want[ids[k]] = c[6][k]
		var s := H.status(m[0], dormant, ids[c[5]])
		t.eq([s["reason"], s["ready"], s["target_uid"], s["before"], s["after"], s["loss"], s["gain"]],
			[c[4], false, GridInventory.EMPTY_UID, want, want, 0, 0], c[0])
	var m2: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	(m2[0] as GridInventory).get_item(m2[1][0]).set_benched(true)
	t.eq(String(H.status(m2[0], {}, m2[1][0])["reason"]), P07EarthShare.REASON_BENCHED, "A 标了不参战：未参战")
	var m3: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	_lift(m3[0], m3[1][0])
	t.eq(String(H.status(m3[0], {}, m3[1][0])["reason"]), P07EarthShare.REASON_UNKNOWN_SOURCE, "A 在暂存：不在棋盘上")
	# 另一侧支柱：A (4,3) 在 B (3,1) 下方偏右，共边 (4,2)/(4,3)
	var m4: Array = _board(db, [Vector2i(4, 3), SAMPLE_B])
	var s4 := H.status(m4[0], {}, m4[1][0])
	t.eq([s4["ready"], s4["target_uid"], s4["after"]], [true, m4[1][1], {m4[1][0]: 0, m4[1][1]: 2}], "第二种有效摆法：另一侧支柱也传给 B")
	# 两面同名邻盾 B (1,4)、C (3,2) 都贴着 A：B 编号更小但在下方，规则按行、列取上面的 C
	var m5: Array = _board(db, [Vector2i(1, 2), Vector2i(1, 4), Vector2i(3, 2)])
	var a5: int = m5[1][0]
	var s5 := H.status(m5[0], {}, a5)
	t.eq([s5["target_uid"], s5["target_uid"] == BuildLayers.pillar_target(m5[0], a5, D.fighters_of(m5[0]))], [m5[1][2], true], "同名的 B、C 都贴着：受益者 = 规则选的那面（行在上），不按编号猜")
	t.eq(s5["after"], {a5: 0, m5[1][2]: 2}, "只算这件盾给出的：另一面同名盾不在表里")


static func run_gap(t: TestCase) -> void:
	t.begin("P07-1G · 还差什么：只说当前差距；贴边点出哪几格、为什么算大地；仅对角要共边；贴着的接不了说原因；移动解决不了的不给摆法")
	var db := _items()
	var rows := [
		# [说明, 盾位, 缺格, 来源, 期望 kind, solvable, mine, theirs, edge, hole]
		["起手 A 贴边：3 格在最外一圈、都贴棋盘边", [Vector2i(0, 0), Vector2i(0, 4)], [], "A", H.GAP_EDGE, true, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], [], 3, 0],
		["缺格 (1,0) 让 (1,1) 也成了边：1 格挨缺格", [SAMPLE_A, SAMPLE_B], [Vector2i(1, 0)], "A", H.GAP_EDGE, true, [Vector2i(1, 1)], [], 0, 1],
		["A 压中心 (3,3)：穹顶", [Vector2i(2, 2), Vector2i(4, 5)], [], "A", H.GAP_CENTRE, true, [Vector2i(3, 3)], [], 0, 0],
		["只在 (2,2)/(3,3) 对角相碰", [SAMPLE_A, APART_B], [], "A", H.GAP_DIAGONAL, true, [Vector2i(2, 2)], [Vector2i(3, 3)], 0, 0],
		["B 在远处 (4,4)，不碰", [SAMPLE_A, Vector2i(4, 4)], [], "A", H.GAP_NO_CONTACT, true, [], [], 0, 0],
		["已能传：什么也不差", [SAMPLE_A, SAMPLE_B], [], "A", H.GAP_READY, false, [], [], 0, 0],
		["点 B：没有临时层", [SAMPLE_A, SAMPLE_B], [], "B", H.GAP_NO_LAYER, false, [], [], 0, 0],
	]
	for r in rows:
		var m: Array = _board(db, r[1], r[2])
		var ids := {"A": m[1][0], "B": m[1][1]}
		var gp := H.gap(m[0], {}, ids[r[3]])
		t.eq([gp["kind"], gp["solvable"], gp["mine"], gp["theirs"], gp["edge"], gp["hole"]], [r[4], r[5], r[6], r[7], r[8], r[9]], r[0])
	var md: Array = _board(db, [SAMPLE_A, APART_B])
	t.eq(H.gap(md[0], {}, md[1][0])["names"], [md[1][1]], "对角那面点名 B")
	# 贴着的接不了：B 不参战 / 休眠 / 一把武器
	var mb: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	(mb[0] as GridInventory).get_item(mb[1][1]).set_benched(true)
	var gb := H.gap(mb[0], {}, mb[1][0])
	t.eq([gb["kind"], gb["why"], gb["alone"], gb["solvable"]], [H.GAP_CANNOT_RECEIVE, {mb[1][1]: H.WHY_BENCHED}, true, false], "贴着的 B 不出战：接不了，又没有别的盾，挪动解决不了")
	var mz: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	var gz := H.gap(mz[0], {mz[1][1]: true}, mz[1][0])
	t.eq([gz["kind"], gz["why"], gz["solvable"]], [H.GAP_CANNOT_RECEIVE, {mz[1][1]: H.WHY_DORMANT}, false], "贴着的 B 休眠：接不了")
	var mw: Array = _board(db, [SAMPLE_A, Vector2i(4, 4)], [], [[&"armor_piercer", Vector2i(3, 1)]])
	var gw := H.gap(mw[0], {}, mw[1][0])
	t.eq([gw["kind"], gw["names"], gw["why"], gw["solvable"]], [H.GAP_CANNOT_RECEIVE, [mw[1][2]], {mw[1][2]: H.WHY_NOT_SHIELD}, true], "贴着的是武器：不是带格挡的盾；远处还有 B，能挪")
	# 另一面在暂存 / 根本没有
	var ma: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	var spare := _lift(ma[0], ma[1][1])
	var ga := H.gap(ma[0], {}, ma[1][0], [spare])
	t.eq([ga["kind"], ga["names"], ga["solvable"]], [H.GAP_SET_ASIDE, [ma[1][1]], true], "B 在暂存：放回来、共边")
	var gl := H.gap(ma[0], {}, ma[1][0], [])
	t.eq([gl["kind"], gl["alone"], gl["solvable"]], [H.GAP_ALONE, true, false], "棋盘、暂存都没有别的盾：挪动解决不了")
	var me: Array = _board(db, [Vector2i(0, 0)])
	var ge := H.gap(me[0], {}, me[1][0])
	t.eq([ge["kind"], ge["alone"], ge["solvable"]], [H.GAP_EDGE, true, false], "只有一面盾贴边：说清贴边，但没有能接的，不给摆法")
	# 来源自己不出战 / 休眠 / 在暂存
	var mt: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	(mt[0] as GridInventory).get_item(mt[1][0]).set_benched(true)
	t.eq([H.gap(mt[0], {}, mt[1][0])["kind"], H.gap(mt[0], {}, mt[1][0])["solvable"]], [H.GAP_BENCHED, false], "A 不出战：挪动解决不了")
	var mq: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	t.eq([H.gap(mq[0], {mq[1][0]: true}, mq[1][0])["kind"], H.gap(mq[0], {mq[1][0]: true}, mq[1][0])["solvable"]], [H.GAP_DORMANT, false], "A 休眠：挪动解决不了")
	var mo: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	var lifted := _lift(mo[0], mo[1][0])
	t.eq([H.gap(mo[0], {}, mo[1][0], [lifted])["kind"], H.gap(mo[0], {}, mo[1][0], [lifted])["solvable"]], [H.GAP_OFF_BOARD, true], "A 在暂存：先放回棋盘")


static func run_examples(t: TestCase) -> void:
	t.begin("P07-1G · 看一种摆法：只列一步就成的合法例子（一件、盘内、不重叠、不压缺格、不挤人），逐个经 1A 确认并落到副本复核；候选受阻会去掉；无单步方案就是空，不代表无解")
	var db := _items()
	var md: Array = _board(db, [SAMPLE_A, APART_B])
	var g: GridInventory = md[0]
	var a: int = md[1][0]
	var b: int = md[1][1]
	var keep := JSON.stringify(g.to_dict())
	var list := H.examples(g, {}, a)
	t.eq(_plan(list, a, b), DIAGONAL_FIXES, "对角相碰：12 种一步摆法，顺序 = 挪得少的先、来源盾先、再按行列（手算）")
	for e in list:
		_example_ok(t, g, e, a, null, "对角 %s" % [e["at"]])
		t.eq(e["target_uid"], b, "对角 %s：受益是 B" % [e["at"]])
	var spots := []
	for e in list:
		spots.append([int(e["uid"]), e["at"]])
	t.check(not spots.has([a, Vector2i(2, 2)]) and not spots.has([a, Vector2i(5, 3)]) and not spots.has([a, Vector2i(6, 3)]), "压着 B (2,2)、贴边 (5,3)、出界 (6,3) 都不在里面")
	t.eq(JSON.stringify(g.to_dict()), keep, "找摆法没动棋盘")
	# 候选受阻：(5,1) 设缺格
	var mk: Array = _board(db, [SAMPLE_A, APART_B], [Vector2i(5, 1)])
	t.eq(EarthHeaven.depths(mk[0])[Vector2i(3, 3)], 3, "(5,1) 缺格后中心 (3,3) 仍是第 3 圈（A 原位还是支柱）")
	var lk := H.examples(mk[0], {}, mk[1][0])
	t.eq(_plan(lk, mk[1][0], mk[1][1]), BLOCKED_FIXES, "(5,1) 缺格：压缺格的 A (4,1)、挨缺格变大地的 A (3,1) 去掉，剩 10 种")
	for e in lk:
		_example_ok(t, mk[0], e, mk[1][0], null, "缺格 %s" % [e["at"]])
	# 候选受阻：被第三面盾 C (1,2) 占着的 A (1,1) 不给（不挤人）；把 C 拿走后同一处就成立
	var mc: Array = _board(db, [Vector2i(0, 0), SAMPLE_B, Vector2i(1, 2)])
	var gc: GridInventory = mc[0]
	var lc := H.examples(gc, {}, mc[1][0])
	var c_spots := []
	for e in lc:
		c_spots.append([int(e["uid"]), e["at"]])
		_example_ok(t, gc, e, mc[1][0], null, "第三面盾 %s" % [e["at"]])
	t.check(not c_spots.has([mc[1][0], SAMPLE_A]) and H.moved(gc, gc.get_item(mc[1][0]), SAMPLE_A, 0) == null, "A (1,1) 会压到 C：不在示例里，副本也放不下")
	var no_c := gc.layout_copy()
	no_c.remove(mc[1][2])
	var free_spots := []
	for e in H.examples(no_c, {}, mc[1][0]):
		free_spots.append([int(e["uid"]), e["at"]])
	t.check(free_spots.has([mc[1][0], SAMPLE_A]), "C 不在时 A (1,1) 一步就成：上面去掉它只因为被占")
	# 已能传 / 移动解决不了：不给摆法（按钮另外关着；这里也不会凭空找出能传的）
	var mb: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	t.eq(H.examples(mb[0], {}, mb[1][1]).size(), 0, "点 B（没有临时层）：没有一步能让 B 传")
	# 无单步解：A 起手 (0,0) 贴边，B 在右下角 (5,5)，(4,4) 缺格让 B 四周都成了边
	var mn: Array = _board(db, [Vector2i(0, 0), Vector2i(5, 5)], [Vector2i(4, 4)])
	var gn: GridInventory = mn[0]
	t.eq([H.examples(gn, {}, mn[1][0]).size(), H.gap(gn, {}, mn[1][0])["kind"], H.gap(gn, {}, mn[1][0])["solvable"]], [0, H.GAP_EDGE, true], "一步都不成：空列表；差距仍是贴边、能靠挪动")
	var two := H.moved(gn, gn.get_item(mn[1][1]), Vector2i(3, 5), 0)
	two = H.moved(two, two.get_item(mn[1][0]), Vector2i(1, 4), 0)
	t.eq(String(P07EarthShare.preview(two, D.fighters_of(two), {}, mn[1][0], false)["reason"]), P07EarthShare.REASON_DISABLED, "两步可以（B 到 (3,5)、A 到 (1,4)）：所以只能说本次没找到一步")
	# 来源在暂存：一步 = 放回，只放 A
	var ms: Array = _board(db, [SAMPLE_A, SAMPLE_B])
	var gs: GridInventory = ms[0]
	var lifted := _lift(gs, ms[1][0])
	var ls := H.examples(gs, {}, ms[1][0], [lifted])
	t.eq(_plan(ls, ms[1][0], ms[1][1]), [["A", Vector2i(1, 1)], ["A", Vector2i(1, 2)], ["A", Vector2i(4, 3)]], "A 在暂存：放回 (1,1)、(1,2)、(4,3) 三处之一（手算）")
	t.check(ls.all(func(e): return bool(e["from_tray"]) and int(e["steps"]) == H.FROM_TRAY), "都标成从暂存放回")
	for e in ls:
		_example_ok(t, gs, e, ms[1][0], null, "放回 %s" % [e["at"]], [lifted])
	# 两面同名盾都能接：每个示例的目标都是规则实际选的那面
	var m3: Array = _board(db, [Vector2i(0, 0), Vector2i(3, 1), Vector2i(1, 4)])
	var l3 := H.examples(m3[0], {}, m3[1][0])
	var same := true
	for e in l3:
		var copy := H.moved(m3[0], (m3[0] as GridInventory).get_item(int(e["uid"])), e["at"], int(e["rot"]))
		same = same and int(e["target_uid"]) == BuildLayers.pillar_target(copy, m3[1][0], D.fighters_of(copy))
	t.check(l3.size() > 0 and same, "B、C 同名：%d 个示例的受益者都是规则在副本上选的那面" % l3.size())


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1G · 提示只读：前后布局、撤销栈、发现、演练档、编号、全局随机流和下一次正式抽牌都一样")
	var f := W178._flow()
	var meta0 := JSON.stringify(f.meta.to_dict())
	var run1 := G._start(71, &"earth")
	var lv1 := LevelModule.of(run1)
	lv1.gain(500.0, &"test")
	var offer1 := lv1.offer()
	var draws1 := lv1.draws
	run1.dispose()
	var run2 := G._start(71, &"earth")
	var d := P07EarthDemo.new(f.items, "h1")
	var uid0 := ItemInstance._next_uid
	seed(9090)
	var rand0 := randi()
	seed(9090)
	for tb in [d.free, d.practice]:
		var a := D.guard_uid(tb)
		var b := D.other_uid(tb)
		tb.move(b, APART_B, 0)
		tb.move(a, SAMPLE_A, 0)
		var before := [JSON.stringify(tb.board.to_dict()), tb._history.size(), tb.changed_once, JSON.stringify(d.save), d.events.size()]
		for src in [a, b]:
			H.status(tb.board, {}, src)
			H.gap(tb.board, {}, src)
			H.examples(tb.board, {}, src)
		t.eq([JSON.stringify(tb.board.to_dict()), tb._history.size(), tb.changed_once, JSON.stringify(d.save), d.events.size()], before, "看提示前后：布局、撤销栈、演练档、模拟事件都一样")
	t.eq([d.discovered(), ItemInstance._next_uid, randi()], [false, uid0, rand0], "没发现、没用新编号、没推进随机流")
	d.close()
	var lv2 := LevelModule.of(run2)
	lv2.gain(500.0, &"test")
	t.eq([lv2.offer(), lv2.draws], [offer1, draws1], "下一次正式抽牌一样（%s）" % [offer1])
	run2.dispose()
	t.eq(JSON.stringify(f.meta.to_dict()), meta0, "真实存档没动")
	W178._cleanup()


## 第 (x, y) 格中心在窗口里的位置
static func _at(w, c: Vector2i) -> Vector2:
	return w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * w.grid.cell_px


static func _drag(w, uid: int, to: Vector2i) -> void:
	w._begin(uid, Vector2i.ZERO, [] as Array[int])
	w._hover(_at(w, to))
	w._drop(_at(w, to))


## 按下、在它自己那格松开（不拖动）
static func _click(w, uid: int) -> void:
	var at: Vector2i = w.trial.board.get_item(uid).origin + Vector2i(1, 0)
	w._begin(uid, Vector2i(1, 0), [] as Array[int])
	w._hover(_at(w, at))
	w._drop(_at(w, at))


static func _frozen(w) -> String:
	return JSON.stringify([w.trial.board.to_dict(), w.trial._history.size(), w.trial.changed_once, w.core.save, w.core.events.size(), ItemInstance._next_uid])


## The report holds the longest fixed piece of [param key]'s text (between format marks)
static func _has(w, key: String) -> bool:
	var parts := W.tx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return String(w._report.text).contains(best)


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.core != null and not w.core.is_closed():
		w.core.close()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func frame_hint_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1G · 演示窗（中、英）：点盾不拖 = 选来源（不记一步）；条件与现状 → 还差什么 → 看一种摆法（描轮廓、换一个、逐个复核）→ 手动贴合 → 开分担 → 撤销；悬停取消、移动、重置、换来源、换路线后同步更新或收起；无单步解只说本次没找到")
	var keep_lang := UiText.lang
	var f := W178._flow()
	var uid0 := ItemInstance._next_uid
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w: P07EarthDemoWindow = W.open(root, f.items)
		var tb = w.trial
		var a := D.guard_uid(tb)
		var b := D.other_uid(tb)
		var keys := w.hint_keys
		t.check(_has(w, "h_pick") and w._report.text.begins_with(W.tx("lead_free")), "%s：起手只有一行被动说明（右栏仍先写借用演示）" % lang)
		t.check(keys["gap"].disabled and keys["example"].disabled and keys["next"].disabled and keys["fold"].disabled, "%s：没选来源时提示键都关着" % lang)
		_drag(w, a, SAMPLE_A)
		_drag(w, b, SAMPLE_B)
		var s0 := _frozen(w)
		_click(w, a)
		t.eq([w.hint_uid, _frozen(w)], [a, s0], "%s：点 A 不拖 = 选来源，不挪、不记撤销" % lang)
		t.check(w._report.text.begins_with(W.tx("h_head") % w._name(a)) and w._report.text.contains(W.tx("hs_ready") % w._name(b)), "%s：点了才有提示，放在右栏最上面；已能传，写实际受益 B" % lang)
		t.check(w._report.text.contains(W.tx("hc_orig") % w._contrib({a: 1, b: 1}) + W.tx("hc_now_mark")), "%s：原规则 A +1、B +1（现在）" % lang)
		t.check(w._report.text.contains(W.tx("hc_share") % [w._contrib({a: 0, b: 2}), "A", 1, "B", 1]), "%s：开启分担 A +0、B +2，A 少 1、B 多 1" % lang)
		t.check(keys["example"].disabled and not keys["gap"].disabled, "%s：已能传不催移动：摆法键关着" % lang)
		_drag(w, b, APART_B)
		t.check(_has(w, "hs_no_neighbour") and not keys["example"].disabled, "%s：分开后：支柱无有效邻盾，能看摆法" % lang)
		s0 = _frozen(w)
		keys["gap"].pressed.emit()
		t.check(w.gap_open and _has(w, "hg_diagonal") and w._gap_cells == [Vector2i(2, 2)] and w._gap_theirs == [Vector2i(3, 3)], "%s：还差什么：只对角相碰，标 (2,2)/(3,3)" % lang)
		t.check(not w._report.text.contains(W.tx("he_note")) and w.example().is_empty(), "%s：没点「看一种摆法」不画落点" % lang)
		keys["example"].pressed.emit()
		t.eq(_plan(w._examples, a, b), DIAGONAL_FIXES, "%s：示例与核心同一份（12 种）" % lang)
		var shown := []
		for i in w._examples.size():
			var e := w.example()
			shown.append(e["at"])
			_example_ok(t, tb.board, e, a, tb, "%s 示例 %d" % [lang, i + 1])
			t.check(w._report.text.contains(W.tx("he_show") % [i + 1, 12, w._name(int(e["uid"])), w._name(b)]), "%s：写第 %d/12 个，挪谁、谁接到" % [lang, i + 1])
			keys["next"].pressed.emit()
		t.eq([w.example_at, shown.size()], [0, 12], "%s：换一个转完一圈回到第一个" % lang)
		t.eq(_frozen(w), s0, "%s：还差什么、看摆法、换一个都没动布局、撤销栈、演练档、编号" % lang)
		# 悬停后右键取消：布局没变，示例还在
		w._begin(a, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, Vector2i(2, 1)))
		t.check(_has(w, "hs_ready"), "%s：悬停到示例位置：现状跟着写已能传" % lang)
		w._cancel_drag()
		t.check(w.example_at == 0 and _has(w, "hs_no_neighbour"), "%s：右键取消：现状回到无邻盾，示例还在（布局没变）" % lang)
		# 手动贴合：照第二个示例摆 → 示例收起，现状变已能传
		_drag(w, a, Vector2i(1, 2))
		t.check(w.example().is_empty() and _has(w, "hs_ready") and w.gap_open and _has(w, "hg_ready"), "%s：手动贴合：示例收起；还差什么同步成什么也不差" % lang)
		w.rule_key.pressed.emit()
		t.check(w.core.shared and w._report.text.contains(W.tx("hc_share") % [w._contrib({a: 0, b: 2}), "A", 1, "B", 1] + W.tx("hc_now_mark")), "%s：开分担：（现在）跟到分担那行" % lang)
		w._undo()
		t.check(tb.board.get_item(a).origin == SAMPLE_A and _has(w, "hg_diagonal"), "%s：撤销：回到对角，差距跟着更新" % lang)
		keys["example"].pressed.emit()
		w.reset_key.pressed.emit()
		t.check(w.example().is_empty() and _has(w, "hs_ground") and _has(w, "hg_edge"), "%s：重置：示例收起，A 贴边、差距写最外一圈" % lang)
		# 另一侧支柱
		_drag(w, b, SAMPLE_B)
		_drag(w, a, Vector2i(4, 3))
		t.check(_has(w, "hs_ready") and w._report.text.contains(W.tx("hs_ready") % w._name(b)), "%s：另一侧支柱 A (4,3)：也传给 B" % lang)
		# 换来源：点 B → 旧的还差什么收起；B 缺临时层，不给摆法
		_click(w, b)
		t.check(w.hint_uid == b and not w.gap_open and _has(w, "hs_no_layer") and keys["example"].disabled, "%s：换来源 B：旧提示收起，B 缺临时层，摆法键关着" % lang)
		keys["gap"].pressed.emit()
		t.check(_has(w, "hg_no_layer") and w._gap_cells.is_empty(), "%s：B 的差距：挪动解决不了，不画格子" % lang)
		# 暂存里的 A：在暂存上点它 = 选来源
		_drag_aside(w, a)
		w._pick(a)
		w._drop(w._tray.get_global_rect().get_center())
		t.check(w.hint_uid == a and _has(w, "hs_unknown_source") and not tb.board.has_item(a), "%s：暂存里的 A 点一下：选中，写不在棋盘上" % lang)
		keys["gap"].pressed.emit()
		keys["example"].pressed.emit()
		var first := w.example()
		t.check(_has(w, "hg_off") and bool(first.get("from_tray", false)) and w._report.text.contains(W.tx("he_place") % [1, w._examples.size(), w._name(a), w._name(b)]), "%s：差距写先放回；示例写放回描出的位置" % lang)
		_example_ok(t, tb.board, first, a, tb, "%s 放回" % lang)
		# 无单步解：A 放回 (0,0)、B 到右下 (5,5)、(4,4) 设缺格（只在这份借用盘上）
		w.fold_hints()
		_drag(w, a, Vector2i(0, 0))
		_drag(w, b, Vector2i(5, 5))
		tb.board.set_blocked(Vector2i(4, 4), true)
		w._refresh()
		_click(w, a)
		keys["example"].pressed.emit()
		t.check(w.example().is_empty() and w._hint.text == W.tx("he_none") and _has(w, "he_none"), "%s：一步都不成：只说本次没找到一步摆法（不代表无解）" % lang)
		tb.board.set_blocked(Vector2i(4, 4), false)
		w._refresh()
		# 收起、换路线
		keys["fold"].pressed.emit()
		t.check(w.hint_uid == GridInventory.EMPTY_UID and _has(w, "h_pick") and keys["gap"].disabled, "%s：收起：回到一行被动说明" % lang)
		_click(w, a)
		w.tab_keys[W.SIM].pressed.emit()
		t.check(w.hint_uid == GridInventory.EMPTY_UID and _has(w, "h_pick"), "%s：换到模拟远征：来源清掉（那边是自己的盾）" % lang)
		var pa := D.guard_uid(w.trial)
		var pb := D.other_uid(w.trial)
		_drag(w, pa, Vector2i(1, 2))
		var ev0 := w.core.events.size()
		_click(w, pa)
		keys["gap"].pressed.emit()
		t.check(_has(w, "hs_ready") and w._report.text.contains(W.tx("hs_ready") % w._name(pb)) and w.core.events.size() == ev0 and not w.core.discovered(), "%s：演练档也能看提示，不发模拟事件、不算发现" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "真实编号计数没动")
	W178._cleanup()
	UiText.lang = keep_lang


## 把 [param uid] 拖进暂存
static func _drag_aside(w, uid: int) -> void:
	w._begin(uid, Vector2i.ZERO, [] as Array[int])
	var p: Vector2 = w._tray.get_global_rect().get_center()
	w._hover(p)
	w._drop(p)


static func frame_hint_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1G · 提示键中英 × 小中大：不截字、在窗口里、在路线键上方、不压右栏、不低于撤销那一行；展开示例后也一样")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var items := _items()
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthDemoWindow = W.open(root, items)
			var stone := w.get_child(0) as Control
			var tb = w.trial
			tb.move(D.other_uid(tb), APART_B, 0)
			tb.move(D.guard_uid(tb), SAMPLE_A, 0)
			w.select_source(D.guard_uid(tb))
			w.hint_keys["gap"].pressed.emit()
			w.hint_keys["example"].pressed.emit()
			for route in [W.FREE, W.SIM]:
				w.show_route(route)
				for _i in 6:
					T0._lay_out(stone)
					w._place_rows()
				var keys: Array = w._hint_row.get_children()
				T0._fit(t, keys, "%s %s" % [tag, "free" if route == W.FREE else "sim"])
				var frame := stone.get_global_rect()
				var row: Control = w._free_row if route == W.FREE else w._sim_row
				var hint_rect := w._hint_row.get_global_rect()
				var scroll := (w._report.get_parent() as Control).get_global_rect()
				for k in keys:
					t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
					t.check((k as Control).get_global_rect().end.y <= row.get_global_rect().position.y + 0.5, "%s：「%s」在路线键上方" % [tag, (k as Button).text])
				t.check(not scroll.intersects(hint_rect) and not hint_rect.intersects(row.get_global_rect()), "%s：提示键行不压右栏、不压路线键" % tag)
				t.check(row.get_global_rect().end.y <= w.controls.get_global_rect().end.y + 1.0, "%s：路线键仍不低于撤销那一行" % tag)
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
