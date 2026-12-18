## MOD-289 事件奖励冻结、显示和实际定价：同一节点各奖励键的冻结内容、选项文字（原 [method EventRewards.params]）与扣款依据
## （原 [method EventRewards.price_of]）逐键对齐。预览只读 frozen / has_frozen，**不调 ensure**（ensure 没冻结过会现抽）：
## 从未冻结（never）与已冻结为空（empty）分开；含 never 键的选项不问原 option_state（它经 blocked_reason → ensure 会抽）。
## [method choose] 调原 NodeEvents.choose 一次，再核实际交付的件与扣的钱都来自本次冻结；凭据绑节点 id、content_seed、事件与冻结内容，
## 换节点、冻结内容变了都不认。不改池权重、不改通用交易入口。
class_name Mod289Reward
extends RefCounted


## 一个键的冻结状态：never / empty / frozen + 冻结时记下的池、深度、难度
static func key_state(node: MapNode, key: StringName) -> Dictionary:
	if not EventRewards.has_frozen(node, key):
		return {"key": String(key), "state": "never", "items": []}
	var row: Dictionary = (node.content.get(EventRewards.KEY, {}) as Dictionary).get(String(key), {})
	var ids: Array = []
	for id in EventRewards.frozen(node, key):
		ids.append(String(id))
	return {"key": String(key), "state": "empty" if ids.is_empty() else "frozen", "items": ids, "pool": String(row.get("pool", "")),
		"depth": float(row.get("depth", 0.0)), "level": int(row.get("level", 0))}


## 一个选项的逐后果明细：给（键、池、几件、冻结状态）与付（键、倍率、每件定价、合计、取整、最低价是否兜了底、原 price_of）
static func option_rows(node: MapNode, opt: EventOption, items: ItemDatabase) -> Array:
	var out: Array = []
	if node == null or opt == null:
		return out
	for o in opt.outcomes:
		if o is GivePoolItem:
			var g := o as GivePoolItem
			var st := key_state(node, g.reward_key())
			st["kind"] = "give"
			st["want_pool"] = String(g.pool)
			st["count"] = g.count
			out.append(st)
		elif o is ChangeMoney and (o as ChangeMoney).reward_key != &"":
			var m := o as ChangeMoney
			var st := key_state(node, m.reward_key)
			var values: Array = []
			var raw := 0.0
			for id in st["items"]:
				var d := items.get_def(StringName(String(id))) if items != null else null
				var v := ItemValue.of(d) if d != null else 0
				values.append(v)
				raw += float(v)
			var mine := maxi(1, roundi(raw * m.reward_price_mult)) if raw > 0.0 else 0
			st["kind"] = "pay"
			st["mult"] = m.reward_price_mult
			st["values"] = values
			st["raw"] = raw
			st["scaled"] = raw * m.reward_price_mult
			st["price"] = EventRewards.price_of(node, m, items)
			st["mine"] = mine
			st["floor"] = raw > 0.0 and roundi(raw * m.reward_price_mult) < 1
			out.append(st)
		elif o is ChangeMoney:
			out.append({"kind": "money", "amount": (o as ChangeMoney).amount})
	return out


static func stamp(node: MapNode, def: EventDef) -> String:
	if node == null or def == null:
		return ""
	# 冻结内容按键排序、数值归一（读档回来整数会变成浮点，不能直接比原文）
	var frozen = node.content.get(EventRewards.KEY, {})
	var keys: Array = (frozen as Dictionary).keys() if frozen is Dictionary else []
	keys.sort()
	var parts: Array = []
	for k in keys:
		var st := key_state(node, StringName(String(k)))
		parts.append([String(k), st["items"], String(st.get("pool", "")), snappedf(float(st.get("depth", 0.0)), 0.001), int(st.get("level", 0))])
	return "%d@%d@%s@%d" % [node.id, node.content_seed, String(def.id), hash(JSON.stringify(parts))]


## 挂起中事件的明细。只读：不抽、不写节点、不动钱
static func look(events: NodeEvents) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null:
		return {"ok": false, "why": "no_pending", "options": [], "keys": {}, "never": []}
	var before := JSON.stringify(node.content)
	var keys := {}
	var never: Array = []
	var options: Array = []
	for i in def.options.size():
		var opt := def.options[i] as EventOption
		var rows := option_rows(node, opt, events.items)
		var has_never := false
		for r in rows:
			if r.has("key"):
				keys[String(r["key"])] = {"state": r["state"], "items": r["items"]}
				if String(r["state"]) == "never":
					has_never = true
					if not never.has(String(r["key"])):
						never.append(String(r["key"]))
		var row := {"i": i, "rows": rows, "params": EventRewards.params(node, opt, events.items), "has_never": has_never}
		if not has_never:
			row["state"] = events.option_state(i)     # 都冻结过：原 option_state 只读冻结的那份
		options.append(row)
	var same := JSON.stringify(node.content) == before
	return {"ok": same, "why": "" if same else "touched", "node": node.id, "event": String(def.id), "stamp": stamp(node, def),
		"keys": keys, "never": never, "options": options}


## 选第 [param i] 个：凭据对得上、本选项的键都冻结过，才调原 choose 一次；然后核交付 / 扣款都来自本次冻结。
## [param cfg] 关 / 非布尔：直接原 choose
static func choose(events: NodeEvents, i: int, ticket: String, cfg: Mod289Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i) if events != null else false, "why": "plain:" + cw}
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	if ticket != stamp(node, def):
		return {"ok": false, "why": "stale"}
	var opt := def.options[i] as EventOption
	var rows := option_rows(node, opt, events.items)
	var expect_items: Array = []
	var expect_pay := 0
	var mixed := false
	for r in rows:
		if String(r.get("state", "")) == "never":
			return {"ok": false, "why": "unfrozen", "key": r["key"]}
		if String(r["kind"]) == "give":
			for id in r["items"]:
				expect_items.append(String(id))
		elif String(r["kind"]) == "pay":
			expect_pay -= int(r["price"])
			if int(r["price"]) != int(r["mine"]):
				return {"ok": false, "why": "price_mismatch", "row": r}
		elif String(r["kind"]) == "money":
			mixed = true
	var wallet := events.wallet
	var money0 := wallet.balance if wallet != null else 0
	var box := {"detail": null}
	var tap := func(_n: MapNode, _o: StringName, d: Dictionary) -> void:
		if box["detail"] == null:
			box["detail"] = d
	events.event_resolved.connect(tap)
	var chose := events.choose(i)
	if events.event_resolved.is_connected(tap):
		events.event_resolved.disconnect(tap)
	if not chose:
		return {"ok": false, "why": "refused", "expect_items": expect_items, "expect_pay": expect_pay}
	var detail: Dictionary = box["detail"] if box["detail"] is Dictionary else {}
	var delivered: Array = detail.get("items", [])
	var diff: Array = []
	var left := delivered.duplicate()
	for id in expect_items:
		if left.has(id):
			left.erase(id)
		else:
			diff.append({"what": "missing_item", "item": id})
	var paid := (wallet.balance - money0) if wallet != null else 0
	if not mixed and paid != expect_pay:
		diff.append({"what": "paid", "want": expect_pay, "got": paid})
	return {"ok": diff.is_empty(), "why": "", "delivered": delivered, "expect_items": expect_items, "paid": paid,
		"expect_pay": expect_pay, "money_checked": not mixed, "diff": diff}
