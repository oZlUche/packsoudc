## MOD-256：同刻倒下与胜负依据（只读）。
##
## 原版 [method BattleSim._winner] 的次序：一方存活 → 存活方胜；双方存活 → 只可能是安全上限，平局；
## 双方倒下 → 先比最后一个时刻之前的生命（多者胜），再比全场造成的伤害（[method BattleSim.damage_dealt]），再判玩家（0 号）胜。
## 这里只从战报里取回当刻前生命、存活与伤害，逐级写出实际起作用的是哪一级；
## 不调用模拟器、不重判、不改 [BattleResult] 和任何计数。缺前生命时只列已知结论，结果照记录。
class_name Mod256Basis
extends RefCounted

const K := preload("res://core/run/mod_256/mod256_keys.gd")
const HP := "hp"


## [param res]：原版结果（或存档回读的）；[param raw]：开关表
static func read(res: BattleResult, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"], "winner": res.winner}
	if not key["on"]:
		return out
	var dead := _dead(res)
	var last := _last_time(res)
	var pre: Array = [null, null]
	var src: Array = ["none", "none"]
	for s in 2:
		var got := _pre_hp(res, s, last)
		pre[s] = got[0]
		src[s] = got[1]
	var dealt := BattleSim.damage_dealt(res.log)
	out["dead"] = dead
	out["last_time"] = last
	out["pre_hp"] = pre
	out["pre_src"] = src
	out["dealt"] = [dealt[0], dealt[1]]
	var known: Array = []
	var basis := "unknown"
	var derived: Variant = null
	if dead[0] == null or dead[1] == null:
		known.append("alive_unknown")
	elif dead[0] != dead[1]:
		basis = "survivor"
		derived = 1 if dead[0] else 0
		known.append("survivor")
	elif not dead[0]:
		basis = "limit"
		derived = -1
		known.append("both_alive")
	else:
		known.append("both_dead")
		if pre[0] == null or pre[1] == null:
			known.append("pre_hp_unknown")
			if dealt[0] != dealt[1]:
				known.append("dealt_more_%d" % (0 if dealt[0] > dealt[1] else 1))
			else:
				known.append("dealt_equal")
		elif int(pre[0]) != int(pre[1]):
			basis = "pre_hp"
			derived = 0 if int(pre[0]) > int(pre[1]) else 1
		elif dealt[0] != dealt[1]:
			basis = "dealt"
			derived = 0 if dealt[0] > dealt[1] else 1
		else:
			basis = "player_tie"
			derived = 0
	out["basis"] = basis
	out["derived"] = derived
	out["known"] = known
	if derived == null:
		out["agrees"] = null
	else:
		out["agrees"] = int(derived) == res.winner
	return out


## 每方是否倒下：看 DIED；战报里一条都没有时退到最终快照的生命，再没有就是未知（null）
static func _dead(res: BattleResult) -> Array:
	var out: Array = [false, false]
	var any := false
	for e in res.log:
		any = true
		if e.name == BattleEvent.DIED and e.side >= 0 and e.side <= 1:
			out[e.side] = true
	if any:
		return out
	var sides: Variant = res.final.get("sides", null)
	if not (sides is Array) or (sides as Array).size() < 2:
		return [null, null]
	for s in 2:
		var hp: Variant = _snap_hp(sides[s])
		if hp == null:
			out[s] = null
		else:
			out[s] = int(hp) <= 0
	return out


## 最后一个时刻：最后一条 DIED 的时刻；没人倒下用时长
static func _last_time(res: BattleResult) -> int:
	var t := -1
	for e in res.log:
		if e.name == BattleEvent.DIED:
			t = maxi(t, e.time)
	return t if t >= 0 else res.duration


## [前生命（定点）或 null, 来源]：这一刻第一条生命变动的「变动前」；这一刻没变动 → 之前最后一条的当前值；
## 全场没有生命变动 → 开战快照（取整值）；战报删掉了生命变动而这一方挨过打、或连快照都没有 → 未知
static func _pre_hp(res: BattleResult, side: int, at: int) -> Array:
	var before: Variant = null
	for e in res.log:
		if e.name != BattleEvent.RESOURCE_CHANGED or e.side != side or String(e.payload.get("key", "")) != HP:
			continue
		if e.time < at:
			before = int(e.payload.get("current", 0))
		elif e.time == at:
			return [int(e.payload.get("current", 0)) - int(e.payload.get("delta", 0)), "event"]
	if before != null:
		return [before, "event"]
	# 战报里没有任何生命变动、这一方却挨过打：开战快照已不是当刻前的生命，只能算未知
	if not _has_hp_events(res) and _was_hit(res, side):
		return [null, "none"]
	var sides: Variant = res.initial.get("sides", null)
	if sides is Array and (sides as Array).size() > side:
		var hp: Variant = _snap_hp(sides[side])
		if hp != null:
			return [StatMath.from_float(float(hp)), "initial"]
	return [null, "none"]


static func _snap_hp(side_snap: Variant) -> Variant:
	if not (side_snap is Dictionary):
		return null
	var r: Variant = (side_snap as Dictionary).get("resources", {})
	if not (r is Dictionary) or not (r as Dictionary).has(HP):
		return null
	var v: Variant = (r as Dictionary)[HP]
	return v[0] if v is Array and (v as Array).size() > 0 else null


static func _has_hp_events(res: BattleResult) -> bool:
	for e in res.log:
		if e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == HP:
			return true
	return false


static func _was_hit(res: BattleResult, side: int) -> bool:
	for e in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == side and e.get_int(&"amount") > 0:
			return true
	return false
