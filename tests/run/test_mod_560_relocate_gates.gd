extends RefCounted
## MOD-560：事件挪人（RunState.relocate）与普通步行（RunState.step_to）的准入。同一通用地点（自由模式、种子 7 的出生点）、
## 同样准备的两份副本，用已经构造的合法意图分别走两条门；再从真实事件入口（事件传送后果、退回、大地之神【穿行】）核差异分支能否到达。
## 节点事件隔离成「到了就标用过」、进点闸门默认关掉；只读，不放宽任何门槛。

const K := preload("res://core/run/mod_560/mod560_keys.gd")
const G := preload("res://core/run/mod_560/mod560_gate.gd")
const EC := preload("res://tests/run/test_event_constructs.gd")


static var seed_ := 7


static func _run(p_seed: int = -1) -> RunState:
	if p_seed < 0:
		p_seed = seed_
	var c := TestSupport.load_content("free_mode", ["loadouts", "events"])
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], null)
	if s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	s.travel.arrival_gate = Callable()
	var tw: WeakRef = weakref(s.travel)
	s.travel.on_node_event = func(n: MapNode) -> void: (tw.get_ref() as MapTravel).mark_visited(n.id)
	return s


## 准备 [param prep]（对每份副本各做一次）后对照；to = 出生点第一个邻点，意图 = 原解析器解出来的这一步
static func compare(prep: Callable, to_override := -1, intent_override: MoveIntent = null, raw := {}) -> Dictionary:
	var a := _run()
	var b := _run()
	prep.call(a)
	prep.call(b)
	var to: int = to_override if to_override >= 0 else a.travel.available_moves()[0] if not a.travel.available_moves().is_empty() else a.map.get_node(a.travel.current_id).id
	var intent := intent_override if intent_override != null else MapNavigator.resolve_step(b.map, b.travel.current_id, to)
	var r := G.pair(a, b, to, intent, raw)
	a.dispose()
	b.dispose()
	return r


static func _first(s: RunState) -> int:
	return s.travel.available_moves()[0]


static func _hold(s: RunState) -> void:
	s.travel.arrival_gate = func(_i: MoveIntent, _f: bool) -> bool: return true
	s.step_to(_first(s))
	s.travel.arrival_gate = Callable()


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var r := compare(func(_s): pass, -1, null, {K.KEY: false})
	t.eq([r.own, r.step_ok, r.relocate_ok], ["off", true, true], "关：照常走两条门，不出明细")


static func run_on_map(t: TestCase) -> void:
	var r := compare(func(s: RunState): s.skills.cooldowns["m560"] = 3)     # 给一个冷却，看技能步进
	t.eq([G.verdict(r.step), G.verdict(r.relocate)], ["moved", "moved"], "地图上、无挂起：两条门都放行")
	t.eq(r.diff, ["stepped"], "只差 stepped 的原因（step / relocate）：其余（离点、moved、行动点、技能步进、落点）一致")
	t.eq([r.step.stepped, r.relocate.stepped], [["step"], ["relocate"]], "原因")
	t.eq([r.step.spent, r.step.skills_ticked, r.relocate.skills_ticked], [r.relocate.spent, true, true], "两边扣同样行动点，技能都步进")


static func run_off_map(t: TestCase) -> void:
	var r := compare(func(s: RunState): s.phase = RunState.Phase.DEFEATED)
	t.eq([G.verdict(r.step), G.verdict(r.relocate), r.diff], ["entry", "entry", []], "地图阶段外：两条门都在入口拒，什么都没变")


static func run_pending_battle(t: TestCase) -> void:
	var r := compare(func(s: RunState): s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1})
	t.eq([G.verdict(r.step), G.verdict(r.relocate)], ["entry", "moved"], "待战：普通步行入口拒；挪人门不看待战，照样挪走")
	t.eq([r.relocate.after.battle, r.relocate.leaving, r.relocate.spent], [true, 1, r.relocate.spent], "挪走后待战还挂着（离点照发、扣点）")


static func run_pending_ransom(t: TestCase) -> void:
	var r := compare(func(s: RunState): s.events.pending_ransom = {"price": 10})
	t.eq([G.verdict(r.step), G.verdict(r.relocate), r.relocate.after.ransom], ["entry", "moved", true], "待付（pending_ransom）：步行入口拒；挪人照走，待付还挂着")


