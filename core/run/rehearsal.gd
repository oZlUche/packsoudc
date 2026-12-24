## TECH-NEW-01【预演】：遇到看得见敌情的对手，照现在的摆法先算 [constant ROUNDS] 场，只说大约撑几秒、对方剩几成。
##
## 算的是真的战斗（同一份编译、同一个 [BattleSim]），随机用自己的种子，和真打那一场的无关；
## 不存、不给任何东西，除了次数什么都不改
class_name Rehearsal
extends RefCounted

const ROUNDS := 20


## 现在能不能预演（空 = 能；"no" = 不提；别的是文案键）
static func why_not(run: RunState) -> String:
	var m := KnackModule.of(run)
	if m == null or int(m.levels.get(KnackModule.REHEARSE, 0)) <= 0 or m.fight_key() == "":
		return "no"
	if String(run.events.pending_battle.get("kind", "node")) != "node" or not run.intel_visible(int(run.events.pending_battle["node"])):
		return "knack.rehearse_blind"
	return "" if m.left(KnackModule.REHEARSE) > 0 else "knack.rehearse_used"


## 算一遍，用掉一次。二级把两次的结果并排留着。返回这次的 [code][秒, 对方剩几成][/code]，不能算 = 空
static func run_it(run: RunState) -> Array:
	if why_not(run) != "":
		return []
	var row := estimate(run)
	if row.is_empty():
		return []
	var m := KnackModule.of(run)
	m.spend(KnackModule.REHEARSE)
	if String(m.shown.get("fight", "")) != m.fight_key():
		m.shown = {"fight": m.fight_key(), "rows": []}
	(m.shown["rows"] as Array).append(row)
	return row


## 这一场算过的几次
static func rows(run: RunState) -> Array:
	var m := KnackModule.of(run)
	return m.shown["rows"] if m != null and not m.shown.is_empty() and String(m.shown["fight"]) == m.fight_key() else []


## 只算，不动次数：[param rounds] 场的中位数
static func estimate(run: RunState, rounds: int = ROUNDS) -> Array:
	var ev := run.events
	var node := ev.pending_battle_node()
	var foe := ev.pending_battle_spec()
	if node == null or foe == null:
		return []
	var type := StringName(String(ev.pending_battle.get("type", "battle")))
	var content: Dictionary = ev.pending_battle.get("content", {})
	ev.fight_foe = String(content.get("enemy", ""))
	var me := run.compile_player(true)
	ev.fight_foe = ""
	if foe.snatcher:
		me.snatch_plan = run.snatch_plan()
	if foe.snares:
		me.snare_target = BranchSnare.target_of(run.battle_board(), me)
	FellMark.before_battle(run, me, StringName(String(content.get("enemy", ""))), type)
	P07AndreusTen.before_battle(run, foe, type)
	RoleRun.of(run).rehearse(run, me, type, ev.loss_cost_for(type, content, int(ev.pending_battle.get("loss_cost", NodeEvents.LOSS_DEFAULT))))
	var limit := ev.rules.battle_time_limit if ev.rules != null else BattleSim.DEFAULT_TIME_LIMIT
	var overtime := ev.rules.overtime if ev.rules != null else null
	var secs: Array[float] = []
	var hps: Array[float] = []
	var started := BattleSim.started
	for i in rounds:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([run.run_seed, node.id, "rehearsal", i])
		var result := BattleSim.run(me, foe, rng, limit, overtime)
		var ratio: Variant = BattleMetrics.hp_ratio(result, 1)
		secs.append(result.duration_sec())
		hps.append(float(ratio) if ratio != null else 0.0)
	BattleSim.started = started
	var hp := middle(hps)
	return [snappedf(middle(secs), 0.5), 0 if hp <= 0.0 else clampi(roundi(hp * 10.0), 1, 10)]     # 没倒下就不写 0 成


static func middle(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var v := values.duplicate()
	v.sort()
	@warning_ignore("integer_division")
	var half := v.size() / 2
	return v[half] if v.size() % 2 == 1 else (v[half - 1] + v[half]) * 0.5


static func text_of(row: Array) -> String:
	return UiText.t("knack.rehearse_row") % [String.num(float(row[0]), 1).trim_suffix(".0"), int(row[1])]
