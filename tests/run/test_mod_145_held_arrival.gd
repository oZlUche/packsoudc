## MOD-145 猎手打断后恢复原抵达（[Mod145Arrival] [Mod145Run]）。真实部分：猎手定义、走一步被猎手在进点前追上（旅程挂起）、
## 猎手事件屏逃跑 / 迎战输给击退档 / 驱逐档、存读。模拟部分：猎手不动且放在目标点（原 134 测试同法）、对局结束（原 fail）、
## 挂起选项（直接写 held_option）、人被挪走（直接改 current_id）。每步与同样操作的原 resume_arrival 对照。
extends RefCounted

const H := preload("res://tests/run/test_hunters.gd")
const L := preload("res://tests/run/test_hunter_loss_134.gd")
const M := preload("res://core/run/mod_145/mod145_arrival.gd")
const Run := preload("res://core/run/mod_145/mod145_run.gd")


## 同样的两局：[a, b, defs, diff]；flee = 逃跑成功率，loss = 输了按哪档
static func _pair(c: TestSupport.Content, flee: float, loss: StringName = &"repel") -> Array:
	var base := H._first_def(c)
	var defs := L._still_defs(c, base.id)
	(defs[base.id] as HunterDef).flee_chance = flee
	var a: Array = L._ready_run(c, defs, base.id)
	var b: Array = L._ready_run(c, defs, base.id)
	for g in [a, b]:
		((g as Array)[1] as Hunter).loss_id = loss
	return [a, b]


## 猎手放到 [param to]、歇好，走过去（挂起）
static func _hold(g: Array, to: int) -> bool:
	var s: RunState = g[0]
	var h: Hunter = g[1]
	h.node_id = to
	h.cooldown = 0
	return s.step_to(to) and s.has_pending_arrival()


static func run_flee_and_repel(t: TestCase) -> void:
	t.begin("MOD-145 · 逃掉 / 击退留在点上：屏没了结前拒；之后只调一次原 resume_arrival，时钟、位置、钱、猎手不动，进点一次，与原版一致")
	var c := H._content()
	for spec in [[1.0, &"repel", 1], [0.0, &"repel", 0]]:
		var p := _pair(c, float(spec[0]), spec[1])
		var ga: Array = p[0]
		var gb: Array = p[1]
		var a: RunState = ga[0]
		var b: RunState = gb[0]
		var desk := M.new(b, "S1")
		desk.watch()
		var to := L._fresh_neighbor(b)
		t.eq(to, L._fresh_neighbor(a), "same neighbor")
		t.check(_hold(ga, to) and _hold(gb, to), "both held before the node")
		var f0 := desk.facts()
		t.eq([desk.look()["why"], desk.resume("r0")["why"], desk.facts()], [M.X_PENDING, M.X_PENDING, f0], "hunter screen open: refused, nothing moved")
		if int(spec[2]) == 0:
			b.board.clear()
			a.board.clear()
		t.check(a.events.choose(int(spec[2])) and b.events.choose(int(spec[2])), "both resolve the hunter screen")
		if b.is_over():
			t.eq(desk.resume("r1")["why"], M.X_OVER, "lost all vitality: over")
			continue
		var lk := desk.look()
		t.eq([lk["why"], lk["hold"]["to"], lk["hold"]["first"]], ["", to, true], "hold recorded: target and first")
		var r := desk.resume("r1")
		t.check(a.resume_arrival(), "original resumes")
		var rc: Dictionary = r["receipt"]
		t.eq(rc["after"], M.new(a, "S1").facts(), "same as original")
		t.eq([rc["same_walk"], rc["entered"], rc["visited_before"], rc["visited_after"]], [true, [[to, true]], false, b.map.get_node(to).is_visited()],
			"no re-walk, no re-pay, hunters unmoved; entered once")
		t.eq([desk.resume("r1")["why"], desk.resume("r2")["why"]], [M.X_REPLAY, M.X_NONE], "same req replay; nothing left")


