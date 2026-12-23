## MOD-329 侵蚀逐层费用与实际扣款。只读原 ErodeDrainMoney.apply、ErodeSpendVitality.apply、ErosionEffect.applies、ErosionField.on_action / settle、
## MapTravel.apply / wait / quote、Wallet.spend、Vitality.spend 与 ActionPreview；不改 MOD-128 触发时机或 MOD-292 物品损毁，不改宿主。
##
## 原流程：走一步先花行动点 → on_action 推进侵蚀带 → 途经点与目的地各 settle 一次（原地耗时只 settle 脚下、entered = false）。
## 每次 settle 新取一个 erosion 流随机源，效果构件按顺序过四道门（开关、from_depth、only_total、概率 —— 概率 < 1 才抽 randf）再 apply。
## 掉钱：请求 = amount + per_depth × 深度；≤ 0 或没钱包不做；实扣 = min(请求, 余额)，余额 0 时不调 spend。没有抗性。
## 扣体力：请求 = amount + per_depth × 深度 − 抗性（野地里长大）；≤ 0 或没体力不做；实扣 = Vitality.spend 截到 0 的那部分。
class_name Mod329Cost
extends RefCounted


static func _rng_at(run: RunState, k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:%d" % [run.rng.run_seed, ErosionField.STREAM, k])
	return r


static func _kind(e: Object) -> String:
	if e is ErodeDrainMoney:
		return "money"
	if e is ErodeSpendVitality:
		return "vitality"
	var sc: Script = e.get_script() if e != null else null
	return String(sc.get_global_name()) if sc != null else "?"


## 一个点按 [param depth] 层结算：逐个效果 {at, kind, gate, roll, request, resist, want, got, why}；[param state] = {balance, vit, has_wallet, has_vit, max_vit} 会被扣
static func node_plan(run: RunState, field: ErosionField, depth: int, total: bool, rng: RandomNumberGenerator, state: Dictionary) -> Dictionary:
	var rows: Array = []
	var exact := true
	var resist := run.buff_context().erosion_resist if run != null else 0
	for at in field.mechanic.effects.size():
		var e := field.mechanic.effects[at] as ErosionEffect
		if e == null:
			continue
		var row := {"at": at, "kind": _kind(e), "gate": "", "roll": null, "request": 0, "resist": 0, "want": 0, "got": 0, "why": ""}
		if not e.enabled:
			row["gate"] = "off"
		elif depth < e.from_depth:
			row["gate"] = "depth"
		elif e.only_total and not total:
			row["gate"] = "only_total"
		elif e.chance < 1.0:
			if e.chance <= 0.0:
				row["gate"] = "chance_zero"
			else:
				var roll := rng.randf()
				row["roll"] = roll
				row["gate"] = "chance_hit" if roll < e.chance else "chance_miss"
		if String(row["gate"]) in ["", "chance_hit"]:
			if e is ErodeDrainMoney:
				var m := e as ErodeDrainMoney
				var n := m.amount + m.per_depth * depth
				row["request"] = n
				row["want"] = n
				if n <= 0:
					row["why"] = "zero"
				elif not bool(state["has_wallet"]):
					row["why"] = "no_wallet"
				else:
					var lost := mini(n, int(state["balance"]))
					row["got"] = maxi(0, lost)
					row["why"] = "ok" if lost >= n else ("broke" if lost <= 0 else "short")
					state["balance"] = int(state["balance"]) - int(row["got"])
			elif e is ErodeSpendVitality:
				var v := e as ErodeSpendVitality
				var raw := v.amount + v.per_depth * depth
				var n := raw - resist
				row["request"] = raw
				row["resist"] = resist
				row["want"] = n
				if n <= 0:
					row["why"] = "resisted" if raw > 0 else "zero"
				elif not bool(state["has_vit"]):
					row["why"] = "no_vitality"
				elif int(state["max_vit"]) <= 0:
					row["why"] = "no_max"
				else:
					var got := mini(n, int(state["vit"]))
					row["got"] = maxi(0, got)
					row["why"] = "ok" if got >= n else ("empty" if got <= 0 else "short")
					state["vit"] = int(state["vit"]) - int(row["got"])
			else:
				row["why"] = "other"     # 道具侵蚀（MOD-292），会用随机数：后面的概率门不准
				exact = false
		rows.append(row)
	return {"rows": rows, "exact": exact}


static func _state(run: RunState) -> Dictionary:
	return {"balance": run.wallet.balance if run.wallet != null else 0, "has_wallet": run.wallet != null,
		"vit": run.vitality.current if run.vitality != null else 0, "max_vit": run.vitality.maximum if run.vitality != null else 0, "has_vit": run.vitality != null}


## 推进后的侵蚀带：照原 on_action
static func bands_after(run: RunState, field: ErosionField, clock_total: int) -> Dictionary:
	var bands := field.eroded_bands
	var next_at := field.next_at_action
	var total := run.module_actions(&"erosion", clock_total)
	while bands < field.max_band and total >= next_at:
		bands += 1
		next_at += maxi(1, field.mechanic.interval_actions)
	return {"bands": bands, "next_at": next_at, "total": bands >= field.max_band}


## 走一步到 [param to] 之前：要花几个行动点、推进到几带、途经点与目的地各结算什么（随机数副本，不动本局）
static func plan_step(s: RunState, to: int, wait_actions: int = 0) -> Dictionary:
	var field: ErosionField = s.travel.erosion if s.travel != null else null
	if field == null or field.mechanic == null:
		return {"ok": false, "why": "no_erosion"}
	var stops: Array = []
	var actions := wait_actions
	var entered := wait_actions <= 0
	if entered:
		var intent := MapNavigator.resolve_step(s.map, s.travel.current_id, to)
		if intent == null or not s.travel.accepts(intent):
			return {"ok": false, "why": "refused"}
		actions = int(s.travel.quote(intent, s.travel.paid_steps).actions)
		stops.append_array(intent.passes_through)
		stops.append(to)
	else:
		stops.append(s.travel.current_id)
	var ba := bands_after(s, field, s.travel.clock.total + actions)
	var k := s.rng.index_of(ErosionField.STREAM)
	var st := _state(s)
	var nodes: Array = []
	var exact := true
	for id in stops:
		var node := s.map.get_node(id)
		if node == null or int(ba["bands"]) < 0 or node.erosion_band > int(ba["bands"]):
			nodes.append({"node": id, "eroded": false, "rows": []})
			continue
		var depth := int(ba["bands"]) - node.erosion_band
		var np := node_plan(s, field, depth, bool(ba["total"]), _rng_at(s, k), st)
		k += 1
		exact = exact and bool(np["exact"])
		nodes.append({"node": id, "eroded": true, "depth": depth, "rows": np["rows"]})
	var money := 0
	var vit := 0
	for n in nodes:
		for r in n["rows"]:
			if String(r["kind"]) == "money":
				money += int(r["got"])
			elif String(r["kind"]) == "vitality":
				vit += int(r["got"])
	return {"ok": true, "why": "", "to": to, "actions": actions, "entered": entered, "bands_before": field.eroded_bands, "bands": ba, "nodes": nodes,
		"money": money, "vitality": vit, "k0": s.rng.index_of(ErosionField.STREAM), "k_end": k, "exact": exact}


## 真实走一步（原 RunState.step_to）或原地耗时（原 MapTravel.wait）：逐笔记钱包、体力流水（原因 erosion 的才算侵蚀），对照复演、
## 原结算的 applied 明细与 ActionPreview；普通走图的其他扣费另列
static func step(s: RunState, to: int, wait_actions: int = 0, cfg: Mod329Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		var ok0 := s.step_to(to) if wait_actions <= 0 else true
		if wait_actions > 0:
			s.travel.wait(wait_actions)
		return {"ok": ok0, "why": cw, "detail": false, "diff": []}
	var p := plan_step(s, to, wait_actions)
	if not bool(p["ok"]):
		return {"ok": false, "why": String(p["why"]), "diff": []}
	var preview := ActionPreview.of(s, [to] as Array[int]) if wait_actions <= 0 else ActionPreview.waiting(s, wait_actions)
	var flow: Array = []
	var cm := func(_b: int, delta: int, reason: StringName) -> void: flow.append(["money", -delta, String(reason)])
	var cv := func(_c: int, _m: int, delta: int, reason: StringName) -> void: flow.append(["vitality", -delta, String(reason)])
	var applied: Array = []
	var ca := func(n: MapNode, d: Dictionary) -> void: applied.append([n.id, d.duplicate(true)])
	var field: ErosionField = s.travel.erosion
	if s.wallet != null:
		s.wallet.changed.connect(cm)
	if s.vitality != null:
		s.vitality.changed.connect(cv)
	field.applied.connect(ca)
	var m0 := s.wallet.balance if s.wallet != null else 0
	var v0 := s.vitality.current if s.vitality != null else 0
	var ok := true
	if wait_actions > 0:
		s.travel.wait(wait_actions)
	else:
		ok = s.step_to(to)
	field.applied.disconnect(ca)
	if s.wallet != null:
		s.wallet.changed.disconnect(cm)
	if s.vitality != null:
		s.vitality.changed.disconnect(cv)
	var ero: Array = []
	var other: Array = []
	for f in flow:
		(ero if String(f[2]) == "erosion" else other).append(f)
	var want: Array = []
	for n in p["nodes"]:
		for r in n["rows"]:
			if int(r["got"]) > 0:
				want.append([String(r["kind"]), int(r["got"]), "erosion"])
	var diff: Array = []
	var exact := bool(p["exact"])
	if exact and ero != want:
		diff.append("侵蚀流水 %s != 复演 %s" % [str(ero), str(want)])
	var am := 0
	var av := 0
	for a in applied:
		am += int(a[1].get("money", 0))
		av += int(a[1].get("vitality", 0))
	if exact and (am != int(p["money"]) or av != int(p["vitality"])):
		diff.append("原结算明细 钱 %d / 体力 %d != 复演 %d / %d" % [am, av, int(p["money"]), int(p["vitality"])])
	if exact and s.rng.index_of(ErosionField.STREAM) != int(p["k_end"]):
		diff.append("随机序号 %d != 复演 %d" % [s.rng.index_of(ErosionField.STREAM), int(p["k_end"])])
	var other_m := 0
	var other_v := 0
	for f in other:
		if String(f[0]) == "money":
			other_m += int(f[1])
		else:
			other_v += int(f[1])
	var m1 := s.wallet.balance if s.wallet != null else 0
	var v1 := s.vitality.current if s.vitality != null else 0
	if m0 - m1 != am + other_m:
		diff.append("钱包差额 %d != 侵蚀 %d + 其他 %d" % [m0 - m1, am, other_m])
	if v0 - v1 != av + other_v:
		diff.append("体力差额 %d != 侵蚀 %d + 其他 %d" % [v0 - v1, av, other_v])
	var pv := {"money": int(preview.get(ActionPreview.MONEY, 0)), "vitality": int(preview.get(ActionPreview.VITALITY, 0))}
	return {"ok": ok, "why": "inexact" if not exact else "", "plan": p, "flow": ero, "other": other, "applied": applied, "preview": pv,
		"preview_same": pv["money"] == am and pv["vitality"] == av, "money": am, "vitality": av, "diff": diff}


## 直接调一个效果（绕过 settle 的门与随机）：在本局上 apply 一次，比请求、实扣与原因
static func direct(e: ErosionEffect, s: RunState, depth: int) -> Dictionary:
	var ctx := ErosionContext.new()
	ctx.run = s
	ctx.depth = depth
	ctx.rng = RandomNumberGenerator.new()
	var mech := ErosionMechanic.new()
	mech.effects.append(e)
	var fake := ErosionField.new()
	fake.mechanic = mech
	var np := node_plan(s, fake, depth, false, RandomNumberGenerator.new(), _state(s))
	var row: Dictionary = np["rows"][0]
	var m0 := s.wallet.balance if s.wallet != null else 0
	var v0 := s.vitality.current if s.vitality != null else 0
	e.apply(ctx)
	var got := ctx.money_lost if e is ErodeDrainMoney else ctx.vitality_spent
	var diff: Array = []
	if got != int(row["got"]):
		diff.append("实扣 %d != 复演 %d" % [got, int(row["got"])])
	var real := (m0 - (s.wallet.balance if s.wallet != null else 0)) if e is ErodeDrainMoney else (v0 - (s.vitality.current if s.vitality != null else 0))
	if real != got:
		diff.append("账上 %d != 实扣 %d" % [got, real])
	return {"row": row, "got": got, "diff": diff}
