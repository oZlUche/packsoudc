## RULE-RUN-01：陈列室那面墙。守到底、撤离成功的一趟在那条规矩底下留一道刻痕：谁、哪张图、走了几步。
## 记在 [member MetaState.rule_marks]：规矩 → `[{"who", "map", "steps", "run"}]`，先来的在前。只记，不影响解锁、委托、难度
class_name RuleMarks
extends RefCounted


## 结算时叫（一局一次）。留下了返回 true
static func settle(meta: MetaState, run: RunState, extracted: bool) -> bool:
	var rule := RuleRunModule.rule_of(run)
	if meta == null or not extracted or rule == &"" or run.character_id == &"":
		return false
	var rows: Array = meta.rule_marks.get_or_add(String(rule), [])
	if rows.any(func(r: Dictionary) -> bool: return String(r.get("run", "")) == String(run.run_id)):
		return false
	rows.append({"who": String(run.character_id), "map": String(run.chapter.id), "steps": run.travel.clock.total if run.travel != null else 0, "run": String(run.run_id)})
	return true


static func rows(meta: MetaState, rule: StringName) -> Array:
	return meta.rule_marks.get(String(rule), []) if meta != null else []


## 每个角色都划过了
static func is_full(meta: MetaState, rule: StringName, characters: Array) -> bool:
	var seen := {}
	for r: Dictionary in rows(meta, rule):
		seen[String(r["who"])] = true
	return not characters.is_empty() and characters.all(func(c: CharacterDef) -> bool: return seen.has(String(c.id)))


## 读档：看不懂的行拿掉
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for rule in BoardVow.ALL:
		var kept: Array = []
		var list: Variant = (raw as Dictionary).get(String(rule))
		for r: Variant in (list if list is Array else []):
			if r is Dictionary and r.get("who") is String and r.get("map") is String:
				kept.append({"who": r["who"], "map": r["map"], "steps": maxi(0, int(r.get("steps", 0))), "run": str(r.get("run", ""))})
		if not kept.is_empty():
			out[String(rule)] = kept
	return out
