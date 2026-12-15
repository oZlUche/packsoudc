## P07-1D 在一次真实战斗里看清防护给了谁（docs/collaboration/推进/发布/P07-1D.md）· 核心：
## 1A 样例四种摆法（两面钢圆盾，7×7 无缺格草稿，只有甲挂大地守护）各打一场真实战斗，收结果后对照：
## 支柱各得 1（甲 (1,1)、乙 (3,1)）→ 一条传递；乙移开到 (4,1) 只有甲自得 1 → 没有传递；甲到大地 (0,1) 自得 2 → 没有传递；
## 甲到 (2,2) 碰穹顶 → 没有贡献。预期照卡手抄，不从被测代码生成。
## 另测：同一结果再收不重复记、存读往返、预览编译与秒杀不记、不奉大地不记、记不记账同种子战果与之后的随机数一样。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")
const Skills := preload("res://tests/run/test_character_skills.gd")
const SHIELD := &"steel_round_shield"


## 奉大地开一局，换上 7×7 草稿：甲（挂大地守护）在 [param a]，乙在 [param b]（Vector2i(-1, -1) = 不放乙）。返回 {run, a, b}
static func _setup(seed_: int, a: Vector2i, b: Vector2i, god: StringName = TempLayers.EARTH) -> Dictionary:
	var run := G._start(seed_, god)
	if run == null:
		return {}
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	var ia := ItemInstance.create(run.items.get_def(SHIELD))
	var ib := ItemInstance.create(run.items.get_def(SHIELD))
	if not board.place(ia, a):
		return {}
	ia.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": "earth"}
	if b.x >= 0 and not board.place(ib, b):
		return {}
	run.board = board
	return {"run": run, "a": ia.uid, "b": ib.uid if b.x >= 0 else -1}


## 打一场真实战斗（地图上第一处有敌人的普通战斗点），收结果。返回这一场的事件
static func _fight(run: RunState, slot: int = 1) -> Array:
	var node := Skills._battle_node(run)
	if node == null:
		return [null]
	var won := run.events.fight_content(node, &"battle", node.content)
	return P07EarthEvents.receive(run, slot, run.events.last_battle, won)


