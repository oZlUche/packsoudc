## MOD-304 事件传送选点到落地触发（[Mod304Config] [Mod304Teleport] [Mod304Run]）：真实一局（free_mode，出生点旁的事件点）、真实裂隙事件与演示传送事件，
## 原 Teleport.pick / blocked_reason / apply 与 NodeEvents.option_state / choose / _after_option、原旅程 relocate / apply。
## 分列 range（最近 / 最远并列、随机、上下界、有效类型、已用点、无候选）与 fixed（不存在 / 指向自身 / 合法）；禁选无扣费；
## 合法时位置、行动点、侵蚀、起点用过、落地首访各一次；会话未关、挂战、局终、提前 return 的旗子不挪；中途读回同落点；预览不动随机数。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _at(c: TestSupport.Content, def: EventDef, seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"])), "seed": int(s.seed) if "seed" in s else -1}


static func _tp(target: Teleport.Target, lo: int = 1, hi: int = -1, cost: int = 1, types: Array = [], unvisited := true) -> Teleport:
	var tp := Teleport.new()
	tp.target = target
	tp.min_steps = lo
	tp.max_steps = hi
	tp.action_cost = cost
	tp.unvisited_only = unvisited
	var ty: Array[StringName] = []
	for x in types:
		ty.append(StringName(x))
	tp.node_types = ty
	return tp


static func _def(id: StringName, outcomes: Array) -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	var a := EventOption.new()
	a.label = "跳"
	var arr: Array[EventOutcome] = []
	for o in outcomes:
		arr.append(o)
	a.outcomes = arr
	var b := EventOption.new()
	b.label = "走"
	def.options = [a, b] as Array[EventOption]
	return def


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：选上、无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-304 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose，落点同），存读")
	t.eq(Mod304Config.from({}).why(), "", "缺省开")
	t.eq(Mod304Config.from({"event.teleport_detail": false}).why(), "off", "关")
	t.eq(Mod304Config.from({"event.teleport_detail": "yes"}).why(), "invalid", "非布尔")
	t.eq(Mod304Config.from({"x": 1}).unknown, {"x": 1}, "未知键原样留")
	t.eq(Mod304Run.restore(Mod304Run.save(Mod304Config.from({"event.teleport_detail": false}))).why(), "off", "存读")
	t.eq(Mod304Run.restore({}).why(), "", "旧档没这一键：缺省开")
	var c := _content()
	var def := _def(&"t304_rand", [_tp(Teleport.Target.RANDOM, 1, -1, 2)])
	var a := _at(c, def)
	var b := _at(c, def)
	if a.is_empty() or b.is_empty():
		t.check(false, "开局")
		return
	var sa: RunState = a["run"]
	var sb: RunState = b["run"]
	var r := Mod304Teleport.choose(sa.events, 0, "", Mod304Config.from({"event.teleport_detail": false}))
	t.eq([bool(r["ok"]), String(r["why"]), bool(r["detail"])], [true, "off", false], "关：原 choose，不量")
	var r2 := Mod304Teleport.choose(sb.events, 0, "", Mod304Config.from({"event.teleport_detail": 3}))
	t.eq(String(r2["why"]), "invalid", "非布尔：只停明细")
	t.eq(sa.travel.current_id, sb.travel.current_id, "关与非布尔落点一样（照原流程）")


static func run_rift(t: TestCase) -> void:
	t.begin("MOD-304 · 真实裂隙：随机 2～5 步，逐点原因、候选、实落点 = 原 choose 落点；行动点、侵蚀、起点用过、首访各一次")
	var c := _content()
	var rift: EventDef = c.events.get(&"event_rift", null)
	t.check(rift != null, "装回裂隙")
	if rift == null:
		return
	var n := 0
	for seed_from in [1, 9, 17, 25]:
		var at := _at(c, rift, seed_from)
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		var lk := Mod304Teleport.look(s.events, 0)
		var tp: Dictionary = lk["teleports"][0]
		t.eq([String(tp["mode"]), int(tp["min"]), int(tp["max"])], ["random", 2, 5], "模式 random、2～5")
		for row in tp["rows"]:
			var w := String(row["why"])
			var st := int(row["steps"])
			if w == "":
				t.check(st >= 2 and st <= 5 and int(row["state"]) == MapNode.State.UNVISITED, "候选 %d：步数 %d 在界内、没用过" % [int(row["id"]), st])
			elif w == "too_near":
				t.check(st < 2, "太近 %d" % st)
			elif w == "too_far":
				t.check(st > 5, "太远 %d" % st)
		t.check((tp["candidates"] as Array).has(int(lk["landing"])), "实落点在候选里")
		var r := Mod304Teleport.choose(s.events, 0, String(lk["stamp"]))
		_ok(t, r, "裂隙 seed_from %d" % seed_from)
		t.eq(int(r["clock"]), int(lk["cost"]), "行动点 = 传送代价（%d）" % int(lk["cost"]))
		n += 1
	t.check(n >= 2, "至少两局")


