## MOD-179：本图规则卡的「首次展示资格」与「按章确认」分开（候选；原 GameFlow / Achievements 不改）。
##
## - [method pending]：只读。资格照原版（这一章有规则、局外档没看过），再看候选开关；给一张凭据，凭据上记档位、局、章、代次。
## - [method confirm]：凭凭据确认。凭据对不上当前档 / 局 / 章（旧回调）不写；已看过不写；写了存盘，存盘失败就撤回这次标记，
##   规则卡仍算没看过（不吞未读）。不碰地图、不抽随机数、不改成就。
## 开关关了：不弹，也不写已读（之后开回来，第一次进还会弹）。
class_name Mod179Card
extends RefCounted

static var _gen := 0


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
	var sw := Mod179Keys.resolve(cfg)
	if not bool(sw["on"]):
		out["why"] = "off" if String(sw["why"]) == "set" else String(sw["why"])
		return out
	_gen += 1
	out["show"] = true
	out["why"] = "ok"
	out["ticket"] = {"slot": slot_of(flow), "run": flow.run.run_id, "chapter": String(ch.id), "gen": _gen}
	return out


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
		flow.meta.seen_rules.erase(ch)     # 没写成：撤回，下次还弹
		return {"ok": false, "why": "save_failed"}
	return {"ok": true, "why": ""}