static func run_holding(t: TestCase) -> void:
	var r := compare(_hold, -1)
	t.eq([r.step.before.holding, r.relocate.before.holding], [true, true], "两份都已挂起（进点闸门挂住）")
	t.eq([G.verdict(r.step), r.step.refused, G.verdict(r.relocate), r.relocate.refused], ["travel", ["stale"], "entry", []],
		"已挂起：步行由旅程拒（发 stale）；挪人在宿主预检拒（不发 refused）")
	t.eq([r.step.leaving, r.relocate.leaving, r.step.spent, r.relocate.spent], [0, 0, 0, 0], "都没离点、没扣点")


static func run_invalid(t: TestCase) -> void:
	var s := _run()
	var here := s.travel.current_id
	s.dispose()
	var r := compare(func(_s): pass, 99999, MoveIntent.step(here, 99999, 1))
	t.eq([G.verdict(r.step), r.step.refused, G.verdict(r.relocate), r.relocate.refused], ["travel", ["not_adjacent"], "entry", []],
		"目标不存在：步行由旅程拒（not_adjacent，旅程自己再解析一步）；挪人宿主预检拒（不发 refused）")
	var r2 := compare(func(_s): pass, here, MoveIntent.teleport(here, here, 1))
	t.eq([r2.step.ok, r2.relocate.ok, r2.step.leaving, r2.relocate.leaving], [false, false, 0, 0], "目标是脚下：都拒、都不离点")


static func run_revisit(t: TestCase) -> void:
	var start := -1
	var prep := func(s: RunState):
		s.step_to(_first(s))
	var a0 := _run()
	start = a0.travel.current_id
	a0.dispose()
	var r := compare(prep, start)
	t.eq([G.verdict(r.step), G.verdict(r.relocate)], ["moved", "moved"], "返回已访问点：两边都走")
	t.eq([r.step.arrived, r.relocate.arrived], [[[start, false]], [[start, false]]], "两边都发「再到」（first = false）")
	t.eq(r.diff, ["stepped"], "只差 stepped 原因")


## 真实入口一：大地之神【穿行】（EarthHeavenPerk.walk_to → relocate）。宿主入口只查地图阶段、没结束、目标在范围；待战时能不能用
static func run_entry_earth_walk(t: TestCase) -> void:
	var s := _run()
	var lv := LevelModule.of(s)
	t.not_null(lv, "通用局有等级模块")
	if lv == null:
		s.dispose()
		return
	lv.god_state[EarthHeavenPerk.WALK_KEY] = 1     # 攒着一次【穿行】（状态准备，不改门槛）
	s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
	var targets := EarthHeavenPerk.walk_targets(s)
	t.check(not targets.is_empty(), "有可穿行的点")
	var to: int = targets[-1]
	var row := G.observe(s, func() -> bool: return EarthHeavenPerk.walk_to(s, to))
	t.eq([G.verdict(row), row.after.battle, row.stepped], ["moved", true, ["relocate"]], "待战时【穿行】照样挪走（入口与挪人门都不看待战），待战还挂着")
	s.dispose()


## 真实入口二：退回（retreat_pending_battle → relocate）。调用方先清待战；待付不在它的条件里
static func run_entry_retreat(t: TestCase) -> void:
	var s := _run()
	var start := s.travel.current_id
	var a := _first(s)
	s.step_to(a)
	s.events.pending_battle = {"node": a, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
	s.events.pending_ransom = {"price": 10}
	t.eq(s.events.retreat_reason(), "", "能退回（种子 7 出生点邻点是战斗点）")
	var row := G.observe(s, func() -> bool: return s.events.retreat_pending_battle())
	t.eq([G.verdict(row), row.after.at, row.after.battle, row.after.ransom], ["moved", start, false, true], "退回：待战清掉后挪回原点，待付还挂着（退回不看待付）")
	s.dispose()


## 真实入口三：事件传送后果（choose → teleport → relocate）。调用方先拦：打输了、开着会话、待战不挪
static func run_entry_teleport(t: TestCase) -> void:
	var c := EC._content()
	var far := Teleport.new()
	far.target = Teleport.Target.FARTHEST
	far.min_steps = 1
	far.action_cost = 1
	var defs := {&"m560_tp": EC._event(&"m560_tp", [["远", [far] as Array[EventOutcome]]])}
	var found := EC._run_with(c, defs, &"m560_tp")
	t.check(not found.is_empty(), "找得到出生点旁边是事件点的种子")
	if found.is_empty():
		return
	var s: RunState = found.run
	s.step_to(int(found.next))
	var row := G.observe(s, func() -> bool: return s.events.choose(0))
	t.eq([row.ok, row.stepped, row.moved, row.spent], [true, ["relocate"], 1, 1], "事件传送：走 relocate（stepped 原因 relocate），扣后果说的 1 点")
	s.dispose()