static func run_preview_vs_landing(t: TestCase) -> void:
	t.begin("MOD-304 · 预览点（option_state 那份新上下文抽一次）与实落点（choose 同一份上下文第二次）分开列；看明细不动随机数")
	var c := _content()
	var def := _def(&"t304_rand", [_tp(Teleport.Target.RANDOM, 1, -1, 1)])
	var diff := 0
	var total := 0
	for seed_from in range(1, 60, 4):
		var at := _at(c, def, seed_from)
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		var a := Mod304Teleport.look(s.events, 0)
		var b := Mod304Teleport.look(s.events, 0)
		t.eq([int(a["preview"]), int(a["landing"]), String(a["stamp"])], [int(b["preview"]), int(b["landing"]), String(b["stamp"])], "重看同预览、同落点、同指纹")
		s.events.option_state(0)
		var r := Mod304Teleport.choose(s.events, 0, String(a["stamp"]))
		_ok(t, r, "随机")
		t.eq(s.travel.current_id, int(a["landing"]), "落在实落点")
		total += 1
		if not bool(a["same"]):
			diff += 1
	t.check(total >= 8, "样本 %d 局" % total)
	t.check(diff > 0, "原流程预览点与实落点会不同：%d / %d 局（候选多时第二次抽不同，记为发现）" % [diff, total])
	# 不看明细的同一局：落点一样（look 不动本局随机数）
	var p := _at(c, def, 1)
	var q := _at(c, def, 1)
	if not p.is_empty() and not q.is_empty():
		var sp: RunState = p["run"]
		var sq: RunState = q["run"]
		for k in 5:
			Mod304Teleport.look(sp.events, 0)
		sp.events.choose(0)
		sq.events.choose(0)
		t.eq(sp.travel.current_id, sq.travel.current_id, "看五遍明细再选 = 不看直接选")


static func run_ties(t: TestCase) -> void:
	t.begin("MOD-304 · 最近 / 最远：并列集 = 候选里步数最小 / 最大的全部，实落点在并列集里，0 代价白送")
	var c := _content()
	for pair in [[Teleport.Target.NEAREST, "nearest"], [Teleport.Target.FARTHEST, "farthest"]]:
		var def := _def(StringName("t304_" + String(pair[1])), [_tp(pair[0], 1, -1, 0)])
		var ties := 0
		for seed_from in range(1, 40, 6):
			var at := _at(c, def, seed_from)
			if at.is_empty():
				continue
			var s: RunState = at["run"]
			var lk := Mod304Teleport.look(s.events, 0)
			var tp: Dictionary = lk["teleports"][0]
			var best := int(tp["best_steps"])
			var want: Array = []
			for row in tp["rows"]:
				if String(row["why"]) == "":
					t.check(int(row["steps"]) >= best if pair[0] == Teleport.Target.NEAREST else int(row["steps"]) <= best, "最值正确")
					if int(row["steps"]) == best:
						want.append(int(row["id"]))
			t.eq(tp["tie"], want, "%s 并列集" % String(pair[1]))
			t.check((tp["tie"] as Array).has(int(lk["landing"])), "落点在并列集")
			if (tp["tie"] as Array).size() > 1:
				ties += 1
			var r := Mod304Teleport.choose(s.events, 0)
			_ok(t, r, String(pair[1]))
			t.eq(int(r["clock"]), 0, "白送")
		t.check(ties > 0, "%s：至少一局真有并列（%d）" % [String(pair[1]), ties])


