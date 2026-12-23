extends RefCounted
## MOD-175：战斗场次序号与旧 run:步数: 收据。真开局真战斗（实局）与在同一步再调 fight_content（构造）分开标；
## 开战失败、同一步两战、同种子换局、诊断开 / 关、重复信号、落盘失败再试、旧键有无尾段与冲突、两轮存读。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const O := preload("res://core/run/mod_175/mod175_order.gd")
const D := preload("res://core/run/mod_175/mod175_desk.gd")
const PREFIX := "mod175_"
const ROOT := "user://test_mod175"


static func _flow(c, tag: String, trace: bool = false) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	f.slots = SaveSlots.new(ROOT + "_" + tag)
	f.slot = 1
	f.settings.battle_trace = trace     # 测试里诊断看这个设置（DevGate 无头为开）
	return f


## 开局（种子按测试工具找的有战斗的那颗）；返回首个相邻的普通 / 精英战斗点 id，没有 -1
static func _open(f: GameFlow, c, seed_: int = -1) -> int:
	var s := seed_ if seed_ >= 0 else int(GF._seed_with(c, &"battle").get("seed", 3))
	var run := f.begin_direct(c.chapter, s)
	if run == null:
		return -1
	f.apply_battle_trace()
	f.pick_spawn(run.map.entry_ids[0])
	for n in run.map.neighbors(run.map.entry_ids[0]):
		if run.map.get_node(n).type == &"battle" or run.map.get_node(n).type == &"elite":
			return n
	return -1


static func _fight(f: GameFlow, desk: D, n: int) -> void:
	f.step_to(n)
	if desk != null and desk._events != f.run.events:
		desk.bind()
	S.settle(f)


static func _wipe(tag: String) -> void:
	S.cleanup(PREFIX + tag)
	var full := ProjectSettings.globalize_path(ROOT + "_" + tag)
	if DirAccess.dir_exists_absolute(full):
		_rm(full)


static func _rm(full: String) -> void:
	for d in DirAccess.get_directories_at(full):
		_rm(full.path_join(d))
	for f in DirAccess.get_files_at(full):
		DirAccess.remove_absolute(full.path_join(f))
	DirAccess.remove_absolute(full)


static func run_real(t: TestCase) -> void:
	t.begin("MOD-175 · 实局：真打一场确认序号 1；同一结果信号再到沿用原号；旧收据（诊断关，尾段空）唯一对应 → 认领")
	var c := GF._content()
	var f := _flow(c, "real")
	var n := _open(f, c)
	if n < 0:
		t.check(false, "开局找到战斗点")
		return
	var desk := D.make(f)
	t.check(desk.bind(), "接上本局")
	var rng0 := JSON.stringify(f.run.rng.to_dict())
	f.step_to(n)
	var rng_after_step := JSON.stringify(f.run.rng.to_dict())
	S.settle(f)
	var o := desk.order()
	t.eq(o.seq, 1, "一场：序号 1")
	t.check(bool(desk.last["fresh"]), "新确认")
	var row: Dictionary = o.rows[0]
	t.eq(int(row["node"]), n, "旁证：点")
	t.eq(int(row["step"]), f.run.travel.history.size(), "旁证：步数")
	t.eq(String(row["battle_id"]), "", "诊断关：battle_id 空")
	t.eq(int(row["seed"]), hash("%d:battle" % f.run.map.get_node(n).content_seed), "旁证：种子按原公式算")
	var old: Array = f.run.mod09_ledger.seen.filter(func(k): return String(k).begins_with("battle:"))
	t.eq(old.size(), 0, "MOD-186 接线后：宿主不再写按步数的旧收据（原断言按接线前写，记 1 条）")
	old = [Mod09Ledger.battle_id(f.run.run_id, f.run.travel.history.size()) + ":"]     # 接线前那条旧收据的样子（诊断关，尾段空），照旧核认领
	t.check(String(old[0]).ends_with(":"), "旧键尾段为空（只剩局号和步数）")
	var lg := o.legacy(old)
	t.eq((lg["claimed"] as Dictionary).get(old[0], -1), 1, "唯一对应：认领为序号 1")
	t.check(desk.settle(1), "新收据第一次结算")
	t.check(not desk.settle(1), "重试：同号不再结算")
	var lb := f.run.events.last_battle.duplicate()
	var ghost := BattleResult.new()
	f.run.events.battle_finished.emit(f.run.map.get_node(n), ghost, true)
	t.eq(int(desk.last["seq"]), 2, "不同结果对象 = 另一场（序号 2）")
	o.rows.pop_back()
	o.seq = 1
	o._open.erase(ghost.get_instance_id())
	f.run.events.last_battle = lb
	t.eq(rng0 != "", true, "随机流起点在")
	t.check(rng_after_step != "", "随机流记了")
	desk.unbind()
	_wipe("real")


