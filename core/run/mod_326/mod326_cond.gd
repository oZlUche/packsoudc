## MOD-326 事件道具条件与选项禁用原因。只读原 HasItem.check / describe、EventContext.count_item / containers / takeable、
## EventOption.locked_reason 与 NodeEvents.option_state；不重复 MOD-311 扣物，不改宿主。
##
## 原判定：count_item 在 where 指的容器（棋盘 / 地上 / 两处）里逐件数：id 空 = 任何道具；否则原件 id 相同，或开了 family 时
## 赐福版的原件（FusionResolve.base_of）相同；tag 给了要带这个标签；takeable 开了只算事件拿得走的（不是玩家锁定 / 基石、不是独一、不是包）。
## 过 = (件数 ≥ max(1, count)) != missing —— count 写 0 当 1。选项的禁用原因 = 第一个没过的条件的 describe_in，再看后果的 blocked_reason。
class_name Mod326Cond
extends RefCounted


static func _where_name(c: ItemContainer, ctx: EventContext) -> String:
	return "board" if c == ctx.board else ("ground" if c == ctx.storage else "other")


static func _take_why(inst: ItemInstance) -> String:
	if inst.is_locked_by_player():
		return "locked" if not inst.is_stone() else "stone"
	if inst.def.has_tag(&"unique"):
		return "unique"
	if inst.def.is_bag:
		return "bag"
	return ""


## 棋盘与地上逐件：这条条件的每道过滤各排除了谁。{uid, id, base, where, in_where, id_ok, family_hit, tag_ok, take_why, counted, out_by, lose_ok}
## lose_ok = 同名「按 id 拿走」（LoseItem BY_ID，原件 id 完全相同且拿得走）能不能扣这件
static func scan(ctx: EventContext, cond: HasItem) -> Array:
	var out: Array = []
	var want := ctx.containers(cond.where)
	for c in ctx.containers(2):
		for raw in (c as ItemContainer).items():
			var inst := raw as ItemInstance
			var def := inst.def
			var base := FusionResolve.base_of(def)
			var in_where := want.has(c)
			var exact := cond.item == &"" or def.id == cond.item
			var fam := cond.item != &"" and def.id != cond.item and cond.family and base == cond.item
			var tag_ok := cond.tag == &"" or def.tags.has(cond.tag)
			var tw := _take_why(inst)
			var take_ok := not cond.takeable or EventContext.takeable(inst)
			var out_by := ""
			if not in_where:
				out_by = "where"
			elif not (exact or fam):
				out_by = "id"
			elif not tag_ok:
				out_by = "tag"
			elif not take_ok:
				out_by = "takeable:" + tw
			out.append({"uid": inst.uid, "id": String(def.id), "base": String(base), "blessed": def.is_blessed(), "where": _where_name(c, ctx),
				"in_where": in_where, "id_ok": exact, "family_hit": fam, "tag_ok": tag_ok, "take_why": tw, "counted": out_by == "", "out_by": out_by,
				"lose_ok": cond.item != &"" and def.id == cond.item and EventContext.takeable(inst)})
	return out


## 一条条件的判定明细：{n, exact_n, family_n, lose_n, need, missing, pass, original, by_filter, diff}
static func judge(ctx: EventContext, cond: HasItem) -> Dictionary:
	var rows := scan(ctx, cond)
	var n := 0
	var fam := 0
	var lose := 0
	var by := {"where": 0, "id": 0, "tag": 0, "takeable": 0}
	for r in rows:
		if bool(r["counted"]):
			n += 1
			if bool(r["family_hit"]):
				fam += 1
		elif String(r["out_by"]) != "":
			by[String(r["out_by"]).get_slice(":", 0)] += 1
		if bool(r["lose_ok"]) and bool(r["in_where"]):
			lose += 1
	var need := maxi(1, cond.count)
	var passed_ := (n >= need) != cond.missing
	var original := cond.check(ctx)
	var diff: Array = []
	if n != ctx.count_item(cond.item, cond.where, cond.tag, cond.takeable, cond.family):
		diff.append("件数 %d != 原 count_item" % n)
	if passed_ != original:
		diff.append("判定 %s != 原 check %s" % [str(passed_), str(original)])
	return {"item": String(cond.item), "tag": String(cond.tag), "where": cond.where, "count": cond.count, "need": need, "missing": cond.missing,
		"takeable": cond.takeable, "family": cond.family, "n": n, "exact_n": n - fam, "family_n": fam, "lose_n": lose, "pass": passed_, "original": original,
		"by_filter": by, "rows": rows, "why": cond.describe_in(ctx) if not original else "", "diff": diff}


static func snapshot(ctx: EventContext) -> String:
	var parts: Array = []
	for c in ctx.containers(2):
		for raw in (c as ItemContainer).items():
			var inst := raw as ItemInstance
			parts.append([_where_name(c, ctx), inst.uid, String(inst.def.id), inst.state])
	return JSON.stringify(parts)


## 挂起事件第 [param i] 个选项：逐条判定、首个禁用原因、与原 locked_reason / option_state 对照、查询前后容器快照
static func option(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending", "diff": []}
	var opt := def.options[i] as EventOption
	var ctx := events._event_ctx(node)
	var before := snapshot(ctx)
	var conds: Array = []
	var first := ""
	var first_at := -1
	var diff: Array = []
	for k in opt.requires.size():
		var c := opt.requires[k] as EventCondition
		if c == null:
			continue
		var row := {"at": k, "kind": "has_item" if c is HasItem else String((c.get_script() as Script).get_global_name())}
		var passed := c.check(ctx)
		if c is HasItem:
			var j := judge(ctx, c)
			row.merge(j)
			diff.append_array(j["diff"])
		row["passed"] = passed
		conds.append(row)
		if not passed and first_at < 0:
			first_at = k
			first = c.describe_in(ctx)
	if first_at < 0:
		for o in opt.outcomes:
			var why := (o as EventOutcome).blocked_reason(ctx) if o != null else ""
			if why != "":
				first = why
				break
	var lr := opt.locked_reason(ctx)
	var st := events.option_state(i)
	if first != lr:
		diff.append("首个原因「%s」!= 原 locked_reason「%s」" % [first, lr])
	if bool(st["ok"]) != (lr == "") or String(st["why"]) != lr:
		diff.append("option_state 与 locked_reason 不一致")
	var after := snapshot(events._event_ctx(node))
	if after != before:
		diff.append("查询动了容器")
	return {"ok": true, "why": "", "event": String(def.id), "option": i, "conds": conds, "first_at": first_at, "first": first, "locked": lr,
		"selectable": bool(st["ok"]), "hidden": opt.hide_when_locked and lr != "", "hint": opt.hint_when_hidden, "snapshot": before, "diff": diff}


## 原 choose 走一次：禁选的不该选上也不动容器；能选的选上（后果照原样）
static func choose(events: NodeEvents, i: int, cfg: Mod326Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false, "diff": []}
	var o := option(events, i)
	if not bool(o["ok"]):
		return o
	var node := events.pending_node()
	var before := snapshot(events._event_ctx(node))
	var ok := events.choose(i)
	var after := snapshot(events._event_ctx(node))
	var diff: Array = (o["diff"] as Array).duplicate()
	if ok == (String(o["locked"]) != ""):
		diff.append("实际可选 %s 与禁用原因不符" % str(ok))
	if not ok and after != before:
		diff.append("没选上却动了容器")
	return {"ok": ok, "why": "", "option": o, "changed": after != before, "diff": diff}
