## MOD-241：战报里每一下伤害是什么来路 —— 原攻击 / 反弹 / 反击 / 无主 / 自伤 / 其他效果，只读原日志。
## 反弹按 ReflectDamage 的实际打法认：类型是 reflect；它在原那一下的受伤前阶段当场结算，所以日志里排在原那一下之前、同一刻，
## 挨打方正是原那一下的出手方。按这个往后找原那一下（父事件）；找不到（旧日志、截断、改了类型）就标未知，不猜。
## 不重算伤害、不改受伤前阶段与类型配置。关掉只去关联，分类照给。
class_name Mod241Reflect
extends RefCounted

const K := preload("res://core/run/mod_241/mod241_keys.gd")


## 一条伤害事件的来路；不是伤害事件给 ""
static func kind_of(e: BattleEvent) -> String:
	if e == null or e.name != BattleEvent.DAMAGE:
		return ""
	if String(e.payload.get("type", "")) == String(DamageTypes.REFLECT):
		return "reflect"
	var src := e.get_int(&"source_side", -1)
	if src < 0:
		return "ownerless"
	if src == e.side:
		return "self"
	if e.get_bool(DamageResolver.COUNTER):
		return "counter"
	if e.get_int(&"route", -1) == DamagePacket.Route.ATTACK or e.get_bool(&"direct"):
		return "attack"
	return "effect"


## 反弹 [param index] 的父事件：{parent, why}；why = "" / bad_index / not_reflect / unknown
static func link(r: BattleResult, index: int) -> Dictionary:
	if index < 0 or index >= r.log.size():
		return {"parent": -1, "why": "bad_index"}
	var e := r.log[index]
	if kind_of(e) != "reflect":
		return {"parent": -1, "why": "not_reflect"}
	var owner := e.get_int(&"source_side", -1)
	if owner < 0 or owner == e.side:
		return {"parent": -1, "why": "unknown"}
	for j in range(index + 1, r.log.size()):
		var p := r.log[j]
		if p.time != e.time:
			break
		if p.name != BattleEvent.DAMAGE or kind_of(p) == "reflect":
			continue
		if p.side == owner and p.get_int(&"source_side", -1) == e.side:
			return {"parent": j, "why": ""}
	return {"parent": -1, "why": "unknown"}


## 逐条：{event, at, victim, source, kind, type, amount, uid}，开着再加 parent / why（反弹）与 children（被反弹的那一下）
static func rows(r: BattleResult, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out: Array = []
	var by_parent := {}
	for i in r.log.size():
		var e := r.log[i]
		var kind := kind_of(e)
		if kind == "":
			continue
		var row := {"event": i, "at": e.time, "victim": e.side, "source": e.get_int(&"source_side", -1), "kind": kind,
			"type": String(e.payload.get("type", "")), "amount": e.get_int(&"amount"), "uid": e.get_int(&"uid")}
		if bool(k["on"]) and kind == "reflect":
			var l := link(r, i)
			row["parent"] = l["parent"]
			row["why"] = l["why"]
			if int(l["parent"]) >= 0:
				if not by_parent.has(l["parent"]):
					by_parent[l["parent"]] = []
				(by_parent[l["parent"]] as Array).append(i)
		out.append(row)
	if bool(k["on"]):
		for row in out:
			if by_parent.has(row["event"]):
				row["children"] = by_parent[row["event"]]
	return {"on": k["on"], "why": k["why"], "rows": out}


## 每方挨了几下、各来路多少（挨打方计）
static func counts(view: Dictionary) -> Array:
	var out: Array = [{}, {}]
	for row in view["rows"]:
		var v := int(row["victim"])
		if v < 0 or v > 1:
			continue
		var d: Dictionary = out[v]
		d[row["kind"]] = int(d.get(row["kind"], 0)) + 1
	return out
