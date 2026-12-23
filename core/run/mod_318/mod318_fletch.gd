## MOD-318 休息点削箭：逐捆补充与次数。只读原 RefillAmmo.apply、Fletching.is_bundle / short_of、AmmoToRefill / RestPartUnused 与
## NodeEvents.choose / settle_rest；区别于营地付费补箭（Fletching.cost_of）与 MOD-143 的整点状态，不改宿主。
##
## 原流程：apply 先写 content.used_fletch（不管补没补到）；没棋盘就停。棋盘上逐件（items() 顺序）：不是箭捆或不缺的跳过；
## 每捆掷一次 randf_range(min(lo, hi), max(lo, hi))，加 = clamp(ceil(满捆 × 百分比 / 100), 1, 缺口)；补满了把余量键 charges 去掉。
## 每补一捆记一行日志；补到了才 board.touch()（棋盘通知一次）。地上的箭捆不补、也不算正式条件里的「有没满的箭」。
class_name Mod318Fletch
extends RefCounted

## 原流程里会用 ctx.rng 的其他后果：排在削箭前面时逐捆掷数只能标「不确定」
const RNG_OTHERS := ["LoseItem", "GiveRandomItem", "NextEventRandom", "Teleport"]


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


## 逐件：在哪、是不是箭捆、满捆、余量、缺口、有没有余量键
static func rows(board: ItemContainer, storage: ItemContainer) -> Array:
	var out: Array = []
	for pair in [[board, "board"], [storage, "ground"]]:
		var c: ItemContainer = pair[0]
		if c == null:
			continue
		for raw in c.items():
			var inst := raw as ItemInstance
			var bundle := Fletching.is_bundle(inst)
			out.append({"uid": inst.uid, "id": String(inst.def.id), "where": pair[1], "bundle": bundle,
				"full": inst.def.wear.max_charges if bundle else 0, "charges": inst.charges(), "short": Fletching.short_of(inst),
				"has_key": inst.state.has(WearProfile.CHARGES_KEY)})
	return out


## 照原 apply 在 [param rng]（副本）上逐捆复演：{"rows": [{uid, full, before, short, pct, add, after, key_after}], "any"}
static func plan(o: RefillAmmo, board: ItemContainer, rng: RandomNumberGenerator) -> Dictionary:
	var lo := mini(o.min_percent, o.max_percent)
	var hi := maxi(o.min_percent, o.max_percent)
	var out: Array = []
	if board == null:
		return {"rows": out, "any": false, "lo": lo, "hi": hi, "why": "no_board"}
	for raw in board.items():
		var inst := raw as ItemInstance
		var short := Fletching.short_of(inst)
		if short <= 0:
			continue
		var full := inst.def.wear.max_charges
		var pct := rng.randf_range(lo, hi)
		var add := clampi(ceili(full * pct / 100.0), 1, short)
		var after := inst.charges() + add
		out.append({"uid": inst.uid, "id": String(inst.def.id), "full": full, "before": inst.charges(), "short": short, "pct": pct,
			"raw": ceili(full * pct / 100.0), "add": add, "after": after, "key_after": after < full})
	return {"rows": out, "any": not out.is_empty(), "lo": lo, "hi": hi, "why": "" if not out.is_empty() else "nothing_short"}


## 挂起事件第 [param i] 个选项的削箭明细（新上下文、随机数副本，本局不动）
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var refill: RefillAmmo = null
	var exact := true
	var wait := 0
	for o in opt.outcomes:
		if o is RefillAmmo and refill == null:
			refill = o
		elif o is PassTime:
			wait += maxi(0, (o as PassTime).actions)
		elif RNG_OTHERS.has(_kind(o)) and refill == null:
			exact = false
	if refill == null:
		return {"ok": false, "why": "no_fletch"}
	var ctx := events._event_ctx(node)
	var lr := opt.locked_reason(ctx)
	var rng := RandomNumberGenerator.new()
	rng.seed = ctx.rng.seed
	rng.state = ctx.rng.state
	var p := plan(refill, ctx.board, rng)
	return {"ok": true, "why": "", "event": String(def.id), "option": i, "node": node.id, "locked": lr, "exact": exact, "wait": wait,
		"used_fletch": NodeEvents.rest_part_used(node, &"fletch"), "rows": rows(events.board, events.storage), "plan": p,
		"next_rand": rng.randi(), "stamp": str(hash("%s|%d|%s|%s" % [JSON.stringify(events.pending), i, JSON.stringify(rows(events.board, events.storage)), str(node.content.get("used_fletch", false))]))}


