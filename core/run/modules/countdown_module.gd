## 全局倒计时（092，作者定）与带入预算（094，作者定）：一局总共只有这么多行动点，
## 归零 = 行动失败（当场战败结算，保险箱里的照样带出）。过半时关掉**离出生点最近的免费撤离点**，
## 从仓库带进来的东西超出预算就按「每超多少价值 −1 步」换掉倒计时。
##
## 101 第 1 刀：数（上限、剩多少、关哪个撤离点）、带入价值、存档、接线全在这里，[RunState] 不认识倒计时。
## 取它用 [method of]；开局屏在还没有一局时算给玩家看的那几条走静态方法（[method limit_for] 等）。
class_name CountdownModule
extends RunModule

const ID := &"countdown"

## 只发一次的提醒（撤离点关了）：地图屏听
signal notice(text: String)

## 这一局从仓库带进来的道具总价值（094；超带换倒计时看它）。开局由 `module_inputs[&"countdown"]["carry_value"]` 给
var carry_value: int = 0
## RELIC-01【没有针的钟】：归零以后那一步 —— [code]{"at": 归零时站在哪, "total": 那时的行动钟, "went": 走过了没有}[/code]；空 = 还没归零、没有这口钟
var last_step: Dictionary = {}

## HOUR-BOSS-03【多出来的一小时】：用掉一件多几点；这一趟用过没有；这张图多给了几点
const SPARE_HOUR := &"spare_hour"
const SPARE_CLOCK := 6
var hour_used := false
var hour_clock := 0
## 会关的那个撤离点关了没。真相只有这一个布尔值，跟着存档走；要改它只能走 [method set_extract_shut]，别处只读
var _shut := false
## 开关读得准没有。旧存档没记开关：等整局读完、头一次有人问的时候，照那时的倒计时补一次（装模块时夹层、难度还没读回来，算不准）
var _shut_known := true
## 哪些来源改得了这个开关、能改成什么（作者 12-30，清单 139）。不在表里的都改不了：事件多给的时间、夹层拨钟、返还的几步、
## 搬大件、【多出来的一小时】只加时间，关了的撤离点不会因此再开。
## 以后有专门重开（或提早关上）撤离点的事件，在这里加一行再调 [method set_extract_shut]；
## 要让门重开，还得同时去掉或改掉那个点的 `closes_at`，不然下一步又会照倒计时关上
const SHUT_BY_CLOCK := &"countdown"
const SHUT_TRIGGERS := {
	SHUT_BY_CLOCK: [true],     # 倒计时走到关门的那个数：只能关
}
## 多给了时间：地图屏的钟要重画
signal given


## 这一局的倒计时模块（没装返回 null）
static func of(run: RunState) -> CountdownModule:
	return run.module(ID) as CountdownModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if carry_value == 0:
		carry_value = int(run.module_input(ID).get("carry_value", 0))
	_setup_appointment()
	# 092：倒计时过半关一个撤离点（按这张图规模、算上超带之后的倒计时）。读档回来图上已经标着，不重标
	pause_changed()
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)
	if not run.arrived.is_connected(_on_arrived):
		run.arrived.connect(_on_arrived)
	if run.travel != null and not run.travel.waited.is_connected(_on_waited):
		run.travel.waited.connect(_on_waited)
	run.hooks.register(&"time_enough", time_enough)     # MAP06-F：花时间的事件选项看它灰掉
	run.hooks.register(&"extract_closed", extract_closed)     # 反馈 11-21：撤离点事件的「撤离」看它灰掉


## 头几个指定的点走到不花倒计时：几个由出征角色说（[method RoleRun.appointments]），每次现问
func _setup_appointment() -> void:
	var travel := _run.travel if _run != null else null
	if travel == null:
		return
	travel.road_provider = road_quote
	travel.road_taken = func(ticket: Dictionary) -> void: RoleRun.of(_run).step_taken(_run, ticket)
	travel.appointment_rank_provider = Callable(self, "appointment_rank")
	travel.appointment_delta_provider = Callable(self, "spent_delta")
	travel.settlement_hook = Callable(self, "evaluate_status")


func road_quote(intent: MoveIntent, fresh: bool, start: int, end: int, preview: Variant = null) -> Dictionary:
	if paused or _run == null or not has_countdown():
		return {}
	var role := RoleRun.of(_run)
	return role.step_quote(_run, self, intent, fresh, start, end, role.step_state(_run) if preview == null else preview)