static func run_sample_1a(t: TestCase) -> void:
	t.begin("P07-1D · 1A 样例：支柱各得 1 才有一条传递（来源、目标、各得多少、档 / 远征 / 战斗 / 来源 / 目标的事件键）；移开、大地、穹顶都没有")
	# 支柱 + 邻盾
	var s := _setup(81, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局、摆两面盾")
		return
	var run: RunState = s["run"]
	var got := _fight(run)
	t.eq(got.size(), 1, "支柱 (1,1) + 乙 (3,1)：一条传递")
	if got.size() == 1 and got[0] != null:
		var ev: Dictionary = got[0]
		var battle := "%d:%d:%d" % [int(run.events.last_battle["node"]), int(run.events.last_battle["rng_seed"]), int(run.tally["battles_won"]) + int(run.tally["battles_lost"])]
		t.eq([ev["from"], ev["to"], ev["from_gain"], ev["to_gain"]], [s["a"], s["b"], 1, 1], "甲自得 1、乙得 1")
		t.eq([ev["from_def"], ev["to_def"], ev["from_cell"], ev["to_cell"]], [String(SHIELD), String(SHIELD), [1, 1], [3, 1]], "两面都是钢圆盾，位置 (1,1) / (3,1)")
		t.eq(ev["key"], "earth|1|%s|%s|%d>%d" % [run.run_id, battle, s["a"], s["b"]], "事件键 = 档 1 | 远征 | 节点:战斗种子:第几场 | 甲>乙")
		t.eq([ev["faith"], ev["role"], ev["slot"]], ["earth", String(EarthHeaven.PILLAR), 1], "有效信仰大地、来源在支柱")
		t.eq(run.earth_events.keys(), [ev["key"]], "记进这次远征")
	run.dispose()
	# 乙移开一格：甲只自得 1
	s = _setup(81, Vector2i(1, 1), Vector2i(4, 1))
	run = s["run"]
	t.eq(_fight(run), [], "乙移到 (4,1)：没有传递")
	t.eq((run.events.last_battle["player"] as CombatantSpec).earth_grants, [{"from": s["a"], "to": s["a"], "amount": 1, "role": EarthHeaven.PILLAR}], "编译只有甲自得 1")
	t.eq(run.earth_events, {}, "不记")
	run.dispose()
	# 甲到大地：自得 2
	s = _setup(81, Vector2i(0, 1), Vector2i(3, 1))
	run = s["run"]
	t.eq(_fight(run), [], "甲到 (0,1) 大地：没有传递")
	t.eq((run.events.last_battle["player"] as CombatantSpec).earth_grants, [{"from": s["a"], "to": s["a"], "amount": 2, "role": EarthHeaven.GROUND}], "编译只有甲自得 2")
	run.dispose()
	# 甲碰穹顶
	s = _setup(81, Vector2i(2, 2), Vector2i(4, 0))
	run = s["run"]
	t.eq(_fight(run), [], "甲到 (2,2) 碰穹顶：没有传递")
	t.eq((run.events.last_battle["player"] as CombatantSpec).earth_grants, [], "编译没有大地守护贡献")
	run.dispose()


static func run_replay(t: TestCase) -> void:
	t.begin("P07-1D · 同一结果再收一遍不重复记；同一点再打一场是另一条；存读往返逐字相同；读不懂的条目丢掉")
	var s := _setup(82, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var first := _fight(run)
	var again := P07EarthEvents.receive(run, 1, run.events.last_battle, true)
	t.eq(again, first, "再收：原样返回")
	t.eq(run.earth_events.size(), 1, "账上还是一条")
	_fight(run)
	t.eq(run.earth_events.size(), 2, "同一点再打一场（种子相同、场次不同）：另一条")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.check(back != null, "读回来")
	if back != null:
		t.eq(back.earth_events, run.earth_events, "存读往返")
	var bad := {"earth|x": {"key": "earth|y"}, "other": {}}
	t.eq(P07EarthEvents.load_ledger(bad), {}, "键对不上、字段缺的丢掉")
	run.earth_events.clear()
	t.check(not run.to_dict().has("earth_events"), "没有记录不写键")
	run.dispose()


static func run_not_counted(t: TestCase) -> void:
	t.begin("P07-1D · 预览编译、秒杀、不奉大地都不记；记不记账同种子战果与之后的随机数一样")
	var s := _setup(83, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var spec := run.compile_player(true)
	t.eq(P07EarthEvents.transfers(spec).size(), 1, "预览编译看得到这份贡献")
	t.eq(run.earth_events, {}, "但没有战斗结果，不记")
	t.eq(P07EarthEvents.receive(run, 1, {"player": spec, "node": 1, "rng_seed": 5, "smite": true}, true), [], "秒杀不记")
	t.eq(P07EarthEvents.receive(run, 1, {"player": spec, "node": 1}, true), [], "没有战斗种子（不是真打的）不记")
	run.dispose()
	var sun := _setup(83, Vector2i(1, 1), Vector2i(3, 1), &"sun")
	if not sun.is_empty():
		t.eq(_fight(sun["run"]), [], "奉别的神：没有贡献、不记")
		(sun["run"] as RunState).dispose()
	# 同种子两局：一局收结果记账，一局不收
	var on := _setup(84, Vector2i(1, 1), Vector2i(3, 1))
	var off := _setup(84, Vector2i(1, 1), Vector2i(3, 1))
	if on.is_empty() or off.is_empty():
		t.check(false, "同种子两局")
		return
	var r_on: RunState = on["run"]
	var r_off: RunState = off["run"]
	var node_on := Skills._battle_node(r_on)
	var node_off := Skills._battle_node(r_off)
	var won_on := r_on.events.fight_content(node_on, &"battle", node_on.content)
	P07EarthEvents.receive(r_on, 1, r_on.events.last_battle, won_on)
	var won_off := r_off.events.fight_content(node_off, &"battle", node_off.content)
	t.eq(r_on.earth_events.size(), 1, "记账那一局有一条")
	t.eq([won_on, r_on.events.last_battle["rng_seed"]], [won_off, r_off.events.last_battle["rng_seed"]], "战果、战斗种子一样")
	t.eq(r_on.rng.to_dict(), r_off.rng.to_dict(), "之后的随机数流一样")
	var lv_on := LevelModule.of(r_on)
	var lv_off := LevelModule.of(r_off)
	if lv_on != null and lv_off != null:
		t.eq(lv_on.offer(), lv_off.offer(), "下一次抽牌一样")
	r_on.dispose()
	r_off.dispose()