static func run_expel(t: TestCase) -> void:
	t.begin("MOD-145 · 驱逐：进点取消，记成 cancelled，续不了；之后普通再走一遍照原样")
	var c := H._content()
	var p := _pair(c, 0.0, &"expel")
	var ga: Array = p[0]
	var gb: Array = p[1]
	var a: RunState = ga[0]
	var b: RunState = gb[0]
	var desk := M.new(b, "S1")
	desk.watch()
	var to := L._fresh_neighbor(b)
	t.check(_hold(ga, to) and _hold(gb, to), "held")
	a.board.clear()
	b.board.clear()
	t.check(a.events.choose(0) and b.events.choose(0), "fight and lose")
	if b.is_over():
		t.eq(desk.look()["why"], M.X_CANCELLED, "over after expel: cancelled")
		return
	t.eq([desk.look()["why"], desk.resume("e1")["why"], b.travel.current_id == a.travel.current_id], [M.X_CANCELLED, M.X_CANCELLED, true], "expelled: cancelled")
	t.eq(String(desk.book["holds"][desk.book["last"]]["state"]), "cancelled", "record says cancelled")
	(ga[1] as Hunter).cooldown = 99
	(gb[1] as Hunter).cooldown = 99
	a.events.pending = {}
	b.events.pending = {}
	t.check(a.step_to(to) and b.step_to(to), "walk again")
	t.eq([desk.facts(), b.has_pending_arrival()], [M.new(a, "S1").facts(), false], "plain arrival same as original, no hold")


static func run_revisit_reentry(t: TestCase) -> void:
	t.begin("MOD-145 · 回到走过的点被追上（首次 = false）：续进走原再访；续的那一下里再调 = busy；号换条拒")
	var c := H._content()
	var p := _pair(c, 1.0)
	var ga: Array = p[0]
	var gb: Array = p[1]
	var a: RunState = ga[0]
	var b: RunState = gb[0]
	var desk := M.new(b, "S1")
	desk.watch()
	var from := b.travel.current_id
	var to := L._fresh_neighbor(b)
	for g in [ga, gb]:
		((g as Array)[1] as Hunter).cooldown = 99
		var s: RunState = (g as Array)[0]
		s.step_to(to)
		s.events.pending = {}
		s.step_to(from)
		s.events.pending = {}
	t.check(b.map.get_node(to).is_visited(), "to is visited now")
	t.check(_hold(ga, to) and _hold(gb, to), "held on a visited node")
	t.eq(desk.look()["hold"]["first"], false, "first = false")
	t.check(a.events.choose(1) and b.events.choose(1), "flee")
	var inner := {}
	var poke := func(_id: int, _first: bool) -> void:
		inner["r"] = desk.resume("inner")
	b.arrived.connect(poke)
	var r := desk.resume("v1")
	b.arrived.disconnect(poke)
	t.check(a.resume_arrival(), "original")
	t.eq([inner.get("r", {}).get("why", ""), r["receipt"]["entered"], r["receipt"]["after"]], [M.X_BUSY, [[to, false]], M.new(a, "S1").facts()],
		"re-entry refused; revisit as original")
	# 再挂一次：同号换条拒
	b.step_to(from)
	b.events.pending = {}
	t.check(_hold(gb, to), "held again")
	t.eq(desk.resume("v1")["why"], M.X_REQ_REUSED, "same req, other hold")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-145 · 结束（模拟）拒；停猎手照样续进且与原版一致；只挂选项交原服务；人被挪走（模拟）拒；没挂起时普通进点不变")
	var c := H._content()
	var p := _pair(c, 1.0)
	var gb: Array = p[1]
	var b: RunState = gb[0]
	var desk := M.new(b, "S1")
	desk.watch()
	var to := L._fresh_neighbor(b)
	t.check(_hold(gb, to), "held")
	b.events.choose(1)
	b.fail(&"mod145_test")
	t.eq(desk.resume("x1")["why"], M.X_OVER, "over")
	var p2 := _pair(c, 1.0)
	var ga2: Array = p2[0]
	var gb2: Array = p2[1]
	var a2: RunState = ga2[0]
	var b2: RunState = gb2[0]
	var d2 := M.new(b2, "S1")
	d2.watch()
	var to2 := L._fresh_neighbor(b2)
	t.check(_hold(ga2, to2) and _hold(gb2, to2), "held")
	a2.events.choose(1)
	b2.events.choose(1)
	t.check(a2.set_module_enabled(&"hunters", false) and b2.set_module_enabled(&"hunters", false), "hunters paused")
	var r2 := d2.resume("x2")
	t.check(a2.resume_arrival(), "original resumes with hunters paused")
	t.eq([r2["ok"], r2["receipt"]["after"]], [true, M.new(a2, "S1").facts()], "paused hunters: resumes, same as original")
	var p3 := _pair(c, 1.0)
	var b3: RunState = (p3[1] as Array)[0]
	var d3 := M.new(b3, "S1")
	d3.watch()
	b3.events.held_option = {"node": b3.travel.current_id, "type": "event"}
	t.eq(d3.look()["why"], M.X_OPTION, "option hold: left to the original service")
	b3.events.held_option = {}
	var to3 := L._fresh_neighbor(b3)
	t.check(_hold(p3[1], to3), "held")
	b3.events.choose(1)
	b3.travel.current_id = b3.travel.history[b3.travel.history.size() - 2]
	t.eq(d3.resume("x3")["why"], M.X_MOVED, "player moved away (simulated): refused")
	var p4 := _pair(c, 1.0)
	var ga4: Array = p4[0]
	var gb4: Array = p4[1]
	var d4 := M.new(gb4[0], "S1")
	d4.watch()
	var to4 := L._fresh_neighbor(gb4[0])
	for g in [ga4, gb4]:
		((g as Array)[1] as Hunter).cooldown = 99
		((g as Array)[0] as RunState).step_to(to4)
	t.eq([d4.facts(), (d4.book["holds"] as Dictionary).size()], [M.new(ga4[0], "S1").facts(), 0], "no hold: plain arrival unchanged")