static func _charges(events: NodeEvents) -> Dictionary:
	var out := {}
	for r in rows(events.board, events.storage):
		out[int(r["uid"])] = [int(r["charges"]), bool(r["has_key"]), String(r["where"])]
	return out


## 原 choose 走一次，核：每捆实增 = 明细、补满的余量键去掉、地上不动、日志行数、棋盘通知一次、used_fletch 写上
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod318Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var node := events.pending_node()
	var before := _charges(events)
	var notes := [0]
	var cn := func() -> void: notes[0] += 1
	if events.board != null:
		events.board.changed.connect(cn)
	var details: Array = []
	var cd := func(_n: MapNode, _o: StringName, d: Dictionary) -> void: details.append(d.duplicate(true))
	events.event_resolved.connect(cd)
	var ok := events.choose(i)
	events.event_resolved.disconnect(cd)
	if events.board != null:
		events.board.changed.disconnect(cn)
	var after := _charges(events)
	var r := {"ok": ok, "why": "", "look": lk, "notes": notes[0], "log": details[0].get("log", []) if not details.is_empty() else [], "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if after != before:
			diff.append("禁选却补了箭")
		if bool(node.content.get("used_fletch", false)) != bool(lk["used_fletch"]):
			diff.append("禁选却动了 used_fletch")
		r["why"] = "locked"
		return r
	if not bool(lk["exact"]):
		r["why"] = "inexact"
	var want := {}
	for p in lk["plan"]["rows"]:
		want[int(p["uid"])] = p
	for uid in before:
		var b: Array = before[uid]
		var a: Array = after.get(uid, [-99, false, ""])
		if want.has(uid):
			var p: Dictionary = want[uid]
			if bool(lk["exact"]) and int(a[0]) != int(p["after"]):
				diff.append("uid %d 补到 %d != 明细 %d" % [uid, int(a[0]), int(p["after"])])
			if bool(a[1]) != bool(p["key_after"]) and bool(lk["exact"]):
				diff.append("uid %d 余量键 %s != 明细" % [uid, str(a[1])])
		elif a != b:
			diff.append("uid %d（%s）不该动却动了" % [uid, String(b[2])])
	r["fletched"] = (lk["plan"]["rows"] as Array).size()
	if not bool(node.content.get("used_fletch", false)):
		diff.append("没写 used_fletch")
	if bool(lk["plan"]["any"]) and notes[0] < 1:
		diff.append("补到了却没有棋盘通知")
	if not bool(lk["plan"]["any"]) and notes[0] > 0:
		diff.append("没补却发了棋盘通知")
	r["log_lines"] = (r["log"] as Array).size()
	return r


## 直接调后果（绕过正式禁选）：在 [param ctx] 上原 apply 一次，与同随机数副本的复演对照
static func direct(o: RefillAmmo, ctx: EventContext) -> Dictionary:
	var rng: RandomNumberGenerator = null
	if ctx.rng != null:
		rng = RandomNumberGenerator.new()
		rng.seed = ctx.rng.seed
		rng.state = ctx.rng.state
	var p := plan(o, ctx.board, rng if rng != null else RandomNumberGenerator.new())
	var used0 := ctx.node != null and bool(ctx.node.content.get("used_fletch", false))
	var n0 := ctx.log.size()
	o.apply(ctx)
	var diff: Array = []
	if ctx.board != null:
		for row in p["rows"]:
			for raw in ctx.board.items():
				var inst := raw as ItemInstance
				if inst.uid == int(row["uid"]) and inst.charges() != int(row["after"]) and rng != null:
					diff.append("uid %d 补到 %d != 明细 %d" % [inst.uid, inst.charges(), int(row["after"])])
	var same_next := rng == null or ctx.rng.randi() == rng.randi()
	if not same_next:
		diff.append("下一随机值不同")
	return {"plan": p, "used_before": used0, "used_after": ctx.node != null and bool(ctx.node.content.get("used_fletch", false)),
		"log_added": ctx.log.size() - n0, "diff": diff}
