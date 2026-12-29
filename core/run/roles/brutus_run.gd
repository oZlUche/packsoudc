## 布鲁图斯在一局里的专属部分（报告 478 的样板）。战斗里的那一半是 [BrutusBattle]。
## 困兽之力不在这里：它只是「加伤害」，写在 [code]data/authoring/run_buffs/card_brutus_fury.json[/code]
class_name BrutusRun
extends RoleRun

const Roles := preload("res://core/run/role_rules.gd")
const Road := preload("res://core/run/brutus_road.gd")
const GritRoad := preload("res://core/run/brutus_grit_road.gd")
const Refund := preload("res://core/run/brutus_refund.gd")

const REFUND_KEY := "brutus_refund"
const BREATH_KEY := "brutus_breath"
const SWING_MOST := 5
const SWING_PCT := 8
## 压舱：武器每点重量加百分之几
const WEIGHT_PCT := 1.6


func card_art() -> String:
	return "level/card_vitality"


func own_events(_promised: bool) -> Array[StringName]:
	return [&"event_brutus_heavy"]


#region 开战
func compile(run: RunState, spec: CombatantSpec) -> void:
	var me := BrutusBattle.of(spec)
	Road.compile(run, spec)
	spec.baseline.ensure(BattleStats.MAX_ARMOR).base += Road.load_armor(run)
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return
	me.mend = Roles.rank(run, "mend")
	if Roles.rank(run, "toss") > 0:
		me.toss = Road.toss_spec(run, Roles.rank(run, "double_toss"))
	me.grit = Roles.rank(run, "grit")
	if me.grit > 0 and run.map != null:
		me.grit_open = GritRoad.pending(run.map.layout_meta)
	me.last = Roles.rank(run, "last") > 0
	me.recover = Roles.rank(run, "recover") > 0
	me.harden = Roles.rank(run, "harden") > 0
	me.burn = Roles.rank(run, "burn") > 0 and run.vitality != null and run.vitality.current >= 2
	me.ember = Roles.rank(run, "ember") if me.burn else 0
	_big_weapons(run, spec, me)


## 双手抡圆、压舱：只认占四格以上的武器
static func _big_weapons(run: RunState, spec: CombatantSpec, me: BrutusBattle) -> void:
	var swing := mini(Roles.rank(run, "swing"), SWING_MOST)
	var heavy := Roles.rank(run, "weight") > 0
	if run.board == null or (swing <= 0 and not heavy):
		return
	var ballast := {}
	for it: ItemInstance in run.board.items():
		if not it.def.has_tag(&"weapon") or it.def.cell_count() < 4:
			continue
		if heavy:
			ballast[it.uid] = WEIGHT_PCT * ItemWeight.of_in(it, run.board)
		if swing > 0:
			me.swing[it.uid] = swing * SWING_PCT
	if not ballast.is_empty():
		spec.amps.append(DamageAmp.for_items(&"brutus_weight", ballast))


func fight_started(run: RunState, me: CombatantSpec, _type: StringName) -> void:
	Road.consume(run)
	if BrutusBattle.of(me).grit_open > 0:
		GritRoad.consume(run.map.layout_meta)


func fight_stake(run: RunState, me: CombatantSpec, loss_cost: int) -> void:
	BrutusPayment.prepare(me, run.vitality, loss_cost)


func fight_settled(run: RunState, result: BattleResult) -> void:
	if BrutusBattle.of(result).spent_life and not BrutusPayment.settle(result, run.vitality):
		push_error("燃命未能按战前资格支付体力")
#endregion


#region 负重
func weight_relief(run: RunState, rules: Array) -> int:
	return Road.discount(run, rules)


func load_note(run: RunState) -> String:
	return UiText.t("role.load_armor") % str(StatMath.to_float(Road.load_armor(run)))
#endregion


#region 走路
func arrived(run: RunState, intent: MoveIntent, fresh: bool, _first_visit: bool) -> void:
	Road.arrive(run, intent, fresh)


## 轻装赶路、归途
func step_quote(run: RunState, clock: CountdownModule, intent: MoveIntent, fresh: bool, start: int, end: int, state: Dictionary) -> Dictionary:
	return Refund.quote(state, intent, fresh, clock.spent_delta(start, end), run.carry_weight(), run.carry_capacity(),
		Roles.rank(run, "light") > 0, Roles.rank(run, "home") > 0)


func step_state(run: RunState) -> Dictionary:
	return (run.map.layout_meta.get(REFUND_KEY, {}) as Dictionary).duplicate(true) if run.map != null else {}


func step_commit(state: Dictionary, ticket: Dictionary) -> int:
	return int(ticket["refund"]) if Refund.commit(state, ticket) else -1


func step_taken(run: RunState, ticket: Dictionary) -> void:
	var state := step_state(run)
	if step_commit(state, ticket) >= 0:
		run.map.layout_meta[REFUND_KEY] = state


func steps_refunded(run: RunState) -> int:
	return int(run.map.layout_meta.get(REFUND_KEY, {}).get("refunded", 0)) if run.map != null else 0
#endregion


#region 体力与信仰
func vitality_spent(run: RunState, delta: int, reason: StringName) -> void:
	if run.map != null:
		GritRoad.lost(run.map.layout_meta, delta, reason, Roles.rank(run, "grit"))


func vitality_restored(run: RunState, delta: int, reason: StringName) -> void:
	Road.restored(run, delta, reason)


## 喘息是角色这一趟的恢复记录，改信只暂停兑现
func kept_on_convert(god_state: Dictionary) -> Dictionary:
	var breath := int(god_state.get(BREATH_KEY, 0))
	return {BREATH_KEY: breath} if breath > 0 else {}
#endregion


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"beast_hide"
