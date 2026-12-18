## MOD-150：自然生长与离板重置的薄层 —— 真实时钟、真实棋盘通知、原 GrowthModule 与原曲线；
## 本层只读事实、预演、记前后差异、一次处理请求
extends RefCounted

const G207 := preload("res://tests/run/test_growth_207.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")


static func _ctx(seed_id: StringName = &"thorn_seed") -> Dictionary:
	var c := CS._content()
	var f := G207._setup(c, seed_id)
	if f.is_empty():
		return {}
	var g := Mod150Growth.new()
	g.watch(f["run"])
	f["c"] = c
	f["g"] = g
	return f


static func _row(look: Dictionary, uid: int) -> Dictionary:
	for r in look["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func _pre(p: Dictionary, uid: int) -> Dictionary:
	for r in p["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func _tags_of(rows: Array, uid: int) -> Array:
	var out: Array = []
	for r in rows:
		for ch in r["changes"]:
			if int(ch["uid"]) == uid:
				out.append_array(ch["tags"])
	return out


static func _go(g: Mod150Growth, id: String, op: String, extra: Dictionary = {}) -> Dictionary:
	var req := {"id": id, "op": op, "stamp": Mod150Growth.look(g.run)["stamp"]}
	req.merge(extra, true)
	return g.go(req)


static func run_wait_and_walk(t: TestCase) -> void:
	t.begin("MOD-150 · 原地多点耗时与走一步：预演 = 真实结果；差异行按时钟实际增量；升阶、扎根、grown 通知一致")
	var f := _ctx()
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	var fresh := _row(Mod150Growth.look(s), sd.uid)
	t.eq(String(fresh["why"]), Mod150Growth.WHY_GROWS, "种子在包里：会长")
	t.check(int(fresh["bag"]) == (f["bag"] as ItemInstance).uid, "所在包 = 包 A")
	var p3 := Mod150Growth.preview(s, 3)
	t.eq(_pre(p3, sd.uid)["after"], {"stage": 0, "ticks": 3}, "预演 3 步：0 阶 3 步")
	t.eq(GrowthProfile.ticks_of(sd), 0, "预演不写实例")
	var r1 := _go(g, "w1", "wait", {"n": 3})
	t.check(bool(r1["ok"]), "原地耗 3 步")
	t.eq(GrowthProfile.ticks_of(sd), 3, "真实：3 步")
	t.eq(int(r1["after"]["total"]) - int(r1["before"]["total"]), 3, "时钟增量 3")
	t.check(not (r1["rows"] as Array).is_empty() and String(r1["rows"][0]["kind"]) == "clock" and int(r1["rows"][0]["delta"]) == 3, "差异行：clock，delta 3")
	t.eq(_tags_of(r1["rows"], sd.uid), ["grow"], "差异：长了")
	t.eq(Mod150Growth.preview(s, 0)["why"], "no_delta", "0 步不预演")
	# 走一步：取实际增量对预演
	var at := s.travel.current_id
	var pick := -1
	for nb in s.map.neighbors(at):
		var node := s.map.get_node(nb)
		if node != null and node.type != &"battle":
			pick = nb
			break
	if pick < 0 and not s.map.neighbors(at).is_empty():
		pick = s.map.neighbors(at)[0]
	var guesses := {}
	for d in range(1, 4):
		guesses[d] = _pre(Mod150Growth.preview(s, d), sd.uid)["after"]
	var grown: Array = []
	GrowthModule.of(s).grown.connect(func(uid: int, st: int): grown.append([uid, st]))
	var r2 := _go(g, "walk1", "walk", {"to": pick})
	t.check(bool(r2["ok"]), "走一步到 %d" % pick)
	var d2 := int(r2["after"]["total"]) - int(r2["before"]["total"])
	t.check(d2 >= 1, "走一步花了 %d" % d2)
	var real := {"stage": GrowthProfile.stage_of(sd), "ticks": GrowthProfile.ticks_of(sd)}
	t.eq(real, guesses.get(d2, {}), "走一步：真实 = 按实际增量的预演")
	if GrowthProfile.stage_of(sd) == 0:
		var need := int(sd.def.growth.stages[0].after) - GrowthProfile.ticks_of(sd)
		var pn := _pre(Mod150Growth.preview(s, need), sd.uid)
		t.check(bool(pn["up"]), "预演 %d 步：升阶" % need)
		var r3 := _go(g, "w2", "wait", {"n": need})
		t.check(bool(r3["ok"]) and _tags_of(r3["rows"], sd.uid).has("up"), "差异：升阶")
	t.eq(GrowthProfile.stage_of(sd), 1, "到茎叶")
	t.eq(grown, [[sd.uid, 1]], "grown 通知一次")
	var lit := _row(Mod150Growth.look(s), sd.uid)
	t.check(bool(lit["locked"]) and s.board.is_locked(sd.uid), "事实行与棋盘：扎根")
	t.eq(int(lit["ticks"]), 0, "升阶后不结转")
	var big := _ctx(&"moonherb_seed")
	var bs: RunState = big["run"]
	var bp := _pre(Mod150Growth.preview(bs, 50), (big["seed"] as ItemInstance).uid)
	_go(big["g"], "b", "wait", {"n": 50})
	t.eq(bp["after"], {"stage": GrowthProfile.stage_of(big["seed"]), "ticks": GrowthProfile.ticks_of(big["seed"])}, "一次 50 步：预演 = 真实（最多升一阶）")
	t.eq(int(bp["after"]["stage"]), 1, "只升一阶")
	s.dispose()
	bs.dispose()


static func run_move_drag(t: TestCase) -> void:
	t.begin("MOD-150 · 包内换位与拖起放下不算离板：序号不变、计数还在；拿在手上记 hand，放回记 back，不清零")
	var f := _ctx()
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	_go(g, "w", "wait", {"n": 3})
	var seq := sd.placed_seq
	var m := _go(g, "m", "move", {"uid": sd.uid, "at": Vector2i(0, 1)})
	t.check(bool(m["ok"]), "包里挪位")
	t.eq(sd.placed_seq, seq, "序号不变")
	t.eq(GrowthProfile.ticks_of(sd), 3, "计数还在")
	t.check(not _tags_of(m["rows"], sd.uid).has("reset"), "差异里没有清零")
	var d := _go(g, "d", "drag", {"uid": sd.uid, "at": Vector2i(0, 0)})
	t.check(bool(d["ok"]), "拖起再放下")
	var tags := _tags_of(d["rows"], sd.uid)
	t.check(tags.has("hand") and tags.has("back"), "差异：hand → back（%s）" % [tags])
	t.check(not tags.has("reset") and not tags.has("reseq"), "不清零、不换序号")
	t.eq(GrowthProfile.ticks_of(sd), 3, "计数还在")
	t.eq(Mod150Growth.preview(s, 1)["resets"], [], "预演：无人要清零")
	var bad := _go(g, "d2", "drag", {"uid": sd.uid, "at": Vector2i(9, 9)})
	t.check(not bool(bad["ok"]), "放不下：拒绝")
	t.check(s.board.has_item(sd.uid) and sd.origin == Vector2i(0, 0) and sd.placed_seq == seq, "原样放回")
	t.eq(GrowthProfile.ticks_of(sd), 3, "计数还在")
	s.dispose()


static func run_leave_replay(t: TestCase) -> void:
	t.begin("MOD-150 · 离板重放：放到地上清零（差异 left+reset），放回新序号从头长；升阶后扎根拿不走；到第 2 阶的额外效果 = 预演")
	var f := _ctx(&"ironwood_sapling")
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	var stages := sd.def.growth.stages
	var first := int(stages[0].after)
	_go(g, "a", "wait", {"n": first - 1})
	t.eq(GrowthProfile.ticks_of(sd), first - 1, "差一步升阶")
	var seq := sd.placed_seq
	var dr := _go(g, "drop", "drop", {"uid": sd.uid})
	t.check(bool(dr["ok"]), "放到地上")
	var tags := _tags_of(dr["rows"], sd.uid)
	t.check(tags.has("left") and tags.has("reset"), "差异：left + reset（%s）" % [tags])
	t.eq(GrowthProfile.ticks_of(sd), 0, "清零")
	t.eq(String(Mod150Growth.fact(s, sd)["why"]), Mod150Growth.WHY_AWAY, "地上：away")
	_go(g, "a2", "wait", {"n": 2})
	t.eq(GrowthProfile.ticks_of(sd), 0, "地上不长")
	var pl := _go(g, "place", "place", {"uid": sd.uid})
	t.check(bool(pl["ok"]), "放回棋盘")
	t.check(sd.placed_seq != seq, "新序号")
	t.check(_tags_of(pl["rows"], sd.uid).has("back"), "差异：back")
	t.eq(GrowthProfile.ticks_of(sd), 0, "放回：从 0 开始")
	_go(g, "b", "wait", {"n": first - 1})
	t.eq(GrowthProfile.stage_of(sd), 0, "重放：同样差一步")
	_go(g, "c", "wait", {"n": 1})
	t.eq(GrowthProfile.stage_of(sd), 1, "重放：升阶")
	t.check(s.board.is_locked(sd.uid), "升阶：扎根")
	var no := _go(g, "x", "drop", {"uid": sd.uid})
	t.check(not bool(no["ok"]), "扎根：放不到地上")
	t.eq(GrowthProfile.stage_of(sd), 1, "拒绝后不动")
	var p2 := _pre(Mod150Growth.preview(s, int(stages[1].after)), sd.uid)
	_go(g, "e", "wait", {"n": int(stages[1].after)})
	t.eq(GrowthProfile.stage_of(sd), 2, "到第 2 阶")
	t.eq(p2["bonus"], sd.state.get(GrowthProfile.BONUS_KEY, []), "额外效果 = 预演（只看种子、uid、阶）")
	t.check(s.board.bag_locked((f["bag"] as ItemInstance).uid), "第 2 阶：包也扎根")
	s.dispose()


static func run_no_bag_and_dormant(t: TestCase) -> void:
	t.begin("MOD-150 · 不长的原因：不在包里 no_bag、休眠 dormant、长满 full；预演里没有它们，真实也不长")
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var gi := GridInventory.new(Vector2i(6, 4), s.board.id, true)
	var bag := ItemInstance.create(c.items.get_def(&"bag_small"))
	gi.place(bag, Vector2i(0, 0), 0)
	gi.select_faith(&"faith:nature")
	var loose := ItemInstance.create(c.items.get_def(&"thorn_seed"))
	var put := gi.place(loose, Vector2i(5, 3), 0)
	s.board = gi
	GrowthModule.of(s).install(s)
	if put:
		t.eq(String(Mod150Growth.fact(s, loose)["why"]), Mod150Growth.WHY_NO_BAG, "包外：no_bag")
		t.check(_pre(Mod150Growth.preview(s, 3), loose.uid).is_empty(), "预演不列它")
		s.travel.clock.spend(3)
		t.eq(GrowthProfile.ticks_of(loose), 0, "真实也不长")
	else:
		var flat := GridInventory.new(Vector2i(6, 4), s.board.id, false)
		flat.select_faith(&"faith:nature")
		var lone := ItemInstance.create(c.items.get_def(&"thorn_seed"))
		flat.place(lone, Vector2i(0, 0), 0)
		s.board = flat
		GrowthModule.of(s).install(s)
		t.eq(String(Mod150Growth.fact(s, lone)["why"]), Mod150Growth.WHY_NO_BAG, "不要求包的棋盘：no_bag（原 growing 同样跳过）")
		s.travel.clock.spend(3)
		t.eq(GrowthProfile.ticks_of(lone), 0, "真实也不长")
	s.dispose()
	var f := _ctx()
	var s2: RunState = f["run"]
	var sd: ItemInstance = f["seed"]
	(f["board"] as GridInventory).select_faith(&"faith:sun")
	t.eq(String(Mod150Growth.fact(s2, sd)["why"]), Mod150Growth.WHY_DORMANT, "奉日神：dormant")
	t.check(_pre(Mod150Growth.preview(s2, 5), sd.uid).is_empty(), "预演不列")
	_go(f["g"], "w", "wait", {"n": 5})
	t.eq(GrowthProfile.ticks_of(sd), 0, "真实不长")
	(f["board"] as GridInventory).select_faith(&"faith:nature")
	var stages := sd.def.growth.stages
	for i in stages.size():
		s2.travel.clock.spend(int(stages[i].after))
	t.eq(String(Mod150Growth.fact(s2, sd)["why"]), Mod150Growth.WHY_FULL, "长满：full")
	var keep: Dictionary = sd.state.duplicate(true)
	s2.travel.clock.spend(5)
	t.eq(sd.state, keep, "长满后再走不变")
	s2.dispose()


static func run_pause_resume(t: TestCase) -> void:
	t.begin("MOD-150 · 暂停中换位后续玩：暂停不长、不预演；暂停中离板再放回，恢复后不补算清零，从原计数接着长")
	var f := _ctx()
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	_go(g, "w", "wait", {"n": 3})
	t.check(s.set_module_enabled(&"growth", false), "暂停生长")
	t.eq(Mod150Config.why_off(s), "paused", "原因 paused")
	t.eq(Mod150Growth.preview(s, 2)["why"], "paused", "暂停：不预演")
	_go(g, "w2", "wait", {"n": 2})
	t.eq(GrowthProfile.ticks_of(sd), 3, "暂停：不长")
	t.check(not s.board.growth_locks, "暂停：棋盘不扎根（原模块）")
	var seq := sd.placed_seq
	t.check(bool(_go(g, "drop", "drop", {"uid": sd.uid})["ok"]) and bool(_go(g, "place", "place", {"uid": sd.uid})["ok"]), "暂停中放到地上再放回")
	t.check(sd.placed_seq != seq, "序号换了")
	t.eq(GrowthProfile.ticks_of(sd), 3, "暂停中：不清零")
	t.check(s.set_module_enabled(&"growth", true), "恢复")
	t.eq(Mod150Growth.preview(s, 1)["resets"], [], "恢复后预演：不补算清零")
	var p := _pre(Mod150Growth.preview(s, 1), sd.uid)
	_go(g, "w3", "wait", {"n": 1})
	t.eq(GrowthProfile.ticks_of(sd), 4 if GrowthProfile.stage_of(sd) == 0 else 0, "接着长")
	t.eq(p["after"], {"stage": GrowthProfile.stage_of(sd), "ticks": GrowthProfile.ticks_of(sd)}, "预演 = 真实")
	s.dispose()


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-150 · 三条开关：关走步不长、不清零；关阶段效果编译拿掉加成但阶与步数不动；军功照常")
	var f := _ctx()
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	_go(g, "w", "wait", {"n": 3})
	s.mod08 = K.snapshot({K.GROWTH: false})
	var cfg := Mod150Config.of(s)
	t.check(not bool(cfg["growth"]) and not bool(cfg["steps"]) and bool(cfg["honor"]) and bool(cfg["effects"]), "只关走步：军功、效果仍开")
	t.eq(Mod150Growth.preview(s, 4)["why"], "off", "关走步：不预演")
	_go(g, "w2", "wait", {"n": 4})
	t.eq(GrowthProfile.ticks_of(sd), 3, "关走步：不长")
	t.check(bool(_go(g, "d", "drop", {"uid": sd.uid})["ok"]), "放到地上")
	t.eq(GrowthProfile.ticks_of(sd), 3, "关走步：不清零")
	t.eq(String(Mod150Growth.fact(s, sd)["why"]), Mod150Growth.WHY_AWAY, "地上")
	_go(g, "p", "place", {"uid": sd.uid})
	t.eq(String(Mod150Growth.fact(s, sd)["why"]), "off", "放回：原因 off")
	# 军功：走步关，打赢照样记
	var plate := ItemInstance.create(f["c"].items.get_def(&"legion_phalera"))
	var hm := s.modules.get(&"honor", null) as HonorModule
	t.not_null(hm, "默认装了军功模块")
	t.check(Mod150Growth.preview(s, 1)["rows"].is_empty(), "（关走步时预演为空）")
	if plate.def != null and s.board.place(plate, Vector2i(2, 0), 0):
		t.eq(String(Mod150Growth.fact(s, plate)["why"]), Mod150Growth.WHY_HONOR, "军功牌：honor")
		if hm != null:
			var before := GrowthProfile.honor_of(plate)
			hm._on_battle_finished(null, null, true)
			t.check(GrowthProfile.honor_of(plate) > before, "走步关：打赢仍记军功（%d → %d）" % [before, GrowthProfile.honor_of(plate)])
			t.check(_tags_of(g.rows, plate.uid).has("honor"), "差异：honor")
		else:
			t.check(bool(Mod150Config.of(s)["honor"]), "本局无军功模块：开关仍开（不误停）")
	# 阶段效果关
	s.mod08 = K.snapshot()
	s.travel.clock.spend(int(sd.def.growth.stages[0].after))
	if GrowthProfile.stage_of(sd) == 0:
		s.travel.clock.spend(int(sd.def.growth.stages[0].after))
	t.eq(GrowthProfile.stage_of(sd), 1, "开回来后长到茎叶")
	var on_rules := BattleCompiler.compile_board(Mod08ItemHost.view_board(s.board, s.mod08)).item_of(sd.uid).rules.size()
	s.mod08 = K.snapshot({K.GROWTH_EFFECTS: false})
	var view := Mod08ItemHost.view_board(s.board, s.mod08)
	var off_item := BattleCompiler.compile_board(view).item_of(sd.uid)
	t.check(on_rules >= 1 and (off_item == null or off_item.rules.size() < on_rules), "阶段效果关：编译拿掉阶段规则（%d → %d）" % [on_rules, off_item.rules.size() if off_item != null else 0])
	t.eq(GrowthProfile.stage_of(sd), 1, "实例阶不动")
	t.check(not view.growth_locks, "编译视图不扎根")
	var fx := Mod150Growth.fact(s, sd)
	t.check(bool(fx["locked"]), "宿主真实棋盘仍扎根（缺口：growth_locks 未跟阶段效果键，见记录）")
	var t0 := GrowthProfile.ticks_of(sd)
	s.travel.clock.spend(1)
	t.eq(GrowthProfile.ticks_of(sd), t0 + 1, "阶段效果关：走步照样长")
	s.dispose()


static func run_request(t: TestCase) -> void:
	t.begin("MOD-150 · 一次处理：同号请求只执行一次；旧戳拒绝；坏操作、无号拒绝；账可导出")
	var f := _ctx()
	if f.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = f["run"]
	var g: Mod150Growth = f["g"]
	var sd: ItemInstance = f["seed"]
	var stamp := String(Mod150Growth.look(s)["stamp"])
	var a := g.go({"id": "r", "op": "wait", "n": 2, "stamp": stamp})
	t.check(bool(a["ok"]) and not bool(a["reused"]), "第一次执行")
	var b := g.go({"id": "r", "op": "wait", "n": 2, "stamp": stamp})
	t.check(bool(b["reused"]), "同号：返回第一次")
	t.eq(GrowthProfile.ticks_of(sd), 2, "只长了一次")
	var st := g.go({"id": "r2", "op": "wait", "n": 2, "stamp": stamp})
	t.eq(String(st["why"]), "stale", "旧戳：拒绝")
	t.eq(GrowthProfile.ticks_of(sd), 2, "拒绝不动")
	t.eq(String(g.go({"op": "wait"})["why"]), "no_id", "无号")
	t.eq(String(_go(g, "r3", "boom")["why"]), "bad_op", "坏操作")
	t.eq(String(_go(g, "r4", "wait", {"n": 0})["why"]), "refused", "0 步：宿主不花")
	var d := Mod150Run.dump(g)
	t.check((d["mod150"]["rows"] as Array).size() >= 1, "账导出 %d 行" % (d["mod150"]["rows"] as Array).size())
	var back = JSON.parse_string(JSON.stringify(d))
	t.check(back is Dictionary, "账可 JSON 往返")
	s.dispose()
