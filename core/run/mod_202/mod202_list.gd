## MOD-202：可选章节的同一份有序资格查询。开局屏的列表和「确认出发」都用它，只读，不写局外。
## 每章一行：能不能选（open）、为什么不能（why）、能选靠的是什么（source）。
## why：tutorial_first 教程没通完只开最早那段 / cleared 通了的教程收起 / locked 没解锁 / main_closed 主图没开。
## source：tutorial 教程段 / permanent 局外记着 / temporary 只靠设置里的「全部解锁」/ fallback 一章都没有时的兜底。
## 能选的顺序与原版 GameFlow.available_chapters 一致；确认按章节标识加列表凭据，不按下标。
class_name Mod202List
extends RefCounted


static func view(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var key := Mod202Keys.resolve(cfg)
	var sorted: Array = flow.chapters.duplicate()
	sorted.sort_custom(GameFlow._by_order)
	var gate := flow.tutorial_gate()
	var rows: Array = []
	for c in sorted:
		rows.append(_row(flow, c as ChapterDef, gate))
	var fallback := false
	if gate == null and _open_ids(rows).is_empty():
		fallback = true
		for r in rows:
			if flow.main_map_open(flow.chapter_of(StringName(r["id"]))):
				r["open"] = true
				r["source"] = "fallback"
	if not bool(key["on"]):
		for r in rows:
			r["why"] = ""
			r["source"] = ""
	return {
		"stamp": stamp(flow),
		"ids": _open_ids(rows),
		"rows": rows,
		"gate": String(gate.id) if gate != null else "",
		"fallback": fallback,
		"assist": bool(key["on"]),
		"assist_why": String(key["why"]),
	}


static func _row(flow: GameFlow, c: ChapterDef, gate: ChapterDef) -> Dictionary:
	var r := {"id": String(c.id), "order": c.order, "open": false, "why": "", "source": ""}
	if gate != null:
		if c == gate:
			r["open"] = true
			r["source"] = "tutorial"
		else:
			r["why"] = "tutorial_first"
		return r
	if c.hidden_by_unlock != &"" and flow.meta != null and flow.meta.has_unlock(c.hidden_by_unlock):
		r["why"] = "cleared"
	elif not flow.unlocked(c.requires_unlock):
		r["why"] = "locked"
	elif not flow.main_map_open(c):
		r["why"] = "main_closed"
	else:
		r["open"] = true
		r["source"] = "permanent" if _kept(flow, c) else "temporary"
	return r


## 不靠「全部解锁」也开着：解锁要求与主图开图都记在局外
static func _kept(flow: GameFlow, c: ChapterDef) -> bool:
	var has := func(id: StringName) -> bool: return id == &"" or (flow.meta != null and flow.meta.has_unlock(id))
	if not has.call(c.requires_unlock):
		return false
	return c.main_role != &"stage" or has.call(StringName("main:" + String(c.id)))


static func _open_ids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		if bool(r["open"]):
			out.append(r["id"])
	return out


## 列表凭据：档位、版本、局外解锁、全部解锁开关、老切片标记、章节表。任何一样变了，旧凭据作废
static func stamp(flow: GameFlow) -> String:
	var unlocks: Array = []
	if flow.meta != null:
		for u in flow.meta.unlocks:
			unlocks.append(String(u))
	unlocks.sort()
	var defs: Array = []
	for c in flow.chapters:
		defs.append([String(c.id), c.order, String(c.requires_unlock), String(c.hidden_by_unlock), String(c.main_role)])
	defs.sort()
	var legacy := flow.meta.flag(GameFlow.SLICE_LEGACY) if flow.meta != null else 0
	var unlock_all := flow.settings != null and flow.settings.unlock_all
	var src := JSON.stringify([flow.slot, String(flow.profile), unlock_all, legacy, unlocks, defs])
	return src.md5_text()


## 开局屏上次选的图：原版按 order 找，同序号取排在后面的那一章（[method SetupScreen._restore_last]）
static func pick_last(v: Dictionary, want_order: int) -> Dictionary:
	var at := ""
	var same := 0
	for r in v["rows"]:
		if bool(r["open"]) and int(r["order"]) == want_order:
			at = String(r["id"])
			same += 1
	if at == "" and not (v["ids"] as Array).is_empty():
		at = String(v["ids"][0])
	return {"id": at, "same_order": same}


## 确认出发：现查一遍，凭据不同 changed；章不在表里 unknown；不能选给原因；能选给章节本身
static func confirm(flow: GameFlow, ticket: Dictionary, cfg: Variant = {}) -> Dictionary:
	var out := {"ok": false, "why": "", "id": String(ticket.get("id", "")), "chapter": null}
	var v := view(flow, cfg)
	if String(ticket.get("stamp", "")) != String(v["stamp"]):
		out["why"] = "changed"
		return out
	for r in v["rows"]:
		if String(r["id"]) != out["id"]:
			continue
		if not bool(r["open"]):
			out["why"] = "closed" if String(r["why"]) == "" else String(r["why"])
			return out
		out["ok"] = true
		out["chapter"] = flow.chapter_of(StringName(out["id"]))
		return out
	out["why"] = "unknown"
	return out
