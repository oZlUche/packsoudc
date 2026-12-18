## MOD-259 独一道具再次发放前的资格核对：以原 [method UniqueItems.owned_ids] / [method UniqueItems.can_give] 走过的那些地方为准，
## 按定义 id 列出每一处占用（实物带 UID；只记 id 的来源 —— 市场货架、存着的商店棋盘、敌人带着的、待战那一场 —— 记下标）。
## 同一件的两种视图只算一件：开着的商店棋盘与节点里存的那份按 UID 合；待战那一场的内容与地图上那个节点的敌人按节点 + 下标合。
## [method look] 给资格与凭据，[method claim] 在真正发之前重查最新位置；都只读，不发物、不推进随机流。开关只停来源提示，独一限制始终有效。
class_name Mod259Unique
extends RefCounted


## 某个定义 id 现在在哪些地方：[{place, node, uid, index, id, key}]（key = 同一件的身份：uid:N / enemy:节点:下标 / market:下标 / shop:节点:下标）
static func places(id: StringName, meta: MetaState, run: RunState = null) -> Array:
	var out: Array = []
	if meta == null and run != null:
		meta = run.meta
	var sid := String(id)
	if meta != null:
		_insts(out, "reward_pending", -1, meta.reward_pending, sid)
		if meta.warehouse != null:
			_insts(out, "warehouse", -1, meta.warehouse.items(), sid)
		if meta.board != null:
			_insts(out, "carried_board", -1, meta.board.items(), sid)
		for i in meta.market_stock.size():
			if String((meta.market_stock[i] as Dictionary).get("id", "")) == sid:
				out.append({"place": "market", "node": -1, "uid": -1, "index": i, "id": sid, "key": "market:%d" % i})
	if run != null:
		if run.board != null:
			_insts(out, "run_board", -1, run.board.items(), sid)
		if run.storage != null:
			_insts(out, "ground", -1, run.storage.items(), sid)
		var safe := run.modules.get(SafeModule.ID) as SafeModule
		if safe != null and safe.inventory != null:
			_insts(out, "safe", -1, safe.inventory.items(), sid)
		var stored := run.modules.get(NodeStorageModule.ID) as NodeStorageModule
		if stored != null:
			var ks := stored.nodes.keys()
			ks.sort()
			for k in ks:
				_insts(out, "node_store", int(k), stored.nodes[k], sid)
		if run.pending_loot != null:
			_insts(out, "pending_loot", -1, run.pending_loot.items(), sid)
		var ev := run.events
		if ev != null:
			if ev.current_search != null and ev.current_search.haul_box != null:
				_insts(out, "search_haul", -1, ev.current_search.haul_box.items(), sid)
			if ev.current_shop != null:
				_insts(out, "shop_live", ev.current_shop.node.id if ev.current_shop.node != null else -1, ev.current_shop.board.items(), sid)
			if not ev.pending_battle.is_empty():
				_enemy(out, "pending_battle", int(ev.pending_battle.get("node", -1)), ev.pending_battle.get("content", {}), sid)
		if run.map != null:
			var ids := run.map.nodes.keys()
			ids.sort()
			for k in ids:
				var node := run.map.nodes[k] as MapNode
				if node == null:
					continue
				_enemy(out, "enemy", int(node.id), node.content, sid)
				_shop_save(out, int(node.id), node.content, sid)
	return out


static func _insts(out: Array, place: String, node: int, insts: Array, sid: String) -> void:
	for v in insts:
		var inst := v as ItemInstance
		if inst != null and inst.def != null and String(inst.def.id) == sid:
			out.append({"place": place, "node": node, "uid": inst.uid, "index": -1, "id": sid, "key": "uid:%d" % inst.uid})


static func _enemy(out: Array, place: String, node: int, content: Variant, sid: String) -> void:
	if not (content is Dictionary):
		return
	var raw: Array = (content as Dictionary).get("items", [])
	for i in raw.size():
		if raw[i] is Dictionary and String((raw[i] as Dictionary).get("id", "")) == sid:
			out.append({"place": place, "node": node, "uid": -1, "index": i, "id": sid, "key": "enemy:%d:%d" % [node, i]})


static func _shop_save(out: Array, node: int, content: Dictionary, sid: String) -> void:
	var saved: Variant = content.get("shop", null)
	if not (saved is Dictionary) or not ((saved as Dictionary).get("board", null) is Dictionary):
		return
	var raw: Array = (saved["board"] as Dictionary).get("items", [])
	for i in raw.size():
		var d := raw[i] as Dictionary
		if d == null or String(d.get("def", "")) != sid:
			continue
		var uid := int(d.get("uid", -1))
		out.append({"place": "shop_save", "node": node, "uid": uid, "index": i, "id": sid, "key": "uid:%d" % uid if uid > 0 else "shop:%d:%d" % [node, i]})