## 现在有几个名额。没有倒计时或者暂停了 = 0
func appointment_rank() -> int:
	if paused or _run == null or not has_countdown():
		return 0
	return maxi(0, RoleRun.of(_run).appointments(_run))


#region 这一局的数
func pause_changed() -> void:
	if not paused and _run != null and _run.chapter != null and _run.chapter.closing_extract and closing_extract_id() < 0:
		Weather.close_early(_run, PaidExtracts.mark_closing(_run.map, limit()), limit())     # WEATHER-02：上升风早关一层


## 这一局的倒计时总数（行动点）；0 = 没有
func limit() -> int:
	return limit_for(_run.chapter, _run.scale_id(), carry_value, _run.weather, MendedPlaces.clock_extra(_run) + FellMark.clock_extra(_run) + OldMapEvents.clock_extra(_run) + SkyEvents.clock_extra(_run), Night.chosen(_run)) if _run != null else 0


func has_countdown() -> bool:
	return limit() > 0


## 还剩几步；没有倒计时 -1。按行动点算：走一步（边的 action_cost，通常 1）减一，原地耗时也减
func left() -> int:
	if not has_countdown():
		return -1
	return maxi(0, limit() - spent())


## 原地再花 [param actions] 点以后还剩几点，只算不动：返还的、多给的都算进去。没有倒计时 -1
func left_after(actions: int) -> int:
	return maxi(0, limit() - net_spent_at(_run.travel.clock.total + actions)) if has_countdown() else -1


## MAP06-F：再花 [param actions] 点还有剩的吗。没有倒计时、倒计时停着时总是够
func time_enough(actions: int) -> bool:
	if paused or not has_countdown():
		return true
	return left_after(actions) > 0


## 320 A7：倒计时已经扣了几步 = 累计行动点 ×（1 + 这一档多扣的几成），向下取整。
## 按累计算而不是每步进位：基础 1 点走 10 次扣 11，不是 20。行动点只增不减，所以余数不用另存，读档照样对
func spent() -> int:
	var total := _run.travel.clock.total if _run != null and _run.travel != null and _run.travel.clock != null else 0
	return net_spent_at(total)


func spent_at(total: int) -> int:
	var pct := _run.difficulty.countdown_percent if _run != null and _run.difficulty != null else 0
	if _run != null:
		total = _run.module_actions(ID, total)
	@warning_ignore("integer_division")
	return total * (100 + maxi(0, pct)) / 100


## 难度倍率按前后实差：本次实际移动消耗的倒计时点数（不含搜查/事件）。
func spent_delta(from_total: int, to_total: int) -> int:
	return maxi(0, spent_at(to_total) - spent_at(from_total))


## 去掉「赴约」「轻装赶路」「归途」已返还的点数后的净消耗。
func net_spent_at(total: int) -> int:
	var refund := 0
	if _run != null and _run.travel != null:
		refund = _run.travel.appointment_refund_countdown + StillLoft.refund(_run)     # HIDDEN-02：夹层里拨回来的
		refund += RoleRun.of(_run).steps_refunded(_run) + clock_given()     # TROPHY-01：搬大件另给的
	return maxi(0, spent_at(total) - refund)


## 半路多给的几点：搬大件（TROPHY-01）、【多出来的一小时】
func clock_given() -> int:
	return TrophyModule.clock(_run) + hour_clock


## 现在用不了【多出来的一小时】的理由（文案 key；空 = 能用）
func spare_hour_why() -> String:
	if paused or not has_countdown():
		return "spare_hour.no_clock"
	return "spare_hour.used" if hour_used else ""


## 用掉 [param inst] 这一件，返回用掉没有
func use_spare_hour(inst: ItemInstance) -> bool:
	if inst == null or inst.def.id != SPARE_HOUR or spare_hour_why() != "" or not _run.destroy_item(inst, _run.board, SPARE_HOUR):
		return false
	hour_used = true
	hour_clock += SPARE_CLOCK
	given.emit()
	return true


## 094：带入预算（0 = 不限）
func budget() -> int:
	return budget_for(_run.chapter, _run.scale_id()) if _run != null else 0


## 094：超带换掉了几步倒计时
func penalty_steps() -> int:
	return penalty_for(_run.chapter, _run.scale_id(), carry_value) if _run != null else 0


