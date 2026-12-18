## MOD-176：出发简报与正式出发分离（候选层）。原入口 = GameFlow.departure_briefing / show_briefing / close_briefing，
## 出发方（开局屏 depart）先问要不要弹，弹了就把「真出发」交给 close_briefing 回调。
##
## - [method look]：只读 —— 这次出发要不要弹、弹哪一稿（原稿 / 跳过序章的替代稿，替代稿缺失照原规则回原稿）、看过记在哪一项（替代稿与原稿同一项）与不弹的原因；附凭据（档位、局外档、章、已读、跳过标记、开关）
## - [method open]：要弹 → 原 show_briefing 一次，续行回调包成至多一次；不弹（开关关、没配、已读、缺定义）→ 直接走续行（原出发校验），不记已读
## - [method close]：凭据复核（切档 = stale：不记已读、不出发、回来源屏），调原 close_briefing 一次；核已读只记一项、写档成没成、续行至多一次、开不了局回来源屏；重复关闭 = 回放
class_name Mod176Briefing
extends RefCounted

const KEY := "depart.briefing"

const WHY_NO_CHAPTER := "no_chapter"
const WHY_NO_EVENT := "no_event"
const WHY_NO_DEFS := "no_defs"
const WHY_SEEN := "seen"
const WHY_MISSING := "missing_def"
const WHY_OFF := "off"
const WHY_INVALID := "invalid"
const WHY_STALE := "stale"
const WHY_BAD := "bad_request"
const WHY_CHECK := "check"


static func switch_of(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	if not d.has(KEY):
		return {"on": true, "why": ""}
	if d[KEY] is bool:
		return {"on": bool(d[KEY]), "why": "" if bool(d[KEY]) else WHY_OFF}
	return {"on": false, "why": WHY_INVALID}


static func _stamp(flow: GameFlow, chapter: ChapterDef, sw: Dictionary) -> Dictionary:
	var seen: Array = []
	if flow.meta != null:
		for s in flow.meta.briefing_seen:
			seen.append(String(s))
	return {"stamp": str(hash(JSON.stringify([flow.slot, flow.meta.get_instance_id() if flow.meta != null else 0, String(chapter.id) if chapter != null else "",
		seen, flow.meta.flag(GameFlow.PROLOGUE_SKIPPED) if flow.meta != null else 0, sw["on"]])))}


static func look(flow: GameFlow, chapter: ChapterDef, raw_cfg: Variant = null) -> Dictionary:
	if flow == null:
		return {"show": false, "why": WHY_BAD}
	var sw := switch_of(raw_cfg)
	var out := {"show": false, "why": "", "def": "", "alt": false, "alt_missing": false, "seen_key": "", "switch": sw, "ticket": _stamp(flow, chapter, sw)}
	if chapter == null:
		out["why"] = WHY_NO_CHAPTER
		return out
	if chapter.departure_event == &"":
		out["why"] = WHY_NO_EVENT
		return out
	out["seen_key"] = String(chapter.departure_event)
	if flow.event_defs == null:
		out["why"] = WHY_NO_DEFS
		return out
	if flow.meta != null and flow.meta.briefing_seen.has(chapter.departure_event):
		out["why"] = WHY_SEEN
		return out
	var skipped := flow.meta != null and flow.meta.flag(GameFlow.PROLOGUE_SKIPPED) != 0
	var alt := StringName(String(chapter.departure_event) + GameFlow.SKIPPED_SUFFIX)
	var def: EventDef = null
	if skipped and flow.event_defs.has(alt):
		def = flow.event_defs[alt]
		out["alt"] = true
	else:
		out["alt_missing"] = skipped
		def = flow.event_defs.get(chapter.departure_event, null)
	if def == null:
		out["why"] = WHY_MISSING
		return out
	out["def"] = String(def.id)
	if not bool(sw["on"]):
		out["why"] = String(sw["why"])     # 关：不弹、不记已读，直接走原出发校验
		return out
	out["show"] = true
	var orig := flow.departure_briefing(chapter)
	out["same_as_original"] = orig != null and orig.id == def.id
	return out


## 盘上的局外档里有没有这一项已读（读不出 = 没有）
static func disk_has_seen(flow: GameFlow, key: String) -> bool:
	var text := FileAccess.get_file_as_string(flow.meta_path) if FileAccess.file_exists(flow.meta_path) else ""
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not (json.data is Dictionary):
		return false
	var seen: Variant = (json.data as Dictionary).get("briefing_seen", [])
	return seen is Array and (seen as Array).has(key)


static func meta_file(flow: GameFlow) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(flow.meta_path) if FileAccess.file_exists(flow.meta_path) else PackedByteArray()
