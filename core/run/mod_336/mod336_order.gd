## MOD-336 同一事件多笔收付与体力耗尽判定。只读原 NodeEvents.choose、ChangeMoney / SpendVitality / RestoreVitality.apply、
## Wallet / Vitality 的 changed、event_resolved / waited / defeated；不碰奖励定价（ChangeMoney.delta 照原取）或侵蚀公式。
##
## 原规则：先查选项锁（锁着 = 返回 false，挂起原样不动）；清挂起；后果按写的顺序逐条 apply —— 收钱 earn（可有加成）、付钱 spend 不够一分不动、
## 扣 / 回体力截在 [0, 上限]；发 option_chosen；（猎手对话另一路）；发 event_resolved（带 ctx.detail 净额）；有 wait_actions 原地耗时（侵蚀在这里结算）；
## 最后看体力是否为 0 判一次战败。所以「扣到零再恢复」不判败，「等待后才归零」判败；detail 不含原地耗时的损耗。
## 原地耗时里侵蚀扣光体力时，ErosionField 自己先发一次 defeated(&"erosion")，choose 再判一次 vitality_depleted：两次信号，这里按原因分开数。
class_name Mod336Order
extends RefCounted


## 不动原物的复演：按顺序给每条请求、实际、原因与之后的余额 / 体力。{rows, money, spent, restored, wait, balance, vit, depleted}
## [param bonus] = 收钱加成百分比（Wallet.bonus_pct 的值；复演不调回调）
static func plan(outcomes: Array, balance: int, vit: int, vmax: int, ctx: EventContext = null, bonus := 0.0) -> Dictionary:
	var rows: Array = []
	var money := 0
	var spent := 0
	var restored := 0
	var wait := 0
	for o in outcomes:
		if o is ChangeMoney:
			var d := (o as ChangeMoney).delta(ctx) if ctx != null else (o as ChangeMoney).amount
			var row := {"kind": "money", "ask": d}
			if d > 0:
				var got := roundi(d * (1.0 + bonus / 100.0)) if bonus > 0.0 else d
				balance += got
				money += got
				row.merge({"got": got, "why": "earn" if got == d else "earn_bonus"})
			elif d < 0:
				if -d <= balance:
					balance += d
					money += d
					row.merge({"got": d, "why": "paid"})
				else:
					row.merge({"got": 0, "why": "short"})
			else:
				row.merge({"got": 0, "why": "zero"})
			row["after"] = balance
			rows.append(row)
		elif o is SpendVitality:
			var a := absi((o as SpendVitality).amount)
			var got := mini(a, vit) if vmax > 0 else 0
			vit -= got
			spent += got
			rows.append({"kind": "spend", "ask": a, "got": got, "why": "ok" if got == a else ("empty" if got == 0 else "floor"), "after": vit})
		elif o is RestoreVitality:
			var a := absi((o as RestoreVitality).amount)
			var got := mini(a, vmax - vit) if vmax > 0 else 0
			vit += got
			restored += got
			rows.append({"kind": "restore", "ask": a, "got": got, "why": "ok" if got == a else ("full" if got == 0 else "cap"), "after": vit})
		elif o is PassTime:
			wait += maxi(0, (o as PassTime).actions)
			rows.append({"kind": "wait", "ask": (o as PassTime).actions})
		elif o != null:
			rows.append({"kind": "other", "what": (o as EventOutcome).get_script().get_global_name()})
	return {"rows": rows, "money": money, "spent": spent, "restored": restored, "wait": wait, "balance": balance, "vit": vit, "depleted": vmax > 0 and vit <= 0}