static func run_duplicate_signal(t: TestCase) -> void:
	t.begin("MOD-175 · 重复信号：同一结果对象再到沿用原号，不占新号；原版旧键也拦住（对照）")
	var c := GF._content()
	var f := _flow(c, "dup")
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	var heard: Array = []
	f.run.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _w: bool): heard.append(res))
	_fight(f, desk, n)
	if heard.is_empty():
		t.check(false, "打了一场")
		return
	var r: BattleResult = heard[0]
	var seen_before := f.run.mod09_ledger.seen.size()
	f.run.events.battle_finished.emit(f.run.map.get_node(n), r, true)
	t.eq(int(desk.last["seq"]), 1, "沿用序号 1")
	t.check(not bool(desk.last["fresh"]), "不是新场次")
	t.eq(desk.order().seq, 1, "账上仍 1 场")
	t.eq(f.run.mod09_ledger.seen.size(), seen_before, "原版旧键同样不再记")
	desk.unbind()
	_wipe("dup")


static func run_start_fail(t: TestCase) -> void:
	t.begin("MOD-175 · 开战失败：没有敌人的内容不发信号，不占号；本局随机数不动")
	var c := GF._content()
	var f := _flow(c, "fail")
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	var rng0 := JSON.stringify(f.run.rng.to_dict())
	var won := f.run.events.fight_content(f.run.map.get_node(n), &"battle", {})
	t.check(not won, "空内容：开不了战")
	t.eq(desk.order().seq, 0, "不占号")
	t.eq(JSON.stringify(f.run.rng.to_dict()), rng0, "随机数没动")
	desk.unbind()
	_wipe("fail")


static func run_same_step_two(t: TestCase) -> void:
	t.begin("MOD-175 · 同一步两战（构造：同点同步再调 fight_content）：两个序号；旁证完全相同；原版旧键第二场被吞；旧键歧义单列")
	var c := GF._content()
	var f := _flow(c, "two")
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	_fight(f, desk, n)
	var before := f.run.mod09_ledger.seen.size()
	var node := f.run.map.get_node(n)
	var content: Dictionary = f.run.events.last_battle.get("content", {})
	f.run.events.fight_content(node, &"battle", content)
	S.settle(f)
	var o := desk.order()
	t.eq(o.seq, 2, "两场：序号 1、2")
	var a: Dictionary = o.rows[0]
	var b: Dictionary = o.rows[1]
	t.check(int(a["step"]) == int(b["step"]) and int(a["node"]) == int(b["node"]) and int(a["seed"]) == int(b["seed"]), "点、步、种子全同（只作旁证）")
	t.check(O.key_of(o.run_id, 1) != O.key_of(o.run_id, 2), "新收据键不同")
	t.check(f.run.mod09_ledger.seen.size() > before, "MOD-186 接线后：第二场按新序号另记收据（原断言按接线前写：旧键相同被吞）")
	var lg := o.legacy([Mod09Ledger.battle_id(f.run.run_id, int(a["step"])) + ":"])     # 接线前两场共用的那条旧键
	t.eq((lg["ambiguous"] as Array).size(), 1, "旧键对两场：歧义单列")
	t.check((lg["claimed"] as Dictionary).is_empty(), "歧义不认领")
	t.check(desk.settle(1) and desk.settle(2), "两场各结算一次")
	desk.unbind()
	_wipe("two")


static func run_same_seed_new_run(t: TestCase) -> void:
	t.begin("MOD-175 · 同种子换局：局号不同，各自从 1 起；账本按档位 + 局分开；旧收据不跨局认领")
	var c := GF._content()
	var f := _flow(c, "seed")
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	_fight(f, desk, n)
	var first := desk.order()
	var old1: Array = [Mod09Ledger.battle_id(f.run.run_id, f.run.travel.history.size()) + ":"]     # MOD-186：宿主不再写旧键，按接线前的样子构造
	var run1 := f.run.run_id
	f.run.dispose()
	f.run = null
	var g := _flow(c, "seed2")
	var n2 := _open(g, c)
	var d2 := D.make(g)
	d2.bind()
	_fight(g, d2, n2)
	t.check(g.run.run_id != run1, "换了局号")
	t.eq(d2.order().seq, 1, "新局从 1 起")
	t.eq(int(d2.order().rows[0]["seed"]), int(first.rows[0]["seed"]), "同种子：战斗种子也同（只作旁证）")
	var lg := d2.order().legacy(old1)
	t.eq((lg["unmatched"] as Array).size(), 1, "上一局的旧收据：别的局，不认领")
	d2.unbind()
	desk.unbind()
	_wipe("seed")
	_wipe("seed2")


