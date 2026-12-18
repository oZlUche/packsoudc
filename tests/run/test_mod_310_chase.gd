extends RefCounted
## MOD-310：猎手追步积累和安全距离。真局（hunter_1 靠近型）副本上走一回合，与另一副本照原代码走的比位置、积累、moved、chased、随机流：
## 零速度、驻守、没有百分数、多次行动、刚满与超满、开打距离加安全窗口以内、无合法路、可走却站定、刚出现、歇着、跨回合读回。

const K := preload("res://core/run/mod_310/mod310_keys.gd")
const M := preload("res://core/run/mod_310/mod310_chase.gd")
const H := preload("res://tests/run/test_hunters.gd")


class Stay extends HunterBehavior:
	func next_node(h: Hunter, _sys: HunterSystem, _options: Array[int]) -> int:
		return h.node_id


static func _setup(pct: int, window: int, speed: int) -> Dictionary:
	var c := H._content()
	var defs := H._copy_defs(c.hunter_defs)
	var def: HunterDef = defs[&"hunter_1"]
	def.speed = speed
	def.engage_range = 0.0
	def.territory_radius = 0.0
	var diff := H._difficulty([&"hunter_1"] as Array[StringName], 1, 4.0)
	diff.hunter_chase_percent = pct
	diff.hunter_chase_window = window
	var s := H._start(c, defs, diff)
	if s == null or not H._step_once(s) or s.hunters.alive().is_empty():
		return {}
	s.events.pending = {}
	var h: Hunter = s.hunters.alive()[0]
	h.cooldown = 0
	return {"s": s, "diff": diff, "defs": defs, "def": def, "h": h}


