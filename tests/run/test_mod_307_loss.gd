extends RefCounted
## MOD-307：猎手战败预告与实际后果。真局（hunter_2 三档、hunter_1 两档）：未感知 / 感知后的悬浮说明、遭遇正文、旧档缺档名、同类不同档；
## 副本上逐项走后果，和另一副本上真打（空手必输）的原 fight 对照档名、体力、玩家位置、猎手状态；胜利移除；落败退让 / 驱离 / 守卫；
## 途中局终后项不执行；重读不另抽。

const K := preload("res://core/run/mod_307/mod307_keys.gd")
const M := preload("res://core/run/mod_307/mod307_loss.gd")
const H := preload("res://tests/run/test_hunters.gd")
const L := preload("res://tests/run/test_hunter_loss_134.gd")


static func _setup(id: StringName) -> Dictionary:
	var c := H._content()
	var defs := L._still_defs(c, id)
	var diff := H._difficulty([id] as Array[StringName])
	var got := L._ready_run(c, defs, id)
	if got.is_empty():
		return {}
	return {"c": c, "defs": defs, "diff": diff, "s": got[0], "h": got[1]}


## 另一副本上真打一场（空手必输），返回结束状态
static func _real(su: Dictionary, loss_id: StringName) -> Dictionary:
	var c := M.copy_of(su["s"], su["diff"], su["defs"])
	var h := c.hunters.by_uid((su["h"] as Hunter).uid)
	h.loss_id = loss_id
	c.board.clear()
	var won := c.hunters.fight(c.current_node(), h.uid, null)
	return {"won": won, "loss": String(c.hunters.last_loss_id), "end": M._state(c, h), "copy": c}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-307 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.preview(null, 1, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.preview(null, 1)["why"], "no_system", "没有系统")


static func run_preview(t: TestCase) -> void:
	t.begin("MOD-307 · 预告：未感知不说、感知后说；遭遇正文带这一档；旧档缺档名按第一档；同类不同档；重读不另抽")
	var su := _setup(&"hunter_2")
	t.check(not su.is_empty(), "开得了局")
	if su.is_empty():
		return
	var s: RunState = su["s"]
	var h: Hunter = su["h"]
	var sys := s.hunters
	h.sensed = false
	var p0 := M.preview(sys, h.uid)
	t.eq([p0["hint"], p0["sensed"]], ["", false], "未感知：悬浮说明空")
	h.sensed = true
	var p1 := M.preview(sys, h.uid)
	t.eq(p1["hint"], p1["summary"], "感知后：悬浮说明 = 这一档的说明")
	t.eq(p1["option"], p1["stored"], "生成时定的档")
	t.check(not p1["fallback"], "档名找得到")
	t.check(p1["encounter_found"] and p1["encounter_has_line"], "遭遇正文写着这一档（%s）" % p1["encounter"])
	t.eq(p1["cost"], sys.loss_cost_of(sys.def_of(h)), "本场扣费与原 loss_cost_of 同")
	# 旧档缺档名
	var keep := h.loss_id
	h.loss_id = &""
	var p2 := M.preview(sys, h.uid)
	t.eq([p2["fallback"], p2["option"]], [true, String(sys.def_of(h).options()[0].id)], "旧档缺档名：按第一档")
	# 同类不同档
	var seen := {}
	for o in sys.def_of(h).options():
		h.loss_id = (o as HunterLossOption).id
		var p := M.preview(sys, h.uid)
		seen[p["hint"]] = p["encounter"]
		t.check(p["encounter_has_line"], "档 %s：遭遇正文对得上" % o.id)
	t.eq(seen.size(), sys.def_of(h).options().size(), "同类不同档：说明与遭遇各不相同（%d 档）" % seen.size())
	h.loss_id = keep
	# 重读不另抽
	var rng0 := s.rng.index_of(HunterSystem.STREAM)
	M.preview(sys, h.uid)
	t.eq(s.rng.index_of(HunterSystem.STREAM), rng0, "预告不取随机数")
	var back := M.copy_of(s, su["diff"], su["defs"])
	t.eq(String(back.hunters.by_uid(h.uid).loss_id), String(keep), "读回：档名不变")
	t.eq(M.preview(back.hunters, h.uid)["summary"], M.preview(sys, h.uid)["summary"], "读回：预告相同")


static func run_trial(t: TestCase) -> void:
	t.begin("MOD-307 · 逐项后果 vs 原 fight（空手必输）：退让 / 驱离 / 驱离并守卫；胜利移除；局终后项不执行")
	var su := _setup(&"hunter_2")
	if su.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = su["s"]
	var h: Hunter = su["h"]
	var before := JSON.stringify(s.to_dict())
	for o in s.hunters.def_of(h).options():
		var id: StringName = (o as HunterLossOption).id
		h.loss_id = id
		var tr0 := M.trial(s, su["diff"], su["defs"], h.uid, false)
		var real := _real(su, id)
		t.check(not real["won"], "档 %s：空手真打输了" % id)
		t.eq(tr0["option"], real["loss"], "档 %s：执行的档名同" % id)
		var mine: Dictionary = tr0["end"]
		var theirs: Dictionary = real["end"]
		for f in ["player", "hunter", "cooldown", "guarding", "alive", "over"]:
			t.eq(mine[f], theirs[f], "档 %s：%s 同（%s）" % [id, f, mine[f]])
		t.eq(mine["vitality"], theirs["vitality"], "档 %s：体力同（%d，本场扣 %d）" % [id, mine["vitality"], tr0["cost_paid"]])
		var ran := 0
		for st in tr0["steps"]:
			if st["ran"]:
				ran += 1
		t.eq(ran, (o as HunterLossOption).outcomes.size() if not mine["over"] else ran, "档 %s：逐项都执行" % id)
	t.eq(JSON.stringify(s.to_dict()), before, "真局不动")
	var win := M.trial(s, su["diff"], su["defs"], h.uid, true)
	t.eq([win["won"], win["end"]["alive"], win["steps"]], [true, false, []], "胜利：移除、不执行后果")
	# 途中局终：在一档前面插一条必杀，后项不再执行
	var defs: Dictionary = su["defs"]
	var def: HunterDef = defs[&"hunter_2"]
	var opt: HunterLossOption = def.option_by_id(h.loss_id)
	var keep := opt.outcomes.duplicate()
	var kill := LossKill.new()
	var tail := LossSpendVitality.new()
	tail.amount = 1
	opt.outcomes = [kill, tail] as Array[HunterLossOutcome]
	var tk := M.trial(s, su["diff"], defs, h.uid, false, false)
	t.eq([tk["steps"][0]["ran"], tk["steps"][1]["ran"], tk["steps"][1].get("why")], [true, false, "over"], "必杀之后：后项不执行")
	t.check(tk["end"]["over"], "局终")
	t.eq(tk["end"]["vitality"], tk["start"]["vitality"], "后项扣体力没发生")
	var rk := _real(su, h.loss_id)
	t.eq([rk["end"]["over"], rk["end"]["vitality"]], [true, tk["end"]["vitality"] - int(tk["cost"]) if int(tk["cost"]) > 0 else tk["end"]["vitality"]], "原 fight 同样局终、后项不扣（只扣本场）")
	opt.outcomes = keep
