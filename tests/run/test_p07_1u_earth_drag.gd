## P07-1U 在背包里移动盾时看清谁获得防护（docs/collaboration/推进/发布/P07-1U.md）· 核心：[P07EarthDrag]。
## 1A 样例（7×7 无缺格草稿，钢圆盾 2×2，只有甲挂大地守护）：甲 (1,1) 支柱、乙 (3,1) 支柱相邻。
## 7×7 的圈：最外一圈 0（大地），(3,3) 是最深那一圈（穹顶），其余是支柱。
## 预期照卡与规则手抄（每个来源给谁多少额外格挡），不从被测代码生成。
extends RefCounted

const E := preload("res://tests/run/test_p07_earth_events.gd")
const SHIELD := &"steel_round_shield"


static func _setup(seed_: int, a: Vector2i, b: Vector2i) -> Dictionary:
	var s := E._setup(seed_, a, b)
	if s.is_empty():
		return s
	P07EarthTrial.start(s["run"], 1)     # 出发时开着候选开关 = 本局建了 1B 状态
	return s


static func _rows(d: P07EarthDrag, at: Vector2i, rot: int = 0) -> Array:
	var out: Array = []
	for r in d.at(at, rot)["rows"]:
		out.append([r["from"], r["to"], r["before"], r["after"]])
	return out


## 棋盘的样子：{uid: [x, y, rot]}
static func _layout(board: GridInventory) -> Dictionary:
	var out := {}
	for raw in board.items():
		var it := raw as ItemInstance
		out[it.uid] = [it.origin.x, it.origin.y, it.rotation]
	return out


## 接受试用（照 1E：真实一场普通传递 → 普通选牌附试用 → 接受）
static func _accept(run: RunState) -> bool:
	P07EarthTrial.on_battle(run, E._fight(run))
	P07EarthTrial.step(run, "pick_window", "pick", "window|pick|9", {"window_key": "pick|9"})
	P07EarthTrial.answer(run, "pick|9", true)
	return P07EarthTrial.active(run)


