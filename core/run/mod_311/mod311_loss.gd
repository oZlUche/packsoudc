## MOD-311 事件交物：选项预告与实际失去的实例。只读原 LoseItem.preview / _choose / apply、EventContext.takeable / containers、
## ItemPick.candidates / choose 与 NodeEvents.option_params / choose；不改物品、不推进本局随机数、不改献祭计分。
##
## 原流程：apply 一共 count 轮，每轮重新 _choose —— 候选 = 棋盘 / 地上（看 where）里的每一件（指定品只认 id，其余按含包开关），
## 再滤掉锁定、独一、（不含包时）包；随机掷一次 randi_range，最值钱 / 最不值钱严格比大小、并列取先列的（棋盘在地上前面），指定品取第一件。
## 挑中的从原容器 remove，拿到才记进 items_lost（名字）；拿不到（棋盘上非空的包会被拒）这一轮白过，下一轮照挑。
## preview 只对确定的挑法给首件，随机返回 null —— option_params 的 {lose_name} 这时写「没有能拿走的」。
class_name Mod311Loss
extends RefCounted

const PICKS := ["random", "most", "least", "by_id"]
const WHERE := ["board", "ground", "both"]
## 原流程里会用 ctx.rng 的其他后果（排在交物前面时随机挑只能标「不确定」）。传送选点、随机接续另在下面照原样抽
const RNG_OTHERS := ["GiveRandomItem", "RefillAmmo"]


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


static func _where_of(c: ItemContainer, ctx: EventContext) -> String:
	return "board" if c == ctx.board else "ground"


## 逐件：在不在候选里、为什么不在（wrong_id / bag / locked / unique）
static func rows(lose: LoseItem, ctx: EventContext) -> Array:
	var out: Array = []
	for c in ctx.containers(int(lose.where)):
		for inst in (c as ItemContainer).items():
			var it := inst as ItemInstance
			var why := ""
			if lose.pick == LoseItem.Pick.BY_ID and it.def.id != lose.item:
				why = "wrong_id"
			elif lose.pick != LoseItem.Pick.BY_ID and not lose.include_bags and it.def.is_bag:
				why = "bag"
			elif it.is_locked_by_player():
				why = "locked"
			elif it.def.has_tag(&"unique"):
				why = "unique"
			elif not lose.include_bags and it.def.is_bag:
				why = "bag"
			out.append({"uid": it.uid, "id": String(it.def.id), "where": _where_of(c, ctx), "value": ItemValue.of(it.def), "why": why})
	return out


## 这一件在原容器里会不会被 remove 拒：棋盘上非空的包（[param gone] 里已经拿走的内容物不算）
static func _refused(c: ItemContainer, inst: ItemInstance, gone: Dictionary) -> bool:
	if not (c is GridInventory):
		return false
	var g := c as GridInventory
	if not g.acts_as_bag(inst.def):
		return false
	for uid in g.contents_of(inst.uid):
		if not gone.has(uid):
			return true
	return false


## 逐轮复演一条 LoseItem：照原 _choose（同候选、同过滤、同 ItemPick.choose）在 [param rng]（副本）上挑，[param gone] 记已拿走的 UID
static func plan(lose: LoseItem, ctx: EventContext, rng: RandomNumberGenerator, gone: Dictionary) -> Dictionary:
	var rounds: Array = []
	for r in maxi(0, lose.count):
		var cands: Array = []
		if lose.pick == LoseItem.Pick.BY_ID:
			for c in ctx.containers(int(lose.where)):
				for inst in (c as ItemContainer).items():
					if (inst as ItemInstance).def.id == lose.item:
						cands.append({"inst": inst, "from": c})
		else:
			cands = ItemPick.candidates(ctx.containers(int(lose.where)), lose.include_bags)
		cands = cands.filter(func(x: Dictionary) -> bool:
			return not gone.has((x["inst"] as ItemInstance).uid) and EventContext.takeable(x["inst"] as ItemInstance, lose.include_bags))
		if cands.is_empty():
			rounds.append({"round": r, "uid": -1, "why": "none", "cands": 0})
			break     # 原 apply：挑不到就 return
		var ch := ItemPick.choose(cands, int(lose.pick), rng)
		var inst := ch["inst"] as ItemInstance
		var from := ch["from"] as ItemContainer
		var refused := _refused(from, inst, gone)
		rounds.append({"round": r, "uid": inst.uid, "id": String(inst.def.id), "name": Names.of(inst.def), "where": _where_of(from, ctx),
			"value": ItemValue.of(inst.def), "cands": cands.size(), "why": "refused" if refused else ""})
		if not refused:
			gone[inst.uid] = true
	var lost: Array = rounds.filter(func(x: Dictionary) -> bool: return int(x["uid"]) >= 0 and String(x["why"]) == "")
	return {"pick": PICKS[int(lose.pick)], "where": WHERE[int(lose.where)], "count": lose.count, "include_bags": lose.include_bags,
		"item": String(lose.item), "rounds": rounds, "lost": lost.map(func(x: Dictionary) -> int: return int(x["uid"])),
		"names": lost.map(func(x: Dictionary) -> String: return String(x["name"])), "short": maxi(0, lose.count) - lost.size()}


