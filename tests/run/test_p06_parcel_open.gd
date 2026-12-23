## P06-4B r2 opening decision ([P06ParcelOpen]): arriving, finding, searching, cancelling, looking and
## leaving spend nothing; confirm gives one first-opening plan (keys in record order, receipt, record
## to drop) whatever the bag space, pickups or search charges; stale or foreign windows, wrong place,
## no parcel, replaced parcel are refused; once this run committed a receipt only the same container
## comes back (repeat confirm, re-sent request, source already removed), a missing container or
## disagreeing receipts are held; three paired samples; consecutive runs; failed write retried;
## save / load replay through JSON; inputs and the global random stream untouched.
extends RefCounted

const O := preload("res://core/run/p06_parcel_open.gd")
const MAP_A := "standard_ruins"
const MAP_B := "frost_marsh"
const SPOT := 9


static func _ex(run: Variant = "run-5", map_id := MAP_A) -> Dictionary:
	return {"run_id": run, "run_seed": 77, "map_id": map_id}


static func _parcel(event: Variant = "run-3", map_id := MAP_A) -> Dictionary:
	return {"map_id": map_id, "event_id": event, "items": [
		{"key": "run-3#11", "item": {"id": "iron_sword", "uid": -1}},
		{"key": "run-3#14", "item": {"id": "herb", "uid": -1, "count": 3}},
		{"key": "run-3#20", "item": {"id": "leather_pack", "uid": -1}},
	]}


static func _placed(run: Variant = "run-5", event: Variant = "run-3", node: Variant = SPOT, map_id := MAP_A) -> Dictionary:
	return {"run_id": run, "map_id": map_id, "event_id": event, "node_id": node}


static func _req(kind := O.CONFIRM, run: Variant = "run-5", event: Variant = "run-3", node: Variant = SPOT, map_id := MAP_A) -> Dictionary:
	return {"kind": kind, "run_id": run, "map_id": map_id, "event_id": event, "node_id": node}


static func _here(node: Variant = SPOT, operable := true) -> Dictionary:
	return {"node_id": node, "operable": operable}


## A save before opening: {parcel, placed, receipts, containers}
static func _state(run: Variant = "run-5") -> Dictionary:
	return {"parcel": _parcel(), "placed": _placed(run), "receipts": [], "containers": []}


static func _call(ex: Dictionary, rq: Dictionary, s: Dictionary, here := _here()) -> Dictionary:
	return O.decide(ex, rq, s["parcel"], s["placed"], here, s["receipts"], s["containers"])


static func run_quiet(t: TestCase) -> void:
	t.begin("P06-4B r2 · 不消耗：到达、发现、普通搜索、取消、查看、未开撤离都只是保持原状；取消后还能再开")
	var s := _state()
	var before := s.duplicate(true)
	for kind in [O.ARRIVE, O.DISCOVER, O.SEARCH, O.CANCEL, O.LEAVE]:
		var got := _call(_ex(), {"kind": kind}, s)
		t.eq([got["action"], got["reason"], got["plan"], got["container_id"]], [O.KEEP, kind, {}, null], "%s：保持原状、没有计划" % kind)
	for i in 5:
		var look := _call(_ex(), _req(O.VIEW), s)
		t.eq([look["action"], look["reason"]], [O.KEEP, O.VIEW], "开启前第 %d 次查看：保持原状" % (i + 1))
	t.eq(s, before, "一圈下来存档样子没变")
	var other_place := _call(_ex(), {"kind": O.SEARCH}, {"parcel": null, "placed": null, "receipts": [], "containers": []}, _here(3, false))
	t.eq(other_place["action"], O.KEEP, "别处的普通搜索（没包、没落点、不能操作）也只是保持原状")
	var cancel := _call(_ex(), _req(O.CANCEL), s)
	var reopen := _call(_ex(), _req(), s)
	t.eq([cancel["action"], reopen["action"], reopen["reason"]], [O.KEEP, O.OPEN, O.FIRST_OPEN], "暂不开启后再选开启：首次开启")


