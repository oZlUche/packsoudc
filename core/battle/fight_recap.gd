## LOSS-01 看看这一场（docs/plans/2026-12-24-why-you-lost.md）：从一场的回放日志算出三样 —— 谁出了力、谁在等耐力、挨在哪里，
## 外加两边生命和耐力的曲线。问哪一秒，就算到哪一秒。
##
## 伤害一律交给 [DamageMeter] 记（和伤害统计悬浮窗同一本账），等耐力认 [constant BattleEvent.ITEM_SKIPPED]（和战记同一条），
## 这里不另记一套。旧日志缺的那一样 [method has] 说没有，界面就不摆
class_name FightRecap
extends RefCounted

const POWER := &"power"
const WAIT := &"wait"
const HURT := &"hurt"
const VIEWS: Array[StringName] = [POWER, WAIT, HURT]
## 画曲线的两种
const POOLS: Array[StringName] = [BattleStats.RES_HP, BattleStats.RES_STAMINA]

var result: BattleResult = null
## 整场多少定点秒
var duration := 0
## [方] → uid → [[从, 到]…]：到点了没耐力，直到它下一次出手（或打完）
var _waits: Array[Dictionary] = [{}, {}]
## [方] → uid → 出手过几次（同一刻连着的几下算一次）
var _shots: Array[Dictionary] = [{}, {}]
## uid → 头一次出手的时刻
var _first: Dictionary = {}
## [方] → 资源 → [[时刻, 当前, 上限]…]（不是定点）
var _pools: Array[Dictionary] = [{}, {}]
## [出手方] → 道具打出的每一下：[时刻, uid, 量]
var _hits: Array[Array] = [[], []]
var _waits_known := true
var _meters: Array[DamageMeter] = []
var _fed := 0
var _at := -1


static func of(p_result: BattleResult) -> FightRecap:
	var r := FightRecap.new()
	r.result = p_result
	if p_result != null:
		r._read()
	return r


func _read() -> void:
	duration = result.duration
	var sides: Array = result.initial.get("sides", [])
	for side in mini(2, sides.size()):
		var start: Dictionary = (sides[side] as Dictionary).get("resources", {})
		for key in POOLS:
			var pair: Array = start.get(key, start.get(String(key), []))
			if pair.size() == 2:
				_pools[side][key] = [[0, float(pair[0]), float(pair[1])]]
	var open: Array[Dictionary] = [{}, {}]
	var last: Array[Dictionary] = [{}, {}]
	var skips := 0
	var named := 0
	for e in result.log:
		match e.name:
			BattleEvent.ITEM_FIRED:
				if e.side == 0 or e.side == 1:
					var uid := e.get_int(&"uid")
					if e.side == 0 and not _first.has(uid):
						_first[uid] = e.time
					if int(last[e.side].get(uid, -1)) != e.time:
						last[e.side][uid] = e.time
						_shots[e.side][uid] = int(_shots[e.side].get(uid, 0)) + 1
					_end_wait(open, e.side, uid, e.time)
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0 or e.side == 1:
					skips += 1
					named += 1 if e.payload.has(RuleEngine.SHORT) else 0
					if String(e.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA) and not open[e.side].has(e.get_int(&"uid")):
						open[e.side][e.get_int(&"uid")] = e.time
			BattleEvent.RESOURCE_CHANGED, BattleEvent.RESOURCE_MAX:
				var key := e.get_name(&"key")
				if (e.side == 0 or e.side == 1) and _pools[e.side].has(key):
					(_pools[e.side][key] as Array).append([e.time, StatMath.to_float(e.get_int(&"current")), StatMath.to_float(e.get_int(&"max"))])
			BattleEvent.DAMAGE:
				var amount := maxi(0, e.get_int(&"amount")) + maxi(0, e.get_int(&"absorbed"))
				for side in 2:
					var from := DamageMeter.classify(e, side)
					if not from.is_empty() and from[0] == DamageMeter.ITEM and amount > 0:
						_hits[side].append([e.time, int(from[1]), amount])
	for side in 2:
		for uid in open[side].keys():
			_end_wait(open, side, uid, duration)
	_waits_known = skips == 0 or named > 0     # 早先的日志只写「跳过」、不写缺什么


