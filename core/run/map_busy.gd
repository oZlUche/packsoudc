## 地图上现在有没有事等着、是不是教学图：货车、信号烟、火堆、拔根都来这里问
class_name MapBusy
extends RefCounted


static func is_tutorial(run: RunState) -> bool:
	return run != null and run.chapter != null and run.chapter.hidden_by_unlock != &""


## 地图上有没有事等着：挂起的进点、事件、战斗、天平、搜刮、店
static func busy(run: RunState) -> bool:
	if run.travel == null or run.events == null:
		return true
	if run.travel.is_holding() or run.events.over or SignalSmoke.burning(run):
		return true
	if not run.events.pending.is_empty() or not run.events.held_option.is_empty():
		return true
	if not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return true
	if run.pending_loot != null or run.events.current_search != null or run.events.current_shop != null:
		return true
	return false