## 合成「件」：同一个 key 的几处视图合为一件 [{key, places: [place…], rows}]，按第一次出现的顺序
static func pieces(rows: Array) -> Array:
	var by := {}
	var out: Array = []
	for r in rows:
		var k := String(r["key"])
		if not by.has(k):
			by[k] = {"key": k, "places": [], "rows": []}
			out.append(by[k])
		(by[k]["places"] as Array).append(String(r["place"]))
		(by[k]["rows"] as Array).append(r)
	return out


## 资格：{id, def_known, unique, ok, why, count, pieces（开关关 = []）, hint, original, stamp}
## why：not_unique（普通件总能给，照列份数）/ free / owned / no_def（定义查不到：不声称没有，不给）
## original = 原 UniqueItems.can_give 的结论（定义查不到时为 null）；suspect = 与原闸不一致的原因（"" = 一致）
## [param known] = 没有物品表时调用方手里的定义
static func look(id: StringName, meta: MetaState, run: RunState = null, items: ItemDatabase = null, cfg: Mod259Config = null, known: ItemDef = null) -> Dictionary:
	if items == null and run != null:
		items = run.items
	var def: ItemDef = items.get_def(id) if items != null else known
	var rows := places(id, meta, run)
	if def == null:
		def = _def_from(rows, meta, run)
	var ps := pieces(rows)
	var res := {"id": String(id), "def_known": def != null, "unique": def != null and def.is_unique(), "count": ps.size(),
		"hint": cfg == null or cfg.why() == "", "stamp": _stamp(id, ps), "original": null}
	if def == null:
		res["ok"] = false
		res["why"] = "no_def"
	elif not def.is_unique():
		res["ok"] = true
		res["why"] = "not_unique"
	else:
		res["ok"] = ps.is_empty()
		res["why"] = "free" if ps.is_empty() else "owned"
	res["suspect"] = ""
	if def != null:
		res["original"] = UniqueItems.can_give(def, meta, run, items)
		if bool(res["unique"]) and bool(res["original"]) != bool(res["ok"]):
			# 原闸缺物品表时跳过只记 id 的来源（市场、存着的商店、敌人、待战）：本卡按 id 文字照数，不声称没有
			res["suspect"] = "original_skips_id_only" if items == null else "differs"
	res["pieces"] = ps.map(func(p: Dictionary) -> Dictionary: return {"key": p["key"], "places": p["places"]}) if bool(res["hint"]) else []
	return res


## 发之前重查：拿 look 给的凭据，按最新位置再算一次。{ok, why, stale（位置变了没有）, now（新的 look）}
## 只出结论，不发物；ok = false 时调用方别发
static func claim(ticket: Dictionary, meta: MetaState, run: RunState = null, items: ItemDatabase = null, cfg: Mod259Config = null) -> Dictionary:
	var now := look(StringName(String(ticket.get("id", ""))), meta, run, items, cfg)
	var stale := String(now["stamp"]) != String(ticket.get("stamp", ""))
	var why := String(now["why"])
	if bool(ticket.get("ok", false)) and not bool(now["ok"]):
		why = "taken_since"     # 看的时候还能给，这会儿已经有了
	return {"ok": bool(now["ok"]), "why": why, "stale": stale, "now": now}


## 对账：有物品表时独一的 ok 与原闸一致（缺表的差异单列在 suspect）；件数不重复（同 key 只一件）
static func check(res: Dictionary) -> Array:
	var bad: Array = []
	if String(res["suspect"]) == "differs":
		bad.append("%s：本卡 %s，原闸 %s" % [res["id"], str(res["ok"]), str(res["original"])])
	var keys := {}
	for p in res["pieces"]:
		if keys.has(String(p["key"])):
			bad.append("%s：%s 算了两件" % [res["id"], p["key"]])
		keys[String(p["key"])] = true
	return bad


static func _def_from(rows: Array, meta: MetaState, run: RunState) -> ItemDef:
	for r in rows:
		if int(r["uid"]) <= 0:
			continue
		for inst in _all_insts(meta, run):
			if (inst as ItemInstance).uid == int(r["uid"]) and (inst as ItemInstance).def != null:
				return (inst as ItemInstance).def
	return null


static func _all_insts(meta: MetaState, run: RunState) -> Array:
	var out: Array = []
	if meta != null:
		out.append_array(meta.reward_pending)
		if meta.warehouse != null:
			out.append_array(meta.warehouse.items())
	if run != null:
		out.append_array(run._owned_now())
	return out


static func _stamp(id: StringName, ps: Array) -> String:
	var parts: PackedStringArray = [String(id)]
	for p in ps:
		parts.append("%s=%s" % [p["key"], ",".join(PackedStringArray(p["places"]))])
	return "|".join(parts)