static func run_load(t: TestCase) -> void:
	t.begin("MOD-145 · 挂起后两轮存读：记录接上、键不变；了结后续进与同样存读的原版一致")
	var c := H._content()
	var base := H._first_def(c)
	var p := _pair(c, 1.0)
	var ga: Array = p[0]
	var gb: Array = p[1]
	var desk := M.new(gb[0], "S1")
	desk.watch()
	var to := L._fresh_neighbor(gb[0])
	t.check(_hold(ga, to) and _hold(gb, to), "held")
	var k0 := desk.key_now()
	var defs := L._still_defs(c, base.id)
	(defs[base.id] as HunterDef).flee_chance = 1.0
	var diff := H._difficulty([base.id] as Array[StringName])
	var a: RunState = ga[0]
	var b: RunState = gb[0]
	var book := desk.book
	for i in 2:
		var out: Array = []
		for s in [a, b]:
			var s2 := RunState.from_dict(JSON.parse_string(JSON.stringify((s as RunState).to_dict())), c.chapter, c.items, c.enemies, c.sets)
			s2.difficulty = diff
			s2.hunter_defs = defs
			s2.install_modules()
			out.append(s2)
		a = out[0]
		b = out[1]
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
	var d2 := M.new(b, "S1", book)
	d2.watch()
	t.eq([d2.key_now(), d2.look()["why"], (d2.book["holds"] as Dictionary).size()], [k0, M.X_PENDING, 1], "after loads: same hold, screen still open")
	t.check(a.events.choose(1) and b.events.choose(1), "flee")
	var r := d2.resume("l1")
	t.check(a.resume_arrival(), "original")
	t.eq([r["receipt"]["after"], r["receipt"]["entered"]], [M.new(a, "S1").facts(), [[to, true]]], "same as original after loads")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
