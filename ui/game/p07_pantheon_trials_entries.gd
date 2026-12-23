class_name P07PantheonTrialsEntries
extends RefCounted
## P07-T07 万神院「想试什么？」的两项（交给 [P07TrialPickerWindow]）：
## - 大地：T06 的双盾免费试摆（[P07TrialPickerEntries] 的同一项，自由试摆与原「试一试」都在），从选单进时
##   标题写「大地 · 双盾试摆」、返回键写「返回目标选单」；
## - 狩猎：T01 的「一战削弱两项」（[P07TrialHuntWindow]），返回 / Esc 回选单，标题栏关闭结束整组。
## 不开新注册表：T06 自己的 [method P07TrialPickerEntries.all] 仍只给大地。能不能开每次现读（[P07PantheonTrials]）。

## 两项（按 [constant P07PantheonTrials.IDS]）；能不能开由选单列出时、「去试试」时各问一次
static func all(flow: GameFlow, tag := "pantheon_trials") -> Array:
	return [earth(flow, tag), hunt(flow)]


static func earth(flow: GameFlow, tag: String) -> Dictionary:
	var e := P07TrialPickerEntries.earth(flow.items, tag)
	e["available"] = func() -> bool: return P07PantheonTrials.ready(flow, P07PantheonTrials.EARTH)
	e["open"] = func(host: Node, back: Callable, close_all: Callable) -> Window: return open_earth(host, flow, tag, back, close_all)
	return e


static func hunt(flow: GameFlow) -> Dictionary:
	return {
		"id": P07PantheonTrials.HUNT,
		"title": P07PantheonTrials.tx("hunt_title"),
		"terms": [P07PantheonTrials.tx("hunt_t1"), P07PantheonTrials.tx("hunt_t2"), P07PantheonTrials.tx("hunt_t3")],
		"about": P07PantheonTrials.tx("hunt_about"),
		"available": func() -> bool: return P07PantheonTrials.ready(flow, P07PantheonTrials.HUNT),
		"open": func(host: Node, back: Callable, close_all: Callable) -> Window: return open_hunt(host, back, close_all),
	}


## 双盾试摆（免费副本），标上从选单来
static func open_earth(host: Node, flow: GameFlow, tag: String, back: Callable, close_all: Callable) -> Window:
	var w := P07EarthDemoWindow.open(host, flow.items, tag, true, P07EarthDemoWindow.FROM_PICKER)
	if w == null:
		return null
	w.on_end = func(_changed := false) -> void: back.call()
	w.on_close_all = close_all
	return w


## 狩猎试题（免费副本）：返回 / Esc = 回选单，标题栏关闭 = 结束整组；只走 on_exit 一条回调
static func open_hunt(host: Node, back: Callable, close_all: Callable) -> Window:
	var w := P07TrialHuntWindow.open(host)
	if w == null:
		return null
	w.on_exit = func(why: String) -> void: (close_all if why == P07TrialHuntWindow.EXIT_ALL else back).call()
	return w


## 在 [param host]（万神院页）上开选单
static func open_picker(host: Node, flow: GameFlow) -> P07TrialPickerWindow:
	return P07TrialPickerWindow.open(host, all(flow))