static func run_first_open(t: TestCase) -> void:
	t.begin("P06-4B r2 · 首次开启：计划写清本趟、地图、包裹事件、地点、按记录顺序的原件键、开启凭据和要失效的跨局记录；满包、零拾取、搜索用尽都不挡")
	var got := _call(_ex(), _req(), _state())
	t.eq([got["action"], got["reason"]], [O.OPEN, O.FIRST_OPEN], "确认：首次开启")
	var plan: Dictionary = got["plan"]
	var box := O.container_of("run-5", MAP_A, "run-3")
	t.eq(plan, {"run_id": "run-5", "map_id": MAP_A, "event_id": "run-3", "node_id": SPOT,
		"keys": ["run-3#11", "run-3#14", "run-3#20"],
		"receipt": {"run_id": "run-5", "map_id": MAP_A, "event_id": "run-3", "node_id": SPOT, "container_id": box},
		"drop_record": {"map_id": MAP_A, "event_id": "run-3"}}, "计划逐项（手写）")
	t.eq(got["container_id"], box, "容器编号 = 凭据里的那个")
	var full_here := _here()
	full_here["bag_free_cells"] = 0
	full_here["searches_left"] = 0
	var full_req := _req()
	full_req["take_count"] = 0
	full_req["request_id"] = "click-2"
	t.eq(O.decide(_ex(), full_req, _parcel(), _placed(), full_here, [], []), got, "背包满、一件不拿、普通搜索用尽、多带请求号：计划完全一样")
	t.eq(_call(_ex(), _req(), _state()), got, "同样输入再算一次：同一份计划")
	t.ne(O.container_of("run-5", MAP_A, "run-3"), O.container_of("run-6", MAP_A, "run-3"), "不同趟的容器编号不同")
	t.ne(O.container_of(5, MAP_A, "run-3"), O.container_of("5", MAP_A, "run-3"), "本趟编号 5 与「5」不同")
	var int_ids := O.decide(_ex(5), _req(O.CONFIRM, 5, 3), _parcel(3), _placed(5, 3), _here(), [], [])
	t.eq([int_ids["action"], int_ids["plan"]["event_id"]], [O.OPEN, 3], "本趟和事件用整数编号也行")


static func run_rejects(t: TestCase) -> void:
	t.begin("P06-4B r2 · 拒绝（保持原状、没有计划）：别趟窗口、异图、异图同节点、没有包、旧窗口指向同图新包、没落点、落点不是本趟本包、窗口 / 落点 / 玩家所在点对不上、此刻不能操作")
	var s := _state()
	var cases := [
		["上一趟的窗口", _ex(), _req(O.CONFIRM, "run-4"), s, _here(), O.OTHER_RUN],
		["窗口是另一张图的", _ex(), _req(O.CONFIRM, "run-5", "run-3", SPOT, MAP_B), s, _here(), O.OTHER_MAP],
		["异图同节点：在 B 图 9 号点，传进来的却是 A 图的包", _ex("run-5", MAP_B), _req(O.CONFIRM, "run-5", "run-3", SPOT, MAP_B),
			{"parcel": _parcel(), "placed": _placed("run-5", "run-3", SPOT, MAP_B), "receipts": [], "containers": []}, _here(), O.OTHER_MAP],
		["异图同节点：B 图没有包", _ex("run-5", MAP_B), _req(O.CONFIRM, "run-5", "run-3", SPOT, MAP_B),
			{"parcel": null, "placed": null, "receipts": [], "containers": []}, _here(), O.NO_PARCEL],
		["这张图没有包", _ex(), _req(), {"parcel": {}, "placed": _placed(), "receipts": [], "containers": []}, _here(), O.NO_PARCEL],
		["旧窗口指向旧包，图上已是新包", _ex(), _req(O.CONFIRM, "run-5", "run-2"), s, _here(), O.PARCEL_REPLACED],
		["本趟没有落点", _ex(), _req(), {"parcel": _parcel(), "placed": null, "receipts": [], "containers": []}, _here(), O.NO_LOCATION],
		["落点是上一趟的", _ex(), _req(), {"parcel": _parcel(), "placed": _placed("run-4"), "receipts": [], "containers": []}, _here(), O.LOCATION_MISMATCH],
		["落点是另一个包的", _ex(), _req(), {"parcel": _parcel(), "placed": _placed("run-5", "run-2"), "receipts": [], "containers": []}, _here(), O.LOCATION_MISMATCH],
		["窗口点的不是落点", _ex(), _req(O.CONFIRM, "run-5", "run-3", 4), s, _here(4), O.WRONG_NODE],
		["人不在落点上", _ex(), _req(), s, _here(4), O.WRONG_NODE],
		["落点此刻不能操作", _ex(), _req(), s, _here(SPOT, false), O.NOT_OPERABLE],
	]
	for c in cases:
		var st: Dictionary = c[3]
		var keep := st.duplicate(true)
		var got := O.decide(c[1], c[2], st["parcel"], st["placed"], c[4], st["receipts"], st["containers"])
		t.eq([got["action"], got["reason"], got["plan"], got["container_id"]], [O.REJECT, c[5], {}, null], "%s：拒绝（%s）" % [c[0], c[5]])
		t.eq(st, keep, "%s：输入没动" % c[0])


