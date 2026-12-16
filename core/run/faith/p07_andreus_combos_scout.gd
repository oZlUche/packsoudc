## P07-L2-17 A2 · 侦察的地图对照：暗记来向（01P4）、探头（01S3）和一敌一份记录。
##
## 只用样本地图（节点和连线），不读正式地图、不改倒计时；步数和探头点数记在这份记录里，由调用方去扣。
## - 暗记：拿牌后首次步行到达的、与目标相邻的不同非战普通点，最多两处，各一层。逃跑留在原点后仍可再拿（不超过两处）
## - 探头：在目标相邻处、对它行动之前，一次选付 1/2/3 点；取消不扣，不能补买，行动后（含逃跑、偷取）不能再探
## - 洞察 = 暗记 + 探头，最多 5；正式战斗结束清除整份记录
## - 可达性：从起点不经过目标能走到的合格相邻点数（最多 2）就是接敌前能拿的暗记数
## 纯状态转换：每个动作收一份状态、给一份新状态。
class_name P07AndreusCombosScout
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const V := 1

# 节点类别
const N_START := "start"
const N_NORMAL := "normal"
const N_BATTLE := "battle"
const N_SEARCH := "search"

const X_OK := ""
const X_BAD := "bad"
const X_NOT_NEXT := "not_next"
const X_NO_CARD := "no_card"
const X_NOT_BESIDE := "not_beside"
const X_PROBED := "probed"
const X_ACTED := "acted"
const X_CLEARED := "cleared"
const X_RANGE := "range"
const X_NOT_THERE := "not_there"
const REASONS: Array[String] = [X_BAD, X_NOT_NEXT, X_NO_CARD, X_NOT_BESIDE, X_PROBED, X_ACTED, X_CLEARED, X_RANGE,
	X_NOT_THERE]

## 目标处的动作：逃跑留在原点（记录保留），正式战斗（记录清除）
const AT_ESCAPE := "escape"
const AT_FIGHT := "fight"

## 样本地图。two_ways：双入口可绕行（A 直达，A→C→B 绕到第二个来向）；second_past：B 只能穿过目标；
## dead_end：单入口死路；no_way：目标孤立无入口；bad_entry：唯一入口是搜索点（不合格），能探不能记
const MAPS := {
	"two_ways": {"start": "S", "enemy": "E", "nodes": {"S": N_START, "A": N_NORMAL, "C": N_NORMAL, "B": N_NORMAL, "E": N_BATTLE},
		"links": [["S", "A"], ["A", "E"], ["A", "C"], ["C", "B"], ["B", "E"]], "direct": ["A", "E"]},
	"second_past": {"start": "S", "enemy": "E", "nodes": {"S": N_START, "A": N_NORMAL, "E": N_BATTLE, "B": N_NORMAL},
		"links": [["S", "A"], ["A", "E"], ["E", "B"]], "direct": ["A", "E"]},
	"dead_end": {"start": "S", "enemy": "E", "nodes": {"S": N_START, "A": N_NORMAL, "E": N_BATTLE},
		"links": [["S", "A"], ["A", "E"]], "direct": ["A", "E"]},
	"no_way": {"start": "S", "enemy": "E", "nodes": {"S": N_START, "A": N_NORMAL, "E": N_BATTLE},
		"links": [["S", "A"]], "direct": []},
	"bad_entry": {"start": "S", "enemy": "E", "nodes": {"S": N_START, "X": N_SEARCH, "E": N_BATTLE},
		"links": [["S", "X"], ["X", "E"]], "direct": ["X", "E"]},
}
const MAP_ORDER: Array[String] = ["two_ways", "second_past", "dead_end", "no_way", "bad_entry"]


#region map
static func map_of(id: String) -> Dictionary:
	return MAPS.get(id, {})


static func linked(m: Dictionary, a: String, b: String) -> bool:
	for l in m["links"]:
		if (String(l[0]) == a and String(l[1]) == b) or (String(l[0]) == b and String(l[1]) == a):
			return true
	return false


static func next_to(m: Dictionary, a: String) -> Array:
	var out: Array = []
	for l in m["links"]:
		if String(l[0]) == a:
			out.append(String(l[1]))
		elif String(l[1]) == a:
			out.append(String(l[0]))
	out.sort()
	return out


## 这个点能不能给暗记：与目标相邻的非战普通点
static func qualifies(m: Dictionary, node: String) -> bool:
	return String((m["nodes"] as Dictionary).get(node, "")) == N_NORMAL and linked(m, node, String(m["enemy"]))


## 首次接敌前能拿几枚暗记、能不能探头：从起点不经过目标能走到的相邻点
static func reach(m: Dictionary) -> Dictionary:
	var enemy := String(m["enemy"])
	var seen := {String(m["start"]): true}
	var todo: Array = [String(m["start"])]
	while not todo.is_empty():
		var at := String(todo.pop_front())
		for n in next_to(m, at):
			if n == enemy or seen.has(n):
				continue
			seen[n] = true
			todo.append(n)
	var marks := 0
	var beside := 0
	for n in next_to(m, enemy):
		if seen.has(n):
			beside += 1
			if qualifies(m, n):
				marks += 1
	return {"marks": mini(marks, C.MARK_MAX), "probe": beside > 0, "beside": beside}
