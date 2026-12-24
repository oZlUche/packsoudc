## P07-L1-02 看懂双盾的有效格挡 · 核心：[P07EarthBlock]。
## A1：7×7 无缺格草稿（最外一圈是大地，(3,3) 是穹顶，其余是支柱；圆盾 1×2 竖放在 (2,1)，钢圆盾 2×2 在 (3,1)），大地守护只挂在来源盾上。支柱来源给自己 +1、给相邻的一面盾 +1；分担 = 自己那 +1 也给邻盾。
## 预期照卡手抄（层值、最高层），另用「现在就按分担编译」那一份交战斗侧取层，对照候选提示的「采用后」。
extends RefCounted

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const E := preload("res://tests/run/test_p07_earth_events.gd")
const BUCKLER := &"riposte_buckler"     # 基础格挡 4
const STEEL := &"steel_round_shield"     # 基础格挡 7
const KITE := &"kite_shield"     # 基础格挡 9（卡里写 10 的第三面盾，内容里没有 10，按 9 重算）


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, guard := false) -> ItemInstance:
	var inst := Bags._put(board, db, id, at)
	if guard and inst != null:
		inst.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": "earth"}
	return inst


## 层值（战斗侧次序）
static func _vals(side: Dictionary) -> Array:
	var out: Array = []
	for l in side.get("layers", []):
		out.append(int(l["value"]))
	return out


## 每面盾的层值 {uid: value}
static func _by_uid(side: Dictionary) -> Dictionary:
	var out := {}
	for l in side.get("layers", []):
		out[int(l["uid"])] = int(l["value"])
	return out


static func _case(t: TestCase, board: GridInventory, src: int, now_by: Dictionary, after_by: Dictionary, top: Array, tag: String) -> void:
	var r := P07EarthBlock.for_board(board, src, false)
	t.eq(String(r["reason"]), P07EarthBlock.REASON_OK, tag + "：可比")
	t.eq(_by_uid(r["now"]), now_by, tag + "：现在各层")
	t.eq(_by_uid(r["after"]), after_by, tag + "：采用后各层")
	t.eq([int(r["now"]["top"]), int(r["after"]["top"])], top, tag + "：最高 %d → %d" % top)
	# 战斗侧：真的按分担编译，再交 from_spec 取层
	var real := P07EarthBlock.side_of(P07EarthBlock._compile_board(board, true), board)
	t.eq(_by_uid(real), after_by, tag + "：按分担真实编译的层 = 候选提示的采用后")
	t.eq(int(real["top"]), int(top[1]), tag + "：按分担真实编译的最高层")
	t.eq(P07EarthBlock.line(r), P07EarthBlock.tx("line") % top, tag + "：一行写最高层的两个数")


static func run_a1_swap(t: TestCase) -> void:
	t.begin("P07-L1-02 A1 · 4 与 7 的盾交换来源：5、8 → 4、9（最高 8→9）；8、5 → 7、6（最高 8→7）")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, BUCKLER, Vector2i(2, 1), true)
	var b := _put(board, db, STEEL, Vector2i(3, 1))
	if a == null or b == null or a.origin != Vector2i(2, 1) or b.origin != Vector2i(3, 1):
		t.check(false, "摆两面盾")
		return
	t.eq(String(P07EarthShare.preview(board, P07EarthDemo.fighters_of(board), {}, a.uid, true)["reason"]), P07EarthShare.REASON_SHARED, "圆盾 (2,1) 竖放是支柱、钢圆盾 (3,1) 贴着它")
	_case(t, board, a.uid, {a.uid: 5, b.uid: 8}, {a.uid: 4, b.uid: 9}, [8, 9], "来源 = 4 的圆盾")
	# 反过来：守护挂在钢圆盾上
	a.state.erase(TempLayers.MARK_KEY)
	b.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": "earth"}
	_case(t, board, b.uid, {a.uid: 5, b.uid: 8}, {a.uid: 6, b.uid: 7}, [8, 7], "来源 = 7 的钢圆盾")
	var r := P07EarthBlock.for_board(board, b.uid, false)
	var why := P07EarthBlock.why_lines(r)
	t.check(why.size() >= 3 and why[0].contains(Names.of(b.def)) and why[0].ends_with(" 8") and why[1].contains(Names.of(b.def)) and why[1].ends_with(" 7"),
		"为什么：现在最高是钢圆盾 8，采用后还是它 7")
	t.check(why.has(P07EarthBlock.tx("rule")), "为什么：写明格挡不相加、只用最高一层")


static func run_a1_third(t: TestCase) -> void:
	t.begin("P07-L1-02 A1 · 再加一面不相邻、没有守护的第三面盾（基础 9）：最高保持 9（采用后与它并列）")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, BUCKLER, Vector2i(2, 1), true)
	var b := _put(board, db, STEEL, Vector2i(3, 1))
	var c := _put(board, db, KITE, Vector2i(1, 4))
	if a == null or b == null or c == null or c.origin != Vector2i(1, 4):
		t.check(false, "摆三面盾")
		return
	var g := BuildLayers.earth_guard_grants(board, P07EarthDemo.fighters_of(board), {})
	var to_c := 0
	for x in g:
		if int(x["to"]) == c.uid:
			to_c += int(x["amount"])
	t.eq(to_c, 0, "第三面盾不拿大地守护")
	_case(t, board, a.uid, {a.uid: 5, b.uid: 8, c.uid: 9}, {a.uid: 4, b.uid: 9, c.uid: 9}, [9, 9], "第三面盾 9")
	var r := P07EarthBlock.for_board(board, a.uid, false)
	t.eq(int(r["now"]["top_uid"]), c.uid, "现在最高是第三面盾")
	var why := P07EarthBlock.why_lines(r)
	t.check(why.size() >= 2 and why[1].contains(P07EarthBlock.tx("tie") % Names.of(c.def if int(r["after"]["top_uid"]) != c.uid else b.def)), "采用后：写明并列")