static func run_receipts(t: TestCase) -> void:
	t.begin("P06-4B r2 · 先查已提交凭据：开过以后再确认、重发请求、查看都只回到同一个容器，不再产生首次计划；容器缺失或凭据对不上就暂缓；别趟的凭据不算")
	var s := _state()
	var first := _call(_ex(), _req(), s)
	var after := O.committed(s, first)
	var box := String(first["container_id"])
	t.eq([after["parcel"], after["receipts"], after["containers"]], [null, [first["plan"]["receipt"]], [box]], "提交后：跨局记录没了、多一张凭据、多一个本局容器")
	for i in 3:
		var again := _call(_ex(), _req(), after)
		t.eq([again["action"], again["reason"], again["container_id"], again["plan"]], [O.RESTORE, O.RESTORED, box, {}], "第 %d 次重复确认：回到同一个容器，没有计划" % (i + 1))
	var resent := _req()
	resent["request_id"] = "click-9"
	t.eq(_call(_ex(), resent, after)["action"], O.RESTORE, "换个请求号重发：仍是同一个容器，换不到第二次资格")
	t.eq(_call(_ex(), _req(O.VIEW), after)["action"], O.RESTORE, "再访查看：直接看那个容器")
	var still := after.duplicate(true)
	still["parcel"] = _parcel()
	t.eq(_call(_ex(), _req(), still)["action"], O.RESTORE, "凭据在、跨局记录却还在（异常）：仍按凭据回到容器，不开第二次")
	var moved := after.duplicate(true)
	(moved["receipts"][0] as Dictionary)["node_id"] = 4
	t.eq([_call(_ex(), _req(), moved)["action"], _call(_ex(), _req(), moved)["reason"]], [O.HOLD, O.RECEIPT_MISMATCH], "凭据写着别的点：暂缓核实")
	var twice := after.duplicate(true)
	(twice["receipts"] as Array).append((twice["receipts"][0] as Dictionary).duplicate())
	t.eq(_call(_ex(), _req(), twice)["reason"], O.RECEIPT_TWICE, "同一个包两张凭据：暂缓")
	var other_event := after.duplicate(true)
	other_event["parcel"] = _parcel("run-4")
	t.eq([_call(_ex(), _req(O.CONFIRM, "run-5", "run-4"), other_event)["action"], _call(_ex(), _req(O.CONFIRM, "run-5", "run-4"), other_event)["reason"]],
		[O.HOLD, O.RECEIPT_OTHER], "本趟在这张图已开过另一个包，存档里又有一个包：身份矛盾，暂缓")
	for kind in [O.CONFIRM, O.VIEW]:
		var stale := _call(_ex(), _req(kind, "run-5", "run-2"), after)
		t.eq([stale["action"], stale["reason"], stale["plan"]], [O.REJECT, O.PARCEL_REPLACED, {}], "本趟已开过 run-3，旧窗口（%s）指向 run-2：只是过期，拒绝" % kind)
	var stale_other := _call(_ex(), _req(O.CONFIRM, "run-5", "run-2"), other_event)
	t.eq(stale_other["reason"], O.PARCEL_REPLACED, "存档里另有 run-4，窗口却指向 run-2：拒绝这个过期窗口")
	var away := _call(_ex(), _req(), after, _here(4))
	t.eq([away["action"], away["reason"]], [O.REJECT, O.WRONG_NODE], "开过的容器在 9 号点，人在 4 号点：拒绝")
	var busy := _call(_ex(), _req(), after, _here(SPOT, false))
	t.eq(busy["reason"], O.NOT_OPERABLE, "人在 9 号点但此刻不能操作：拒绝")
	var next_run := _call(_ex("run-6"), _req(O.CONFIRM, "run-6"), {"parcel": null, "placed": _placed("run-6"), "receipts": after["receipts"], "containers": []})
	t.eq([next_run["action"], next_run["reason"]], [O.REJECT, O.NO_PARCEL], "下一趟：上一趟的凭据不算，跨局记录已没了，没有包可开")
	var other_map := _call(_ex("run-5", MAP_B), _req(O.CONFIRM, "run-5", "run-3", SPOT, MAP_B),
		{"parcel": null, "placed": null, "receipts": after["receipts"], "containers": after["containers"]})
	t.eq(other_map["reason"], O.NO_PARCEL, "本趟去 B 图、同一个节点号：A 图的凭据不算")