#endregion


#region record
## 一敌一份记录。[param cards]：`mark` 持暗记、`probe` 持探头（拿牌晚了用 [method take_mark]）
static func fresh(map_id: String, cards: Dictionary) -> Dictionary:
	var m := map_of(map_id)
	var start := String(m.get("start", ""))
	return {"v": V, "map": map_id, "at": start, "enemy": String(m.get("enemy", "")), "mark": bool(cards.get("mark", false)),
		"probe_card": bool(cards.get("probe", false)), "marks": [], "visited": [start], "probe": 0, "steps": 0, "paid": 0,
		"contact": false, "acted": false, "escaped": false, "cleared": false, "log": []}


static func insight(s: Dictionary) -> int:
	return C.insight((s["marks"] as Array).size(), int(s["probe"]))


## 走一步（相邻点）。到目标处即接敌；首次到达合格相邻点且持暗记、未满两处时得一枚
static func walk(s0: Dictionary, to: String) -> Dictionary:
	var m := map_of(String(s0["map"]))
	if m.is_empty() or not (m["nodes"] as Dictionary).has(to):
		return _no(s0, X_BAD)
	if not linked(m, String(s0["at"]), to):
		return _no(s0, X_NOT_NEXT)
	var s := s0.duplicate(true)
	var first := not to in (s["visited"] as Array)
	var got := false
	if to == String(s["enemy"]):
		s["contact"] = true
	elif first and bool(s["mark"]) and not bool(s["cleared"]) and qualifies(m, to) and (s["marks"] as Array).size() < C.MARK_MAX:
		(s["marks"] as Array).append(to)
		got = true
	if first:
		(s["visited"] as Array).append(to)
	s["at"] = to
	s["steps"] = int(s["steps"]) + 1
	(s["log"] as Array).append(["walk", to, got])
	return _yes(s, {"to": to, "step": 1, "mark": got, "marks": (s["marks"] as Array).size(), "contact": to == String(s["enemy"])})


## 走到半路才拿到暗记：之前到过的点不再算首次到达
static func take_mark(s0: Dictionary) -> Dictionary:
	var s := s0.duplicate(true)
	s["mark"] = true
	(s["log"] as Array).append(["take_mark", String(s["at"])])
	return _yes(s, {})


## 探头为什么不行（"" = 行）
static func probe_why(s: Dictionary, n: int) -> String:
	if not bool(s["probe_card"]):
		return X_NO_CARD
	if bool(s["cleared"]):
		return X_CLEARED
	if bool(s["acted"]):
		return X_ACTED
	if int(s["probe"]) > 0:
		return X_PROBED
	var m := map_of(String(s["map"]))
	if String(s["at"]) == String(s["enemy"]) or not linked(m, String(s["at"]), String(s["enemy"])):
		return X_NOT_BESIDE
	if n < 1 or n > C.PROBE_MAX:
		return X_RANGE
	return X_OK


## 探头：付 [param n] 点倒计时，给等量洞察（与暗记合计最多 5）
static func probe(s0: Dictionary, n: int) -> Dictionary:
	var why := probe_why(s0, n)
	if why != X_OK:
		return _no(s0, why)
	var s := s0.duplicate(true)
	s["probe"] = n
	s["paid"] = int(s["paid"]) + n
	(s["log"] as Array).append(["probe", n])
	return _yes(s, {"pay": n, "insight": insight(s)})


## 在目标处行动：逃跑留在原点（记录保留，之后不能补探），或正式战斗（整份记录清除）
static func at_enemy(s0: Dictionary, what: String) -> Dictionary:
	if String(s0["at"]) != String(s0["enemy"]):
		return _no(s0, X_NOT_THERE)
	var s := s0.duplicate(true)
	s["acted"] = true
	if what == AT_FIGHT:
		s["cleared"] = true
		s["marks"] = []
		s["probe"] = 0
	elif what == AT_ESCAPE:
		s["escaped"] = true
	else:
		return _no(s0, X_BAD)
	(s["log"] as Array).append(["at", what])
	return _yes(s, {"insight": insight(s)})


## 按路线走：[param route] 里字符串是走到的点，整数是在那里探头的点数
static func run(map_id: String, cards: Dictionary, route: Array) -> Dictionary:
	var s := fresh(map_id, cards)
	for step in route:
		var r := probe(s, int(step)) if step is int else walk(s, String(step))
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "state": s, "at": step}
		s = r["state"]
	return {"ok": true, "why": X_OK, "state": s}
#endregion


