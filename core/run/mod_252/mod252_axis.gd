## MOD-252 增减层数相抵与满值转移：沿原 ShiftAxis.apply（请求 n = delta × 来源层数；带 overflow_to 且 n > 0 时，
## 超出 room 的部分改加到溢出轴；room = 这方带 weapon 标签的装备里该属性最高的那把到 100% 还差几层，没有武器看单位自己），
## 按目标给出：本次请求、原轴实加、溢出转移、改动前后三层（当场 / 系统 / buff 携带）与合计、单位与每把武器的属性终值。
## 只读 + 照原入口跑一次；不重算暴击伤害的结算（MOD-248），不改战斗。
class_name Mod252Axis
extends RefCounted


## 一方一条轴的层数：{stacks（当场）, system, carried, total}
static func layers(who: CombatantRuntime, axis: StringName) -> Dictionary:
	return {"stacks": who.axis_stacks(axis), "system": who.axis_system(axis), "carried": who.axis_carried(axis), "total": who.axis_total(axis)}


## 一方某轴对应属性的终值：{unit, items: {uid: 值}}（只列带 weapon 标签的；轴不落在道具上时 items 空）
static func stats_of(who: CombatantRuntime, axis: StringName) -> Dictionary:
	var stat := StatAxes.stat_of(axis)
	var out := {"unit": who.stat(stat, BattleStats.default_base(stat)) if stat != &"" else 0, "items": {}}
	if stat != &"" and StatAxes.on_items(axis):
		var uids: Array = who.item_base.keys()
		uids.sort()
		for uid in uids:
			if who.tags_of(int(uid)).has(&"weapon"):
				(out["items"] as Dictionary)[int(uid)] = who.item_stat(int(uid), stat, BattleStats.default_base(stat))
	return out


## 算空间用的那把：{uid（0 = 没武器、看单位）, value}
static func best_of(who: CombatantRuntime, axis: StringName) -> Dictionary:
	var s := stats_of(who, axis)
	var best := {"uid": 0, "value": int(s["unit"])}
	var first := true
	for uid in s["items"]:
		if first or int(s["items"][uid]) > int(best["value"]):
			best = {"uid": int(uid), "value": int(s["items"][uid])}
			first = false
	return best


## 这一下会怎样（只读）：每个目标一行
static func look(rc: RuleContext, eff: ShiftAxis) -> Array:
	var out: Array = []
	if eff.delta == 0 or not StatAxes.has(eff.axis):
		return out
	var mult := rc.source_stacks() if eff.per_stack else 1
	var n := eff.delta * mult
	var spill_axis := eff.overflow_to if eff.overflow_to != &"" and StatAxes.has(eff.overflow_to) else &""
	for who in CombatEffect.resolve_targets(rc, eff.target):
		var room := ShiftAxis.room(who, eff.axis)
		var spill := maxi(0, n - room) if spill_axis != &"" and n > 0 else 0
		var row := {"side": who.side, "axis": String(eff.axis), "overflow_to": String(spill_axis), "delta": eff.delta, "mult": mult, "requested": n,
			"room": room, "best": best_of(who, eff.axis), "main": n - spill, "spill": spill, "dead": who.dead,
			"before": layers(who, eff.axis), "stat_before": stats_of(who, eff.axis)}
		if spill_axis != &"":
			row["spill_before"] = layers(who, spill_axis)
			row["spill_stat_before"] = stats_of(who, spill_axis)
		out.append(row)
	return out


## 照原入口跑一次。关 / 非布尔：只跑原 apply，返回 {why}。开：{why:"", rows:[look + 实际 main_added / spill_added / 事件数 / 之后层数与属性]}
static func run(rc: RuleContext, eff: ShiftAxis, cfg: Mod252Config = null) -> Dictionary:
	var why := cfg.why() if cfg != null else ""
	if why != "":
		eff.apply(rc)
		return {"why": why}
	var rows := look(rc, eff)
	var tap := Mod252Tap.new()
	tap.prev = rc.battle.trace
	rc.battle.trace = tap
	eff.apply(rc)
	rc.battle.trace = tap.prev
	for r in rows:
		var side := int(r["side"])
		var who := rc.battle.sides[side] as CombatantRuntime
		var main_added := 0
		var spill_added := 0
		var main_events := 0
		var spill_events := 0
		for e in tap.events:
			if e["name"] != String(BattleEvent.AXIS_SHIFTED) or int(e["side"]) != side:
				continue
			var p: Dictionary = e["payload"]
			if String(p.get("axis", "")) == String(r["axis"]):
				main_added += int(p.get("delta", 0))
				main_events += 1
			elif String(p.get("axis", "")) == String(r["overflow_to"]) and String(r["overflow_to"]) != "":
				spill_added += int(p.get("delta", 0))
				spill_events += 1
		r["main_added"] = main_added
		r["spill_added"] = spill_added
		r["main_events"] = main_events
		r["spill_events"] = spill_events
		r["after"] = layers(who, StringName(String(r["axis"])))
		r["stat_after"] = stats_of(who, StringName(String(r["axis"])))
		if String(r["overflow_to"]) != "":
			r["spill_after"] = layers(who, StringName(String(r["overflow_to"])))
			r["spill_stat_after"] = stats_of(who, StringName(String(r["overflow_to"])))
	return {"why": "", "rows": rows}


## 对账：实加 = 预测；溢出至多一条事件；实加 + 溢出 = 请求（死了的不改）；当场层变化 = 实加，系统 / 携带不动
static func check(res: Dictionary) -> Array:
	var bad: Array = []
	for r in res.get("rows", []):
		var s := int(r["side"])
		if bool(r["dead"]):
			if int(r["main_added"]) != 0 or int(r["spill_added"]) != 0:
				bad.append("%d:changed while dead" % s)
			continue
		if int(r["main_added"]) != int(r["main"]):
			bad.append("%d:main %d != %d" % [s, int(r["main_added"]), int(r["main"])])
		if int(r["spill_added"]) != int(r["spill"]):
			bad.append("%d:spill %d != %d" % [s, int(r["spill_added"]), int(r["spill"])])
		if int(r["spill_events"]) > 1 or int(r["main_events"]) > 1:
			bad.append("%d:events %d/%d" % [s, int(r["main_events"]), int(r["spill_events"])])
		if int(r["main_added"]) + int(r["spill_added"]) != int(r["requested"]):
			bad.append("%d:sum %d != %d" % [s, int(r["main_added"]) + int(r["spill_added"]), int(r["requested"])])
		if int(r["after"]["stacks"]) - int(r["before"]["stacks"]) != int(r["main_added"]):
			bad.append("%d:stacks moved %d" % [s, int(r["after"]["stacks"]) - int(r["before"]["stacks"])])
		if int(r["after"]["system"]) != int(r["before"]["system"]) or int(r["after"]["carried"]) != int(r["before"]["carried"]):
			bad.append("%d:system/carried moved" % s)
	return bad
