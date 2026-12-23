## MOD-325 猎手感知前后的行动选择。只读原 HunterSystem.allowed_moves / senses_player / closest_to_player / farthest_from_player /
## random_of / _move / _step / on_player_step 与埋伏、巡逻、游荡、靠近、远离五类 next_node；距离用系统自己的 metric（MOD-287 同一口径），
## 不重做出生与追步，不改宿主。
##
## 原流程：每一小步先算能走的相邻点（按 map.neighbors 顺序；领地非空时只走领地里的、不走别的活猎手站着的点或其领地里的点），
## 再问行动逻辑；返回原地或不在能走的里 = 这一步没走成（_move 停）。速度几就试几步。随机数走 run.rng 的 hunters 流：
## 每调一次 rng() 序号 +1（种子 = hash(run_seed:hunters:序号)），游荡 / 巡逻 / 靠近游荡各用一次，靠近没感知先 randf 一次（不论走不走）。
class_name Mod325Move
extends RefCounted

const KINDS := {"AmbushBehavior": "ambush", "PatrolBehavior": "patrol", "WanderBehavior": "wander", "ApproachBehavior": "approach",
	"FleeBehavior": "flee"}


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	var n := String(sc.get_global_name()) if sc != null else ""
	return String(KINDS.get(n, "unknown:" + n))


