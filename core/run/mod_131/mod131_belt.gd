## MOD-131：腰带收取、容量预查与使用（候选，不改宿主）。
##
## 原 [BeltModule]：一种占一格、同种叠在一格不限个数，格数限种类；[method BeltModule.add] 收不下返回 0，
## [method BeltModule.use] 用一个、逐个生效、发 used。这里在外面加三样：
## - 只读探针 [method probe] / [method plan]：在副本上按顺序预演整单（同一技能的多份只占一格），逐行报收下或退回与原因；
##   腰带没装、暂停、局已结束都明说，不假定全收。可交给 MOD-119 报价用（[method room_probe]）。
## - 实收 [method grant]：按凭据复核（报价后容量变了 = stale，交回新预演），再逐行调原 add，分别报实收与退回。
## - 使用 [method use]：凭据（种类、个数）复核后调原 use 一次，核个数少一、used 发一次。
## 关腰带只停腰带；角色固有技能不归这里。战中不加操作（原 can_use 的时机限制照旧）。
class_name Mod131Belt
extends RefCounted

const WHY_NO_BELT := "no_belt"
const WHY_PAUSED := "paused"
const WHY_OVER := "over"
const WHY_UNKNOWN := "unknown"
const WHY_BAD_COUNT := "bad_count"
const WHY_FULL := "full"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"


## 腰带能不能收：空串 = 能，否则原因（没装 / 暂停 / 局已结束）
static func status(run: RunState) -> String:
	if run == null:
		return WHY_NO_BELT
	if run.module_paused(BeltModule.ID) and run.modules.get(BeltModule.ID) is BeltModule:
		return WHY_PAUSED
	var belt := BeltModule.of(run)
	if belt == null:
		return WHY_NO_BELT
	if belt.paused:
		return WHY_PAUSED
	if run.is_over():
		return WHY_OVER
	return ""


## 只读探针：格数、现有种类（按格序）与个数、空几格、能不能收；附指纹（格数 + 现状 + 暂停）
static func probe(run: RunState) -> Dictionary:
	var belt: BeltModule = run.modules.get(BeltModule.ID) as BeltModule if run != null else null     # 停着也照读现状（只读）
	var out := {"why": status(run), "slots": 0, "kinds": [], "counts": {}, "free": 0}
	if belt != null:
		out["slots"] = belt.slot_count()
		for k in belt.ids():
			(out["kinds"] as Array).append(String(k))
			out["counts"][String(k)] = belt.count_of(k)
		out["free"] = maxi(0, belt.slot_count() - belt.ids().size())
	out["stamp"] = str(hash(JSON.stringify([out["why"], out["slots"], out["kinds"], out["counts"]])))
	return out


## 给 MOD-119 报价用的只读探针：还能收几种新的（没装 / 暂停 = 0，不假定全收）
static func room_probe(run: RunState) -> Callable:
	return func() -> int:
		var p := probe(run)
		return int(p["free"]) if String(p["why"]) == "" else 0


## 整单预演（副本，不动腰带）。[param lines] 每行 {id, count} 或技能 id（= 1 个）。逐行按原规则：已有这种 = 叠上，
## 还有空格 = 占一格，否则退回 full；认不出 = unknown，个数 ≤ 0 = bad_count；腰带不能收时整单退回同一原因
static func plan(run: RunState, lines: Array) -> Dictionary:
	var p := probe(run)
	var kinds: Array = (p["kinds"] as Array).duplicate()
	var counts: Dictionary = (p["counts"] as Dictionary).duplicate()
	var slots := int(p["slots"])
	var rows: Array = []
	var kept: Array = []
	var back: Array = []
	for i in lines.size():
		var line := _line(lines[i])
		var id := String(line["id"])
		var n := int(line["count"])
		var why := String(p["why"])
		if why == "":
			if BeltSkillDef.find(StringName(id)) == null:
				why = WHY_UNKNOWN
			elif n <= 0:
				why = WHY_BAD_COUNT
			elif not kinds.has(id) and kinds.size() >= slots:
				why = WHY_FULL
		if why == "":
			if not kinds.has(id):
				kinds.append(id)
			counts[id] = int(counts.get(id, 0)) + n
			kept.append(i)
		else:
			back.append(i)
		rows.append({"i": i, "id": id, "count": n, "kept": why == "", "why": why, "new_slot": why == "" and not (p["kinds"] as Array).has(id) and _first(lines, i, id)})
	return {"why": String(p["why"]), "rows": rows, "kept": kept, "back": back, "kinds_after": kinds, "counts_after": counts,
		"free_after": maxi(0, slots - kinds.size()), "ticket": {"stamp": p["stamp"], "lines": _lines(lines)}}


