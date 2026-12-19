## MOD-583 一次高耗时操作跨过侵蚀预警 / 推进点前的代价提示：确认前读 ActionPreview（of / waiting / lines）与玩家看得见的文字，
## 再从同一起点执行，记侵蚀推进、预警、各点结算的信号顺序与实际损失，逐项分「确定损失 / 概率提示 / 余额或体力截断 / 随机命中」。
## 重复预览前后比存档文本与随机流计数，不得变。只读宿主；执行与界面文字由测试 / 工具传入（逻辑层不认界面）。
class_name Mod583Cost
extends RefCounted


static func look(c: Mod583Config) -> Dictionary:
	return {"why": c.why()}


#region 读数
static func field(run: RunState) -> ErosionField:
	return run.travel.retained_erosion if run != null and run.travel != null else null


static func eclock(run: RunState) -> int:
	return run.module_actions(&"erosion", run.travel.clock.total)


## 此刻的账：行动时钟、侵蚀时钟、已侵蚀档、下次推进点、离推进还差、预警过哪一档、体力、余额、倒计时已扣、随身道具侵蚀层数、随机流计数
static func snap(run: RunState) -> Dictionary:
	var f := field(run)
	var cd := CountdownModule.of(run)
	var layers := {}
	if run.board != null:
		for inst in run.board.items():
			var n := ItemErosion.count(inst)
			if n > 0:
				layers[inst.uid] = n
	return {"clock": run.travel.clock.total, "eclock": eclock(run), "at": run.travel.current_id,
		"bands": f.eroded_bands if f != null else -1, "next_at": f.next_at_action if f != null else -1,
		"left": (f.next_at_action - eclock(run)) if f != null and not f.is_total() else -1, "total": f != null and f.is_total(),
		"warned_for": int(f.to_dict()["warned_for"]) if f != null else -1,
		"vit": run.vitality.current if run.vitality != null else -1, "money": run.wallet.balance if run.wallet != null else -1,
		"countdown": cd.spent_at(run.travel.clock.total) if cd != null and cd.has_countdown() else -1,
		"items": run.board.items().size() if run.board != null else 0, "layers": layers, "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


## 存档文本的指纹（含随机流计数）
static func fingerprint(run: RunState) -> int:
	return RunSave.to_text(run).hash()
#endregion


#region 预览
## 预览 [param times] 次（玩家悬停 / 看选项会反复算）：结果、浮窗文字、前后存档与随机流是否没动
static func preview(run: RunState, path: Array[int], wait: int = 0, times: int = 3) -> Dictionary:
	var fp0 := fingerprint(run)
	var rng0 := JSON.stringify(run.rng.to_dict()) if run.rng != null else ""
	var p := {}
	var same := true
	for i in times:
		var q := ActionPreview.waiting(run, wait) if wait > 0 else ActionPreview.of(run, path)
		if i > 0 and str(q) != str(p):
			same = false
		p = q
	return {"p": p, "text": ActionPreview.lines(p), "repeat_same": same, "save_same": fingerprint(run) == fp0,
		"rng_same": (JSON.stringify(run.rng.to_dict()) if run.rng != null else "") == rng0}
#endregion


#region 执行与信号
## 接这一次操作里的信号（按发出顺序）：行动钟推进、侵蚀推进、预警、各点结算、走到、原地耗时
class Rec:
	extends RefCounted
	var run: RunState = null
	var events: Array[Dictionary] = []
	var _conns: Array = []

	func start(p_run: RunState) -> void:
		run = p_run
		var f := Mod583Cost.field(run)
		_hook(run.travel.clock.advanced, func(total: int, delta: int) -> void: events.append({"kind": "clock", "total": total, "delta": delta}))
		if f != null:
			_hook(f.advanced, func(b: int) -> void: events.append({"kind": "advance", "band": b, "eclock": Mod583Cost.eclock(run)}))
			_hook(f.warned, func(b: int, left: int) -> void: events.append({"kind": "warn", "band": b, "left": left}))
			_hook(f.applied, func(n: MapNode, d: Dictionary) -> void: events.append({"kind": "settle", "node": n.id, "depth": int(d["depth"]), "total": bool(d["total"]),
				"vit": int(d["vitality"]), "money": int(d["money"]), "lost": (d["items"] as Array).duplicate(), "eroded": (d["eroded"] as Array).duplicate(true), "log": (d["log"] as Array).duplicate()}))
		_hook(run.travel.moved, func(intent: MoveIntent, first: bool) -> void: events.append({"kind": "moved", "to": intent.to_id, "first": first}))
		_hook(run.travel.waited, func(n: int) -> void: events.append({"kind": "waited", "actions": n}))

	func _hook(sig: Signal, cb: Callable) -> void:
		sig.connect(cb)
		_conns.append([sig, cb])

	func stop() -> void:
		for c in _conns:
			if (c[0] as Signal).is_connected(c[1]):
				(c[0] as Signal).disconnect(c[1])
		_conns.clear()


## 从此刻起执行 [param exec]（玩家的操作，由调用方给），前后对账。[param pre] = [method preview] 的结果
static func run_op(run: RunState, pre: Dictionary, exec: Callable) -> Dictionary:
	var before := snap(run)
	var rec := Rec.new()
	rec.start(run)
	var ok: Variant = exec.call()
	rec.stop()
	var after := snap(run)
	return {"ok": ok, "before": before, "after": after, "events": rec.events, "pre": pre, "rows": compare(pre.get("p", {}), before, after, rec.events)}


## 信号顺序的短串（clock / advance / warn / settle / moved / waited）
static func order(events: Array) -> String:
	var out: Array[String] = []
	for e: Dictionary in events:
		match String(e["kind"]):
			"clock": out.append("钟+%d" % int(e["delta"]))
			"advance": out.append("推进%d" % int(e["band"]))
			"warn": out.append("预警%d剩%d" % [int(e["band"]), int(e["left"])])
			"settle": out.append("结算@%d深%d" % [int(e["node"]), int(e["depth"])])
			"moved": out.append("到%d" % int(e["to"]))
			"waited": out.append("待%d" % int(e["actions"]))
	return "→".join(out)
#endregion


#region 对账
## 逐项：{item, kind（确定 / 概率 / 截断 / 随机命中 / 时间）, pred, actual, ok}
static func compare(p: Dictionary, before: Dictionary, after: Dictionary, events: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if p.is_empty():
		out.append({"item": "预览", "kind": "—", "pred": "空（走不通 / 不在图上）", "actual": "", "ok": false})
		return out
	var vit := 0
	var money := 0
	var settles := 0
	var eroded: Array = []
	var lost: Array = []
	var none_log := false
	var advances := 0
	var warns: Array = []
	for e: Dictionary in events:
		match String(e["kind"]):
			"settle":
				settles += 1
				vit += int(e["vit"])
				money += int(e["money"])
				eroded.append_array(e["eroded"])
				lost.append_array(e["lost"])
				none_log = none_log or (e["log"] as Array).has(UiText.t("erosion.item_none"))
			"advance":
				advances += 1
			"warn":
				warns.append(int(e["band"]))
	var dclock := int(after["clock"]) - int(before["clock"])
	out.append({"item": "行动点", "kind": "时间", "pred": int(p[ActionPreview.ACTIONS]), "actual": dclock, "ok": int(p[ActionPreview.ACTIONS]) == dclock})
	if int(p[ActionPreview.COUNTDOWN]) >= 0:
		var dcd := int(after["countdown"]) - int(before["countdown"])
		out.append({"item": "倒计时", "kind": "时间", "pred": int(p[ActionPreview.COUNTDOWN]), "actual": dcd, "ok": int(p[ActionPreview.COUNTDOWN]) == dcd})
	out.append({"item": "侵蚀推进", "kind": "时间", "pred": "（预览不给）", "actual": "%d 档（%d→%d）" % [advances, int(before["bands"]), int(after["bands"])], "ok": true})
	out.append({"item": "预警", "kind": "时间", "pred": "（预览不给）", "actual": ",".join(warns.map(func(b: int) -> String: return str(b))) if not warns.is_empty() else "无", "ok": true})
	var pv := int(p[ActionPreview.VITALITY])
	var vit_cut := pv > 0 and pv == int(before["vit"])
	out.append({"item": "体力", "kind": "截断" if vit_cut else "确定", "pred": pv, "actual": vit, "ok": pv == vit})
	if int(p[ActionPreview.VITALITY_MAYBE]) > 0:
		out.append({"item": "体力（可能）", "kind": "概率", "pred": int(p[ActionPreview.VITALITY_MAYBE]), "actual": vit - pv, "ok": vit - pv >= 0 and vit - pv <= int(p[ActionPreview.VITALITY_MAYBE])})
	var pm := int(p[ActionPreview.MONEY])
	var pmm := int(p[ActionPreview.MONEY_MAYBE])
	var money_cut := (pm + pmm) > 0 and (pm + pmm) == int(before["money"])
	out.append({"item": "金币", "kind": "截断" if money_cut and pm > 0 else "确定", "pred": pm, "actual": str(money) if pmm == 0 else "（与可能合计）%d" % money, "ok": pmm > 0 or pm == money})
	if pmm > 0:
		out.append({"item": "金币（可能）", "kind": "截断" if money_cut else "概率", "pred": pmm, "actual": money - pm, "ok": money - pm >= 0 and money - pm <= pmm})
	var pl := int(p[ActionPreview.ITEM_LAYER])
	var names: Array[String] = []
	for d: Dictionary in eroded:
		names.append("%s %d/%d%s" % [d["name"], int(d["count"]), int(d["limit"]), "（毁）" if bool(d["destroyed"]) else ""])
	out.append({"item": "道具侵蚀", "kind": "确定" if pl == 2 else ("概率" if pl == 1 else "—"), "pred": ["不会", "可能", "一定"][pl],
		"actual": ("、".join(names) if not names.is_empty() else ("没有可侵蚀的道具" if none_log else "无")), "ok": (pl == 2) == (not names.is_empty()) or pl == 1})
	if not names.is_empty():
		out.append({"item": "侵蚀了哪件", "kind": "随机命中", "pred": "不说", "actual": "、".join(names), "ok": true})
	var pd := int(p[ActionPreview.ITEM_LOSS])
	var destroyed := lost.size()
	for d: Dictionary in eroded:
		destroyed += int(bool(d["destroyed"]))
	out.append({"item": "道具毁坏", "kind": "确定" if pd == 2 else ("概率" if pd == 1 else "—"), "pred": ["不会", "可能", "一定"][pd], "actual": destroyed, "ok": (pd == 0) == (destroyed == 0) or pd == 1})
	out.append({"item": "结算次数", "kind": "时间", "pred": "（预览不给；按 %d 个落点算）" % maxi(1, int(p[ActionPreview.STEPS])), "actual": settles, "ok": true})
	return out


static func mismatches(rows: Array) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows:
		if not bool(r["ok"]):
			out.append("%s 预 %s 实 %s" % [r["item"], str(r["pred"]), str(r["actual"])])
	return out
#endregion


#region 布置（测试安排，记录里分列）
## 来回走的邻点（先标走过，不触发点事件）
static func partner(run: RunState) -> int:
	var a := run.travel.current_id
	var best := -1
	for id in run.travel.available_moves():
		if MapNavigator.resolve_step(run.map, id, a) != null and (best < 0 or id < best):
			best = id
	if best >= 0:
		run.travel.mark_visited(best)
	return best


## 来回走到侵蚀时钟恰为 [param target]（走真实一步；免费步不推钟照走）。[param step] = 玩家走一步（调用方给）。返回到没到
static func walk_clock_to(run: RunState, target: int, step: Callable, limit: int = 400) -> bool:
	var back := run.travel.current_id
	var to := partner(run)
	if to < 0:
		return false
	for i in limit:
		if eclock(run) >= target or run.is_over():
			break
		var at := run.travel.current_id
		var nxt := to if at == back else back
		var q := ActionPreview.of(run, [nxt] as Array[int])
		if q.is_empty() or eclock(run) + int(q[ActionPreview.ACTIONS]) > target:
			break
		if not bool(step.call(nxt)):
			return false
	return eclock(run) == target


## 人为高价边：把脚下到 [param to] 那条路的行动点改成 [param cost]（真实图上改，测试安排）
static func price_edge(run: RunState, to: int, cost: int) -> bool:
	var e := MapNavigator.edge_for_step(run.map, run.travel.current_id, to)
	if e == null:
		return false
	e.action_cost = cost
	return true


## 侵蚀机制换成副本再改（不动共享资源）：[param mutate] 拿副本动手
static func own_mechanic(run: RunState, mutate: Callable) -> void:
	var f := field(run)
	var m := f.mechanic.duplicate(true) as ErosionMechanic
	mutate.call(m)
	f.mechanic = m
#endregion
