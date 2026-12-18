## MOD-179：本图规则卡的「首次展示资格」与「按章确认」分开（候选；原 GameFlow / Achievements 不改）。
##
## - [method pending]：只读。资格照原版（这一章有规则、局外档没看过），再看候选开关；给一张凭据，凭据上记档位、局、章、代次。
## - [method confirm]：凭凭据确认。凭据对不上当前档 / 局 / 章（旧回调）不写；已看过不写；写了存盘，存盘失败就撤回这次标记，
##   规则卡仍算没看过（不吞未读）。不碰地图、不抽随机数、不改成就。
## 开关关了：不弹，也不写已读（之后开回来，第一次进还会弹）。
class_name Mod179Card
extends RefCounted

static var _gen := 0
static var _hold := {}     # 档位 + 章 → 写失败后本入口不再弹（下一次正常入口 [method entry] 放开）


static func slot_of(flow: GameFlow) -> String:
	return "%s#%d" % [flow.meta_path, flow.slot] if flow != null else ""


## {"show", "why", "ticket"}；why：no_run / empty_rules / seen / off / bad_value / ok
static func pending(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var out := {"show": false, "why": "", "ticket": {}}
	if flow == null or flow.run == null or flow.run.chapter == null:
		out["why"] = "no_run"
		return out
	var ch := flow.run.chapter
	if ch.rules.is_empty():
		out["why"] = "empty_rules"
		return out
	if flow.meta == null or flow.meta.has_seen_rules(ch.id):
		out["why"] = "seen"
		return out
	if _hold.has(_hold_key(flow, ch.id)):
		out["why"] = "hold"     # 刚写失败：仍未读，但不当场循环弹
		return out
	var sw := Mod179Keys.resolve(cfg)
	if not bool(sw["on"]):
		out["why"] = "off" if String(sw["why"]) == "set" else String(sw["why"])
		return out
	out["show"] = true
	out["why"] = "ok"
	out["ticket"] = _ticket(flow)
	return out


static func _hold_key(flow: GameFlow, chapter_id: StringName) -> String:
	return "%s@%s" % [slot_of(flow), chapter_id]


static func _ticket(flow: GameFlow) -> Dictionary:
	_gen += 1
	return {"slot": slot_of(flow), "run": flow.run.run_id, "chapter": String(flow.run.chapter.id), "gen": _gen}


## 手动打开规则卡（暂停菜单等）：不看自动展示开关，也给凭据；确实看过并确认同样记已读
static func manual_ticket(flow: GameFlow) -> Dictionary:
	if flow == null or flow.run == null or flow.run.chapter == null or flow.run.chapter.rules.is_empty():
		return {}
	return _ticket(flow)


## 下一次正常进图入口：放开写失败后的暂停，未读的会再提示
static func entry(flow: GameFlow) -> void:
	if flow != null and flow.run != null and flow.run.chapter != null:
		_hold.erase(_hold_key(flow, flow.run.chapter.id))


## 凭凭据确认。{"ok", "why"}；why：no_ticket / stale / seen / save_failed
static func confirm(flow: GameFlow, ticket: Dictionary) -> Dictionary:
	if ticket.is_empty():
		return {"ok": false, "why": "no_ticket"}
	if flow == null or flow.run == null or flow.run.chapter == null or flow.meta == null:
		return {"ok": false, "why": "stale"}
	if String(ticket.get("slot", "")) != slot_of(flow) or String(ticket.get("run", "")) != flow.run.run_id \
			or String(ticket.get("chapter", "")) != String(flow.run.chapter.id):
		return {"ok": false, "why": "stale"}
	var ch := StringName(String(ticket["chapter"]))
	if flow.meta.has_seen_rules(ch):
		return {"ok": false, "why": "seen"}
	flow.meta.mark_rules_seen(ch)
	if not flow.save_meta():
		flow.meta.seen_rules.erase(ch)     # 没写成：撤回，仍未读
		_hold[_hold_key(flow, ch)] = true     # 本入口不再弹，下一次正常入口再提示
		return {"ok": false, "why": "save_failed"}
	_hold.erase(_hold_key(flow, ch))
	return {"ok": true, "why": ""}