static func _rng_at(sys: HunterSystem, k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:%d" % [sys.run.rng.run_seed, HunterSystem.STREAM, k])
	return r


## 站在 [param at] 时能走的相邻点（照原 allowed_moves，别的猎手按 [param pos] 里的位置）：每个邻点 {id, ok, why}
static func moves(sys: HunterSystem, h: Hunter, at: int, pos: Dictionary = {}) -> Array:
	var out: Array = []
	for id in sys.run.map.neighbors(at):
		var why := ""
		if not h.territory.is_empty() and not h.territory.has(id):
			why = "outside_territory"
		else:
			for other in sys.alive():
				if other.uid == h.uid:
					continue
				if int(pos.get(other.uid, other.node_id)) == id:
					why = "hunter_on:%d" % other.uid
					break
				if not other.territory.is_empty() and other.territory.has(id):
					why = "hunter_land:%d" % other.uid
					break
		out.append({"id": id, "ok": why == "", "why": why, "dist": sys.metric.distance(id, sys.player_node())})
	return out


static func _best(sys: HunterSystem, options: Array, fallback: int, far: bool) -> int:
	var best := fallback
	var best_d := sys.metric.distance(fallback, sys.player_node())
	for id in options:
		var d := sys.metric.distance(id, sys.player_node())
		if (d > best_d) if far else (d < best_d):
			best = id
			best_d = d
	return best


## 站在 [param at]、随机序号从 [param k] 起，这只猎手的行动逻辑这一小步选哪（随机数副本，不动本局）
static func pick(sys: HunterSystem, h: Hunter, at: int, pos: Dictionary = {}, k: int = -1) -> Dictionary:
	var def := sys.def_of(h)
	k = sys.run.rng.index_of(HunterSystem.STREAM) if k < 0 else k
	var rows := moves(sys, h, at, pos)
	var options: Array = []
	for r in rows:
		if bool(r["ok"]):
			options.append(int(r["id"]))
	var b: HunterBehavior = def.behavior if def != null else null
	var kind := _kind(b) if b != null else "none"
	var dist := sys.metric.distance(at, sys.player_node()) if sys.player_node() >= 0 else INF
	var rng_ := sys.sense_range(h)
	var sensed := dist <= rng_
	var out := {"at": at, "kind": kind, "rows": rows, "options": options, "dist": dist, "range": rng_, "sensed": sensed, "step": sys.step_count(),
		"k0": k, "draws": 0, "choice": at, "why": "", "roll": null}
	var draw := func(n: int) -> int:
		var r := _rng_at(sys, k + int(out["draws"]))
		out["draws"] = int(out["draws"]) + 1
		return options[r.randi_range(0, n - 1)]
	match kind:
		"none":
			out["why"] = "no_behavior"
		"ambush":
			out["why"] = "ambush"
		"wander":
			if options.is_empty():
				out["why"] = "empty"
			else:
				out["choice"] = draw.call(options.size())
				out["why"] = "wander"
		"patrol":
			var every := (b as PatrolBehavior).every_steps
			out["every"] = every
			if options.is_empty():
				out["why"] = "empty"
			elif sensed:
				out["choice"] = _best(sys, options, at, false)
				out["why"] = "sense_close"
			elif every > 0 and sys.step_count() % every == 0:
				out["choice"] = draw.call(options.size())
				out["why"] = "period_on"
			else:
				out["why"] = "period_off" if every > 0 else "period_zero"
		"approach":
			var wc := (b as ApproachBehavior).wander_chance
			out["wander_chance"] = wc
			if options.is_empty():
				out["why"] = "empty"
			elif sensed:
				out["choice"] = _best(sys, options, at, false)
				out["why"] = "sense_close"
			else:
				var r0 := _rng_at(sys, k)
				out["draws"] = 1
				var roll := r0.randf()
				out["roll"] = roll
				if roll < wc:
					out["choice"] = draw.call(options.size())
					out["why"] = "wander_go"
				else:
					out["why"] = "wander_stay"
		"flee":
			if options.is_empty():
				out["why"] = "empty"
			elif not sensed:
				out["why"] = "not_sensed"
			else:
				out["choice"] = _best(sys, options, at, true)
				out["why"] = "sense_far"
		_:
			out["why"] = "unknown"
	out["moves"] = int(out["choice"]) != at and options.has(int(out["choice"]))
	return out


## 照原 _move 复演一只猎手的这一回合（速度几步，没走成就停）：{steps, from, land, moved, draws, k_end, why}
static func plan(sys: HunterSystem, h: Hunter, pos: Dictionary = {}, k: int = -1, with_cooldown: bool = false) -> Dictionary:
	k = sys.run.rng.index_of(HunterSystem.STREAM) if k < 0 else k
	var def := sys.def_of(h)
	var out := {"uid": h.uid, "def": String(h.def_id), "from": h.node_id, "land": h.node_id, "moved": 0, "steps": [], "k0": k, "k_end": k, "why": "",
		"exact": def == null or _kind(def.behavior if def != null else null).begins_with("unknown") == false}
	if with_cooldown and h.cooldown > 0:
		out["why"] = "cooldown"
		return out
	if def == null:
		out["why"] = "no_def"
		return out
	if h.guarding:
		out["why"] = "guarding"
		return out
	var at := h.node_id
	for i in maxi(0, def.speed):
		var p := pick(sys, h, at, pos, k)
		(out["steps"] as Array).append(p)
		k += int(p["draws"])
		if not bool(p["moves"]):
			out["why"] = String(p["why"])
			break
		at = int(p["choice"])
		out["moved"] = int(out["moved"]) + 1
	out["land"] = at
	out["k_end"] = k
	return out


## 直接调原 _move 一次（不出生、不追步、不感知），与复演比落点、走了几步与随机序号
static func act(sys: HunterSystem, uid: int) -> Dictionary:
	var h := sys.by_uid(uid)
	if h == null:
		return {"ok": false, "why": "no_hunter", "diff": []}
	var p := plan(sys, h)
	var m0 := h.moved
	sys._move(h)
	var k1 := sys.run.rng.index_of(HunterSystem.STREAM)
	var diff: Array = []
	if h.node_id != int(p["land"]):
		diff.append("落点 %d != 复演 %d" % [h.node_id, int(p["land"])])
	if h.moved - m0 != int(p["moved"]):
		diff.append("走了 %d != 复演 %d" % [h.moved - m0, int(p["moved"])])
	if k1 != int(p["k_end"]):
		diff.append("随机序号 %d != 复演 %d" % [k1, int(p["k_end"])])
	return {"ok": true, "why": "", "plan": p, "land": h.node_id, "k": k1, "diff": diff}


## 一整回合（玩家刚走完、猎手动之前）照原 on_player_step 的移动部分按 alive() 顺序复演，后面的猎手按前面的新位置算能走的点
static func turn_plan(sys: HunterSystem) -> Dictionary:
	var pos := {}
	var k := sys.run.rng.index_of(HunterSystem.STREAM)
	var rows: Array = []
	var fresh := not sys.has_spawned and sys.step_count() >= (sys.config.spawn_after_steps if sys.config != null else 0)
	for h in sys.alive():
		var p := plan(sys, h, pos, k, true)
		pos[h.uid] = int(p["land"])
		k = int(p["k_end"])
		rows.append(p)
	return {"rows": rows, "k_end": k, "spawn_now": fresh, "chase": sys.chase_percent(), "paused": sys.paused(),
		"exact": not fresh and sys.chase_percent() <= 0 and not sys.paused()}


## 真实走一步（原 RunState.step_to）：在原进点闸门前插一层，玩家落点之后、猎手回合之前现算 turn_plan，之后比每只猎手的落点与随机序号。
## 闸门原样调用、走完换回；开打（建遭遇内容会再抽随机数）时只比落点
static func step(s: RunState, to: int) -> Dictionary:
	var sys := s.hunters
	if sys == null or s.travel == null:
		return {"ok": false, "why": "no_hunters", "diff": []}
	var box := {}
	var orig: Callable = s.travel.arrival_gate
	s.travel.arrival_gate = func(intent: MoveIntent, first: bool) -> bool:
		box["plan"] = turn_plan(sys)
		box["player"] = sys.player_node()
		return bool(orig.call(intent, first))
	var ok := s.step_to(to)
	s.travel.arrival_gate = orig
	var r := {"ok": ok, "why": "", "plan": box.get("plan", {}), "player": box.get("player", -1), "diff": [], "landed": {}}
	if not box.has("plan"):
		r["why"] = "no_turn"
		return r
	var tp: Dictionary = box["plan"]
	var engaged := int(s.events.pending.get("hunter", -1)) >= 0
	r["engaged"] = engaged
	if not bool(tp["exact"]):
		r["why"] = "inexact"
		return r
	var diff: Array = r["diff"]
	for p in tp["rows"]:
		var h := sys.by_uid(int(p["uid"]))
		var at := h.node_id if h != null else -1
		r["landed"][int(p["uid"])] = at
		if at != int(p["land"]):
			diff.append("猎手 %d 落点 %d != 复演 %d" % [int(p["uid"]), at, int(p["land"])])
	if not engaged and s.rng.index_of(HunterSystem.STREAM) != int(tp["k_end"]):
		diff.append("随机序号 %d != 复演 %d" % [s.rng.index_of(HunterSystem.STREAM), int(tp["k_end"])])
	return r