static func run_plain(t: TestCase) -> void:
	t.begin("P07-1U · 没接受试用：只算原规则；原位、到大地、到无邻支柱、仅碰角、压人、出界、旋转缓存")
	UiText.lang = "zh"
	var s := _setup(131, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局、摆两面盾")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var b: int = s["b"]
	t.check(not P07EarthTrial.active(run), "前提：没接受试用")
	var d := P07EarthDrag.begin(run, a)
	t.check(d != null, "开了大地试验、奉大地：建预览")
	if d == null:
		run.dispose()
		return
	t.eq(d.at(Vector2i(1, 1), 0)["reason"], P07EarthDrag.REASON_SAME, "放回原位：不写")
	t.eq(d.note(Vector2i(1, 1), 0), "", "原位没有提示")
	# 到大地 (0,1)：自得 1 → 2，乙 1 → 0
	t.eq(_rows(d, Vector2i(0, 1)), [[a, a, 1, 2], [a, b, 1, 0]], "甲到 (0,1) 大地：自身 1→2，乙 1→0")
	t.eq(d.note(Vector2i(0, 1), 0), "大地守护·钢圆盾（0,1）：自身 +1→+2，钢圆盾（3,1） +1→0；有效格挡 8→9（只算大地守护）", "一行：同名带格位，分别写来源与接收者；L1-02：最高层 7+1、7+1 → 7+2（甲到大地）")
	# 无邻支柱 (1,3)：右上角只碰乙的角 (3,2)，不算相邻
	t.eq(_rows(d, Vector2i(1, 3)), [[a, b, 1, 0]], "甲到 (1,3) 只碰乙的角：乙 1→0，自身不变不列")
	t.eq(d.note(Vector2i(1, 3), 0), "大地守护·钢圆盾（1,3）：钢圆盾（3,1） +1→0（没有相邻的出战盾）", "说明原因：没有相邻的出战盾")
	# 穹顶 (2,3)：碰到最深那一圈 (3,3)
	t.eq(_rows(d, Vector2i(2, 3)), [[a, a, 1, 0], [a, b, 1, 0]], "甲到 (2,3) 碰穹顶：两边都没了")
	# 压在乙上、出界：不是合法空位，不写数
	t.eq(d.at(Vector2i(3, 1), 0)["reason"], P07EarthDrag.REASON_BAD_SPOT, "压着乙：不算")
	t.eq(d.at(Vector2i(6, 6), 0)["reason"], P07EarthDrag.REASON_BAD_SPOT, "出界：不算")
	t.eq(d.note(Vector2i(6, 6), 0), "", "非法落点没有数")
	# 同样的支柱、还贴着乙（(1,2) 右边一格是乙的 (3,2)）：没有变化就不写
	t.eq(d.at(Vector2i(1, 2), 0)["reason"], P07EarthDrag.REASON_NONE, "换一格仍是支柱、仍贴乙：没有变化")
	t.eq(d.note(Vector2i(1, 2), 0), "", "没变化不写")
	# 缓存：同一格同一方向不重算；转了方向就重算
	var n := d.computed
	d.at(Vector2i(0, 1), 0)
	d.note(Vector2i(0, 1), 0)
	t.eq(d.computed, n, "同格同向：不重算")
	d.at(Vector2i(0, 1), 1)
	t.eq(d.computed, n + 1, "转了方向：重算一次")
	t.eq(_rows(d, Vector2i(0, 1), 1), [[a, a, 1, 2], [a, b, 1, 0]], "方盾转向后格子不变：结果同不转")
	UiText.lang = "en"
	t.eq(P07EarthDrag.tx("no_neighbour"), "No adjacent shield in the fight", "英文：原因")
	var d2 := P07EarthDrag.begin(run, a)
	t.check(d2.note(Vector2i(0, 1), 0).begins_with("Earth Guard · "), "英文：行首")
	UiText.lang = "zh"
	run.dispose()


static func run_receivers(t: TestCase) -> void:
	t.begin("P07-1U · 拖走接收者；多个接收者时规则换人（谁失去、谁获得）；不出战的盾不算")
	UiText.lang = "zh"
	var s := _setup(132, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var b: int = s["b"]
	# 拖乙（接收者，不是来源）
	var db := P07EarthDrag.begin(run, b)
	t.eq(_rows(db, Vector2i(4, 4)), [[a, b, 1, 0]], "乙拖到 (4,4)：甲给乙的 1 没了")
	t.eq(db.note(Vector2i(4, 4), 0), "大地守护·钢圆盾（1,1）：钢圆盾（4,4） +1→0", "来源写甲、接收者写乙（拟放格位）")
	# 丙在甲下方 (1,3)，也贴着甲：规则按行先选乙
	var ic := ItemInstance.create(run.items.get_def(SHIELD))
	t.check(run.board.place(ic, Vector2i(1, 3)), "丙放 (1,3)")
	var c := ic.uid
	var d := P07EarthDrag.begin(run, b)
	t.eq(_rows(d, Vector2i(4, 4)), [[a, b, 1, 0], [a, c, 0, 1]], "乙拖走：乙 1→0，规则改选丙 0→1")
	t.eq(d.note(Vector2i(4, 4), 0), "大地守护·钢圆盾（1,1）：钢圆盾（4,4） +1→0，钢圆盾（1,3） 0→+1", "同一行写出谁失去、谁获得")
	# 乙标不出战：不是出战盾，甲改给丙
	run.board.get_item(b).set_benched(true)
	var dn := P07EarthDrag.begin(run, a)
	t.eq(_rows(dn, Vector2i(0, 1)), [[a, a, 1, 2], [a, c, 1, 0]], "乙不出战：原来就给丙，到大地后丙 1→0，从不提乙")
	run.board.get_item(b).set_benched(false)
	run.dispose()


static func run_shared(t: TestCase) -> void:
	t.begin("P07-1U · 接受试用后两边都按分担算：原位甲 0、乙 2；到大地、到无邻支柱各自按规则；总额不写成增加")
	UiText.lang = "zh"
	var s := _setup(133, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var b: int = s["b"]
	var plain := P07EarthDrag.begin(run, a)
	t.check(not plain.shared(), "接受前：原规则")
	t.check(_accept(run), "接受试用")
	var d := P07EarthDrag.begin(run, a)
	t.check(d.shared(), "接受后：分担")
	t.eq(_rows(d, Vector2i(0, 1)), [[a, a, 0, 2], [a, b, 2, 0]], "到大地：自身 0→2，乙 2→0（大地不分担）")
	t.eq(_rows(d, Vector2i(1, 3)), [[a, a, 0, 1], [a, b, 2, 0]], "到无邻支柱：自身 0→1，乙 2→0")
	t.eq(d.note(Vector2i(1, 3), 0), "大地守护·钢圆盾（1,3）：自身 0→+1，钢圆盾（3,1） +2→0（没有相邻的出战盾）；有效格挡 9→8（只算大地守护）", "一行照实写，不写合计；L1-02：最高层 乙 7+2 → 甲 7+1")
	# 拖动中途规则变了（改信）：作废、不写
	run.selected_faith = &"sun"
	run._sync_faith_selection()
	t.eq(d.at(Vector2i(0, 1), 0)["reason"], P07EarthDrag.REASON_OFF, "改信：不再写")
	t.check(P07EarthDrag.begin(run, a) == null, "改信后再拿：不建")
	run.dispose()


static func run_gates(t: TestCase) -> void:
	t.begin("P07-1U · 只在开了大地试验、奉大地、有棋盘的局；旧局、别的神、不在棋盘上的都不建")
	var s := E._setup(134, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	t.check(P07EarthDrag.begin(run, s["a"]) == null, "没开大地试验（没有 1B 状态）：不建")
	P07EarthTrial.start(run, 1)
	t.check(P07EarthDrag.begin(run, s["a"]) != null, "开了：建")
	t.check(P07EarthDrag.begin(run, 987654) == null, "不在棋盘上的编号：不建")
	run.earth_trial["run_key"] = "old-run"
	t.check(P07EarthDrag.begin(run, s["a"]) == null, "状态不是这一局的：不建")
	run.dispose()
	var o := E._setup(135, Vector2i(1, 1), Vector2i(3, 1), &"sun")
	if not o.is_empty():
		var ro: RunState = o["run"]
		P07EarthTrial.start(ro, 1)
		t.check(P07EarthDrag.begin(ro, o["a"]) == null, "奉别的神：不建")
		ro.dispose()


## 休眠的盾（别的神的出战盾，休眠仍参战）不能当接收者：预览跟编译一样把它跳过
static func run_dormant(t: TestCase) -> void:
	t.begin("P07-1U · 休眠的出战盾不当接收者（与编译同口径）")
	var s := _setup(136, Vector2i(1, 1), Vector2i(-1, -1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var def := _dormant_shield(run)
	t.check(def != null, "造一面别的神的、整件休眠仍参战的格挡盾")
	if def == null:
		run.dispose()
		return
	var iz := ItemInstance.create(def)
	var spot := Vector2i(3, 1)
	t.check(run.board.place(iz, spot), "放到甲右边 (3,1)")
	var spec := run.compile_player(true)
	t.check((spec.earth_input["dormant"] as Dictionary).has(iz.uid), "编译：它休眠")
	var fs: Array[int] = []
	fs.assign(spec.earth_input["fighters"])
	t.eq(BuildLayers.pillar_target(run.board, a, fs, {}), iz.uid, "对照：要是不休眠，规则会选它")
	t.eq(BuildLayers.pillar_target(run.board, a, fs, spec.earth_input["dormant"]), GridInventory.EMPTY_UID, "休眠：规则不选它")
	var d := P07EarthDrag.begin(run, a)
	t.eq(_rows(d, Vector2i(0, 1)), [[a, a, 1, 2]], "原位没给它；到大地只有自身 1→2")
	t.eq(d.at(Vector2i(1, 3), 0)["rows"], [], "到别的无邻支柱：自身不变，原来也没给它 → 没有变化")
	t.eq(d.note(Vector2i(1, 3), 0), "没有相邻的出战盾", "只写原因")
	t.eq(d.note(Vector2i(1, 2), 0), "相邻的盾在休眠", "仍贴着它：没有变化，原因写它在休眠")
	run.dispose()


## 内容里的别神盾都是「休眠只停神力层」（不进休眠表）；整件休眠、仍参战的盾这里按规则造一面：
## 钢圆盾的副本（同 id），挂太阳之神的信仰标签、不是派生赐福版、没有赐福效果、休眠仍参战（[method FaithState.keeps_combat_when_dormant]）
static func _dormant_shield(run: RunState) -> ItemDef:
	var base := run.items.get_def(SHIELD)
	if base == null:
		return null
	var def := base.duplicate() as ItemDef
	# id 不改：格挡词条按 id 认盾（[method ItemAffixes.stat_of]），改了它就不是规则认的盾了
	def.tags = base.tags.duplicate()
	def.tags.append(FaithTags.tag_of(&"sun"))
	def.blessed_of = &""
	def.faith_bonuses = []
	def.dormant_keeps_combat = true
	if FaithState.keeps_base_layer(def) or not FaithState.keeps_combat_when_dormant(def):
		return null
	return def


static func run_read_only(t: TestCase) -> void:
	t.begin("P07-1U · 只读：建预览、悬停几十处之后棋盘、编号、1B 状态、随机流、存档逐字不变")
	var s := _setup(137, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var board0 := _layout(run.board)
	var trial0 := run.earth_trial.duplicate(true)
	var rng0: Dictionary = run.rng.to_dict()
	var save0 := JSON.stringify(run.to_dict())
	var seq0 := run.board.place_seq
	for uid in [s["a"], s["b"]]:
		var d := P07EarthDrag.begin(run, uid)
		for y in 7:
			for x in 7:
				for r in 2:
					d.at(Vector2i(x, y), r)
	t.eq(_layout(run.board), board0, "棋盘、方向不变")
	t.eq(run.board.place_seq, seq0, "落子序号不变")
	t.eq(run.earth_trial, trial0, "1B 状态（发现、偏好、试用）不变")
	t.eq(run.rng.to_dict(), rng0, "随机流不变")
	t.eq(JSON.stringify(run.to_dict()), save0, "存档逐字不变")
	run.dispose()
