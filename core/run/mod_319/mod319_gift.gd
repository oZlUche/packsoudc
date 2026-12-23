## MOD-319 事件赠物清单与地面实收。只读原 GiveRandomItem.apply、GiveItem.apply、GivePoolItem.apply、EventContext.detail
## 与 RunState 的 event_resolved 回调（detail.items 逐件 UniqueItems.can_give → storage.admit → item_uids）；不替换奖励池或搜索保底，不改宿主。
##
## 原流程：选项各后果按顺序 apply，都往 ctx.items_given 里追加 id；GiveRandomItem 先用 ctx.rng 抽一整批（件数 = items_per_search 掷数，
## 候选按稀有度上限过滤、权重随深度 / 危险 / 产物），再取前 min(count, 这批件数) 件 —— count 是 0 也照抽一批（随机数照走）。
## GiveItem 缺定义整条不发，count ≤ 0 不发。detail() 把 items_given 抄成 detail.items（原清单）；RunState 回调逐件：没定义 / 独一已持有
## 跳过（被过滤），否则新造一件 admit 进地上，收下的 uid 记 detail.item_uids（实际入地）。拒收的不进 item_uids，也不回报。
class_name Mod319Gift
extends RefCounted

## 选项里排在随机赠物前面、也用 ctx.rng 的后果：随机赠物明细只能标「不确定」
const RNG_OTHERS := ["NextEventRandom", "Teleport", "RefillAmmo"]


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