static func _uids(events: NodeEvents) -> Dictionary:
	var out := {}
	for c in [events.board, events.storage]:
		if c == null:
			continue
		for inst in (c as ItemContainer).items():
			out[(inst as ItemInstance).uid] = "board" if c == events.board else "ground"
	return out


## 指纹：挂起事件、选项、两处的 UID 与位置、锁定状态
static func stamp(events: NodeEvents, i: int) -> String:
	var node := events.pending_node()
	if node == null:
		return ""
	var parts: Array = []
	for c in [events.board, events.storage]:
		if c == null:
			continue
		for inst in (c as ItemContainer).items():
			var it := inst as ItemInstance
			parts.append("%d:%s:%d" % [it.uid, String(it.def.id), int(it.is_locked_by_player())])
	return str(hash("%s|%d|%d|%d|%s" % [JSON.stringify(events.pending), i, node.id, node.content_seed, ",".join(parts)]))


## 挂起事件第 [param i] 个选项的交物明细
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var loses: Array = opt.outcomes.filter(func(o: Variant) -> bool: return o is LoseItem)
	if loses.is_empty():
		return {"ok": false, "why": "no_loss", "stamp": stamp(events, i)}
	var params := events.option_params(i)
	var out := {"ok": true, "why": "", "event": String(def.id), "option": i, "node": node.id, "stamp": stamp(events, i),
		"lose_name": String(params.get("lose_name", "")), "label": opt.label, "losses": []}
	# 预告：原 preview（一份新上下文）
	var pctx := events._event_ctx(node)
	var pv := (loses[0] as LoseItem).preview(pctx)
	out["preview_uid"] = pv.uid if pv != null else -1
	# 实拿：照 choose —— 新上下文先 locked_reason，再按后果顺序；随机数用副本（照原次序也让传送 / 随机接续先抽）
	var ctx := events._event_ctx(node)
	var lr := opt.locked_reason(ctx)
	out["locked"] = lr
	var rng := RandomNumberGenerator.new()
	rng.seed = ctx.rng.seed
	rng.state = ctx.rng.state
	var exact := true
	var gone := {}
	for o in opt.outcomes:
		var k := _kind(o)
		if o is LoseItem:
			var p := plan(o, ctx, rng, gone)
			p["rows"] = rows(o, ctx)
			p["exact"] = exact or (o as LoseItem).pick != LoseItem.Pick.RANDOM
			out["losses"].append(p)
		elif o is Teleport:
			var tctx := EventContext.new()
			tctx.node = ctx.node
			tctx.graph = ctx.graph
			tctx.rng = rng
			(o as Teleport).pick(tctx)
		elif o is NextEventRandom:
			var nctx := EventContext.new()
			nctx.rng = rng
			(o as NextEventRandom).apply(nctx)
		elif RNG_OTHERS.has(k):
			exact = false
	out["next_rand"] = rng.randi()
	var first: Dictionary = out["losses"][0]
	var r0: Array = first["rounds"]
	out["first_uid"] = int(r0[0]["uid"]) if not r0.is_empty() else -1
	out["preview_match"] = (int(out["preview_uid"]) == int(out["first_uid"])) if String(first["pick"]) != "random" else int(out["preview_uid"]) == -1
	out["says_none"] = String(first["pick"]) == "random" and int(out["first_uid"]) >= 0 and String(out["lose_name"]) == UiText.t("event.lose_none")
	# 四线答复（#2247）：随机且有候选时明细说「随机」，不从「没有预告」推断没有可交物；挑不到才说 none；确定挑法给首件
	if int(out["first_uid"]) < 0:
		out["hint"] = "none"
	elif String(first["pick"]) == "random":
		out["hint"] = "random"
	else:
		out["hint"] = "item"
	return out


## 原 choose 走一次，前后量两处的 UID：拿走的是不是明细说的那几件、从哪一处、items_lost 记了什么、余量
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod311Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var before := _uids(events)
	var details: Array = []
	var cb := func(_n: MapNode, _o: StringName, d: Dictionary) -> void: details.append(d.duplicate(true))
	events.event_resolved.connect(cb)
	var ok := events.choose(i)
	events.event_resolved.disconnect(cb)
	var after := _uids(events)
	var gone: Array = []
	for uid in before:
		if not after.has(uid):
			gone.append(int(uid))
	gone.sort()
	var lost_names: Array = details[0].get("items_lost", []) if not details.is_empty() else []
	var r := {"ok": ok, "why": "", "look": lk, "gone": gone, "items_lost": lost_names, "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if not gone.is_empty():
			diff.append("禁选却拿走了 %s" % str(gone))
		r["why"] = "locked"
		return r
	var want: Array = []
	var names: Array = []
	var exact := true
	for p in lk["losses"]:
		want.append_array(p["lost"])
		names.append_array(p["names"])
		exact = exact and bool(p["exact"])
	want.sort()
	if exact:
		if gone != want:
			diff.append("拿走 %s != 明细 %s" % [str(gone), str(want)])
		if lost_names != names:
			diff.append("items_lost %s != 明细 %s" % [str(lost_names), str(names)])
	else:
		r["why"] = "inexact"
		if gone.size() != want.size():
			diff.append("件数 %d != 明细 %d" % [gone.size(), want.size()])
	for uid in gone:
		if not want.has(uid) and exact:
			diff.append("多拿了 %d（%s）" % [uid, String(before[uid])])
	return r
