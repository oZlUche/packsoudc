## MOD-593 宿主接点与真实一局的驱动（流程层，GameFlow 由测试 / 工具造好传进来）：标准出装、自由模式、万神院奉自然之神。
## 自然战斗：真走进最近的战斗点，GameFlow.start_battle 真打一场，宿主 LevelModule._on_battle → NatureCyclePerk.settle 照走；
## 构造日志：拼一个 BattleResult（终局层数 + 逐条状态事件），直接交给 NatureCyclePerk.settle（单列）。
## 前后记初种状态、赠物计数、实际赠物（gifted 信号 + 落在哪）。开关只存 "mod593" = {cfg}。
class_name Mod593Run
extends RefCounted

const KEY := "mod593"
const KIT := &"standard"
const FAITH := &"nature"
const CHAPTER := "res://data/chapters/free_mode.tres"
const P := preload("res://core/run/faith/perks/nature_cycle_perk.gd")

const HOST_POINTS := [
	{"at": "core/run/modules/level_module.gd _on_battle", "use": "奉自然之神时每场打完调 NatureCyclePerk.settle（输赢都调）"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd settle / _harvest", "use": "收获读 result.final 我方剩下的新生层数，每 every 层 give 一件"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd renewal_gained / _seed_grow", "use": "初种读逐条 STATUS_STACKED（side 0、新生、delta > 0）累计；等着选时不进；过档清零"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd seed_choose / _seed_reap", "use": "继续培育 / 采摘；硕果直接给、初种放回池子"},
	{"at": "core/battle/faith/nature_cycle.gd _gain_renewal / _tick（护佑）", "use": "回血积新生；护佑按节拍清掉新生（清掉的仍算累计）"},
	{"at": "core/run/faith/nature_gifts.gd rng_for / give", "use": "每抽一次 gift_n +1；给的放地上并发 gifted"},
	{"at": "save / load", "use": "Mod593Run.save / restore（开关）"},
]

var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var notes: Array[String] = []
var ops: Array[Dictionary] = []
var _gifts: Array = []
var _last: BattleResult = null


static func save(cfg: Mod593Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod593Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod593Config.from({})
	return Mod593Config.from(m["cfg"])


static func look(cfg: Mod593Config, p_lv: LevelModule, result: BattleResult) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "pred": Mod593Settle.predict(p_lv, result)}


#region 开局
## 万神院已到、奉自然之神（GameFlow.begin 按万神院给信仰）；[param cards] 直接记进 taken（布置：手上有哪些自然牌）
static func open(p_flow: GameFlow, sd: int, cards: Array) -> Mod593Run:
	var r := Mod593Run.new()
	r.flow = p_flow
	p_flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not p_flow.meta.temples.has(FAITH):
		p_flow.meta.temples.append(FAITH)
	Pantheon.choose(p_flow.meta, FAITH)
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}
	p_flow.chapters = [ch] as Array[ChapterDef]
	var kit: LoadoutDef = null
	for l in p_flow.loadouts:
		if l.id == KIT:
			kit = l
	r.run = p_flow.begin(ch, kit, sd, [] as Array[int], null, [], null, &"", 0, -1, 0, 0, &"", null, FAITH)
	if r.run == null:
		return r
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		r.run.pick_spawn(r.run.map.entry_ids[0])
	if r.run.selected_faith != FAITH:
		r.run.choose_starting_faith(FAITH)
	r.run.set_module_enabled(&"hunters", false)
	r.lv = LevelModule.of(r.run)
	for c in cards:
		r.lv.taken[String(c)] = int(r.lv.taken.get(String(c), 0)) + 1
	r.lv.gifted.connect(r._on_gifted)
	r.run.events.battle_finished.connect(r._on_battle)
	r.notes.append("布置：种子 %d、奉 %s；手上的牌（直接记进 taken）：%s" % [sd, String(r.run.selected_faith), ", ".join(cards.map(func(c) -> String: return String(c)))])
	return r


func close() -> void:
	if lv != null and lv.gifted.is_connected(_on_gifted):
		lv.gifted.disconnect(_on_gifted)
	if run != null and run.events.battle_finished.is_connected(_on_battle):
		run.events.battle_finished.disconnect(_on_battle)


func _on_gifted(inst: ItemInstance, on_ground: bool) -> void:
	_gifts.append({"uid": inst.uid if inst != null else -1, "def": String(inst.def.id) if inst != null and inst.def != null else "",
		"r": inst.def.rarity if inst != null and inst.def != null else -1, "says_ground": on_ground, "at": where(inst.uid) if inst != null else "none"})


func _on_battle(_n: MapNode, result: BattleResult, _won: bool) -> void:
	_last = result


func where(uid: int) -> String:
	if run.storage.has_item(uid):
		return "地上"
	if run.board.get_item(uid) != null:
		return "背包"
	return "都没有"


## 初种布置：第 [param stage] 阶、攒了 [param pts]、[param choice] 真 = 等着选
func set_seed(stage: int, pts: int, choice: bool = false) -> void:
	lv.god_state[P.SEED_STAGE] = stage
	lv.god_state[P.SEED_PTS] = pts
	if choice:
		lv.god_state[P.SEED_CHOICE] = true
	else:
		lv.god_state.erase(P.SEED_CHOICE)