static func _copy(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	if rng != null:
		r.seed = rng.seed
		r.state = rng.state
	return r


## 一条随机赠物在 [param rng]（副本）上照原 apply 抽一批：{drawn, count, take, given, cut}
static func batch(o: GiveRandomItem, ctx: EventContext, rng: RandomNumberGenerator) -> Dictionary:
	if ctx.rules == null or ctx.rules.search == null or ctx.items == null or ctx.rng == null:
		return {"drawn": [], "count": o.count, "take": 0, "given": [], "cut": 0, "why": "no_service"}
	var got := SearchSession.draw_items(ctx.rules.search, ctx.items, ctx.depth, ctx.node.danger if ctx.node != null else 0, rng, o.rarity_cap,
		[] as Array[int], ctx.node.produce if ctx.node != null else {})
	var take := mini(maxi(0, o.count), got.size())
	var drawn: Array = []
	for id in got:
		drawn.append(String(id))
	var why := ""
	if o.count <= 0:
		why = "zero_count"
	elif o.count > got.size():
		why = "over_batch"
	return {"drawn": drawn, "count": o.count, "take": take, "given": drawn.slice(0, take), "cut": got.size() - take, "why": why,
		"cap": o.rarity_cap, "depth": snappedf(ctx.depth, 0.001), "danger": ctx.node.danger if ctx.node != null else 0}


## 一个选项的全部赠物后果，按顺序：{"sources": [{at, kind, ...}], "list": 原清单 ids, "exact"}
static func plan(opt: EventOption, ctx: EventContext) -> Dictionary:
	var rng := _copy(ctx.rng)
	var sources: Array = []
	var list: Array = []
	var exact := true
	for at in opt.outcomes.size():
		var o: EventOutcome = opt.outcomes[at]
		if o is GiveRandomItem:
			var b := batch(o, ctx, rng)
			b["at"] = at
			b["kind"] = "random"
			b["exact"] = exact
			sources.append(b)
			list.append_array(b["given"])
		elif o is GiveItem:
			var gi := o as GiveItem
			var ok := gi.item != &"" and (ctx.items == null or ctx.items.get_def(gi.item) != null)
			var given: Array = []
			if ok:
				for i in maxi(0, gi.count):
					given.append(String(gi.item))
			sources.append({"at": at, "kind": "item", "id": String(gi.item), "count": gi.count, "given": given,
				"why": "missing_def" if not ok else ("zero_count" if gi.count <= 0 else "")})
			list.append_array(given)
		elif o is GivePoolItem:
			var gp := o as GivePoolItem
			var frozen := EventRewards.has_frozen(ctx.node, gp.reward_key())
			var ids: Array = []
			for id in (EventRewards.frozen(ctx.node, gp.reward_key()) if frozen else [] as Array[StringName]):
				ids.append(String(id))
			sources.append({"at": at, "kind": "pool", "pool": String(gp.pool), "key": String(gp.reward_key()), "given": ids,
				"why": "" if frozen else "unfrozen"})
			if not frozen:
				exact = false
			list.append_array(ids)
		elif RNG_OTHERS.has(_kind(o)) or (o is LoseItem and (o as LoseItem).pick == LoseItem.Pick.RANDOM):
			exact = false
	return {"sources": sources, "list": list, "exact": exact, "next_rand": rng.randi()}


## 照 RunState 回调预演入地（不写）：逐件 {id, fate: land / missing_def / unique_owned / refused}
static func land(list: Array, s: RunState) -> Array:
	var out: Array = []
	var seen := {}
	var room := -1
	var st := s.storage
	if st is ItemStash and (st as ItemStash).capacity > 0:
		room = (st as ItemStash).capacity - st.item_count()
	for raw in list:
		var id := String(raw)
		var d := s.items.get_def(StringName(id)) if s.items != null else null
		var fate := "land"
		if d == null:
			fate = "missing_def"
		elif d.is_unique() and (seen.has(id) or not UniqueItems.can_give(d, s.meta, s)):
			fate = "unique_owned"
		elif st == null or not st.accepts(d) or room == 0:
			fate = "refused"
		if fate == "land":
			if d.is_unique():
				seen[id] = true
			if room > 0:
				room -= 1
		out.append({"id": id, "fate": fate})
	return out


static func _uids(c: ItemContainer) -> Array:
	var out: Array = []
	if c != null:
		for raw in c.items():
			out.append((raw as ItemInstance).uid)
	return out


## 挂起事件第 [param i] 个选项的赠物明细（新上下文、随机数副本，本局不动）
static func look(s: RunState, i: int) -> Dictionary:
	var events := s.events if s != null else null
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var ctx := events._event_ctx(node)
	var lr := opt.locked_reason(ctx)
	var p := plan(opt, ctx)
	var fates := land(p["list"], s)
	var counts := {"land": 0, "missing_def": 0, "unique_owned": 0, "refused": 0}
	for f in fates:
		counts[String(f["fate"])] += 1
	return {"ok": true, "why": "", "event": String(def.id), "option": i, "node": node.id, "locked": lr, "plan": p, "fates": fates,
		"counts": counts, "ground": s.storage.item_count() if s.storage != null else 0,
		"stamp": str(hash("%s|%d|%s|%s|%s" % [JSON.stringify(events.pending), i, JSON.stringify(_uids(s.storage)), JSON.stringify(_uids(s.board)),
			JSON.stringify(node.content.get(EventRewards.KEY, {}))]))}


## 原 choose 走一次，核：detail.items = 原清单、被过滤的不入地、item_uids = 地上新增的 uid（同序、同 id）、拒收的不进 item_uids
static func choose(s: RunState, i: int, ticket: String = "", cfg: Mod319Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": s.events.choose(i), "why": cw, "detail": false}
	var lk := look(s, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var before := _uids(s.storage)
	var details: Array = []
	var cd := func(_n: MapNode, _o: StringName, dt: Dictionary) -> void: details.append(dt.duplicate(true))
	s.events.event_resolved.connect(cd)
	var ok := s.events.choose(i)
	s.events.event_resolved.disconnect(cd)
	var after := _uids(s.storage)
	var added: Array = after.filter(func(u: int) -> bool: return not before.has(u))
	var d: Dictionary = details[0] if not details.is_empty() else {}
	var listed: Array = d.get("items", [])
	var uids: Array = d.get("item_uids", [])
	var r := {"ok": ok, "why": "", "look": lk, "detail": d, "listed": listed, "uids": uids, "added": added, "emits": details.size(), "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if not added.is_empty():
			diff.append("禁选却发了东西")
		r["why"] = "locked"
		return r
	var exact := bool(lk["plan"]["exact"])
	if not exact:
		r["why"] = "inexact"
	if exact and listed != lk["plan"]["list"]:
		diff.append("detail.items %s != 原清单 %s" % [str(listed), str(lk["plan"]["list"])])
	if uids != added:
		diff.append("item_uids %s != 地上新增 %s" % [str(uids), str(added)])
	var want: Array = []
	for f in lk["fates"]:
		if String(f["fate"]) == "land":
			want.append(String(f["id"]))
	var got: Array = []
	for u in added:
		var inst: ItemInstance = null
		for raw in s.storage.items():
			if (raw as ItemInstance).uid == int(u):
				inst = raw
		got.append(String(inst.def.id) if inst != null else "?")
	if exact and got != want:
		diff.append("入地 %s != 预演 %s" % [str(got), str(want)])
	if details.size() > 1:
		diff.append("结果发了 %d 次" % details.size())
	r["landed_ids"] = got
	return r


## 直接调后果（绕过正式禁选与 RunState 回调）：在 [param ctx] 上把选项各后果 apply 一次，与同随机数副本的明细对照 items_given 与下一随机值
static func direct(opt: EventOption, ctx: EventContext) -> Dictionary:
	var p := plan(opt, ctx)
	for o in opt.outcomes:
		if o is GiveRandomItem or o is GiveItem or o is GivePoolItem:
			(o as EventOutcome).apply(ctx)
	var given: Array = []
	for id in ctx.items_given:
		given.append(String(id))
	var diff: Array = []
	if bool(p["exact"]) and given != p["list"]:
		diff.append("items_given %s != 明细 %s" % [str(given), str(p["list"])])
	var nxt := ctx.rng.randi() if ctx.rng != null else -1
	if bool(p["exact"]) and ctx.rng != null and nxt != int(p["next_rand"]):
		diff.append("下一随机值不同")
	return {"plan": p, "given": given, "detail": ctx.detail(), "diff": diff}
