## P04-4（A9）：战后最多两条「本场可核实」的事实。**只读战斗记录**（[member BattleResult.log]）——
## 正常播放、跳过、回放簿回看用的是同一份，算出来逐条一样；不重跑、不发奖、不预报胜率。
##
## 认的三类证据（都是实际发生的量，静态加成不算）：
## - 耐力不够错过出手：跳过事件带 `short = stamina`（[constant RuleEngine.SHORT]）；
## - 实际防护：伤害事件里格挡真减掉的点数（`block`，来源盾 `block_uid`）、护甲真吸收的点数（`absorbed`）；
## - 反击：伤害事件带 `counter`（挨打后连带出手打的，[method DamageResolver.is_counter]）。
## 按物品与原因聚合。先挑一条错过出手（次数最多的那件），再按点数挑防护 / 反击；一类没有就由另一类补，凑不够就少报，一条证据都没有就不报。
## 旧回放缺这些字段：错过出手、反击报不出（缺字段就当没有证据），格挡缺来源就只报原因、不点名
class_name PostBattleFacts
extends RefCounted

const MAX := 2

const STAMINA_MISS := &"stamina_miss"
const BLOCK := &"block"
const ARMOR := &"armor"
const COUNTER := &"counter"
## P07-1D：大地守护这一场实际分给了邻盾（[P07EarthEvents.fact_of]，不占上面那两条，跟在后面）
const EARTH := &"earth"


## [param side] 那一方的事实（玩家是 0）：[{kind, side, uid, value, at, event}…]，最多 [constant MAX] 条。
## value：错过出手是次数，其余是点数（整数）；at：第一条证据的时刻（定点）；event：第一条证据在记录里的下标 —— 战记据它跳到那一行
static func of(result: BattleResult, side: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if result == null:
		return out
	var misses := {}     # uid → [次数, 最早时刻, 最早那条的下标]
	var blocks := {}     # uid → [定点点数, 最早时刻, 下标]
	var armor := [0, -1, -1]
	var counters := {}
	for i in result.log.size():
		var ev := result.log[i] as BattleEvent
		if ev.name == BattleEvent.ITEM_SKIPPED and ev.side == side:
			if String(ev.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA):
				_add(misses, ev.get_int(&"uid"), 1, ev.time, i)
		elif ev.name == BattleEvent.DAMAGE:
			if ev.side == side:
				if ev.get_int(&"block") > 0:
					_add(blocks, maxi(0, ev.get_int(DamageResolver.BLOCK_UID, 0)), ev.get_int(&"block"), ev.time, i)
				if ev.get_int(&"absorbed") > 0:
					armor[0] += ev.get_int(&"absorbed")
					if armor[1] < 0:
						armor[1] = ev.time
						armor[2] = i
			elif ev.side == 1 - side and ev.get_int(&"source_side", -1) == side and ev.get_bool(DamageResolver.COUNTER):
				var hit := maxi(0, ev.get_int(&"amount")) + maxi(0, ev.get_int(&"absorbed"))
				if hit > 0:
					_add(counters, ev.get_int(&"uid"), hit, ev.time, i)
	var miss_rows := _rows(misses, STAMINA_MISS, side, false)
	var guard_rows: Array[Dictionary] = []
	guard_rows.append_array(_rows(blocks, BLOCK, side, true))
	guard_rows.append_array(_rows(counters, COUNTER, side, true))
	if StatMath.to_int(int(armor[0])) > 0:
		guard_rows.append({"kind": ARMOR, "side": side, "uid": 0, "value": StatMath.to_int(int(armor[0])), "at": int(armor[1]), "event": int(armor[2])})
	guard_rows.sort_custom(_bigger)
	if not miss_rows.is_empty():
		out.append(miss_rows.pop_front())
	while out.size() < MAX and not guard_rows.is_empty():
		out.append(guard_rows.pop_front())
	while out.size() < MAX and not miss_rows.is_empty():
		out.append(miss_rows.pop_front())
	return out


## 一条事实的文字。[param names]：uid → 显示名；查不到名字就只报原因、不点名
static func text(fact: Dictionary, names: Dictionary = {}) -> String:
	var uid := int(fact.get("uid", 0))
	var name := String(names.get(uid, names.get(str(uid), ""))) if uid > 0 else ""
	var v := int(fact.get("value", 0))
	match StringName(String(fact.get("kind", ""))):
		STAMINA_MISS:
			return UiText.t("fact.stamina_miss") % [name, v] if name != "" else UiText.t("fact.stamina_miss_plain") % v
		BLOCK:
			return UiText.t("fact.block") % [name, v] if name != "" else UiText.t("fact.block_plain") % v
		COUNTER:
			return UiText.t("fact.counter") % [name, v] if name != "" else UiText.t("fact.counter_plain") % v
		ARMOR:
			return UiText.t("fact.armor") % v
		EARTH:
			return earth_text(fact.get("earth", {}), names)
	return ""


## P07-1D：「来源盾自得 +a，分给目标盾 +b」；两面同名就各带格子坐标（从 0 起，左上角）区分
static func earth_text(ev: Dictionary, names: Dictionary = {}) -> String:
	if bool(ev.get("found", false)):
		return UiText.t("fact.earth_found")     # P07-1E：试用后的传递第一次让邻盾多得防护
	var a := _name_of(ev, "from", names)
	var b := _name_of(ev, "to", names)
	if a == b:
		var ca: Array = ev.get("from_cell", [0, 0])
		var cb: Array = ev.get("to_cell", [0, 0])
		a = UiText.t("fact.earth_at") % [a, int(ca[0]), int(ca[1])]
		b = UiText.t("fact.earth_at") % [b, int(cb[0]), int(cb[1])]
	return UiText.t("fact.earth") % [a, int(ev.get("from_gain", 0)), b, int(ev.get("to_gain", 0))]


static func _name_of(ev: Dictionary, side: String, names: Dictionary) -> String:
	var uid := int(ev.get(side, 0))
	var n := String(names.get(uid, names.get(str(uid), "")))
	if n != "":
		return n
	return String(ev.get(side + "_def", "?"))     # 名字表里没有（不该发生）：报定义，不猜


static func _add(into: Dictionary, uid: int, amount: int, at: int, index: int) -> void:
	var row: Array = into.get(uid, [0, at, index])     # 记录按时间顺序，第一次见到的就是最早那条
	row[0] = int(row[0]) + amount
	into[uid] = row


## 聚合表 → 事实行（点数类定点转整数，转出来是 0 的丢掉），大的在前；一样大按 uid，顺序稳定
static func _rows(agg: Dictionary, kind: StringName, side: int, fixed: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid in agg:
		var v := StatMath.to_int(int(agg[uid][0])) if fixed else int(agg[uid][0])
		if v > 0:
			out.append({"kind": kind, "side": side, "uid": int(uid), "value": v, "at": int(agg[uid][1]), "event": int(agg[uid][2])})
	out.sort_custom(_bigger)
	return out


static func _bigger(a: Dictionary, b: Dictionary) -> bool:
	if int(a["value"]) != int(b["value"]):
		return int(a["value"]) > int(b["value"])
	return int(a["uid"]) < int(b["uid"])
