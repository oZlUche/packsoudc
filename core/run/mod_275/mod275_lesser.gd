## MOD-275 劣化武器：同一对手的持有判定、同类替换、腾位结果与胜后掉落，分开记。
##
## 范围照原调用条件：节点战只有核心首领（[code]core[/code]）开战前掷持有；猎手每一场都掷。别的对手不在范围（out_of_scope），不调原入口。
## [method look] 只读：在内容副本与随机数副本上跑一次原 [method RedSources.arm]，给出会怎样（原因、掷数、几率、可换的位置、换了哪一件、拿掉了哪些杂件、要不要重摆）。
## [method arm] 已掷过（内容里有持有键）读回、不重掷；否则调原 arm 一次，核对结果与内容都 = 副本算的；没持有时原装备一件不少。
## [method drop] 打赢后按胜场调原 [method RedSources.roll_drop] 一次；同一胜场再来读回、不再掷不再投；
## 核对普通池那份里本来就没有劣化版、本路径至多投一件。不改几率、不当独一道具、不接管额外战利品。
class_name Mod275Lesser
extends RefCounted

const HOLD_KEY := RedSources.HOLD_KEY

var cfg: Mod275Config
## 持有：fight → {kind, held, why, swapped, removed, rearranged}
var holds: Dictionary = {}
## 掉落：fight → {held, dropped, why}
var drops: Dictionary = {}


func _init(p_cfg: Mod275Config = null) -> void:
	cfg = p_cfg if p_cfg != null else Mod275Config.from({})


## 原调用条件：节点战只有首领点掷；猎手都掷
static func in_scope(kind: StringName) -> bool:
	return kind == &"core" or kind == &"hunter"


