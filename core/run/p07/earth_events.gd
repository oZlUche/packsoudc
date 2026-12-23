class_name P07EarthEvents
extends RefCounted
## P07-1D 在一次真实战斗里看清防护给了谁（docs/collaboration/推进/发布/P07-1D.md）。
##
## 只记事实：真实战斗的结果交到 [GameFlow] 那一刻（[signal NodeEvents.battle_finished]），从这一场实际编译用的
## [member CombatantSpec.earth_grants]（[method BuildLayers.earth_guard_grants] 原样那一份）取数，
## 挑出「支柱上的大地守护盾真的分给了另一面邻盾」的那几对，按档、远征、战斗、来源、目标生成稳定事件键记进
## [member RunState.earth_events]。同一结果再收一遍只认已有的键，不重复记。
## 预览、试摆、演示、取消的一场根本没有战斗结果，碰不到这里；只给自己（大地位、没有邻盾的支柱）、穹顶都不算传递。
## 不改战斗数值、随机数、选牌和局外存档。这份记录只是「实际传递过」，不等于玩家已经发现（发现归 1B）。
##
## 一条事件：{key, slot, run_id, battle, node, from, to, from_def, to_def, from_cell: [x, y], to_cell: [x, y],
## from_gain, to_gain, role, faith, won, mode, extra}；from_gain / to_gain = 这一面盾从这份大地守护实际得到的额外格挡；
## mode = normal / trial（P07-1E 试用后的传递），extra = 试用时邻盾比普通多得的那份

const EARTH := &"earth"
## QA-Earth-Discovery 1D: battle id pinned on last_battle the first time a result is received
const BATTLE_KEY := "earth_battle"
const KEYS: Array[String] = ["key", "slot", "run_id", "battle", "node", "from", "to", "from_def", "to_def", "from_cell", "to_cell",
	"from_gain", "to_gain", "role", "faith", "won"]


## 这一份编译结果里实际发生的传递（不看开关、不记账）：[{from, to, from_def, to_def, from_cell, to_cell, from_gain, to_gain, role}]，按 from、to 升序
static func transfers(spec: CombatantSpec) -> Array:
	var out: Array = []
	if spec == null or spec.board == null or spec.earth_grants.is_empty():
		return out
	var own := {}
	for g in spec.earth_grants:
		var from := int((g as Dictionary).get("from", 0))
		if int(g.get("to", 0)) == from:
			own[from] = int(own.get(from, 0)) + int(g.get("amount", 0))
	for g in spec.earth_grants:
		var from := int((g as Dictionary).get("from", 0))
		var to := int(g.get("to", 0))
		if to == from or int(g.get("amount", 0)) <= 0:
			continue
		var a := spec.board.get_item(from)
		var b := spec.board.get_item(to)
		if a == null or b == null:
			continue
		out.append({"from": from, "to": to, "from_def": String(a.def.id), "to_def": String(b.def.id),
			"from_cell": [a.origin.x, a.origin.y], "to_cell": [b.origin.x, b.origin.y],
			"from_gain": int(own.get(from, 0)), "to_gain": int(g["amount"]), "role": String(g.get("role", "")),
			"mode": "trial" if bool(g.get("trial", false)) else "normal", "extra": int(g.get("extra", 0))})     # P07-1E：试用后传递分开记
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return [x["from"], x["to"]] < [y["from"], y["to"]])
	return out


## 稳定事件键：档、远征、战斗、来源、目标
static func key_of(slot: int, run_id: String, battle: String, from: int, to: int) -> String:
	return "earth|%d|%s|%s|%d>%d" % [slot, run_id, battle, from, to]


## 这一场的战斗标识：节点 + 战斗种子 + 这次远征的第几场（种子按节点定，同一点退回再打种子一样，靠场次分开；
## 场次在结果交来之前已经记上，同一结果再收一遍场次不变）
static func battle_of(run: RunState, last_battle: Dictionary) -> String:
	if not last_battle.has("rng_seed") or not last_battle.has("node"):
		return ""
	var nth := int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0))
	return "%d:%d:%d" % [int(last_battle["node"]), int(last_battle["rng_seed"]), nth]


## 收下一场真实战斗的结果：返回这一场的传递事件（已记过的原样返回，不重复记）；秒杀、没有编译快照、不是有效奉大地返回空
static func receive(run: RunState, slot: int, last_battle: Dictionary, won: bool) -> Array:
	var out: Array = []
	if run == null or bool(last_battle.get("smite", false)):
		return out
	var spec := last_battle.get("player", null) as CombatantSpec
	if spec == null or FaithTags.id_of_tag(spec.faith) != EARTH:
		return out
	# QA-Earth-Discovery 1D: the battle id is fixed the first time this result is received and kept on it,
	# so receiving the same result again after a later battle reuses the old key instead of minting a new one
	var battle := String(last_battle.get(BATTLE_KEY, ""))
	if battle == "":
		battle = battle_of(run, last_battle)
		if battle == "":
			return out
		last_battle[BATTLE_KEY] = battle
	for pair in transfers(spec):
		var key := key_of(slot, run.run_id, battle, int(pair["from"]), int(pair["to"]))
		if run.earth_events.has(key):
			out.append(run.earth_events[key])
			continue
		var ev := (pair as Dictionary).duplicate(true)
		ev["key"] = key
		ev["slot"] = slot
		ev["run_id"] = run.run_id
		ev["battle"] = battle
		ev["node"] = int(last_battle["node"])
		ev["faith"] = String(EARTH)
		ev["won"] = won
		run.earth_events[key] = ev
		out.append(ev)
	return out


## 读档：只收认得的事件（键对得上、字段齐），整数还原
static func load_ledger(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for k in raw:
		var ev: Variant = raw[k]
		if not (ev is Dictionary) or not String(k).begins_with("earth|"):
			continue
		var e := (ev as Dictionary).duplicate(true)
		if KEYS.any(func(x: String) -> bool: return not e.has(x)) or String(e["key"]) != String(k):
			continue
		for n in ["slot", "node", "from", "to", "from_gain", "to_gain"]:
			e[n] = int(e[n])
		e["mode"] = "trial" if String(e.get("mode", "normal")) == "trial" else "normal"     # P07-1E：1D 旧事件没有 = 普通传递
		e["extra"] = int(e.get("extra", 0))
		for c in ["from_cell", "to_cell"]:
			e[c] = [int((e[c] as Array)[0]), int((e[c] as Array)[1])] if e[c] is Array and (e[c] as Array).size() == 2 else [0, 0]
		out[String(k)] = e
	return out


## 战后关键反馈里的一行（[PostBattleFacts] 认 kind = earth）
static func fact_of(ev: Dictionary) -> Dictionary:
	return {"kind": PostBattleFacts.EARTH, "side": 0, "uid": int(ev.get("from", 0)), "value": int(ev.get("to_gain", 0)), "at": 0, "event": -1,
		"earth": ev.duplicate(true)}
