## MOD-631：科技设施开放与升级提交的资格一致性（核查用，不改宿主）。
##
## 宿主三处判断：基地页签（[method GameFlow.facility_open] 没开 = 说明板、不建科技面板）、
## 科技面板【点亮 / 升级】键（disabled = not TechService.ready：前置、交料、金币、见识）、
## [method GameFlow.upgrade_tech]（只看营地开关 camp_why，再交给 TechService.upgrade —— 不看设施开没开）。
## 本文件：按同一顺序列出拒因、拍局外快照、副本 [method guarded] 在提交那一刻复核全部条件（含设施），不满足就拒、一分不扣。
class_name Mod631TechGate
extends RefCounted

## 开关：关掉只停本项核查
const SWITCH := &"camp.tech_gate_check"
const FACILITY := &"tech"


## 拒因（按先后）：facility / camp / unknown / max / prereq / items / funds / insight；可以升 = []
static func why(flow: GameFlow, id: StringName) -> Array[String]:
	var out: Array[String] = []
	if flow == null or flow.meta == null:
		out.append("no_flow")
		return out
	if not flow.facility_open(FACILITY):
		out.append("facility")
	if flow.camp_why("tech.upgrade") != "":
		out.append("camp")
	var def := flow.tech_of(id)
	if def == null:
		out.append("unknown")
		return out
	var tier := TechService.next_tier(flow.meta, def)
	if tier == null:
		out.append("max")
		return out
	if not TechService.prereqs_met(flow.meta, def):
		out.append("prereq")
	if not TechService.items_complete(flow.meta, def):
		out.append("items")
	if flow.meta.funds < tier.funds:
		out.append("funds")
	if flow.meta.insight < tier.insight:
		out.append("insight")
	return out


## 宿主方法自己会看的那几条（营地开关 + TechService.ready）：拒因里去掉 facility 就是宿主的判断
static func host_would_allow(flow: GameFlow, id: StringName) -> bool:
	var w := why(flow, id)
	w.erase("facility")
	return w.is_empty()


## 局外快照：钱、见识、级数、派生 buff、押着的材料
static func snap(flow: GameFlow, id: StringName) -> Dictionary:
	var m := flow.meta
	var bufs: Array = []
	for b in m.tech_buffs:
		bufs.append(String(b))
	bufs.sort()
	return {"funds": m.funds, "insight": m.insight, "level": TechService.level(m, id), "buffs": bufs,
		"deposits": (m.tech_deposits.get(String(id), {}) as Dictionary).duplicate() if m.tech_deposits.get(String(id), {}) is Dictionary else {},
		"open": flow.facility_open(FACILITY), "grant": m.commissions.grants.has(String(FACILITY))}


## 副本：提交那一刻全部复核，过了才交给宿主方法；返回 {ok, why, before, after}
static func guarded(flow: GameFlow, id: StringName) -> Dictionary:
	var before := snap(flow, id)
	var w := why(flow, id)
	if not w.is_empty():
		return {"ok": false, "why": w, "before": before, "after": snap(flow, id)}
	var ok := flow.upgrade_tech(id)
	return {"ok": ok, "why": [] if ok else ["host_refused"], "before": before, "after": snap(flow, id)}


## 两份快照之间扣了什么、涨了几级
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	return {"funds": int(b["funds"]) - int(a["funds"]), "insight": int(b["insight"]) - int(a["insight"]), "level": int(b["level"]) - int(a["level"]),
		"buffs_added": (b["buffs"] as Array).filter(func(x): return not (a["buffs"] as Array).has(x))}


## 开关看法：写了 false 才关
static func on(switches: Dictionary) -> bool:
	return bool(switches.get(String(SWITCH), true)) if switches != null else true