static func run_filters(t: TestCase) -> void:
	t.begin("MOD-304 · 上下界、有效类型、已用点：逐点原因与原 pick 一致；不限已用时用过的点回到候选")
	var c := _content()
	var def := _def(&"t304_rest", [_tp(Teleport.Target.NEAREST, 1, -1, 1, ["rest"], false)])
	var at := _at(c, def, 1)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var lk := Mod304Teleport.look(s.events, 0)
	var tp: Dictionary = lk["teleports"][0]
	for row in tp["rows"]:
		if String(row["why"]) == "":
			t.eq(String(row["type"]), "rest", "候选都是休息点")
		elif String(row["why"]) == "type":
			t.check(String(row["type"]) != "rest", "类型不对的才被刷")
	# 出生点用过：unvisited_only = false 时仍可能进候选（类型对就进）；用 unvisited_only = true 的版本看 used
	var def2 := _def(&"t304_used", [_tp(Teleport.Target.RANDOM, 1, 2, 1)])
	var at2 := _at(c, def2, 1)
	if at2.is_empty():
		return
	var s2: RunState = at2["run"]
	var origin := int(s2.travel.history[0])
	var lk2 := Mod304Teleport.look(s2.events, 0)
	var used := false
	for row in lk2["teleports"][0]["rows"]:
		if int(row["id"]) == origin:
			t.eq(String(row["why"]), "used", "出生点（用过）：used")
			used = true
		if int(row["id"]) == (at2["node"] as MapNode).id:
			t.eq(String(row["why"]), "self", "自己：self")
		if int(row["steps"]) > 2:
			t.eq(String(row["why"]), "too_far", "超过上界：too_far")
	t.check(used, "列到了出生点")
	# 再把一个候选标成用过：明细跟着变、实落点不落在它上面
	var cands: Array = lk2["teleports"][0]["candidates"]
	if cands.size() >= 2:
		s2.map.get_node(int(cands[0])).state = MapNode.State.VISITED
		var lk3 := Mod304Teleport.look(s2.events, 0)
		t.check(not (lk3["teleports"][0]["candidates"] as Array).has(int(cands[0])), "标用过后出候选")
		t.check(String(lk3["stamp"]) != String(lk2["stamp"]), "指纹变了")
		var stale := Mod304Teleport.choose(s2.events, 0, String(lk2["stamp"]))
		t.eq(String(stale["why"]), "stale", "旧指纹拒")
		var r := Mod304Teleport.choose(s2.events, 0, String(lk3["stamp"]))
		_ok(t, r, "新指纹")
		t.check(s2.travel.current_id != int(cands[0]), "不落在用过的点")


static func run_none(t: TestCase) -> void:
	t.begin("MOD-304 · 无候选：选项灰（cond.no_landing），原 choose 拒，行动点、位置、点状态都不动")
	var c := _content()
	var def := _def(&"t304_none", [_tp(Teleport.Target.RANDOM, 999, -1, 3)])
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod304Teleport.look(s.events, 0)
	t.eq([lk["teleports"][0]["candidates"], int(lk["landing"]), int(lk["preview"])], [[], -1, -1], "没有候选、没有落点")
	t.eq(String(lk["locked"]), UiText.t("cond.no_landing"), "灰掉的原因同原 option_state")
	t.eq(bool(s.events.option_state(0)["ok"]), false, "原 option_state 也灰")
	var at0 := s.travel.current_id
	var r := Mod304Teleport.choose(s.events, 0)
	t.eq([bool(r["ok"]), String(r["why"]), int(r["clock"]), s.travel.current_id, (r["diff"] as Array)], [false, "locked", 0, at0, []], "拒、不扣、不挪")
	t.check(not node.is_visited(), "事件点没被标用过")
	t.check(not s.events.pending.is_empty(), "事件还挂着")


static func run_fixed(t: TestCase) -> void:
	t.begin("MOD-304 · 固定点：没写 / 指向自身 / 不存在 → 灰；合法 → 落在那里，不看步数、类型、用过没有")
	var c := _content()
	var def := _def(&"t304_fixed", [_tp(Teleport.Target.FIXED, 1, -1, 1)])
	var cases := [["none", null], ["self", -2], ["missing", 999999], ["ok", -3]]
	for cs in cases:
		var at := _at(c, def)
		if at.is_empty():
			t.check(false, "开局")
			return
		var s: RunState = at["run"]
		var node: MapNode = at["node"]
		var target := -1
		if cs[1] == null:
			node.content.erase(Teleport.CONTENT_KEY)
		elif int(cs[1]) == -2:
			node.content[Teleport.CONTENT_KEY] = node.id
		elif int(cs[1]) == -3:
			target = int(s.travel.history[0])     # 出生点：用过、可能就是邻居 —— 固定点不管这些
			node.content[Teleport.CONTENT_KEY] = target
		else:
			node.content[Teleport.CONTENT_KEY] = int(cs[1])
		var lk := Mod304Teleport.look(s.events, 0)
		var fx: Dictionary = lk["teleports"][0]["fixed"]
		t.eq(String(fx["why"]), String(cs[0]), "固定点 %s" % String(cs[0]))
		t.check(not lk["teleports"][0].has("rows"), "固定点不列逐点筛选")
		var c0 := s.travel.clock.total
		var r := Mod304Teleport.choose(s.events, 0)
		if String(cs[0]) == "ok":
			_ok(t, r, "固定合法")
			t.eq(s.travel.current_id, target, "落在写的点（用过的出生点也行）")
			t.eq(s.travel.clock.total - c0, 1, "花 1 点")
		else:
			t.eq([bool(r["ok"]), s.travel.clock.total - c0], [false, 0], "%s：拒、不扣" % String(cs[0]))


