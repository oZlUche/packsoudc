## MOD-310：猎手追步积累和安全距离，只读明细。
##
## 在局副本上沿原 on_player_step 对一只猎手的那一段走一回合：歇着就只减一步冷却；否则 _move（速度几就几次机会，每次调原 _step，
## 记前后位置、可走点数、走没走成），再（不是刚出现那一步时）_chase：这一档的百分数 × 速度攒进积累、蓄满封顶、普通步后到玩家的距离、
## 开打距离 + 安全窗口、可走点数，然后是哪种结果——不追（pct 0 / 无定义 / 驻守 / 速度 0）、没满、太近留着、无路留着、
## 用掉一次机会（实际多走一步 / 行动逻辑选了站着也算用掉）。每次都记积累前后、chased、随机流序号。
## 另在第二个副本上照原代码走同一回合，比位置、积累、moved、chased 与随机流。不重判领地、遭遇或感知；真局不动。
class_name Mod310Chase
extends RefCounted

const K := preload("res://core/run/mod_310/mod310_keys.gd")


static func copy_of(run: RunState, difficulty: DifficultyDef, defs: Dictionary) -> RunState:
	var c := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	c.difficulty = difficulty
	c.hunter_defs = defs
	c.install_modules()
	return c


static func _mark(c: RunState, h: Hunter) -> Dictionary:
	return {"node": h.node_id, "chase": h.chase, "moved": h.moved, "chased": h.chased, "cooldown": h.cooldown,
		"rng": c.rng.index_of(HunterSystem.STREAM)}


## 一回合：{on, why, steps, chase, start, end, real_end, same, copy}
static func turn(run: RunState, difficulty: DifficultyDef, defs: Dictionary, uid: int, fresh: bool = false, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var c := copy_of(run, difficulty, defs)
	var sys := c.hunters
	var h := sys.by_uid(uid) if sys != null else null
	if h == null or not h.alive:
		return {"on": true, "why": "no_hunter"}
	var def := sys.def_of(h)
	var start := _mark(c, h)
	var steps: Array = []
	var chase := {"why": "skipped"}
	if h.cooldown > 0:
		h.cooldown -= 1
		chase = {"why": "cooldown"}
	else:
		if def != null and not h.guarding:
			for i in maxi(0, def.speed):
				var before := h.node_id
				var opts := sys.allowed_moves(h).size()
				var ok := sys._step(h, def)
				steps.append({"try": i, "from": before, "to": h.node_id, "options": opts, "moved": ok})
				if not ok:
					break
				h.moved += 1
		if fresh:
			chase = {"why": "fresh"}
		else:
			chase = _chase(sys, h, def)
	var end := _mark(c, h)
	# 原代码照走一回合
	var c2 := copy_of(run, difficulty, defs)
	var h2 := c2.hunters.by_uid(uid)
	if h2.cooldown > 0:
		h2.cooldown -= 1
	else:
		c2.hunters._move(h2)
		if not fresh:
			c2.hunters._chase(h2)
	var real_end := _mark(c2, h2)
	return {"on": true, "why": "ok", "speed": def.speed if def != null else 0, "guarding": h.guarding, "steps": steps, "chase": chase,
		"start": start, "end": end, "real_end": real_end, "same": end == real_end, "copy": c}


static func _chase(sys: HunterSystem, h: Hunter, def: HunterDef) -> Dictionary:
	var pct := sys.chase_percent()
	var out := {"pct": pct, "window": sys.chase_window()}
	if pct <= 0:
		out["why"] = "no_pct"
		return out
	if def == null:
		out["why"] = "no_def"
		return out
	if h.guarding:
		out["why"] = "guarding"
		return out
	if def.speed <= 0:
		out["why"] = "no_speed"
		return out
	var before := h.chase
	var raw := h.chase + pct * def.speed
	h.chase = mini(raw, HunterSystem.CHASE_FULL)
	var dist := sys.distance_to_player(h)
	var limit := def.engage_range + sys.chase_window()
	var opts := sys.allowed_moves(h)
	out.merge({"before": before, "gain": pct * def.speed, "raw": raw, "capped": raw > HunterSystem.CHASE_FULL, "after_gain": h.chase,
		"distance": dist, "limit": limit, "options": opts.size()})
	if h.chase < HunterSystem.CHASE_FULL:
		out["why"] = "not_full"
	elif dist <= limit:
		out["why"] = "close"
	elif opts.is_empty():
		out["why"] = "no_move"
	else:
		h.chase -= HunterSystem.CHASE_FULL
		var from := h.node_id
		var ok := sys._step(h, def)
		if ok:
			h.chased += 1
		out.merge({"why": "moved" if ok else "stood", "from": from, "to": h.node_id})
	out["left"] = h.chase
	return out
