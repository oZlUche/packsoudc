## MOD-247 致死伤害、坚持期与治疗救回：只读一场的战斗日志（回放同一份视图事件，BattleEvent 或回放读回的字典都收），
## 按原时序区分生命归零、进入坚持期（mark_dead 发的 EFFECT_RESOLVED undying）和真正倒下（settle_death / settle_undying 发的 DIED）。
## 原时序（BattleSim._resolve_instant）：同一刻先补回复（settle_regen），再判坚持期到期（settle_undying），再出手 ——
## 所以到期那一刻的自然回复算得上，那一刻规则打出的治疗来不及。不改胜负、倒下时点或回复量。
class_name Mod247Death
extends RefCounted

const O_NO_ZERO := "no_zero"                    # 没归零过
const O_DIED := "died_plain"                    # 归零当场倒下（没有坚持或已用过）
const O_RESCUED := "rescued"                    # 进坚持期、到期时血 > 0：活着
const O_DIED_UNDYING := "died_after_undying"    # 进坚持期、到期血还是 0：到期那刻倒下
const O_RESCUED_THEN_DIED := "rescued_then_died"   # 救回后再归零：坚持只用一次，当场倒下
const O_PENDING := "pending"                    # 战斗在期限前结束


static func _ev(e: Variant) -> Dictionary:
	if e is BattleEvent:
		var b := e as BattleEvent
		return {"name": String(b.name), "time": b.time, "side": b.side, "payload": b.payload}
	var d := e as Dictionary
	return {"name": String(d.get("name", "")), "time": int(d.get("time", 0)), "side": int(d.get("side", -1)), "payload": d.get("payload", {})}


## 读一场日志。返回 {sides: [两方的明细], winner, end}
static func read(events: Array) -> Dictionary:
	var sides: Array = []
	for s in 2:
		sides.append({"side": s, "zeros": [], "undying": null, "heals_in_window": [], "rezero_in_window": [], "hits_in_window": 0,
			"died": [], "verdict": null, "outcome": O_NO_ZERO, "hp_end": -1, "_hp": -1, "_order": 0})
	var winner := -2
	var end := 0
	var order := 0
	for raw in events:
		var e := _ev(raw)
		order += 1
		var name := String(e["name"])
		var t := int(e["time"])
		var p: Dictionary = e["payload"]
		end = maxi(end, t)
		if name == String(BattleEvent.BATTLE_END):
			winner = int(p.get("winner", -2))
			continue
		var s := int(e["side"])
		if s < 0 or s > 1:
			continue
		var d: Dictionary = sides[s]
		var u: Variant = d["undying"]
		var in_window := u != null and t >= int(u["at"]) and t <= int(u["until"]) and (d["died"] as Array).is_empty()
		if name == String(BattleEvent.RESOURCE_CHANGED) and String(p.get("key", "")) == String(BattleStats.RES_HP):
			var cur := int(p.get("current", 0))
			var delta := int(p.get("delta", 0))
			if cur <= 0 and int(d["_hp"]) != 0 and delta < 0:
				(d["zeros"] as Array).append(t)
				if in_window and t > int(u["at"]):
					(d["rezero_in_window"] as Array).append(t)
			if in_window and delta > 0:
				(d["heals_in_window"] as Array).append({"at": t, "delta": delta, "reason": String(p.get("reason", "")), "after": cur, "order": order})
			d["_hp"] = cur
			d["hp_end"] = cur
		elif name == String(BattleEvent.DAMAGE) and in_window and int(p.get("amount", 0)) > 0:
			d["hits_in_window"] = int(d["hits_in_window"]) + 1
		elif name == String(BattleEvent.EFFECT_RESOLVED) and String(p.get("effect", "")) == "undying":
			if u == null:
				d["undying"] = {"at": t, "until": int(p.get("until", -1)), "count": 1}
			else:
				(u as Dictionary)["count"] = int(u["count"]) + 1
		elif name == String(BattleEvent.DIED):
			(d["died"] as Array).append({"at": t, "order": order})
	for d in sides:
		_finish(d, end)
	return {"sides": sides, "winner": winner, "end": end}


static func _finish(d: Dictionary, end: int) -> void:
	var u: Variant = d["undying"]
	var died: Array = d["died"]
	for h in d["heals_in_window"]:
		# 到期那一刻的回复：在 DIED 之前（或没有 DIED）= 判定前算上了；在 DIED 之后 = 来不及
		var hh := h as Dictionary
		hh["at_deadline"] = u != null and int(hh["at"]) == int(u["until"])
		hh["counted"] = died.is_empty() or int(hh["order"]) < int((died[0] as Dictionary)["order"])
	if (d["zeros"] as Array).is_empty() and u == null and died.is_empty():
		d["outcome"] = O_NO_ZERO
	elif u == null:
		d["outcome"] = O_DIED if not died.is_empty() else O_NO_ZERO
	elif not died.is_empty() and int(died[0]["at"]) == int(u["until"]):
		d["outcome"] = O_DIED_UNDYING
		d["verdict"] = {"at": int(u["until"]), "kind": "died"}
	elif not died.is_empty() and int(died[0]["at"]) > int(u["until"]):
		d["outcome"] = O_RESCUED_THEN_DIED
		d["verdict"] = {"at": int(u["until"]), "kind": "rescued"}
	elif died.is_empty() and end >= int(u["until"]):
		d["outcome"] = O_RESCUED
		d["verdict"] = {"at": int(u["until"]), "kind": "rescued"}
	elif died.is_empty():
		d["outcome"] = O_PENDING
	else:
		d["outcome"] = "died_in_window"     # 原规则里不该有：坚持期里再归零不倒
	d.erase("_hp")
	d.erase("_order")


## 对账：坚持只用一次、只在归零那刻进、期限 = 进入 + 秒数、DIED 至多一次且与结局一致、没归零不补造期限
static func check(res: Dictionary, undying_secs: Array = [0, 0]) -> Array:
	var bad: Array = []
	var dead := [false, false]
	for d in res["sides"]:
		var s := int(d["side"])
		var u: Variant = d["undying"]
		if u != null:
			if int(u["count"]) > 1:
				bad.append("%d:undying x%d" % [s, int(u["count"])])
			if not (d["zeros"] as Array).has(int(u["at"])):
				bad.append("%d:undying without zero" % s)
			if s < undying_secs.size() and int(undying_secs[s]) > 0 and int(u["until"]) != int(u["at"]) + int(undying_secs[s]):
				bad.append("%d:until %d != %d + %d" % [s, int(u["until"]), int(u["at"]), int(undying_secs[s])])
			if s < undying_secs.size() and int(undying_secs[s]) <= 0:
				bad.append("%d:undying without seconds" % s)
		if (d["died"] as Array).size() > 1:
			bad.append("%d:died x%d" % [s, (d["died"] as Array).size()])
		if String(d["outcome"]) == "died_in_window":
			bad.append("%d:died inside window" % s)
		dead[s] = not (d["died"] as Array).is_empty()
	var w := int(res["winner"])
	if w != -2:
		if dead[0] and not dead[1] and w != 1:
			bad.append("winner %d but 0 died" % w)
		if dead[1] and not dead[0] and w != 0:
			bad.append("winner %d but 1 died" % w)
	return bad