static func _turn(su: Dictionary, fresh: bool = false) -> Dictionary:
	return M.turn(su["s"], su["diff"], su["defs"], (su["h"] as Hunter).uid, fresh)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-310 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.turn(null, null, {}, 1, false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_basic(t: TestCase) -> void:
	t.begin("MOD-310 · 零速度、驻守、没有百分数、多次行动、刚出现、歇着")
	var su := _setup(30, 0, 0)
	t.check(not su.is_empty(), "开得了局")
	if su.is_empty():
		return
	var r0 := _turn(su)
	t.eq([r0["steps"], r0["chase"]["why"], r0["end"]["chase"]], [[], "no_speed", 0], "速度 0：没有机会、不攒")
	t.check(r0["same"], "与原代码相同")
	(su["def"] as HunterDef).speed = 2
	(su["h"] as Hunter).guarding = true
	var rg := _turn(su)
	t.eq([rg["steps"], rg["chase"]["why"]], [[], "guarding"], "驻守：不走不攒")
	t.check(rg["same"], "与原代码相同")
	(su["h"] as Hunter).guarding = false
	var r2 := _turn(su)
	t.check((r2["steps"] as Array).size() >= 1 and (r2["steps"] as Array).size() <= 2, "速度 2：至多两次机会（走不成就停）")
	t.eq([r2["chase"]["gain"], r2["end"]["chase"]], [60, 60], "30% × 2 = 攒 60")
	t.eq(r2["end"]["moved"] - r2["start"]["moved"], (r2["steps"] as Array).filter(func(x: Dictionary) -> bool: return x["moved"]).size(), "moved 增量 = 走成的普通步")
	t.check(r2["same"], "与原代码相同（位置、积累、随机流）")
	var rf := _turn(su, true)
	t.eq([rf["chase"]["why"], rf["end"]["chase"]], ["fresh", 0], "刚出现那一步：不攒")
	t.check(rf["same"], "与原代码相同")
	(su["h"] as Hunter).cooldown = 2
	var rc := _turn(su)
	t.eq([rc["chase"]["why"], rc["steps"], rc["end"]["cooldown"], rc["end"]["node"]], ["cooldown", [], 1, rc["start"]["node"]], "歇着：只减冷却")
	t.check(rc["same"], "与原代码相同")
	(su["h"] as Hunter).cooldown = 0
	var none := _setup(0, 0, 1)
	t.eq(_turn(none)["chase"]["why"], "no_pct", "没有百分数：不攒")


static func run_full(t: TestCase) -> void:
	t.begin("MOD-310 · 刚满、超满、安全窗口以内、无合法路、可走却站定")
	var su := _setup(60, 0, 1)
	if su.is_empty():
		t.check(false, "开不了局")
		return
	var h: Hunter = su["h"]
	h.chase = 40
	var r := _turn(su)
	t.eq([r["chase"]["after_gain"], r["chase"]["why"], r["chase"]["left"]], [100, "moved", 0], "40 + 60 = 刚满：多走一步、清零")
	t.eq(r["end"]["chased"] - r["start"]["chased"], 1, "chased +1")
	t.check(r["same"], "与原代码相同")
	h.chase = 90
	var ro := _turn(su)
	t.eq([ro["chase"]["raw"], ro["chase"]["capped"], ro["chase"]["left"]], [150, true, 0], "90 + 60 = 150 封顶 100：多走一步后剩 0（多的丢了）")
	t.check(ro["same"], "与原代码相同")
	# 安全窗口以内：窗口大到够着
	var near := _setup(60, 99, 1)
	(near["h"] as Hunter).chase = 40
	var rn := _turn(near)
	t.eq([rn["chase"]["why"], rn["chase"]["left"]], ["close", 100], "距离 ≤ 开打距离 + 窗口：留着满值不多走")
	t.check(rn["same"], "与原代码相同")
	# 恰好在边界：窗口 = 普通步后的距离
	var edge := _setup(60, 0, 1)
	(edge["h"] as Hunter).chase = 40
	var probe := _turn(edge)
	var d := int(probe["chase"]["distance"])
	var eq := _setup(60, d, 1)
	(eq["h"] as Hunter).chase = 40
	var re := _turn(eq)
	t.eq([re["chase"]["distance"], re["chase"]["limit"], re["chase"]["why"]], [float(d), float(d), "close"], "恰好等于开打距离 + 窗口（%d）：算够近" % d)
	t.check(re["same"], "与原代码相同")
	var past := _setup(60, d - 1, 1)
	(past["h"] as Hunter).chase = 40
	t.eq(_turn(past)["chase"]["why"], "moved", "窗口小一步：多走")
	# 无合法路
	h.chase = 40
	h.territory = [h.node_id] as Array[int]
	var rb := _turn(su)
	t.eq([rb["steps"][0]["options"], rb["steps"][0]["moved"], rb["chase"]["why"], rb["chase"]["left"]], [0, false, "no_move", 100], "无路：不走、满值留着")
	t.check(rb["same"], "与原代码相同")
	h.territory = [] as Array[int]
	# 可走却站定
	(su["def"] as HunterDef).behavior = Stay.new()
	h.chase = 40
	var rs := _turn(su)
	t.eq([rs["chase"]["why"], rs["chase"]["left"], rs["end"]["node"]], ["stood", 0, rs["start"]["node"]], "可走却站定：机会用掉、积累清零、原地")
	t.eq(rs["end"]["chased"], rs["start"]["chased"], "chased 不加")
	t.check(rs["same"], "与原代码相同")


static func run_readback(t: TestCase) -> void:
	t.begin("MOD-310 · 跨回合读回：积累跟着存档，下一回合与不读回的相同")
	var su := _setup(30, 0, 1)
	if su.is_empty():
		t.check(false, "开不了局")
		return
	var r1 := _turn(su)
	var c1: RunState = r1["copy"]
	var uid := (su["h"] as Hunter).uid
	t.eq(c1.hunters.by_uid(uid).chase, 30, "第一回合攒 30")
	var r2 := M.turn(c1, su["diff"], su["defs"], uid)
	t.eq(r2["start"]["chase"], 30, "读回后积累 30")
	t.eq(r2["end"]["chase"], 60, "第二回合到 60")
	t.check(r2["same"], "与原代码相同")
	var before := JSON.stringify((su["s"] as RunState).to_dict())
	_turn(su)
	t.eq(JSON.stringify((su["s"] as RunState).to_dict()), before, "真局不动")