static func run_blocks(t: TestCase) -> void:
	t.begin("MOD-304 · 不挪的几种：开搜索 / 开店 / 开战（会话未关、挂战）、接下一个事件（提前 return）、局终；明细先说，原 choose 果然没传")
	var c := _content()
	var nxt := EventDef.new()
	nxt.id = &"t304_next"
	nxt.title = "又一件"
	var o := EventOption.new()
	o.label = "好"
	nxt.options = [o] as Array[EventOption]
	var ne := NextEvent.new()
	ne.event = &"t304_next"
	var mk := {
		"search": [_tp(Teleport.Target.RANDOM, 1, -1, 1), OpenSearch.new()],
		"shop": [_tp(Teleport.Target.RANDOM, 1, -1, 1), OpenShop.new()],
		"battle": [_tp(Teleport.Target.RANDOM, 1, -1, 1), StartBattle.new()],
		"next_event": [_tp(Teleport.Target.RANDOM, 1, -1, 1), ne],
	}
	for k in mk:
		var def := _def(StringName("t304_b_" + String(k)), mk[k])
		var at := _at(c, def)
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		s.events.pause_before_battle = true     # 挂战：战前停
		s.event_defs[&"t304_next"] = nxt
		s.events.event_defs[&"t304_next"] = nxt
		var lk := Mod304Teleport.look(s.events, 0)
		t.check((lk["blocks"] as Array).has(String(k)), "%s：明细说挡（%s）" % [String(k), str(lk["blocks"])])
		t.eq(bool(lk["moves"]), false, "%s：明细说不挪" % String(k))
		var here := s.travel.current_id
		var r := Mod304Teleport.choose(s.events, 0)
		t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：选上、明细与实际一致（%s）" % [String(k), str(r["diff"])])
		t.eq(s.travel.current_id, here, "%s：人没动" % String(k))
	# 开战不停（当场打）：赢了照传，明细记 battle_inline
	var defi := _def(&"t304_b_inline", [_tp(Teleport.Target.RANDOM, 1, -1, 1), StartBattle.new()])
	var ati := _at(c, defi)
	if not ati.is_empty():
		var si: RunState = ati["run"]
		si.events.pause_before_battle = false
		var lki := Mod304Teleport.look(si.events, 0)
		t.check((lki["notes"] as Array).has("battle_inline") and not (lki["blocks"] as Array).has("battle"), "当场打：不算挡，记 battle_inline")
		var ri := Mod304Teleport.choose(si.events, 0)
		t.check(bool(ri["ok"]) and (ri["diff"] as Array).is_empty(), "当场打：明细与实际一致（%s，局终 %s）" % [str(ri["diff"]), str(ri["over_after"])])
		if not bool(ri["over_after"]):
			t.eq(si.travel.current_id, int(lki["landing"]), "打完没局终：照传到实落点")
	# 局终
	var def2 := _def(&"t304_over", [_tp(Teleport.Target.RANDOM, 1, -1, 1)])
	var at2 := _at(c, def2)
	if not at2.is_empty():
		var s2: RunState = at2["run"]
		s2.events.over = true
		var lk2 := Mod304Teleport.look(s2.events, 0)
		t.check((lk2["blocks"] as Array).has("over"), "局终：明细说挡")
		var here2 := s2.travel.current_id
		var r2 := Mod304Teleport.choose(s2.events, 0)
		t.eq([s2.travel.current_id, (r2["diff"] as Array)], [here2, []], "局终：不挪、无差")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-304 · 中途读回：挂着裂隙存档、读回，明细同指纹同落点；读回后选落在同一点，花同样的点")
	var c := _content()
	var rift: EventDef = c.events.get(&"event_rift", null)
	if rift == null:
		t.check(false, "裂隙")
		return
	var at := _at(c, rift, 5)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var a := Mod304Teleport.look(s.events, 0)
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.event_defs[rift.id] = rift
	back.events.event_defs[rift.id] = rift
	if back.events.pending.is_empty():
		back.events.set_pending(back.map.get_node(node.id), rift, &"event")
	var b := Mod304Teleport.look(back.events, 0)
	t.eq([String(b["stamp"]), int(b["landing"]), int(b["preview"]), int(b["cost"])], [String(a["stamp"]), int(a["landing"]), int(a["preview"]), int(a["cost"])], "读回：同指纹、同落点")
	var r := Mod304Teleport.choose(back.events, 0, String(a["stamp"]))
	_ok(t, r, "读回后选")
	var r0 := Mod304Teleport.choose(s.events, 0, String(a["stamp"]))
	_ok(t, r0, "原局选")
	t.eq([back.travel.current_id, int(r["clock"])], [s.travel.current_id, int(r0["clock"])], "两边落在同一点、花同样的点")

