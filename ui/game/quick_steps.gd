## CLICKS-01 少点几下：几屏里「拿东西、收起、再选下一步」合成一颗键，和「只有【离开】可选」的两屏改成旁边一句话。
## 走的还是原来那几步（同样的流程方法、同样的先后），只是不用人一下一下点，所以同一个种子结果不变
class_name QuickSteps
extends RefCounted

const Gambler := preload("res://core/run/roles/gambler_table.gd")
## 只有【离开】可选、什么都不发生的两屏：这份档头一次见到照旧弹，以后只说一句
const BRIEF: Array[StringName] = [&"search_done", &"search_destroyed"]
const AGAIN := &"search_again"


## 这一屏不用弹：说一句、替玩家按【离开】。返回替他按了没有
static func pass_brief(flow: GameFlow, payload: Dictionary) -> bool:
	var def := payload.get("def", null) as EventDef
	if def == null or flow.run == null or flow.run.events == null or flow.meta == null or flow.run.events.pending_event() != def or not BRIEF.has(def.id):
		return false
	var flag := StringName("brief_" + String(def.id))
	if flow.meta.flag(flag) == 0:
		flow.meta.set_flag(flag)
		return false
	_say(flow, def)
	return flow.choose_event(0)


static func _say(flow: GameFlow, def: EventDef) -> void:
	NoticeLayer.post(null, TextTemplate.plain(def.text_for(), TextTemplate.context_for(flow.run, flow.run.events.pending_node())))


## 搜索屏关掉以后能接着选的：`{again: 选项或 null}`；空字典 = 关掉以后的那一屏是别的（教程、自己写的），不给快捷键
static func after_search(session: SearchSession, events: NodeEvents) -> Dictionary:
	var def := events.after_search(session)
	return {"again": null} if def == null else _next(def)     # 宝箱、发掘：关了就是走


## 战利品收完接着选的：搜索时招来的那一场打赢了，后面还是「再搜 / 走」；别的场合收完就是走
static func after_loot(flow: GameFlow) -> Dictionary:
	var def := flow.run.events.pending_event()
	return {"again": null} if def == null or not bool(flow.run.events.pending.get("search_stage", false)) else _next(def)


static func _next(def: EventDef) -> Dictionary:
	if BRIEF.has(def.id):
		return {"again": null}
	if def.id != AGAIN:
		return {}
	return {"again": def.options[_option(def, true)]}


## 搜索屏、战利品收起以后，替玩家接着选再搜一次（[param again]）或离开。押注没押、选项灰着就停在那一屏让玩家自己选
static func go_on(flow: GameFlow, again: bool) -> void:
	if flow.screen != GameFlow.Screen.EVENT:
		return
	var def := flow.run.events.pending_event() if flow.run != null and not flow.run.is_over() else null
	if def == null or (def.id != AGAIN and not BRIEF.has(def.id)):
		return
	var i := _option(def, again)
	if i >= 0 and not (again and Gambler.due(flow.run)) and bool(flow.run.events.option_state(i)["ok"]):
		if BRIEF.has(def.id):
			_say(flow, def)     # 头一次见到的那一页，人已经点了离开
		flow.choose_event(i)


static func _option(def: EventDef, again: bool) -> int:
	for i in def.options.size():
		if def.options[i].outcomes.any(func(o: EventOutcome) -> bool: return o is OpenSearch) == again:
			return i
	return -1