## 094：超带了多少价值（不超 0）
func over_value() -> int:
	return over_for(_run.chapter, _run.scale_id(), carry_value) if _run != null else 0


## 倒计时过半时关掉的那个撤离点的 id；没有 -1
func closing_extract_id() -> int:
	if _run == null or _run.map == null:
		return -1
	for id_ in _run.map.node_ids():
		if PaidExtracts.closes_at(_run.map.get_node(id_)) >= 0:
			return id_
	return -1


## 倒计时从 [param left_now] 走到 [param then]，中间会不会关掉一个撤离点；会就给它的 id，不会 -1
func closes_between(left_now: int, then: int) -> int:
	var closing := closing_extract_id()
	if closing < 0 or is_shut():
		return -1
	var at := closing_at(_run.map.get_node(closing))
	return closing if at >= 0 and left_now > at and then <= at else -1


## 这个撤离点关了没：只看开关，不拿剩下的倒计时去算
func extract_closed(node: MapNode) -> bool:
	return not paused and has_countdown() and PaidExtracts.closes_at(node) >= 0 and is_shut()


## 倒计时剩 [param rest] 时它关着没（MARK-01 的预告问这里）：已经关了的一直关着
func closed_at(node: MapNode, rest: int) -> bool:
	if paused:
		return false
	var at := closing_at(node)
	return has_countdown() and at >= 0 and (is_shut() or rest <= at)


## 开关现在是不是关着
func is_shut() -> bool:
	if not _shut_known:
		_shut_known = true
		_shut = _past_closing(left())
	return _shut


## 改撤离点的开关，唯一的入口。[param trigger] 不在 [constant SHUT_TRIGGERS] 里、或者不许改成这样，就不改，返回 false
func set_extract_shut(shut: bool, trigger: StringName) -> bool:
	if not (SHUT_TRIGGERS.get(trigger, []) as Array).has(shut):
		return false
	if shut and not is_shut():
		notice.emit(UiText.t("hud.notice_extract_closed"))     # 186：玩家用语（不写点号）
	_shut = shut
	_shut_known = true
	return true


## 倒计时走到关门的那个数就关上。返还还没兑现的那一步先不看
func _check_closing() -> void:
	if not paused and _run != null and not is_shut() and _past_closing(left()) and not _holding_appointment_refund_pending():
		set_extract_shut(true, SHUT_BY_CLOCK)


## 倒计时剩几点时关它；不会关的 -1。半路多给的钟算在里面：多给的钟不会让关了的点再开。写给玩家看的数也问这里
func closing_at(node: MapNode) -> int:
	var at := PaidExtracts.closes_at(node)
	return at + clock_given() if at >= 0 else -1


func _past_closing(rest: int) -> bool:
	var closing := closing_extract_id()
	return closing >= 0 and has_countdown() and rest <= closing_at(_run.map.get_node(closing))
#endregion


#region 开局之前就能算的（开局屏按章节 / 规模 / 要带的东西算给玩家看）
## 这一章这个规模的规模档（没有 null）
static func scale_profile_of(p_chapter: ChapterDef, sid: StringName) -> Resource:
	if p_chapter == null or p_chapter.map_source == null:
		return null
	var cfg: Resource = p_chapter.map_source.generator_config
	if cfg == null or not cfg.has_method("scale_by_id"):
		return null
	return cfg.call("scale_by_id", sid) if sid != &"" else (cfg.call("scale") if cfg.has_method("scale") else null)


## 不算超带的倒计时（规模档写了用它的，没写用章节的）
static func base_limit_for(p_chapter: ChapterDef, sid: StringName) -> int:
	if p_chapter == null:
		return 0
	var p := scale_profile_of(p_chapter, sid)
	if p != null and "step_limit" in p and int(p.get("step_limit")) > 0:
		return int(p.get("step_limit"))
	return p_chapter.step_limit


## 094（作者定）：带入预算（规模档 > 章节；0 = 不限）
static func budget_for(p_chapter: ChapterDef, sid: StringName) -> int:
	if p_chapter == null:
		return 0
	var p := scale_profile_of(p_chapter, sid)
	if p != null and "carry_budget" in p and int(p.get("carry_budget")) > 0:
		return int(p.get("carry_budget"))
	return p_chapter.carry_budget


## 094：超带多少价值（不超 0）
static func over_for(p_chapter: ChapterDef, sid: StringName, value: int) -> int:
	var b := budget_for(p_chapter, sid)
	return maxi(0, value - b) if b > 0 else 0