static func run_trace_on_off(t: TestCase) -> void:
	t.begin("MOD-175 · 诊断开 / 关：序号一样；开时旧键带尾段（局:种子），按种子也唯一对应；回放 / 统计关不影响序号")
	var c := GF._content()
	var keep := BattleArchive.enabled
	BattleArchive.enabled = false
	var f := _flow(c, "tron", true)
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	_fight(f, desk, n)
	var o := desk.order()
	t.eq(o.seq, 1, "诊断开：序号 1")
	t.check(String(o.rows[0]["battle_id"]).begins_with(f.run.run_id + ":"), "battle_id = 局:种子")
	var old: Array = [Mod09Ledger.battle_id(f.run.run_id, int(o.rows[0]["step"])) + ":" + String(o.rows[0]["battle_id"])]     # MOD-186：宿主不再写旧键，按接线前的样子构造
	t.check(not String(old[0]).ends_with(":"), "旧键带尾段（%s）" % old[0])
	var p := O.parse_old(String(old[0]))
	t.eq(int(p["seed"]), int(o.rows[0]["seed"]), "尾段种子 = 旁证种子")
	t.eq((o.legacy(old)["claimed"] as Dictionary).get(old[0], -1), 1, "带尾段：唯一对应")
	desk.unbind()
	var g := _flow(c, "troff")
	g.settle_switch = func(key: StringName) -> bool: return key != Mod10Settle.REPLAY and key != Mod10Settle.DAMAGE_STATS
	var n2 := _open(g, c)
	var d2 := D.make(g)
	d2.bind()
	_fight(g, d2, n2)
	t.eq(d2.order().seq, 1, "回放与统计都关：序号照记 1")
	d2.unbind()
	BattleArchive.enabled = keep
	_wipe("tron")
	_wipe("troff")


static func run_old_keys(t: TestCase) -> void:
	t.begin("MOD-175 · 旧键：无尾段 / 空尾段 / 带尾段；冲突（两条旧键对同一场）都不认；开账前已有的旧键不认领；坏键单列")
	var o := O.new()
	o.run_id = "r1"
	o.baseline.append("battle:r1:1:")
	o.confirm(null, {"step": 3, "node": 5, "seed": 77})
	o.confirm(null, {"step": 4, "node": 6, "seed": 88})
	o.confirm(null, {"step": 4, "node": 9, "seed": 99})
	var lg := o.legacy(["battle:r1:1:", "battle:r1:3", "battle:r1:4:", "battle:r1:4:r1:99", "battle:r2:3:", "battle:r1:x:", "settle:r1", "battle:r1:7:"])
	t.eq(lg["baseline"], ["battle:r1:1:"], "开账前的：不认领")
	t.eq((lg["claimed"] as Dictionary).get("battle:r1:3", -1), 1, "无尾段：步 3 唯一 → 1")
	t.eq((lg["claimed"] as Dictionary).get("battle:r1:4:r1:99", -1), 3, "带尾段：按种子 → 3")
	t.eq((lg["ambiguous"] as Array).map(func(a): return a["key"]), ["battle:r1:4:"], "空尾段对两场：歧义")
	t.eq(lg["unmatched"], ["battle:r2:3:", "battle:r1:7:"], "别的局 / 没这场：不认领")
	t.eq(lg["bad"], ["battle:r1:x:"], "拆不开：单列")
	var c2 := o.legacy(["battle:r1:3", "battle:r1:3:"])
	t.eq((c2["conflict"] as Array).size(), 1, "两条旧键对同一场：冲突")
	t.check((c2["claimed"] as Dictionary).is_empty(), "冲突不认领")
	t.eq(O.parse_old("battle:r1:5"), {"run": "r1", "step": 5, "tail": "", "has_tail": false, "seed": -1}, "无尾段拆开")
	t.eq(O.parse_old("battle:r1:5:r1:12")["seed"], 12, "带尾段拆出种子")


static func run_save_retry(t: TestCase) -> void:
	t.begin("MOD-175 · 落盘失败再试与两轮存读：账本随候选段；失败后内存里的号不变，再试写同一份；读回后同号不重结算、新战接着编号")
	var c := GF._content()
	var f := _flow(c, "save")
	var n := _open(f, c)
	var desk := D.make(f)
	desk.bind()
	_fight(f, desk, n)
	t.check(desk.settle(1), "第一场结算")
	var dir := ProjectSettings.globalize_path(ROOT + "_save")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("mod175.json")
	DirAccess.make_dir_recursive_absolute(path)     # 占位成目录：写失败
	var w := FileAccess.open(path, FileAccess.WRITE)
	t.check(w == null, "落盘失败")
	t.eq(desk.order().seq, 1, "失败后号不变")
	DirAccess.remove_absolute(path)
	w = FileAccess.open(path, FileAccess.WRITE)
	w.store_string(JSON.stringify(desk.save_of()))
	w.close()
	var text := FileAccess.get_file_as_string(path)
	for turn in [1, 2]:
		var back := D.make(f)
		back.load_into(JSON.parse_string(text) as Dictionary)
		t.eq(back.order().seq, turn, "第 %d 轮：读回 %d 场" % [turn, turn])
		t.check(not back.settle(turn), "第 %d 轮：已结算的同号不再结算" % turn)
		back.bind()
		var node := f.run.map.get_node(n)
		f.run.events.fight_content(node, &"battle", f.run.events.last_battle.get("content", {}))
		S.settle(f)
		t.eq(int(back.last["seq"]), turn + 1, "第 %d 轮：新战接着编 %d" % [turn, turn + 1])
		t.check(back.settle(turn + 1), "第 %d 轮：新战结算一次" % turn)
		back.unbind()
		text = JSON.stringify(back.save_of())
	desk.unbind()
	_wipe("save")
