## MOD-248：武器暴击机会与多段实际伤害的只读明细。按原日志把同一次出手（item_fired 后同一刻、同一件打出的伤害）的各段分列：
## 属性段（会掷暴击）/ 固定段 / 真实伤害段，按出手那条规则里 DealDamage 的顺序对上；对不上标 unknown。
## 每段给事件上的暴击位、原始值与实际扣血；暴击「触发」看事件位，「实际加了多少原始值」按那件的暴击伤害倍率倒推（化刚为巧不加）。
## 给了内部日志（BattleTrace）就逐个核对暴击掷骰：概率 0 / 1 的不掷，其余每个属性段一次，掷中与否须与事件位一致。
## 不二次掷骰、不新增概率、不拿静态期望当实战。关掉只去明细。
class_name Mod248Crit
extends RefCounted

const K := preload("res://core/run/mod_248/mod248_keys.gd")


## 一条规则里打对手的伤害段：[stat | fixed | pure, …]
static func rule_segments(rule: AbilityRule) -> Array:
	var out: Array = []
	if rule == null:
		return out
	for e in rule.effects:
		var d := e as DealDamage
		if d == null or d.target == CombatEffect.Target.SELF:
			continue
		if d.pure:
			out.append("pure")
		elif d.damage_stat != &"":
			out.append("stat")
		else:
			out.append("fixed")
	return out


## 这件道具里各条规则的段式
static func item_segments(def: ItemDef) -> Array:
	var out: Array = []
	if def == null or def.combat == null:
		return out
	for r in def.combat.rules:
		var s := rule_segments(r as AbilityRule)
		if not s.is_empty():
			out.append(s)
	return out


## 把一次出手里的包按规则段式依次对上（真实伤害包只对 pure 段，其余对 stat / fixed）；一条规则打完接着对下一条（追击没有自己的出手事件）。
## 对不上的从那里起标 unknown；最后一条规则只打了前几段（目标中途倒下）也算对上
static func _assign(packets: Array, rules: Array) -> Array:
	var out: Array = []
	var i := 0
	while i < packets.size():
		var hit: Array = []
		for segs in rules:
			var ok := true
			var n := mini((segs as Array).size(), packets.size() - i)
			for j in n:
				if (segs[j] == "pure") != bool(packets[i + j]["pure"]):
					ok = false
					break
			if ok and (n == (segs as Array).size() or i + n == packets.size()):
				hit = (segs as Array).slice(0, n)
				break
		if hit.is_empty():
			for j in range(i, packets.size()):
				out.append("pure" if bool(packets[j]["pure"]) else "unknown")
			return out
		out.append_array(hit)
		i += hit.size()
	return out


## [param info]：uid → {def, chance（定点）, crit_mult（定点）, plain（化刚为巧）}，由调用方从编译结果里读好传进来
static func read(r: BattleResult, info: Dictionary, trace: BattleTrace = null, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var fires: Array = []
	var cur: Dictionary = {}
	for i in r.log.size():
		var e := r.log[i]
		if e.name == BattleEvent.ITEM_FIRED:
			cur = {"event": i, "at": e.time, "side": e.side, "uid": e.get_int(&"uid"), "packets": []}
			fires.append(cur)
		elif e.name == BattleEvent.DAMAGE and not cur.is_empty() and e.time == int(cur["at"]) \
				and e.get_int(&"source_side", -1) == int(cur["side"]) and e.get_int(&"uid") == int(cur["uid"]) \
				and e.side != int(cur["side"]) and String(e.payload.get("type", "")) != String(DamageTypes.REFLECT):
			var crit: Variant = "unknown"
			if e.payload.has("crit"):
				crit = bool(e.payload["crit"])
			(cur["packets"] as Array).append({"event": i, "crit": crit, "pure": e.get_bool(&"pure"),
				"raw": e.get_int(&"raw"), "amount": e.get_int(&"amount"), "type": String(e.payload.get("type", ""))})
	fires = fires.filter(func(f: Dictionary) -> bool: return not (f["packets"] as Array).is_empty())
	var rolls: Array = []
	if trace != null:
		for t in trace.of_kind(BattleTrace.RNG):
			if String((t["data"] as Dictionary).get("purpose", "")) == "crit":
				rolls.append([int(t["t"]), bool((t["data"] as Dictionary).get("hit", false))])
	var used := 0
	var at := 0
	var orphan := 0
	var mismatch := 0
	for f in fires:
		var it: Dictionary = info.get(int(f["uid"]), {})
		var packets: Array = f["packets"]
		var segs := _assign(packets, item_segments(it.get("def", null)))
		var chance := int(it.get("chance", -1))
		for j in packets.size():
			var p: Dictionary = packets[j]
			p["seg"] = segs[j]
			p["added_raw"] = 0
			if p["crit"] is bool and bool(p["crit"]) and p["seg"] == "stat" and not bool(it.get("plain", false)) and int(it.get("crit_mult", 0)) > 0:
				p["added_raw"] = int(p["raw"]) - roundi(float(p["raw"]) * StatMath.ONE / int(it["crit_mult"]))
			if p["seg"] == "fixed" or p["seg"] == "pure":
				p["rolled"] = false
			elif p["seg"] != "stat" or chance < 0:
				p["rolled"] = "unknown"
			else:
				p["rolled"] = chance > 0 and chance < StatMath.ONE
			if trace != null and p["rolled"] is bool and bool(p["rolled"]):
				var t0 := int(f["at"])
				while at < rolls.size() and int(rolls[at][0]) < t0:
					orphan += 1     # 掷了却没有看得见的伤害（目标已倒、被取消前就没出包）
					at += 1
				if at < rolls.size() and int(rolls[at][0]) == t0:
					p["roll_hit"] = rolls[at][1]
					if p["crit"] is bool and bool(p["crit"]) != bool(rolls[at][1]):
						mismatch += 1
					at += 1
					used += 1
				else:
					p["roll_hit"] = "unknown"
	orphan += rolls.size() - at
	out["fires"] = fires
	out["rolls"] = {"seen": rolls.size(), "used": used, "orphan": orphan, "mismatch": mismatch} if trace != null else {}
	return out


## 一方的合计：出手数、各段数、暴击触发数、暴击倒推加的原始值、实际扣血
static func totals(view: Dictionary, side: int) -> Dictionary:
	var out := {"fires": 0, "stat": 0, "fixed": 0, "pure": 0, "unknown": 0, "crits": 0, "added_raw": 0, "amount": 0}
	for f in view.get("fires", []):
		if int(f["side"]) != side:
			continue
		out["fires"] = int(out["fires"]) + 1
		for p in f["packets"]:
			out[p["seg"]] = int(out[p["seg"]]) + 1
			if p["crit"] is bool and bool(p["crit"]):
				out["crits"] = int(out["crits"]) + 1
			out["added_raw"] = int(out["added_raw"]) + int(p["added_raw"])
			out["amount"] = int(out["amount"]) + int(p["amount"])
	return out