## 094：超带换掉几步倒计时：每超 carry_over_cost 价值 −1
static func penalty_for(p_chapter: ChapterDef, sid: StringName, value: int) -> int:
	if p_chapter == null or p_chapter.carry_over_cost <= 0:
		return 0
	@warning_ignore("integer_division")
	return over_for(p_chapter, sid, value) / p_chapter.carry_over_cost


## 094：算上超带的倒计时；有倒计时的至少留 1。TRACE-01：[param extra] = 报时钟修好以后多的几点
static func limit_for(p_chapter: ChapterDef, sid: StringName, value: int, sky: StringName = &"", extra: int = 0, night: bool = false) -> int:
	var base := Night.clock(Weather.stretch(base_limit_for(p_chapter, sid), sky), night)     # WEATHER-02：钟走慢了；NIGHT-01：夜里少一点
	if base <= 0:
		return 0
	return maxi(1, base + extra - penalty_for(p_chapter, sid, value))
#endregion


func to_dict() -> Dictionary:
	var out := {"carry_value": carry_value}
	if not last_step.is_empty():
		out["last_step"] = last_step.duplicate()
	if hour_used:     # HOUR-BOSS-03：没用过就不多字段
		out["hour_used"] = true
		out["hour_clock"] = hour_clock
	if _shut_known:     # 清单 139
		out["extract_shut"] = _shut
	if not last_step.is_empty():
		out["last_step"] = last_step.duplicate()
	return out


func restore(d: Dictionary) -> void:
	carry_value = int(d.get("carry_value", 0))
	last_step = (d["last_step"] as Dictionary).duplicate() if d.get("last_step") is Dictionary else {}
	hour_used = bool(d.get("hour_used", false))
	hour_clock = int(d.get("hour_clock", 0))
	_shut_known = d.get("extract_shut") is bool
	_shut = _shut_known and bool(d["extract_shut"])


## 走完一步看一眼：归零就是行动失败
func _on_stepped(_node_id: int, _reason: StringName) -> void:
	if paused:
		return
	if _run == null or _run.phase != RunState.Phase.ON_MAP or not has_countdown():
		return
	# 134：挂起的进点已经发过 stepped。只有有效返时挂起才允许等正式抵达后再判，
	# 取消或无返时挂起必须照实判到期。
	if _holding_appointment_refund_pending():
		return
	evaluate_status()


## 踩上一个点、点上的事发生之前：先看门关了没，撤离点的对话才不会照旧的开着弹
func _on_arrived(_node_id: int, _first: bool) -> void:
	_check_closing()


func _on_waited(_actions: int) -> void:
	_check_closing()


## 正式抵达/取消后重判：过半关门与归零都用「净倒计时」。
func evaluate_status() -> void:
	if paused:
		return
	if _run == null or _run.phase != RunState.Phase.ON_MAP or not has_countdown():
		return
	var rest := left()
	_check_closing()
	if rest <= 0 and not SideAreaModule.returns_home(_run) and not _spare_step():     # AREA-01：小型区域走完是回营地
		_run.fail(&"time_out")


## RELIC-01【没有针的钟】：归零以后还能再走一步。走到撤离点上还来得及撤，走到别处、原地又花了时间就到头
func _spare_step() -> bool:
	if not Relics.has(_run.meta, Relics.CLOCK) or _run.travel == null or _run.travel.clock == null:
		return false
	var here := _run.travel.current_id
	var total := _run.travel.clock.total
	if last_step.is_empty():
		last_step = {"at": here, "total": total, "went": false}
		notice.emit(UiText.t("relic.last_step"))
		return true
	if int(last_step["total"]) == total and int(last_step["at"]) == here:
		return true     # 同一刻又看了一眼
	if bool(last_step["went"]) or int(last_step["at"]) == here:
		return false
	last_step = {"at": here, "total": total, "went": true}
	var node := _run.current_node()
	return OneWayExits._usable_extract(_run, node) and not _run.hooks.extract_out_of_reach(node)


func _holding_appointment_refund_pending() -> bool:
	if _run == null or _run.travel == null or not _run.travel.is_holding():
		return false
	var appt = _run.travel.held.get("appointment", {})
	return (appt.has("road") or bool(appt.get("eligible", false))) and int(appt.get("refund", 0)) > 0
