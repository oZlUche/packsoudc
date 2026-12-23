class_name FieldRest
extends RefCounted

## Q44：野外原地休整。消耗 2 行动点换 1 点探索体力；每章一次，用时间应急。
## 只改行动钟、体力、次数和既有等待结算，不动地点、探索步、距离、免费步与行走冷却。
const COST := 2
const RESTORE := 1
const REASON := &"field_rest"


static func is_tutorial(run: RunState) -> bool:
	return run != null and run.chapter != null and run.chapter.hidden_by_unlock != &""


static func _busy(run: RunState) -> bool:
	if run.travel == null or run.events == null:
		return true
	if run.travel.is_holding() or run.events.over:
		return true
	if not run.events.pending.is_empty() or not run.events.held_option.is_empty():
		return true
	if not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return true
	if run.pending_loot != null or run.events.current_search != null or run.events.current_shop != null:
		return true
	return false


## 当前能否显示 / 执行，以及本次倒计时变化和将关闭的出口。
## visible = 这一状态下仍应显示入口（时间耗尽显示为不可用）；enabled = 现在能执行。
static func preview(run: RunState) -> Dictionary:
	var out: Dictionary = {"visible": false, "enabled": false, "reason": &"", "left": -1, "left_after": -1, "closing_extract": -1}
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		out["reason"] = &"not_on_map"
		return out
	if is_tutorial(run):
		out["reason"] = &"tutorial"
		return out
	if run.field_rest_used:
		out["reason"] = &"used"
		return out
	if run.vitality == null or run.vitality.maximum <= 0 or run.vitality.is_full():
		out["reason"] = &"full"
		return out
	if _busy(run):
		out["reason"] = &"busy"
		return out
	var node := run.current_node()
	if node == null or not node.is_visited():
		out["reason"] = &"not_settled"
		return out
	var kind := NodeEvents.effective_type(node)
	if kind == &"core" or kind == &"extract" or kind == &"rest":
		out["reason"] = &"special_node"
		return out
	var cd := CountdownModule.of(run)
	if cd == null:
		out["reason"] = &"no_countdown"
		return out
	if cd.paused:
		out["reason"] = &"countdown_paused"
		return out
	if not cd.has_countdown():
		out["reason"] = &"no_countdown"
		return out
	var total := run.travel.clock.total if run.travel != null and run.travel.clock != null else 0
	var limit := cd.limit()
	var left := cd.left()
	var left_after := maxi(0, limit - cd.spent_at(total + COST))
	out["visible"] = true
	out["left"] = left
	out["left_after"] = left_after
	if left_after <= 0:
		out["reason"] = &"time_exhausted"
		return out
	var closing := cd.closing_extract_id()
	if closing >= 0 and run.map != null and run.map.has_node(closing):
		var at := PaidExtracts.closes_at(run.map.get_node(closing))
		if at >= 0 and left > at and left_after <= at:
			out["closing_extract"] = closing
	out["enabled"] = true
	out["reason"] = &""
	return out


## 提交一次休整。先重查预览；标记次数后沿用 MapTravel.wait 与既有等待顺序，
## 再按 Vitality.restore 的实收值反馈。等待中已经失败则不再回体力，不复活。
static func rest(run: RunState) -> Dictionary:
	var p := preview(run)
	if not bool(p.get("enabled", false)):
		return {"ok": false, "reason": p.get("reason", &"unavailable")}
	run.field_rest_used = true
	var losses := {}
	var capture := func(_current: int, _maximum: int, delta: int, why: StringName) -> void:
		if delta < 0 and why != REASON:
			losses[String(why)] = int(losses.get(String(why), 0)) - delta
	run.vitality.changed.connect(capture)
	run.wait_in_place(COST, REASON)
	var restored := 0
	if not run.is_over() and run.vitality != null and not run.vitality.is_depleted():
		restored = run.vitality.restore(RESTORE, REASON)
	if run.vitality != null and run.vitality.changed.is_connected(capture):
		run.vitality.changed.disconnect(capture)
	var cd := CountdownModule.of(run)
	var after_left := cd.left() if cd != null and cd.has_countdown() else -1
	return {"ok": true, "reason": &"", "restored": restored, "losses": losses,
		"left": int(p.get("left", -1)), "left_after": after_left,
		"closing_extract": int(p.get("closing_extract", -1)), "failed": run.is_over()}
