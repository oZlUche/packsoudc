class_name P07PantheonTrialsEntries
extends RefCounted
## P07-T07 万神院「想试什么？」的两项（交给 [P07TrialPickerWindow]）：
## - 大地：T06 的双盾免费试摆（[P07TrialPickerEntries] 的同一项，自由试摆与原「试一试」都在），从选单进时
##   标题写「大地 · 双盾试摆」、返回键写「返回目标选单」；
## - 狩猎：T01 的「一战削弱两项」（[P07TrialHuntWindow]），返回 / Esc 回选单，标题栏关闭结束整组。
## 不开新注册表：T06 自己的 [method P07TrialPickerEntries.all] 仍只给大地。能不能开每次现读（[P07PantheonTrials]）。

## 各项（按 [constant P07PantheonTrials.IDS]）；能不能开由选单列出时、「去试试」时各问一次
## P07-T17：后四项用原题窗口（T02 日神、T03 蛮神、T04 自然、T05 技巧）与原判定，各开一份免费副本
static func all(flow: GameFlow, tag := "pantheon_trials") -> Array:
	return [earth(flow, tag), hunt(flow), trial(flow, P07PantheonTrials.SUN, "sun"), trial(flow, P07PantheonTrials.BRUTE, "brute"),
		trial(flow, P07PantheonTrials.NATURE, "nature"), trial(flow, P07PantheonTrials.SKILL, "skill")]


## 新四项的原题窗口（模块）；脚本不在就只藏那一项
const WINDOWS := {
	P07PantheonTrials.SUN: "res://ui/game/p07_trial_sun_window.gd",
	P07PantheonTrials.BRUTE: "res://ui/game/p07_trial_brute_window.gd",
	P07PantheonTrials.NATURE: "res://ui/game/p07_trial_nature_window.gd",
	P07PantheonTrials.SKILL: "res://ui/game/p07_trial_skill_window.gd",
}


## P07-T17：一项原题（[param key] = 双语的前缀）
static func trial(flow: GameFlow, id: String, key: String) -> Dictionary:
	return {
		"id": id,
		"title": P07PantheonTrials.tx(key + "_title"),
		"terms": [P07PantheonTrials.tx(key + "_t1"), P07PantheonTrials.tx(key + "_t2")],
		"about": P07PantheonTrials.tx(key + "_about"),
		"available": func() -> bool: return P07PantheonTrials.ready(flow, id) and ResourceLoader.exists(String(WINDOWS.get(id, ""))),
		"open": func(host: Node, back: Callable, close_all: Callable) -> Window: return open_trial(host, id, back, close_all),
	}


## 原题窗口（免费副本）：返回 / Esc = 回选单，标题栏关闭 = 结束整组，只回调一次
static func open_trial(host: Node, id: String, back: Callable, close_all: Callable) -> Window:
	var w: Window = null
	match id:
		P07PantheonTrials.SUN:
			w = P07TrialSunWindow.open(host)
		P07PantheonTrials.BRUTE:
			w = P07TrialBruteWindow.open(host)
		P07PantheonTrials.NATURE:
			w = P07TrialNatureWindow.open(host)
		P07PantheonTrials.SKILL:
			w = P07TrialSkillWindow.open(host)
	if w == null:
		return null
	P07PantheonTrialsEsc.attach(w, back, close_all)
	return w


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