static func _first(lines: Array, i: int, id: String) -> bool:
	for j in i:
		if String(_line(lines[j])["id"]) == id:
			return false
	return true


static func _line(v: Variant) -> Dictionary:
	if v is Dictionary:
		return {"id": String((v as Dictionary).get("id", "")), "count": int((v as Dictionary).get("count", 1))}
	return {"id": String(v), "count": 1}


static func _lines(lines: Array) -> Array:
	var out: Array = []
	for v in lines:
		out.append(_line(v))
	return out


## 实收：凭据（预演时的指纹 + 同一张单）对上才收；逐行调原 [method BeltModule.add]，返回 {ok, why, taken, back, rows}
static func grant(run: RunState, lines: Array, ticket: Dictionary) -> Dictionary:
	var now := plan(run, lines)
	if JSON.stringify(ticket) != JSON.stringify(now["ticket"]):
		return {"ok": false, "why": WHY_STALE, "plan": now}
	var belt := BeltModule.of(run)
	var taken: Array = []
	var back: Array = []
	var bad := false
	for row in now["rows"]:
		var r: Dictionary = row
		if not bool(r["kept"]):
			back.append({"i": r["i"], "id": r["id"], "count": r["count"], "why": r["why"]})
			continue
		var got := belt.add(StringName(String(r["id"])), int(r["count"]))
		if got != int(r["count"]):
			bad = true
			back.append({"i": r["i"], "id": r["id"], "count": int(r["count"]) - got, "why": WHY_CHECK})
		if got > 0:
			taken.append({"i": r["i"], "id": r["id"], "count": got})
	var after := probe(run)
	if after["kinds"] != now["kinds_after"] or JSON.stringify(after["counts"]) != JSON.stringify(now["counts_after"]):
		bad = true
	return {"ok": not bad, "why": WHY_CHECK if bad else "", "taken": taken, "back": back, "rows": now["rows"]}


## 能不能用（只读，原 [method BeltModule.can_use]）：空串 = 能
static func can_use(run: RunState, skill_id: StringName) -> String:
	var belt := BeltModule.of(run)
	if belt == null:
		return WHY_NO_BELT
	return belt.can_use(skill_id)


## 用一个：凭据 {id, count} 对上后调原 use 一次；核个数少一、used 只发一次
static func use(run: RunState, skill_id: StringName, ticket: Dictionary) -> Dictionary:
	var belt := BeltModule.of(run)
	if belt == null:
		return {"ok": false, "why": WHY_NO_BELT}
	if String(ticket.get("id", "")) != String(skill_id) or int(ticket.get("count", -1)) != belt.count_of(skill_id):
		return {"ok": false, "why": WHY_STALE, "count": belt.count_of(skill_id)}
	var before := belt.count_of(skill_id)
	var box := {"n": 0}
	var cb := func(_id: StringName) -> void: box["n"] = int(box["n"]) + 1
	belt.used.connect(cb)
	var why := belt.use(skill_id)
	belt.used.disconnect(cb)
	if why != "":
		return {"ok": false, "why": why, "count": belt.count_of(skill_id)}
	var left := belt.count_of(skill_id)
	var ok := left == before - 1 and int(box["n"]) == 1
	return {"ok": ok, "why": "" if ok else WHY_CHECK, "id": String(skill_id), "left": left, "events": int(box["n"])}


static func ticket_of(run: RunState, skill_id: StringName) -> Dictionary:
	var belt := BeltModule.of(run)
	return {"id": String(skill_id), "count": belt.count_of(skill_id) if belt != null else 0}