## 正式选择：挂上收听，原 choose(i) 走一次，逐笔记流水与信号时序，比 plan 与 detail。
## {ok, refused, pending_kept, timeline, event_flows, wait_flows, detail, plan, diff, defeats, resolved, before, after}
static func choose(run: RunState, i: int) -> Dictionary:
	var ev := run.events
	var def := ev.pending_event()
	var node := ev.pending_node()
	var pend_before := ev.pending.duplicate(true)
	var bal0 := run.wallet.balance if run.wallet != null else 0
	var vit0 := run.vitality.current if run.vitality != null else 0
	var vmax := run.vitality.maximum if run.vitality != null else 0
	var opt: EventOption = def.options[i] if def != null and i >= 0 and i < def.options.size() else null
	var bonus := 0.0
	if run.wallet != null and run.wallet.bonus_pct.is_valid():
		bonus = float(run.wallet.bonus_pct.call(&"event"))
	var pl := plan(opt.outcomes, bal0, vit0, vmax, ev._event_ctx(node), bonus) if opt != null and node != null else {}
	var tl: Array = []
	var phase := {"p": "event"}
	var on_w := func(balance: int, delta: int, reason: StringName) -> void:
		tl.append({"sig": "wallet", "delta": delta, "after": balance, "reason": String(reason), "phase": phase["p"]})
	var on_v := func(current: int, _m: int, delta: int, reason: StringName) -> void:
		tl.append({"sig": "vitality", "delta": delta, "after": current, "reason": String(reason), "phase": phase["p"]})
	var on_r := func(_n: MapNode, outcome: StringName, got: Dictionary) -> void:
		tl.append({"sig": "event_resolved", "outcome": String(outcome), "detail": got.duplicate(true)})
		phase["p"] = "after"
	var on_c := func(_n: MapNode, _o: EventOption) -> void:
		tl.append({"sig": "option_chosen"})
	var on_wait := func(_n: MapNode, actions: int) -> void:
		tl.append({"sig": "waited", "actions": actions})
	var on_d := func(reason: StringName) -> void:
		tl.append({"sig": "defeated", "reason": String(reason)})
	var hooks: Array = [[ev.event_resolved, on_r], [ev.option_chosen, on_c], [ev.waited, on_wait], [ev.defeated, on_d]]
	if run.wallet != null:
		hooks.append([run.wallet.changed, on_w])
	if run.vitality != null:
		hooks.append([run.vitality.changed, on_v])
	for h in hooks:
		(h[0] as Signal).connect(h[1])
	var ok := ev.choose(i)
	for h in hooks:
		(h[0] as Signal).disconnect(h[1])
	var ev_money := 0
	var ev_spent := 0
	var ev_rest := 0
	var event_flows: Array = []
	var wait_flows: Array = []
	var detail := {}
	var resolved := 0
	var defeats := 0
	var reasons: Array = []
	for e in tl:
		match String(e["sig"]):
			"event_resolved":
				resolved += 1
				detail = e["detail"]
			"defeated":
				defeats += 1
				reasons.append(String(e["reason"]))
			"wallet", "vitality":
				if e["phase"] == "event":
					event_flows.append(e)
					if e["sig"] == "wallet":
						ev_money += int(e["delta"])
					elif int(e["delta"]) < 0:
						ev_spent -= int(e["delta"])
					else:
						ev_rest += int(e["delta"])
				else:
					wait_flows.append(e)
	var diff: Array = []
	if ok and resolved > 0:
		if int(detail.get("money", 0)) != ev_money:
			diff.append("detail.money %d != 流水 %d" % [int(detail.get("money", 0)), ev_money])
		if int(detail.get("spent", 0)) != ev_spent:
			diff.append("detail.spent %d != 流水 %d" % [int(detail.get("spent", 0)), ev_spent])
		if int(detail.get("restored", 0)) != ev_rest:
			diff.append("detail.restored %d != 流水 %d" % [int(detail.get("restored", 0)), ev_rest])
		if not pl.is_empty():
			for k in [["money", ev_money], ["spent", ev_spent], ["restored", ev_rest]]:
				if int(pl[k[0]]) != int(k[1]):
					diff.append("复演 %s %d != 流水 %d" % [k[0], int(pl[k[0]]), int(k[1])])
	var order: Array = []
	for e in tl:
		order.append(String(e["sig"]))
	var depleted_after := run.vitality != null and run.vitality.is_depleted()
	return {"ok": ok, "refused": not ok, "pending_kept": not ok and ev.pending == pend_before, "timeline": tl, "order": order,
		"event_flows": event_flows, "wait_flows": wait_flows, "detail": detail, "plan": pl, "diff": diff, "defeats": defeats, "resolved": resolved,
		"over": run.events.over, "depleted": depleted_after, "defeat_reasons": reasons,
		"defeat_ok": reasons.count("vitality_depleted") == (1 if depleted_after and ok else 0),
		"before": {"balance": bal0, "vit": vit0}, "after": {"balance": run.wallet.balance if run.wallet != null else 0, "vit": run.vitality.current if run.vitality != null else 0}}


## 直接调用后果（不经 choose）：新开一份 EventContext 挂同一钱包、体力，逐条 apply。不发 NodeEvents 的信号、不判战败、不耗时。
static func direct(outcomes: Array, wallet: Wallet, vit: Vitality) -> Dictionary:
	var ctx := EventContext.new()
	ctx.wallet = wallet
	ctx.vitality = vit
	ctx.node = MapNode.new()
	var flows: Array = []
	var on_w := func(balance: int, delta: int, _r: StringName) -> void: flows.append(["wallet", delta, balance])
	var on_v := func(current: int, _m: int, delta: int, _r: StringName) -> void: flows.append(["vitality", delta, current])
	if wallet != null:
		wallet.changed.connect(on_w)
	if vit != null:
		vit.changed.connect(on_v)
	for o in outcomes:
		(o as EventOutcome).apply(ctx)
	if wallet != null:
		wallet.changed.disconnect(on_w)
	if vit != null:
		vit.changed.disconnect(on_v)
	return {"detail": ctx.detail(), "flows": flows, "wait_pending": ctx.wait_actions, "depleted": vit != null and vit.is_depleted()}
