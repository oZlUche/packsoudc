## MOD-212：终局关闭搜索与交易会话的顺序。先看（look，只读），再结束（finish：调原版 fail / extract_after_boss / force_extract，
## 一处不改），结束时按发生顺序记下事件：记未见 → 搜索收场 → 商店收场 → 待拾取落地 → 阶段。
## look 给出：开着的搜索（亮过 / 没亮过的收获 uid）、开着的店（我放到桌上的、拿过来的商人货）、待拾取、待战与未决选项、阶段。
## 终局原因与阶段只提交一次：已结束再调 already_over，什么都不动（读回已结束的局也一样，不补发收获、不二次退货）。
class_name Mod212End
extends RefCounted


static func _uids(c: Object) -> Array:
	var out: Array = []
	if c != null:
		for it in c.items():
			out.append((it as ItemInstance).uid)
	out.sort()
	return out


## 只读：此刻结束会碰到什么
static func look(run: RunState) -> Dictionary:
	var ev := run.events
	var out := {"phase": run.phase, "over": run.is_over(), "search": {}, "shop": {}, "pending_loot": _uids(run.pending_loot),
		"pending": {}}
	var s: SearchSession = ev.current_search if ev != null else null
	if s != null:
		var unseen := run._unseen_search_haul()
		var haul := _uids(s.haul_box)
		out["search"] = {"node": s.node.id if s.node != null else -1, "active": s.active, "haul": haul,
			"unseen": haul.filter(func(u: int) -> bool: return unseen.has(u)),
			"seen": haul.filter(func(u: int) -> bool: return not unseen.has(u))}
	var shop: ShopSession = ev.current_shop if ev != null else null
	if shop != null:
		var mine: Array = []
		for it in shop.board.items():
			if not shop.is_merchants((it as ItemInstance).uid):
				mine.append((it as ItemInstance).uid)
		var theirs: Array = []
		for uid in shop._owned:
			if not shop.board.has_item(int(uid)):
				theirs.append(int(uid))
		mine.sort()
		theirs.sort()
		out["shop"] = {"node": shop.node.id if shop.node != null else -1, "my_on_table": mine, "theirs_taken": theirs,
			"my_coins": shop.my_coins, "his_coins": shop.his_coins}
	if ev != null:
		out["pending"] = {"battle": not ev.pending_battle.is_empty(), "event": not ev.pending.is_empty(),
			"ransom": not ev.pending_ransom.is_empty(), "held": not ev.held_option.is_empty()}
	return out


## 结束：kind = fail / boss / extract（force_extract，测试与演示用）。返回原版是否真的结束、事件顺序与结束前后的去处
static func finish(run: RunState, kind: String, reason: StringName = &"", cfg: Variant = {}) -> Dictionary:
	var key := Mod212Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "order": [], "before": {}, "ground_added": [], "assist": bool(key["on"]), "assist_why": String(key["why"])}
	if run.is_over():
		out["why"] = "already_over"
		return out
	if kind == "boss" and not run.boss_cleared:
		out["why"] = "boss_not_cleared"
		return out
	var before := look(run)
	var ground := _uids(run.storage)
	var order: Array = []
	var ev := run.events
	var on_search := func(_n: MapNode, _h: GridInventory, why: StringName) -> void: order.append("search_closed:" + String(why))
	var on_shop := func(_n: MapNode) -> void: order.append("shop_closed")
	var on_loot := func() -> void: order.append("loot_dropped")
	var on_phase := func(p: int, why: StringName) -> void: order.append("phase:%d:%s" % [p, why])
	if not (before["search"] as Dictionary).is_empty():
		order.append("unseen_recorded")
	ev.search_closed.connect(on_search)
	ev.shop_closed.connect(on_shop)
	run.loot_cleared.connect(on_loot)
	run.phase_changed.connect(on_phase)
	var done := false
	match kind:
		"fail":
			done = run.fail(reason)
		"boss":
			done = run.extract_after_boss()
		_:
			done = run.force_extract()
	ev.search_closed.disconnect(on_search)
	ev.shop_closed.disconnect(on_shop)
	run.loot_cleared.disconnect(on_loot)
	run.phase_changed.disconnect(on_phase)
	out["ok"] = done
	if not done:
		out["why"] = "refused"
	out["order"] = order
	out["ground_added"] = _uids(run.storage).filter(func(u: int) -> bool: return not ground.has(u))
	if bool(key["on"]):
		out["before"] = before
	return out
