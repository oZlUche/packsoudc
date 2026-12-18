## MOD-185：随机物品池与解锁展示分离（候选层）。原入口 = GameFlow.locked_item_ids / apply_item_locks / toggle_unlock_all（Achievements + ItemDatabase.set_locked）。
##
## 一件道具进不进随机来源（搜索 / 商店 / 集市 / 敌人 / 掉落）分三层看，各自只读算：
## - 成就资格 [constant WHY_ACHIEVEMENT]：requires_unlock 还没解锁（全部解锁开着 = 都算解锁）；解锁 id 没有哪枚成就给，另记 [constant NOTE_NO_SOURCE]，照原规则仍锁
## - 内容可用性 [constant WHY_FAITH] / 内容限制：这份存档没有信仰时信仰道具不进；封存、特殊、只从合成来、独一、劣化、券这些原内容限制照旧，本层不放宽
## - 展示许可（图鉴列不列、显不显名）：只管图鉴，**不进池子** —— 显名或带出过的点亮都不能绕过上面两层
## [method plan] 只读算出这一档该锁哪些、各池的候选；[method apply] 按当前档调原 apply_item_locks 一次，逐项核：锁集、各池候选（含顺序）、
## 不动定义、不动永久解锁记录、不动已持有物品、不动随机流。
class_name Mod185Eligibility
extends RefCounted

const PREFIX := "mod185:"
const WHY_ACHIEVEMENT := "achievement"
const WHY_FAITH := "faith"
const NOTE_NO_SOURCE := "no_source"     # 解锁 id 没有哪枚成就给（缺定义）
const X_NO_FLOW := "no_flow"
const X_STALE := "stale"
const X_CHECK := "check"

const POOLS := ["search", "shop", "market", "enemy", "drop"]


## 原 ids() 的内容限制（不含锁）：过不了的写原因，过得了 ""
static func content_why(d: ItemDef) -> String:
	if d == null:
		return "missing"
	if d.is_sealed():
		return "sealed"
	if d.is_keepsake() or d.is_blessed() or d.is_token() or d.is_signature() or d.is_commission():
		return "special"
	if d.is_no_random_source():
		return "no_random"
	if d.is_unique():
		return "unique"
	if d.is_lesser():
		return "lesser"
	if d.is_ticket():
		return "ticket"
	return ""


static func _unlock_all(flow: GameFlow) -> bool:
	return flow.settings != null and flow.settings.unlock_all


## 成就资格（只读，不同步服务）
static func achieved(flow: GameFlow, need: StringName) -> bool:
	return need == &"" or _unlock_all(flow) or (flow.meta != null and flow.meta.has_unlock(need))


static func _granted_by_any(flow: GameFlow, need: StringName) -> bool:
	for a in flow.achievement_defs:
		if a != null and a.grants.has(need):
			return true
	return false


## 逐件三层：只列有成就门槛或信仰限制的（其余道具三层都不拦，原样进池）
static func rows(flow: GameFlow) -> Array:
	var out: Array = []
	if flow == null or flow.items == null:
		return out
	var faith := flow.faith_open()
	var ids: Array = flow.items.all_ids()
	Ids.sort(ids)
	var shown := {}
	for id in codex(flow):
		shown[id] = true
	for id in ids:
		var d := flow.items.get_def(id)
		if d == null:
			continue
		var gated := d.requires_unlock != &""
		var faithy := d.has_faith()
		if not gated and not faithy:
			continue
		var why: Array = []
		var notes: Array = []
		if gated and not achieved(flow, d.requires_unlock):
			why.append(WHY_ACHIEVEMENT)
		if gated and not _granted_by_any(flow, d.requires_unlock) and not _unlock_all(flow):
			notes.append(NOTE_NO_SOURCE)
		if faithy and flow.meta != null and not faith:
			why.append(WHY_FAITH)
		var cw := content_why(d)
		out.append({"id": String(id), "need": String(d.requires_unlock), "why": why, "notes": notes, "content": cw,
			"pool": why.is_empty() and cw == "", "codex": shown.has(id), "lit": flow.meta != null and flow.meta.codex_lit(id)})
	return out


## 这一档该锁哪些（= 原 apply_item_locks 设进道具库的那份；顺序无关，排好）
static func locked(flow: GameFlow) -> Array:
	var out: Array = []
	if flow == null or flow.items == null:
		return out
	for id in flow.items.gated_ids():
		var d := flow.items.get_def(id)
		if d != null and not achieved(flow, d.requires_unlock):
			out.append(String(id))
	if flow.meta != null and not flow.faith_open():
		for id in flow.items.ids_where(func(d: ItemDef) -> bool: return d.has_faith()):
			if not out.has(String(id)):
				out.append(String(id))
	out.sort()
	return out


## 图鉴列哪些（展示许可，与原图鉴页同：锁着的也列，没有信仰时不列信仰道具）
static func codex(flow: GameFlow) -> Array:
	if flow == null or flow.items == null:
		return []
	var ids: Array = flow.items.ids(true)
	if not flow.faith_open():
		ids = ids.filter(func(i: StringName) -> bool: return not flow.items.get_def(i).has_faith())
	return ids


## 影子库：同一批定义、自己的锁集（真库一格不动）
static func shadow(items: ItemDatabase, lock: Array) -> ItemDatabase:
	var sh := ItemDatabase.new()
	sh._defs = items._defs.duplicate()
	sh.set_locked(lock)
	return sh