static func run_pairs(t: TestCase) -> void:
	t.begin("P06-4B r2 · 三组成对样例：来源已删且同趟同点容器在 → 恢复；同凭据容器缺失 → 暂缓；旧窗口指向同图新包 → 拒绝；三者都不产生首次计划，各自对照组只改一处")
	var s := _state()
	var opened := O.committed(s, _call(_ex(), _req(), s))
	# pair 1: source removed, same run same spot container present
	var p1 := _call(_ex(), _req(), opened)
	var c1 := _call(_ex(), _req(), s)
	t.eq([p1["action"], p1["plan"], c1["action"]], [O.RESTORE, {}, O.OPEN], "1：来源已删、容器在 → 恢复原容器；对照（还没开过）→ 首次开启")
	# pair 2: same receipt, container missing
	var gone := opened.duplicate(true)
	gone["containers"] = []
	var p2 := _call(_ex(), _req(), gone)
	t.eq([p2["action"], p2["reason"], p2["plan"], _call(_ex(), _req(), opened)["action"]], [O.HOLD, O.CONTAINER_MISSING, {}, O.RESTORE],
		"2：凭据在、容器缺失 → 暂缓，不从历史重发；对照（容器在）→ 恢复")
	# pair 3: an old window on this map, the map now holds a newer parcel
	var newer := _state()
	newer["parcel"] = _parcel("run-4")
	newer["placed"] = _placed("run-5", "run-4")
	var p3 := _call(_ex(), _req(O.CONFIRM, "run-5", "run-3"), newer)
	var c3 := _call(_ex(), _req(O.CONFIRM, "run-5", "run-4"), newer)
	t.eq([p3["action"], p3["reason"], p3["plan"], c3["action"]], [O.REJECT, O.PARCEL_REPLACED, {}, O.OPEN], "3：旧窗口指向旧包、图上是新包 → 拒绝；对照（窗口是新包）→ 首次开启")