#region 对照
## 设计表的七行（外加先探后改道）：同一张双入口图，200 生命、敌方首动 1.2 秒、己方 2.4 秒、普通偷袭
const ROWS := [
	["plain", {}, ["A", "E"]],
	["mark_a", {"mark": true}, ["A", "E"]],
	["mark_a_probe3", {"mark": true, "probe": true}, ["A", 3, "E"]],
	["two_marks", {"mark": true}, ["A", "C", "B", "E"]],
	["probe3", {"probe": true}, ["A", 3, "E"]],
	["two_marks_probe2", {"mark": true, "probe": true}, ["A", "C", "B", 2, "E"]],
	["two_marks_probe3", {"mark": true, "probe": true}, ["A", "C", "B", 3, "E"]],
	["probe3_then_detour", {"mark": true, "probe": true}, ["A", 3, "C", "B", "E"]],
]


## 一行：比直达多耗（步数 + 探头点数 − 直达步数）、洞察、偷袭后余血、双方首动（十分之一秒）、是否同秒
static func compare(map_id: String, cards: Dictionary, route: Array, foe_hp: int, foe0: int, me0: int, rush: bool = false) -> Dictionary:
	var r := run(map_id, cards, route)
	var s: Dictionary = r["state"]
	var direct := (map_of(map_id)["direct"] as Array).size()
	var marks := (s["marks"] as Array).size()
	var raid := C.raid(foe_hp, marks, rush)
	var fs := C.first_strikes(foe0, me0, marks, int(s["probe"]), rush)
	return {"ok": bool(r["ok"]), "why": String(r["why"]), "extra": int(s["steps"]) + int(s["paid"]) - direct, "marks": marks,
		"probe": int(s["probe"]), "insight": int(fs["insight"]), "pct": int(raid["pct"]), "left": int(raid["left"]),
		"foe": int(fs["foe"]), "me": int(fs["me"]), "same": int(fs["foe"]) == int(fs["me"])}


static func table(foe_hp: int = 200, foe0: int = 12, me0: int = 24) -> Array:
	var out: Array = []
	for row in ROWS:
		var c := compare("two_ways", row[1], row[2], foe_hp, foe0, me0)
		c["id"] = String(row[0])
		out.append(c)
	return out


## A—E—B：从 A 拿一枚，接敌后在 E 逃跑留点，走到 B 再拿一枚，回 E 照付两步，探头不刷新
static func back_and_forth() -> Array:
	var out: Array = []
	var s := fresh("second_past", {"mark": true, "probe": true})
	for step in ["A", "E", AT_ESCAPE, "B", 1, "E"]:
		var r: Dictionary
		if step is int:
			r = probe(s, int(step))
		elif String(step) == AT_ESCAPE:
			r = at_enemy(s, AT_ESCAPE)
		else:
			r = walk(s, String(step))
		if bool(r["ok"]):
			s = r["state"]
		out.append({"step": str(step), "ok": bool(r["ok"]), "why": String(r["why"]), "marks": (s["marks"] as Array).size(),
			"steps": int(s["steps"]), "probe": int(s["probe"]), "insight": insight(s)})
	return out
#endregion


#region 文字
const TEXT := {
	"zh": {
		X_BAD: "没有这个点", X_NOT_NEXT: "不相邻", X_NO_CARD: "没有这张牌", X_NOT_BESIDE: "要在它旁边才能探",
		X_PROBED: "已经探过，不能补买", X_ACTED: "已经对它出过手，不能再探", X_CLEARED: "这场已经打完了",
		X_RANGE: "只能付 1～3 点", X_NOT_THERE: "不在它面前",
		"plain": "无暗记直达", "mark_a": "持暗记经 A 直达", "mark_a_probe3": "经 A 再探 3", "two_marks": "两处暗记",
		"probe3": "仅探头 3", "two_marks_probe2": "两处暗记再探 2", "two_marks_probe3": "两处暗记再探 3",
		"probe3_then_detour": "先探 3 再绕到 B",
		"two_ways": "双入口可绕行", "second_past": "第二邻点须先过敌人", "dead_end": "单入口死路", "no_way": "无入口",
		"bad_entry": "唯一入口不合格",
	},
	"en": {
		X_BAD: "No such place", X_NOT_NEXT: "Not next to it", X_NO_CARD: "You don't have this card",
		X_NOT_BESIDE: "Peek from right beside it", X_PROBED: "Already peeked; can't buy more",
		X_ACTED: "You've already acted against it", X_CLEARED: "That fight is over", X_RANGE: "Pay 1 to 3",
		X_NOT_THERE: "You're not facing it",
		"plain": "Straight in, no Marks", "mark_a": "Marks, via A", "mark_a_probe3": "Via A, peek 3",
		"two_marks": "Two Marks", "probe3": "Peek 3 only", "two_marks_probe2": "Two Marks, peek 2",
		"two_marks_probe3": "Two Marks, peek 3", "probe3_then_detour": "Peek 3, then round to B",
		"two_ways": "Two ways in", "second_past": "Second side behind the foe", "dead_end": "Dead end",
		"no_way": "No way in", "bad_entry": "Only way in doesn't count",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))
#endregion


static func _yes(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}