static func run_cases(t: TestCase) -> void:
	t.begin("P07-L1-02 · 没有邻盾不给采用后、不是来源、已在分担时比回到原规则、本局口径（编译带出战与休眠）")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, BUCKLER, Vector2i(2, 1), true)
	var b := _put(board, db, STEEL, Vector2i(4, 1))
	var r := P07EarthBlock.for_board(board, a.uid, false)
	t.eq([String(r["reason"]), String(r["why"])], [P07EarthBlock.REASON_NO_TARGET, P07EarthShare.REASON_NO_NEIGHBOUR], "没有相邻的盾：不比")
	t.eq(P07EarthBlock.line(r), "", "没有相邻的盾：不写正收益")
	t.eq(_vals(r["now"]), [7, 5], "现在的层照样给（钢圆盾 7 自己没守护；圆盾 4+1）")
	t.eq(String(P07EarthBlock.for_board(board, b.uid, false)["reason"]), P07EarthBlock.REASON_NO_SOURCE, "钢圆盾不是守护来源")
	board.remove(b.uid)
	board.place(b, Vector2i(3, 1))
	var back := P07EarthBlock.for_board(board, a.uid, true)
	t.eq(String(back["mode"]), P07EarthBlock.MODE_REVERT, "已在分担：比回到原规则")
	t.eq([int(back["now"]["top"]), int(back["after"]["top"])], [9, 8], "分担 9 → 原规则 8")
	t.eq(P07EarthBlock.for_board(null, 1, false)["reason"], P07EarthBlock.REASON_OFF, "没有棋盘")
	# 本局：1E 的两面钢圆盾（种子 81）
	var s := E._setup(81, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var before := run.board.layout_copy()
	var seed_before := run.rng.to_dict() if run.rng != null else {}
	var rr := P07EarthBlock.for_run(run, int(s["a"]))
	t.eq([String(rr["reason"]), int(rr["now"]["top"]), int(rr["after"]["top"])], [P07EarthBlock.REASON_OK, 8, 9], "本局：8 → 9（钢圆盾 7+1、7+1 → 7、7+2）")
	t.eq(int(rr["target"]), int(s["b"]), "本局：给的是邻盾")
	t.eq(run.board.items().size(), before.items().size(), "棋盘件数不变")
	t.eq(run.rng.to_dict() if run.rng != null else {}, seed_before, "随机流不变")
	run.selected_faith = &"sun"
	t.eq(P07EarthBlock.for_run(run, int(s["a"]))["reason"], P07EarthBlock.REASON_OFF, "不是奉大地：不比")


static func run_detail_records(t: TestCase) -> void:
	t.begin("P07-L1-02 · 战后明细只读记录：没有受击 = 未触发；旧记录没写是哪一层 = 看不出；生效层是别人 = 不算它")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, BUCKLER, Vector2i(2, 1), true)
	var b := _put(board, db, STEEL, Vector2i(3, 1))
	var spec := P07EarthBlock._compile_board(board, false)
	var ev := {"from": a.uid, "to": b.uid, "from_gain": 1, "to_gain": 1}
	var res := BattleResult.new()
	var rows := P07EarthBlock.battle_detail(spec, res, ev)
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["side"], r["without"], r["layer"], r["hits"], r["known"]]),
		[["to", 7, 8, 0, true], ["from", 4, 5, 0, true]], "层：钢圆盾 7 → 8、圆盾 4 → 5；没有受击")
	t.eq(P07EarthBlock.detail_lines(rows[0], "钢圆盾")[1], P07EarthBlock.tx("detail_none"), "未触发")
	var hit := BattleEvent.new()
	hit.name = BattleEvent.DAMAGE
	hit.side = 0
	hit.payload = {&"block": StatMath.ONE * 8, DamageResolver.BLOCK_UID: b.uid}
	var other := BattleEvent.new()
	other.name = BattleEvent.DAMAGE
	other.side = 0
	other.payload = {&"block": StatMath.ONE * 3, DamageResolver.BLOCK_UID: 999}
	res.log.append(hit)
	res.log.append(other)
	rows = P07EarthBlock.battle_detail(spec, res, ev)
	t.eq([rows[0]["hits"], rows[0]["blocked"], rows[1]["hits"]], [1, 8, 0], "钢圆盾那一层挡下 1 次 8 点；别的层挡的不算")
	UiText.lang = "zh"
	t.eq(P07EarthBlock.detail_lines(rows[0], "钢圆盾"), ["钢圆盾：格挡层 7 → 8（大地守护 +1）", "本场由这一层挡下 1 次，共 8 点"], "两行")
	var old := BattleEvent.new()
	old.name = BattleEvent.DAMAGE
	old.side = 0
	old.payload = {&"block": StatMath.ONE * 5}
	var legacy := BattleResult.new()
	legacy.log.append(old)
	rows = P07EarthBlock.battle_detail(spec, legacy, ev)
	t.eq(P07EarthBlock.detail_lines(rows[0], "钢圆盾")[1], P07EarthBlock.tx("detail_unknown"), "旧记录：看不出是哪一层")
	t.eq(P07EarthBlock.battle_detail(null, res, ev), [], "缺编译：不给明细")
