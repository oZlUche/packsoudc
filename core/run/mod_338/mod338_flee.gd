## MOD-338 猎手普通逃跑的显示概率与实际冷却。只读原 HunterSystem._encounter_def / flee / on_player_step / check_engagement 与 NodeEvents.flee_roll；
## 只核普通逃跑：不接「脱身」技能、求饶（offer_ransom）或战败后果。
##
## 原规则：遭遇屏按「enc_ + 猎手定义 id（+ 档名）」合成一次、存进 NodeEvents.extra_defs，以后同 id 直接复用 —— 逃跑那一项的百分比是第一次合成时
## clampf(定义成功率 + 当时 flee_bonus, 0, 1) 写进文字的；选的时候 flee 按**当时**的 flee_bonus 现算，从 hunters 流抽一把（rng.randf() < 概率 = 逃掉），
## 逃掉这只猎手 cooldown = 定义的 flee_cooldown（之后每走一步 -1，归零前不动、不追、不开打），没逃掉按定义扣体力（spend_vitality 扣到 0 报 hunter 战败）后接着开打。
class_name Mod338Flee
extends RefCounted


## hunters 流下一把会抽到的数（不推进计数）
static func peek(run: RunState) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%d" % [run.rng.run_seed, HunterSystem.STREAM, run.rng.index_of(HunterSystem.STREAM)])
	return rng.randf()


static func chance_now(run: RunState, def: HunterDef) -> float:
	return clampf(def.flee_chance + run.buff_context().flee_bonus, 0.0, 1.0)


static func label_for(chance: float) -> String:
	return UiText.t("hunter.flee") % (chance * 100.0)


## 挂着的猎手遭遇：{uid, def, can_flee, options, shown, fresh, stale, chance, roll, will_escape, index, cooldown, vit}；没有返回空
static func look(run: RunState) -> Dictionary:
	var uid := int(run.events.pending.get("hunter", -1))
	var h := run.hunters.by_uid(uid) if run.hunters != null and uid >= 0 else null
	var def := run.hunters.def_of(h) if h != null else null
	var ev := run.events.pending_event()
	if h == null or def == null or ev == null:
		return {}
	var shown := ""
	var flee_at := -1
	for i in ev.options.size():
		for o in (ev.options[i] as EventOption).outcomes:
			if o is HunterFlee and (o as HunterFlee).skill == &"":
				shown = (ev.options[i] as EventOption).label
				flee_at = i
	var ch := chance_now(run, def)
	var roll := peek(run)
	return {"uid": uid, "def": String(def.id), "event": String(ev.id), "can_flee": def.can_flee(), "flee_at": flee_at, "options": ev.options.size(),
		"shown": shown, "fresh": label_for(ch) if def.can_flee() else "", "stale": shown != "" and shown != label_for(ch), "chance": ch,
		"roll": roll, "will_escape": roll < ch, "index": run.rng.index_of(HunterSystem.STREAM), "cooldown": h.cooldown, "vit": run.vitality.current,
		"fail_vitality": def.flee_fail_vitality, "flee_cooldown": def.flee_cooldown}


## 正式选逃跑（原 choose 走一次）：{before, escaped, predicted_ok, fights, defeats, index_after, draws, cooldown, cooldown_owner, vit_after, spent, others}
static func choose_flee(run: RunState) -> Dictionary:
	var before := look(run)
	if before.is_empty() or int(before["flee_at"]) < 0:
		return {"before": before, "ok": false, "why": "no_flee"}
	var others := {}
	for h in run.hunters.alive():
		if (h as Hunter).uid != int(before["uid"]):
			others[(h as Hunter).uid] = (h as Hunter).cooldown
	var fights: Array = []
	var defeats: Array = []
	var on_b := func(_n: MapNode, _r: BattleResult, won: bool) -> void: fights.append(won)
	var on_d := func(reason: StringName) -> void: defeats.append(String(reason))
	run.events.battle_finished.connect(on_b)
	run.events.defeated.connect(on_d)
	var ok := run.events.choose(int(before["flee_at"]))
	run.events.battle_finished.disconnect(on_b)
	run.events.defeated.disconnect(on_d)
	var h := run.hunters.by_uid(int(before["uid"]))
	var escaped := fights.is_empty() and defeats.is_empty() and h != null and h.alive and h.cooldown == int(before["flee_cooldown"])
	var others_after := {}
	for uid in others:
		var o := run.hunters.by_uid(int(uid))
		others_after[uid] = o.cooldown if o != null else -1
	return {"before": before, "ok": ok, "escaped": escaped, "predicted_ok": escaped == bool(before["will_escape"]), "fights": fights, "defeats": defeats,
		"index_after": run.rng.index_of(HunterSystem.STREAM), "draws": run.rng.index_of(HunterSystem.STREAM) - int(before["index"]),
		"cooldown": h.cooldown if h != null else -1, "alive": h != null and h.alive, "vit_after": run.vitality.current,
		"spent": int(before["vit"]) - run.vitality.current, "others_same": others_after == others, "pending_after": run.events.pending.duplicate()}


## 冷却怎么走：每走一步记这只猎手的 cooldown 与是否又挂上遭遇，直到再遭遇或走满 [param max_steps]
static func cooldown_walk(run: RunState, uid: int, max_steps: int = 8, keep_close := true) -> Array:
	var rows: Array = []
	for i in max_steps:
		var h := run.hunters.by_uid(uid)
		if h == null or run.is_over():
			break
		var moves := run.travel.available_moves()
		if moves.is_empty():
			break
		run.step_to(moves[0])
		h = run.hunters.by_uid(uid)
		if h != null and keep_close:
			h.node_id = run.travel.current_id     # 贴着玩家：冷却一归零就该撞上
			run.poke_hunters()
		var again := int(run.events.pending.get("hunter", -1)) == uid
		rows.append({"step": i + 1, "cooldown": h.cooldown if h != null else -1, "engaged": again})
		if again:
			break
		if not run.events.pending.is_empty():
			run.events.pending = {}     # 走到的点上的普通事件：这里不看
			run.close_sessions()
	return rows