## 各池实际候选（原各池入口，按给的库算；ctx = {search, economy, market, drop}，缺的池跳过）
static func pools(db: ItemDatabase, ctx: Dictionary) -> Dictionary:
	var out := {}
	if ctx.get("search", null) is SearchRules:
		out["search"] = _strs(SearchSession.candidates(ctx["search"], db))
	if ctx.get("economy", null) is EconomyRules:
		out["shop"] = _strs(ShopSession.candidates(ctx["economy"], db))
	if ctx.get("market", null) is MarketRules:
		out["market"] = _strs(Market.loose_candidates(ctx["market"], db))
	out["enemy"] = _strs(EnemyPlacer._item_pool(db, -1, null, func(_d: ItemDef) -> bool: return true))
	if ctx.get("drop", null) is DropRule:
		var all: Array = []
		for r in 5:
			all.append_array(_strs(DropResolver.bounty_candidates(ctx["drop"], db, r)))
		out["drop"] = all
	return out


static func _strs(a: Array) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out


## 局里能拿到的池规则（没有局 = 只用集市）
static func context(flow: GameFlow) -> Dictionary:
	var ctx := {}
	if flow == null:
		return ctx
	ctx["market"] = flow.market()
	var run: RunState = flow.run
	if run != null:
		if run.node_rules != null and run.node_rules.search != null:
			ctx["search"] = run.node_rules.search
		if run.economy != null:
			ctx["economy"] = run.economy
		if run.drop_rule != null:
			ctx["drop"] = run.drop_rule
	return ctx


## 不该被动到的：定义、永久解锁记录、已持有物品、随机流
static func guard(flow: GameFlow) -> Dictionary:
	var defs: Array = []
	var ids: Array = flow.items.all_ids()
	Ids.sort(ids)
	for id in ids:
		var d := flow.items.get_def(id)
		defs.append([String(id), String(d.requires_unlock), d.rarity, d.is_sealed()])
	var held: Array = []
	if flow.meta != null:
		for g in [flow.meta.board, flow.meta.warehouse]:
			if g != null:
				for raw in (g as ItemContainer).items():
					held.append([(raw as ItemInstance).uid, String((raw as ItemInstance).def.id)])
	var run_held: Array = []
	var rng := ""
	if flow.run != null:
		for g in [flow.run.board, flow.run.storage]:
			if g != null:
				for raw in (g as ItemContainer).items():
					run_held.append([(raw as ItemInstance).uid, String((raw as ItemInstance).def.id)])
		if flow.run.rng != null:
			rng = JSON.stringify(flow.run.rng.to_dict())
	held.sort()
	run_held.sort()
	var unlocks: Array = []
	if flow.meta != null:
		for u in flow.meta.unlocks:
			unlocks.append(String(u))
	return {"defs": str(hash(JSON.stringify(defs))), "unlocks": unlocks, "held": held, "run_held": run_held, "rng": rng,
		"codex": JSON.stringify(flow.meta.codex) if flow.meta != null else ""}


static func stamp(flow: GameFlow) -> String:
	var unlocks: Array = []
	if flow.meta != null:
		for u in flow.meta.unlocks:
			unlocks.append(String(u))
	unlocks.sort()
	return str(hash(JSON.stringify([flow.slot, flow.meta_path, flow.meta.get_instance_id() if flow.meta != null else 0, unlocks, _unlock_all(flow), flow.faith_open()])))


## 只读预演：这一档的锁集、各池候选（影子库上按原入口算）、逐件三层
static func plan(flow: GameFlow) -> Dictionary:
	if flow == null or flow.items == null:
		return {"why": PREFIX + X_NO_FLOW}
	var lock := locked(flow)
	var sh := shadow(flow.items, lock)
	var now: Array = []
	for k in flow.items._locked:
		now.append(String(k))
	now.sort()
	var added: Array = lock.filter(func(x: String) -> bool: return not now.has(x))
	var dropped: Array = now.filter(func(x: String) -> bool: return not lock.has(x))
	return {"why": "", "slot": flow.slot, "locked": lock, "was": now, "added": added, "dropped": dropped,
		"pool": _strs(sh.ids()), "pools": pools(sh, context(flow)), "rows": rows(flow), "ticket": {"stamp": stamp(flow)}}


## 按当前档应用：凭据复核 → 原 apply_item_locks 一次 → 逐项核
static func apply(flow: GameFlow, ticket: Dictionary) -> Dictionary:
	if flow == null or flow.items == null:
		return {"ok": false, "why": PREFIX + X_NO_FLOW}
	if String(ticket.get("stamp", "")) != stamp(flow):
		return {"ok": false, "why": PREFIX + X_STALE}
	var p := plan(flow)
	var g0 := guard(flow)
	flow.apply_item_locks()
	return verify(flow, p, g0)


static func verify(flow: GameFlow, p: Dictionary, g0: Dictionary) -> Dictionary:
	var bad: Array = []
	var now: Array = []
	for k in flow.items._locked:
		now.append(String(k))
	now.sort()
	if now != p["locked"]:
		bad.append({"field": "locked", "want": p["locked"], "got": now})
	if _strs(flow.items.ids()) != p["pool"]:
		bad.append({"field": "pool"})
	var real := pools(flow.items, context(flow))
	for k in real:
		if real[k] != (p["pools"] as Dictionary).get(k, null):
			bad.append({"field": "pool_" + String(k)})
	var g1 := guard(flow)
	for k in g0:
		if g0[k] != g1[k]:
			bad.append({"field": k})
	var sizes := {}
	for k in real:
		sizes[k] = (real[k] as Array).size()
	var out := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else PREFIX + X_CHECK, "slot": p["slot"], "locked": now,
		"added": p["added"], "dropped": p["dropped"], "pool_size": (p["pool"] as Array).size(), "pools": sizes}
	if not bad.is_empty():
		out["check"] = bad
	return out
