## MOD-239 旁听：挂在 [member BattleContext.trace] 上的 [BattleTrace]（原引擎每条事件、每次规则出手都会 record 一次），
## 每次 record 时只读双方的 [member CombatantRuntime.item_primed]，把变化记到刚出手的那条规则上。
## 不调 take_primed、不改状态、不发事件；trace 本来就只记账，挂与不挂事件序列和战果相同（测试核）。
##
## 每行：{side, uid, order, kind, at, fire_seq, before, after, damage}。kind：
## - prime：蓄力规则（带 PrimeNextHit）这次让攒着的值变大了
## - repeat：蓄力规则又触发了，但已攒着的不小于这次的量 —— 原规则不叠，值不变
## - take：从属性取伤害的那一下（DealDamage，damage_stat 非空、非真实）取走了攒着的值；damage 带这一下的 raw / amount
## - empty：同上那一下，但没有攒着的（取到 0）
class_name Mod239Tap
extends BattleTrace

const K_PRIME := "prime"
const K_REPEAT := "repeat"
const K_TAKE := "take"
const K_EMPTY := "empty"
const K_OTHER := "other"      # 值变了，但刚出手的不是这件的蓄力 / 取值规则（不该出现；出现就照实记）

var ctx: BattleContext = null
var rows: Array = []
## 只记旁听行、不留原 trace 条目（省内存）；false = 同时留原条目
var lean: bool = true
var _last: Array = [{}, {}]
var _open: Array = [{}, {}]     # 每方每件正在等结果的那一行（uid → 行）；到了下一刻统一收


static func attach(p_ctx: BattleContext) -> Mod239Tap:
	var tap := Mod239Tap.new()
	tap.ctx = p_ctx
	for s in 2:
		tap._last[s] = (p_ctx.sides[s] as CombatantRuntime).item_primed.duplicate()
	p_ctx.trace = tap
	return tap


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if not lean:
		super.record(t, side, kind, data)
	_diff(t)
	_close_before(t)
	if kind == BattleTrace.RULE_FIRE and (side == 0 or side == 1) and data.has("order") and not data.has("call"):
		var uid := int(data.get("uid", 0))
		_close(side, uid)
		var row := _start(t, side, uid, int(data["order"]))
		if not row.is_empty():
			(_open[side] as Dictionary)[uid] = row
	elif kind == BattleTrace.EVENT and String(data.get("name", "")) == String(BattleEvent.DAMAGE):
		var p: Dictionary = data.get("payload", {})
		var src := int(p.get("source_side", -1))
		if src == 0 or src == 1:
			for i in range(rows.size() - 1, -1, -1):
				var r: Dictionary = rows[i]
				if int(r["side"]) == src and int(r["uid"]) == int(p.get("uid", 0)) and bool(r["hit"]) and r["damage"] == null:
					r["damage"] = {"raw": int(p.get("raw", 0)), "amount": int(p.get("amount", 0)), "type": String(p.get("type", "")), "pure": bool(p.get("pure", false))}
					break


## 战后收尾：最后一行定结果
func flush() -> void:
	_diff(ctx.now if ctx != null else 0)
	for s in 2:
		for uid in (_open[s] as Dictionary).keys():
			_close(s, int(uid))


func _start(t: int, side: int, uid: int, order: int) -> Dictionary:
	var owner := ctx.sides[side] as CombatantRuntime
	var rt: RuleRuntime = null
	for r in owner.rules:
		if (r as RuleRuntime).source_uid == uid and (r as RuleRuntime).order == order:
			rt = r
			break
	if rt == null or rt.rule == null:
		return {}
	var prime := false
	var hit := false
	for e in rt.rule.effects:
		if e is PrimeNextHit:
			prime = true
		elif e is DealDamage and (e as DealDamage).damage_stat != &"" and not (e as DealDamage).pure:
			hit = true
	if not prime and not hit:
		return {}
	var row := {"side": side, "uid": uid, "order": order, "at": t, "fire_seq": ctx.event_seq, "prime": prime, "hit": hit,
		"before": int(owner.item_primed.get(uid, 0)), "after": int(owner.item_primed.get(uid, 0)), "kind": "", "damage": null}
	rows.append(row)
	return row


func _diff(t: int) -> void:
	if ctx == null:
		return
	for s in 2:
		var now: Dictionary = (ctx.sides[s] as CombatantRuntime).item_primed
		var was: Dictionary = _last[s]
		var keys := {}
		for k in now:
			keys[k] = true
		for k in was:
			keys[k] = true
		for k in keys:
			var a := int(was.get(k, 0))
			var b := int(now.get(k, 0))
			if a == b:
				continue
			var open: Variant = (_open[s] as Dictionary).get(int(k), null)
			if open != null:
				(open as Dictionary)["after"] = b
			else:
				rows.append({"side": s, "uid": int(k), "order": -1, "at": t, "fire_seq": -1, "prime": false, "hit": false,
					"before": a, "after": b, "kind": K_OTHER, "damage": null})
		_last[s] = now.duplicate()


## 时间往前走了：之前那一刻开着的行都定结果（同一刻的连锁还在同一刻里）
func _close_before(t: int) -> void:
	for s in 2:
		for uid in (_open[s] as Dictionary).keys():
			if int(((_open[s] as Dictionary)[uid] as Dictionary)["at"]) < t:
				_close(s, int(uid))


func _close(side: int, uid: int) -> void:
	var open: Variant = (_open[side] as Dictionary).get(uid, null)
	if open == null:
		return
	var r := open as Dictionary
	var a := int(r["before"])
	var b := int(r["after"])
	if b > a:
		r["kind"] = K_PRIME
	elif b < a:
		r["kind"] = K_TAKE
	elif bool(r["hit"]):
		r["kind"] = K_EMPTY
	else:
		r["kind"] = K_REPEAT
	(_open[side] as Dictionary).erase(uid)
