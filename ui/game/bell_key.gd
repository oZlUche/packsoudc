## BELL-01 校钟：事件屏和营地共用的那几句 —— 这一屏摆不摆校钟、按下以后花时间的选项怎么写、哪几项欠不了
class_name BellKey
extends RefCounted


## 花时间的选项里能选的那几项
static func _timed(flow: GameFlow) -> Array:
	var e := flow.run.events if flow.run != null else null
	var def := e.pending_event() if e != null else null
	if def == null:
		return []
	return range(def.options.size()).filter(func(i: int) -> bool: return e.option_time(i) > 0 and bool(e.option_state(i)["ok"]))


static func offered(flow: GameFlow, node: MapNode) -> bool:
	var bell := BellModule.of(flow.run)
	return bell != null and bell.offered(node) and not _timed(flow).is_empty()


## 整枚按钮为什么是灰的（空 = 能按）：一项都欠不起
static func why(flow: GameFlow) -> String:
	var said := ""
	for i: int in _timed(flow):
		said = flow.run.events.owe_refusal(i)
		if said == "":
			return ""
	return said


static func applies(flow: GameFlow, i: int, on: bool) -> bool:
	var bell := BellModule.of(flow.run) if on else null
	return bell != null and bell.offered(flow.run.events.pending_node()) and flow.run.events.option_time(i) > 0


## 选项的字：欠着的时候写明之后怎么还
static func label(flow: GameFlow, i: int, plain: String, on: bool) -> String:
	if not applies(flow, i, on):
		return plain
	return UiText.t("bell.option") % [plain, BellModule.plan_text(BellModule.split(flow.run.events.option_time(i)))]


## 选项的状态（[method NodeEvents.option_state] 的形状）：本来能选、但欠不起的灰掉
static func state(flow: GameFlow, i: int, was: Dictionary, on: bool) -> Dictionary:
	if not applies(flow, i, on) or not bool(was["ok"]):
		return was
	var no := flow.run.events.owe_refusal(i)
	return was if no == "" else {"ok": false, "why": no}


static func dress(b: Button, flow: GameFlow) -> Button:
	var no := why(flow)
	b.name = "BellKey"
	b.disabled = no != ""
	b.tooltip_text = UiText.t("bell.tip") + ("\n" + no if no != "" else "")
	return b


static func text(on: bool) -> String:
	return UiText.t("bell.key_on" if on else "bell.key")