static func _clone(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	if rng != null:
		r.seed = rng.seed
		r.state = rng.state
	return r


static func _ids(content: Dictionary) -> Array:
	var out: Array = []
	for e in content.get("items", []):
		out.append(String((e as Dictionary).get("id", "")) if e is Dictionary else "")
	return out


## 只读：{why, held, chance, roll, options, swapped（换下的件 id）, removed（拿掉的杂件）, rearranged, after（副本内容）}
## why：rolled（掷过了，held 是当时的结果）/ no_run / no_enemy / low_strength / missed / no_class / no_room / held
func look(content: Dictionary, run: RunState, rng: RandomNumberGenerator, roll: float = -1.0) -> Dictionary:
	var out := {"why": "", "held": "", "chance": 0.0, "roll": -1.0, "options": [], "swapped": "", "removed": [], "rearranged": false, "after": {}}
	if content.has(HOLD_KEY):
		out["why"] = "rolled"
		out["held"] = String(content[HOLD_KEY])
		out["after"] = content.duplicate(true)
		return out
	var copy := content.duplicate(true)
	var got := RedSources.arm(copy, run, _clone(rng), roll)
	out["after"] = copy
	if run == null or run.items == null:
		out["why"] = "no_run"
		return out
	out["chance"] = RedSources.hold_chance(RedSources.level_of(run))
	if not EnemyKit.has_enemy(content):
		out["why"] = "no_enemy"
		return out
	if not RedSources.strength_ok(int(content.get("strength", -1)), run.chapter):
		out["why"] = "low_strength"
		return out
	out["roll"] = _clone(rng).randf() if roll < 0.0 else roll
	var reds := RedSources.lesser_classes(run.items)
	var opts: Array = []
	var entries: Array = content.get("items", [])
	for i in entries.size():
		var e: Variant = entries[i]
		var cls := RedSources.class_of(run.items.get_def(StringName(String((e as Dictionary).get("id", ""))))) if e is Dictionary else &""
		if cls == &"":
			continue
		for id in reds:
			if reds[id] == cls:
				opts.append("%d:%s" % [i, String(id)])
	opts.sort()
	out["options"] = opts
	if float(out["roll"]) >= float(out["chance"]):
		out["why"] = "missed"
	elif opts.is_empty():
		out["why"] = "no_class"
	elif got == &"":
		out["why"] = "no_room"
	else:
		out["why"] = "held"
		out["held"] = String(got)
		var before_ids := _ids(content)
		var after_ids := _ids(copy)
		for id in before_ids:
			if not after_ids.has(id):
				var d := run.items.get_def(StringName(id))
				if d != null and RedSources.class_of(d) != &"" and String(out["swapped"]) == "":
					out["swapped"] = id
				else:
					(out["removed"] as Array).append(id)
		var moved := false
		for e0 in entries:
			for e1 in copy.get("items", []):
				if String((e0 as Dictionary).get("id", "")) == String((e1 as Dictionary).get("id", "")) and (e0 as Dictionary).get("at") != (e1 as Dictionary).get("at"):
					moved = true
		out["rearranged"] = moved
	return out


## 开战前掷持有：{ok, why, held, kept（读回）, row}
func arm(content: Dictionary, run: RunState, rng: RandomNumberGenerator, kind: StringName, fight: String, roll: float = -1.0) -> Dictionary:
	if not in_scope(kind):
		return {"ok": false, "why": "out_of_scope", "held": "", "kept": false, "row": {}}
	if cfg.why() != "":
		return {"ok": true, "why": "plain:" + cfg.why(), "held": String(RedSources.arm(content, run, rng, roll)), "kept": false, "row": {}}
	if content.has(HOLD_KEY):
		var held := String(content[HOLD_KEY])
		if not holds.has(fight):
			holds[fight] = {"kind": String(kind), "held": held, "why": "rolled", "swapped": "", "removed": [], "rearranged": false}
		return {"ok": true, "why": "kept", "held": held, "kept": true, "row": (holds[fight] as Dictionary).duplicate(true)}
	var seen := look(content, run, rng, roll)
	var before := content.duplicate(true)
	var got := String(RedSources.arm(content, run, rng, roll))
	var bad: Array = []
	if got != String(seen["held"]):
		bad.append("held:%s!=%s" % [got, String(seen["held"])])
	if JSON.stringify(content) != JSON.stringify(seen["after"]):
		bad.append("content")
	if got == "" and JSON.stringify(content.get("items", [])) != JSON.stringify(before.get("items", [])):
		bad.append("gear_lost")
	if not bad.is_empty():
		content.clear()
		content.merge(before)
		return {"ok": false, "why": "verify_failed", "held": "", "kept": false, "row": {"bad": bad}}
	var row := {"kind": String(kind), "held": got, "why": String(seen["why"]), "swapped": String(seen["swapped"]), "removed": (seen["removed"] as Array).duplicate(),
		"rearranged": bool(seen["rearranged"])}
	holds[fight] = row
	return {"ok": true, "why": String(seen["why"]), "held": got, "kept": false, "row": row.duplicate(true)}


## 打赢后掷掉落：{ok, why, dropped, kept}；why：not_held / missed / dropped / pool_had_lesser
func drop(content: Dictionary, run: RunState, rng: RandomNumberGenerator, rolled: Dictionary, fight: String, roll: float = -1.0) -> Dictionary:
	if cfg.why() != "":
		return {"ok": true, "why": "plain:" + cfg.why(), "dropped": RedSources.roll_drop(content, run, rng, rolled, roll), "kept": false}
	if drops.has(fight):
		var row: Dictionary = drops[fight]
		return {"ok": true, "why": String(row["why"]), "dropped": bool(row["dropped"]), "kept": true}
	var held := String(content.get(HOLD_KEY, ""))
	var pool_lesser: Array = []
	for id in rolled.get("dropped", []):
		var d := run.items.get_def(StringName(String(id))) if run != null and run.items != null else null
		if d != null and d.is_lesser():
			pool_lesser.append(String(id))
	var got := RedSources.roll_drop(content, run, rng, rolled, roll)
	var n := 0
	for id in rolled.get("dropped", []):
		if String(id) == held and held != "":
			n += 1
	var why := "not_held" if held == "" else ("dropped" if got else "missed")
	if not pool_lesser.is_empty():
		why = "pool_had_lesser"
	if n > 1:
		why = "double"
	drops[fight] = {"held": held, "dropped": got, "why": why}
	return {"ok": why in ["not_held", "dropped", "missed"], "why": why, "dropped": got, "kept": false}


## 对账：持有的那把真在内容里、有位置；掉落只在持有时发生
func check(contents: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for f in holds:
		var row: Dictionary = holds[f]
		var held := String(row["held"])
		var c: Variant = contents.get(f, null)
		if not (c is Dictionary):
			continue
		if String((c as Dictionary).get(HOLD_KEY, "?")) != held:
			out.append("%s:hold_key" % f)
		if held != "":
			var on := false
			for e in (c as Dictionary).get("items", []):
				on = on or (String((e as Dictionary).get("id", "")) == held and (e as Dictionary).has("at"))
			if not on:
				out.append("%s:not_on_board" % f)
	for f in drops:
		var row: Dictionary = drops[f]
		if bool(row["dropped"]) and String(row["held"]) == "":
			out.append("%s:drop_without_hold" % f)
	return out