static func run_runs(t: TestCase) -> void:
	t.begin("P06-4B r2 · 连续多趟：A 图四趟到达、发现、查看、取消后撤离都不消耗；第五趟开启（一件不拿）后再访仍是同一个容器；第六趟没有旧包；之后同图新失败形成新包可再开")
	var save := {"parcel": _parcel(), "placed": null, "receipts": [], "containers": []}
	var start := save.duplicate(true)
	for n in [1, 2, 3, 4]:
		var run := "run-1%d" % n
		save["placed"] = _placed(run)
		for kind in [O.ARRIVE, O.DISCOVER, O.VIEW, O.CANCEL, O.LEAVE]:
			var rq := _req(kind, run) if kind == O.VIEW or kind == O.CANCEL else {"kind": kind}
			var got := O.decide(_ex(run), rq, save["parcel"], save["placed"], _here(), save["receipts"], save["containers"])
			t.check(got["action"] == O.KEEP, "第 %d 趟 %s：不消耗" % [n, kind])
		save["placed"] = null     # leaving the run drops this run's placement
	t.eq(save, start, "四趟下来包还在，什么都没变")
	save["placed"] = _placed("run-15")
	var open5 := O.decide(_ex("run-15"), _req(O.CONFIRM, "run-15"), save["parcel"], save["placed"], _here(), save["receipts"], save["containers"])
	t.eq(open5["action"], O.OPEN, "第五趟：开启")
	save = O.committed(save, open5)
	var box := String(open5["container_id"])
	for take in ["零取", "取一件", "再取一件"]:
		var back := O.decide(_ex("run-15"), _req(O.VIEW, "run-15"), save["parcel"], save["placed"], _here(), save["receipts"], save["containers"])
		t.eq([back["action"], back["container_id"]], [O.RESTORE, box], "第五趟%s后再访：同一个容器，不重新放物品" % take)
	save["placed"] = null
	save["containers"] = []     # the run ended: its container is gone with it
	var run6 := O.decide(_ex("run-16"), _req(O.CONFIRM, "run-16"), save["parcel"], _placed("run-16"), _here(), save["receipts"], save["containers"])
	t.eq([run6["action"], run6["reason"]], [O.REJECT, O.NO_PARCEL], "第六趟：没有旧包")
	var stale := O.decide(_ex("run-16"), _req(O.CONFIRM, "run-15"), save["parcel"], _placed("run-16"), _here(), save["receipts"], save["containers"])
	t.eq(stale["reason"], O.OTHER_RUN, "第六趟收到第五趟的旧请求：拒绝")
	var newer := O.decide(_ex("run-18"), _req(O.CONFIRM, "run-18", "run-17"), _parcel("run-17"), _placed("run-18", "run-17"), _here(), save["receipts"], [])
	t.check(newer["action"] == O.OPEN and String(newer["container_id"]) != box, "之后同图再败（run-17）形成新包：下一趟可以再开，新容器")


static func run_retry_reload(t: TestCase) -> void:
	t.begin("P06-4B r2 · 失败重试与存读重放：写盘失败就当没发生，再确认得到同一份计划；输入走 JSON 往返结果一样；开启后读档只回到容器")
	var s := _state()
	var first := _call(_ex(), _req(), s)
	var retry := _call(_ex(), _req(), s)     # the commit failed: the save is still s
	t.eq(retry, first, "写盘失败后重试：同一份计划、同一个容器编号（不会两次各开一份）")
	var js := func(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v))
	var ex5: Dictionary = js.call(_ex(5))
	var rq5: Dictionary = js.call(_req(O.CONFIRM, 5, 3, 9))
	var got := O.decide(ex5, rq5, js.call(_parcel(3)), js.call(_placed(5, 3, 9)), js.call(_here(9)), [], [])
	var plain := O.decide(_ex(5), _req(O.CONFIRM, 5, 3, 9), _parcel(3), _placed(5, 3, 9), _here(9), [], [])
	t.eq([got["action"], got], [O.OPEN, plain], "整数编号经 JSON 变成 9.0：读回后结果一样")
	var after := O.committed(s, first)
	var loaded: Dictionary = js.call(after)
	var back := O.decide(js.call(_ex()), js.call(_req()), loaded["parcel"], loaded["placed"], js.call(_here()), loaded["receipts"], loaded["containers"])
	t.eq([back["action"], back["container_id"]], [O.RESTORE, first["container_id"]], "开启后存档读回：回到同一个容器")