#endregion


#region 一场
## 只读推导 [param times] 次：推导一致、状态 / 赠物计数 / 存档不动
func look_again(result: BattleResult, times: int = 3) -> Dictionary:
	var s0 := Mod593Settle.state_of(lv)
	var t0 := RunSave.to_text(run).hash()
	var texts: Array[String] = []
	for i in times:
		texts.append(str(Mod593Settle.predict(lv, result)))
	var s1 := Mod593Settle.state_of(lv)
	return {"same": texts.count(texts[0]) == times, "state_same": str(s0) == str(s1), "save_same": t0 == RunSave.to_text(run).hash(), "gifts": _gifts.size()}


## 自然：真走进最近的战斗点真打一场。返回 op
func natural(name: String) -> Dictionary:
	var path := nearest_battle()
	if path.is_empty():
		notes.append("走不到战斗点")
		return {}
	for id in path.slice(0, path.size() - 1):
		run.travel.mark_visited(int(id))
	var before := Mod593Settle.state_of(lv)
	var g0 := _gifts.size()
	for id in path:
		flow.step_to(int(id))
	if run.events.pending_battle.is_empty():
		notes.append("到点 %d 没有待开的一场" % run.travel.current_id)
		return {}
	_last = null
	var gs0 := lv.god_state.duplicate(true)
	var tk0 := lv.taken.duplicate(true)
	var ok := flow.start_battle()
	if not ok or _last == null:
		notes.append("没打起来")
		return {}
	var pred := _as_before(gs0, tk0, _last)
	var op := _record(name, "自然", pred, before, _gifts.slice(g0), _last)
	op["node"] = run.travel.current_id
	op["won"] = _last.winner == 0
	return op


## 构造：拼一场的终局与逐条事件，直接交给宿主结算
func built(name: String, me_final: int, ups: Array, downs: Array = [], foe_final: int = 0, foe_ups: Array = []) -> Dictionary:
	var r := make_result(me_final, ups, downs, foe_final, foe_ups)
	var before := Mod593Settle.state_of(lv)
	var pred := Mod593Settle.predict(lv, r)
	var seen := look_again(r)
	var g0 := _gifts.size()
	P.settle(lv, r)
	var op := _record(name, "构造日志", pred, before, _gifts.slice(g0), r)
	op["look"] = seen
	return op


func _record(name: String, tag: String, pred: Dictionary, before: Dictionary, gifts: Array, result: BattleResult) -> Dictionary:
	var after := Mod593Settle.state_of(lv)
	var op := {"name": name, "tag": tag, "pred": pred, "before": before, "after": after, "gifts": gifts, "cmp": Mod593Settle.compare(pred, before, after, gifts),
		"duration": result.duration_sec() if result != null else 0.0}
	ops.append(op)
	return op


## 用结算前的牌与状态推导（真结算之后 lv 已经变了）：临时换回结算前的两份字典，推完换回来
func _as_before(gs0: Dictionary, tk0: Dictionary, result: BattleResult) -> Dictionary:
	var gs1 := lv.god_state
	var tk1 := lv.taken
	lv.god_state = gs0
	lv.taken = tk0
	var pred := Mod593Settle.predict(lv, result)
	lv.god_state = gs1
	lv.taken = tk1
	return pred


static func make_result(me_final: int, ups: Array, downs: Array, foe_final: int, foe_ups: Array) -> BattleResult:
	var r := BattleResult.new()
	var t := 0
	var have := 0
	for d in ups:
		t += 1000
		have += int(d)
		r.log.append(BattleEvent.make(BattleEvent.STATUS_STACKED, t, 0, {"buff": String(NatureCycle.RENEWAL), "delta": int(d), "stacks": have}))
	for d in downs:
		t += 1000
		have -= int(d)
		r.log.append(BattleEvent.make(BattleEvent.STATUS_UNSTACKED, t, 0, {"buff": String(NatureCycle.RENEWAL), "delta": -int(d), "stacks": have, "reason": "spent"}))
	var foe_have := 0
	for d in foe_ups:
		t += 1000
		foe_have += int(d)
		r.log.append(BattleEvent.make(BattleEvent.STATUS_STACKED, t, 1, {"buff": String(NatureCycle.RENEWAL), "delta": int(d), "stacks": foe_have}))
	var me_b := {String(NatureCycle.RENEWAL): me_final} if me_final > 0 else {}
	var foe_b := {String(NatureCycle.RENEWAL): foe_final} if foe_final > 0 else {}
	r.final = {"sides": [{"buffs": me_b}, {"buffs": foe_b}]}
	r.winner = 0
	r.duration = t
	return r


## 从脚下到最近的没走过的战斗点（路上只穿普通点）
func nearest_battle() -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		var t := NodeEvents.effective_type(run.map.get_node(at))
		if at != start and t == &"battle" and not run.map.get_node(at).is_visited():
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		if at != start and [&"shop", &"core", &"extract", &"rest", &"elite"].has(t):
			continue
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if not prev.has(nb) and it != null and it.action_cost >= 0:
				prev[nb] = at
				queue.append(nb)
	return [] as Array[int]
#endregion
