## MOD-309 连续事件：从前一项执行到下一事件等待选择的明细与核对。只读原 NextEvent / NextEventRandom.apply 与
## NodeEvents.choose / _after_option / def_by_id / resource_variant / set_pending；不代选下一项，不改事件定义。
##
## 原流程：choose 在一份新上下文（原 _event_ctx，随机数 = 这个点的 "event" 种子）上先跑 locked_reason，再按后果顺序 apply ——
## NextEvent 写固定目标，NextEventRandom 把键按 Ids.sort 排好、权重取 max(0, w) 求和、randf() × 和逐个减，减到 ≤ 0 的那个。
## 后面的接续后果覆盖前面的。_after_option 里 fled / 搜索循环离开 / jimie_ascend / extract / open_safe / revisit 排在接事件前面，
## 有它们就不接；目标找不到定义（def_by_id 为空）就不接、往下走（开搜索 / 开店 / 开战 / 照常 / 标用过）。接上 = set_pending(同点, 下一事件, 原类型)。
##
## 这里的抽取在现造的上下文上照原次序跑接续后果的 apply（它们只写上下文），本局随机数不动。
class_name Mod309Chain
extends RefCounted

## 原流程里会用 ctx.rng 的其他后果：排在随机接续前面时目标只能标「不确定」
const RNG_USERS := ["LoseItem", "GiveRandomItem", "RefillAmmo"]
## _after_option 里排在接事件前面、会提前 return 的
const EARLY := {"FleeEncounter": "flee", "JimieAscend": "jimie_ascend", "ExtractOutcome": "extract", "OpenSafe": "open_safe",
	"RevisitLater": "revisit"}


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


## 一条随机接续的权重表：照原排序（Ids.sort）、非负权重、占比与累计区间
static func table(o: NextEventRandom) -> Dictionary:
	var keys: Array = o.events.keys()
	Ids.sort(keys)
	var rows: Array = []
	var total := 0.0
	for k in keys:
		total += maxf(0.0, float(o.events[k]))
	var acc := 0.0
	for k in keys:
		var w := maxf(0.0, float(o.events[k]))
		rows.append({"id": String(k), "raw": o.events[k], "weight": w, "share": w / total if total > 0.0 else 0.0,
			"from": acc / total if total > 0.0 else 0.0, "to": (acc + w) / total if total > 0.0 else 0.0})
		acc += w
	var why := ""
	if keys.is_empty():
		why = "empty"
	elif total <= 0.0:
		why = "all_nonpositive"
	return {"rows": rows, "total": total, "why": why, "order": keys.map(func(k: Variant) -> String: return String(k))}


## 在 [param rng] 上照原 apply 抽一次（不碰本局）：{"pick", "roll", "u"}。rng 为 null = 原样 roll 0
static func draw(o: NextEventRandom, rng: RandomNumberGenerator) -> Dictionary:
	var t := table(o)
	if String(t["why"]) != "":
		return {"pick": "", "roll": -1.0, "u": -1.0, "why": t["why"]}
	var u := rng.randf() if rng != null else 0.0
	var roll := u * float(t["total"])
	var left := roll
	var pick := String(t["order"][-1])
	for r in t["rows"]:
		left -= float(r["weight"])
		if left <= 0.0:
			pick = String(r["id"])
			break
	return {"pick": pick, "roll": roll, "u": u, "why": "", "weight": float(o.events.get(pick, o.events.get(StringName(pick), 0.0)))}


static func _has_def(events: NodeEvents, id: StringName) -> String:
	if id == &"":
		return "none"
	if events.event_defs.has(id) or events.extra_defs.has(id):
		return "ok"
	if String(id).contains(NodeEvents.RESOURCE_SUFFIX):
		return "resource"     # 读档回来 def_by_id 现合成
	return "missing"


## 这一刻的指纹：挂起内容、选项、点、种子、点状态与行动钟
static func stamp(events: NodeEvents, i: int) -> String:
	var node := events.pending_node()
	if node == null:
		return ""
	var t := events.travel
	return str(hash("%s|%d|%d|%d|%d|%d" % [JSON.stringify(events.pending), i, node.id, node.content_seed, int(node.state),
		t.clock.total if t != null and t.clock != null else -1]))