static func run_bad(t: TestCase) -> void:
	t.begin("P06-4B r2 · 坏记录与坏输入：记录里没有物品、空白键、重复键暂缓；缺字段、类型错判无效")
	var items_cases := [["没有物品", []], ["空白键", [{"key": " "}]], ["重复键", [{"key": "a#1"}, {"key": "a#1"}]], ["条目不是字典", ["a#1"]]]
	for c in items_cases:
		var p := _parcel()
		p["items"] = c[1]
		var got := O.decide(_ex(), _req(), p, _placed(), _here(), [], [])
		t.eq([got["action"], got["reason"], got["plan"]], [O.HOLD, O.BAD_ITEMS, {}], "%s：暂缓核实" % c[0])
	var bad := [
		["远征缺地图", {"run_id": "run-5"}, _req(), _parcel(), _placed(), _here(), [], []],
		["请求类型不认识", _ex(), {"kind": "grab"}, _parcel(), _placed(), _here(), [], []],
		["确认缺节点", _ex(), {"kind": O.CONFIRM, "run_id": "run-5", "map_id": MAP_A, "event_id": "run-3"}, _parcel(), _placed(), _here(), [], []],
		["所在点缺能否操作", _ex(), _req(), _parcel(), _placed(), {"node_id": SPOT}, [], []],
		["凭据清单不是数组", _ex(), _req(), _parcel(), _placed(), _here(), {}, []],
		["凭据缺容器", _ex(), _req(), _parcel(), _placed(), _here(), [_placed()], []],
		["容器编号空白", _ex(), _req(), _parcel(), _placed(), _here(), [], [""]],
		["包裹缺物品清单", _ex(), _req(), {"map_id": MAP_A, "event_id": "run-3"}, _placed(), _here(), [], []],
		["落点缺节点", _ex(), _req(), _parcel(), {"run_id": "run-5", "map_id": MAP_A, "event_id": "run-3"}, _here(), [], []],
		["编号是 9.5", _ex(), _req(O.CONFIRM, "run-5", "run-3", 9.5), _parcel(), _placed(), _here(), [], []],
	]
	for c in bad:
		var got := O.decide(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
		t.eq([got["action"], got["plan"]], [O.INVALID, {}], "%s：无效" % c[0])


static func run_purity(t: TestCase) -> void:
	t.begin("P06-4B r2 · 只读：判定不改任何输入、不动全局随机流；committed 返回新表，不改传入的存档样子")
	var s := _state()
	var opened := O.committed(s, _call(_ex(), _req(), s))
	var copies := [s.duplicate(true), opened.duplicate(true)]
	seed(4711)
	var r0 := randi()
	seed(4711)
	for i in 4:
		_call(_ex(), _req(), s)
		_call(_ex(), _req(), opened)
		_call(_ex(), _req(O.CONFIRM, "run-4"), s)
	t.eq(randi(), r0, "判定 12 次，全局随机流没动")
	t.eq([s, opened], copies, "两份存档样子原样")
	var res := _call(_ex(), _req(), s)
	(res["plan"]["keys"] as Array).append("x#1")
	t.eq(_call(_ex(), _req(), s)["plan"]["keys"], ["run-3#11", "run-3#14", "run-3#20"], "改返回的计划不影响下一次")
	for keep in [O.KEEP, O.REJECT, O.RESTORE, O.HOLD]:
		t.eq(O.committed(s, {"action": keep}), s, "%s：committed 原样返回" % keep)