func _end_wait(open: Array[Dictionary], side: int, uid: int, at: int) -> void:
	if open[side].has(uid):
		(_waits[side].get_or_add(uid, []) as Array).append([open[side][uid], at])
		open[side].erase(uid)


## 这一样算不算得出来
func has(view: StringName) -> bool:
	return result != null and not result.log.is_empty() and (view != WAIT or _waits_known)


func has_pool(key: StringName) -> bool:
	return _pools[0].has(key) and _pools[1].has(key)


## 到第 [param at]（定点秒）为止，[param side] 那一方打出去的账
func meter(side: int, at: int) -> DamageMeter:
	if _meters.is_empty() or at < _at:
		_meters = [DamageMeter.create(0), DamageMeter.create(1)]
		_fed = 0
	_at = at
	while _fed < result.log.size() and result.log[_fed].time <= at:
		for m in _meters:
			m.feed(result.log[_fed])
		_fed += 1
	return _meters[side]


## 我方这件到那时出过手没有
func fired(uid: int, at: int) -> bool:
	return _first.has(uid) and int(_first[uid]) <= at


## 整场出手过几次：uid → 次数，没出过手的不在里面
func shots(side: int) -> Dictionary:
	return _shots[side]


## 到那时一共等了多久（定点秒）：uid → 多久，没等过的不在里面
func waited(at: int, side: int = 0) -> Dictionary:
	var out := {}
	for uid in _waits[side]:
		var sum := 0
		for span: Array in _waits[side][uid]:
			sum += maxi(0, mini(at, int(span[1])) - int(span[0]))
		if sum > 0:
			out[uid] = sum
	return out


## [param side] 那一方的东西到那时打出最重的一下（默认是对手打来的）：[时刻, uid, 量]；还没打中过是空的
func heaviest(at: int, side: int = 1) -> Array:
	var out: Array = []
	for hit: Array in _hits[side]:
		if int(hit[0]) > at:
			break
		if out.is_empty() or int(hit[2]) > int(out[2]):
			out = hit
	return out


## 曲线上那一刻的 [当前, 上限]
func pool_at(side: int, key: StringName, at: int) -> Vector2:
	var out := Vector2.ZERO
	for row: Array in _pools[side].get(key, []):
		if int(row[0]) > at:
			break
		out = Vector2(row[1], row[2])
	return out


## 整条曲线：[[时刻, 当前, 上限]…]
func curve(side: int, key: StringName) -> Array:
	return _pools[side].get(key, [])


## 整场的账，一样东西一行，多的在前：[{name, uid（代表的那件，不是道具为 0）, amount（定点）, percent, types, shots, wait（秒）}…]。
## 同名的几件并成一行：伤害和出手相加，等耐力取最久的那件
func rows(side: int, names: Dictionary = {}) -> Array[Dictionary]:
	var dealt := meter(side, duration)
	var held := waited(duration, side)
	var struck := shots(side)
	var by_name := {}
	for kind in DamageMeter.KINDS:
		for r in dealt.rows(kind):
			var said := DamageMeter.label(kind, r["key"], names, result.buffs)
			var uid := int(r["key"]) if kind == DamageMeter.ITEM else 0
			var row: Dictionary = by_name.get_or_add([kind, said], {"name": said, "uid": uid, "amount": 0, "types": {}, "shots": 0, "wait": 0.0})
			row["amount"] += int(r["amount"])
			for ty in r["types"]:
				row["types"][ty] = int(row["types"].get(ty, 0)) + int(r["types"][ty])
			if uid != 0:
				row["shots"] += int(struck.get(uid, 0))
				row["wait"] = maxf(row["wait"], StatMath.to_float(int(held.get(uid, 0))))
	var out: Array[Dictionary] = []
	for row: Dictionary in by_name.values():
		row["percent"] = dealt.percent(row["amount"])
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [-a["amount"], a["name"]] < [-b["amount"], b["name"]])
	return out