## 挂起事件第 [param i] 个选项的接续明细
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var steps: Array = []
	var early: Array = []
	var exact := true
	var seen_random := false
	var wait := 0
	for k in opt.outcomes.size():
		var o: Variant = opt.outcomes[k]
		var name := _kind(o)
		var row := {"at": k, "kind": name}
		if o is NextEvent:
			row["target"] = String((o as NextEvent).event)
		elif o is NextEventRandom:
			row["table"] = table(o)
			seen_random = true
		elif o is PassTime:
			wait += maxi(0, (o as PassTime).actions)
		if RNG_USERS.has(name) and not seen_random:
			exact = false
		if EARLY.has(name):
			early.append(EARLY[name])
		steps.append(row)
	var chained := steps.any(func(r: Dictionary) -> bool: return r.has("target") or r.has("table"))
	var out := {"ok": true, "why": "" if chained else "no_followup", "event": String(def.id), "option": i, "node": node.id,
		"type": String(events.pending.get("type", String(node.type))), "steps": steps, "exact": exact, "wait": wait,
		"stamp": stamp(events, i)}
	var ctx := events._event_ctx(node)
	var lr := opt.locked_reason(ctx)
	out["locked"] = lr
	# 照 choose：同一份上下文 locked_reason 之后按后果顺序；只跑接续（与传送选点 —— 它在 locked_reason 里也抽）
	var target := &""
	for k in opt.outcomes.size():
		var o: Variant = opt.outcomes[k]
		if o is NextEventRandom:
			var d := draw(o, ctx.rng)
			steps[k]["draw"] = d
			if String(d["pick"]) != "":
				target = StringName(String(d["pick"]))
		elif o is NextEvent:
			target = (o as NextEvent).event
		elif o is Teleport:
			(o as Teleport).pick(ctx)     # 原 apply 也在这份上下文上抽一次
	out["next_rand"] = ctx.rng.randi() if ctx.rng != null else -1
	out["target"] = String(target)
	var has := _has_def(events, target)
	out["def"] = has
	var blocks: Array = []
	if lr != "":
		blocks.append("locked")
	blocks.append_array(early)
	if bool(events.pending.get("search_stage", false)) and not steps.any(func(r: Dictionary) -> bool: return String(r["kind"]) == "OpenSearch") \
			and events.current_search != null and events.current_search.active:
		blocks.append("search_leave")
	if target != &"" and has != "ok" and has != "resource":
		blocks.append("missing_def")
	if target == &"" and chained:
		blocks.append("no_target")
	out["blocks"] = blocks
	out["chains"] = target != &"" and blocks.is_empty()
	out["hunter_risk"] = wait > 0
	if out["chains"]:
		var nd := events.def_by_id(target)
		var shown := events.resource_variant(node, nd)
		out["next"] = {"node": node.id, "event": String(shown.id), "type": out["type"]}
	return out


static func _bag(run_events: NodeEvents) -> Dictionary:
	var w := run_events.wallet
	return {"money": w.balance if w != null else 0, "board": run_events.board.item_count() if run_events.board != null else 0,
		"ground": run_events.storage.item_count() if run_events.storage != null else 0,
		"clock": run_events.travel.clock.total if run_events.travel != null and run_events.travel.clock != null else 0}


## 原 choose 走一次，前后量：挂起内容、event_pending / option_chosen 各几次、点用过没有、钱物与行动钟变化。
## [param ticket] 非空时先对指纹；[param cfg] 关 / 非布尔：直接原 choose
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod309Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var node := events.pending_node()
	var b0 := _bag(events)
	var shown: Array = []
	var chosen: Array = []
	var cp := func(_n: MapNode, d: EventDef) -> void: shown.append(String(d.id))
	var cc := func(_n: MapNode, o: EventOption) -> void: chosen.append(o.label_for())
	events.event_pending.connect(cp)
	events.option_chosen.connect(cc)
	var ok := events.choose(i)
	events.event_pending.disconnect(cp)
	events.option_chosen.disconnect(cc)
	var b1 := _bag(events)
	var r := {"ok": ok, "why": "", "look": lk, "shown": shown, "chosen": chosen.size(), "pending": events.pending.duplicate(true),
		"delta": {"money": b1["money"] - b0["money"], "board": b1["board"] - b0["board"], "ground": b1["ground"] - b0["ground"],
			"clock": b1["clock"] - b0["clock"]}, "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if b1 != b0:
			diff.append("禁选却动了钱物或行动钟")
		r["why"] = "locked"
		return r
	if chosen.size() != 1:
		diff.append("option_chosen %d 次" % chosen.size())
	if bool(lk["chains"]):
		var want: Dictionary = lk["next"]
		var got := {"node": int(events.pending.get("node", -1)), "event": String(events.pending.get("event", "")), "type": String(events.pending.get("type", ""))}
		if events.pending.has("hunter"):
			r["why"] = "hunter"     # 等待步里猎手追上来：选项挂起，之后 resume_held_option 接
		else:
			if got != want:
				diff.append("挂起 %s != 明细 %s" % [JSON.stringify(got), JSON.stringify(want)])
			if shown != [String(want["event"])]:
				diff.append("event_pending %s != [%s]" % [str(shown), String(want["event"])])
			if node != null and node.is_visited():
				diff.append("接了下一事件，点却标了用过")
	else:
		if shown.has(String(lk["target"])) and String(lk["target"]) != "":
			diff.append("明细说不接，却挂起了 %s" % String(lk["target"]))
	return r
