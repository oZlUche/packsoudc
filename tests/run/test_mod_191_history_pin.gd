extends RefCounted
## MOD-191：历史记录收藏与容量删除分开。真 MetaState.absorb 结算对照原版 pin_run / _trim_history：
## 收藏上限、满历史、取消、同名记录、过期凭据（新增一局后下标挪了）、写失败重试、开关、切档、读回两轮；预览不写；结算凭据不动。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_191/mod191_keys.gd")
const H := preload("res://core/run/mod_191/mod191_history.gd")
const PREFIX := "mod191_"


static func _settle(m: MetaState, id: String) -> void:
	var r := RunResult.new()
	r.run_id = id
	m.absorb(r, 0, false)


static func _meta(n: int, tag: String = "r") -> MetaState:
	var m := MetaState.new()
	for i in n:
		_settle(m, "%s%d" % [tag, i])
	return m


static func _keys(m: MetaState) -> Array:
	return m.history.map(func(row: Dictionary) -> String: return H.row_key(row))


static func run_evict_same_as_host(t: TestCase) -> void:
	t.begin("MOD-191 · 满历史：预览的删掉顺序同原版 absorb；收藏的不删掉；预览不写")
	var m := _meta(MetaState.HISTORY_MAX)
	t.eq(m.history.size(), MetaState.HISTORY_MAX, "满 %d 行" % MetaState.HISTORY_MAX)
	for i in [MetaState.HISTORY_MAX - 1, MetaState.HISTORY_MAX - 3]:
		t.check(bool(H.pin(m, H.ticket(m, i), true)["ok"]), "收藏第 %d 行" % i)
	var before := JSON.stringify(m.history)
	var pre := H.evict_preview(m.history, 3)
	t.eq(JSON.stringify(m.history), before, "预览不写")
	var old := _keys(m)
	for n in 3:
		_settle(m, "new%d" % n)
	var gone := old.filter(func(k: String) -> bool: return not _keys(m).has(k))
	gone.reverse()
	t.eq(pre.filter(func(k: String) -> bool: return k.begins_with("id:")), gone, "删掉的就是预览说的（%s）" % [gone])
	t.check(_keys(m).has("id:r0") and _keys(m).has("id:r2"), "收藏的两行留着")
	t.eq(m.history.size(), MetaState.HISTORY_MAX, "仍是 %d 行" % MetaState.HISTORY_MAX)


static func run_stale_index(t: TestCase) -> void:
	t.begin("MOD-191 · 新增一局后：旧凭据 stale 不改；原版按旧下标会改到别的行（对照）；新凭据改对行")
	var m := _meta(5)
	var tk := H.ticket(m, 2)
	var target := String(tk["key"])
	_settle(m, "late")
	var r := H.pin(m, tk, true)
	t.check(not bool(r["ok"]) and String(r["why"]) == "stale", "旧凭据：stale")
	t.eq(m.pinned_count(), 0, "什么都没改")
	var hm := _meta(5)
	_settle(hm, "late")
	hm.pin_run(2, true)
	t.check(H.row_key(hm.history[2]) != target, "（对照）原版按旧下标 2 收藏的是 %s，不是 %s" % [H.row_key(hm.history[2]), target])
	var i := int(H.locate(m, tk)["index"])
	t.check(bool(H.pin(m, H.ticket(m, i), true)["ok"]), "新凭据：收藏")
	t.check(bool(m.history[i]["pinned"]) and H.row_key(m.history[i]) == target, "改的是原来那一行")


static func run_limit_cancel_switch(t: TestCase) -> void:
	t.begin("MOD-191 · 收藏上限同原版；取消照常；关新收藏不抹旧标记、取消仍可；坏值只停新收藏")
	var m := _meta(MetaState.HISTORY_MAX)
	for i in MetaState.PIN_MAX:
		H.pin(m, H.ticket(m, i), true)
	t.eq(m.pinned_count(), MetaState.PIN_MAX, "收藏到上限 %d" % MetaState.PIN_MAX)
	var last := MetaState.HISTORY_MAX - 1
	t.eq(String(H.pin(m, H.ticket(m, last), true)["why"]), "full", "满了：full")
	t.check(not m.pin_run(last, true), "（对照）原版也拒")
	t.check(bool(H.pin(m, H.ticket(m, 0), false)["ok"]), "取消收藏")
	t.eq(m.pinned_count(), MetaState.PIN_MAX - 1, "少一个")
	var off := {K.KEY: false}
	t.eq(String(H.pin(m, H.ticket(m, 0), true, off)["why"]), "off", "关：不新收藏")
	t.eq(m.pinned_count(), MetaState.PIN_MAX - 1, "关：旧标记一个没少")
	t.check(bool(H.pin(m, H.ticket(m, 1), false, off)["ok"]), "关：取消照常")
	t.eq(String(H.can_pin(m, 0, {K.KEY: "on"})["why"]), "bad_value", "坏值：只停新收藏")
	t.eq(String(H.pin(m, H.ticket(m, 2), true, off)["why"]), "same", "已收藏的再收藏：same，不报 off")
	t.eq(String(K.resolve({})["why"]), "default", "缺键 = 能收藏")


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-191 · 同名记录（没局号、同第几局）：ambiguous 不改；不同局号各改各的")
	var m := MetaState.new()
	m.history.append({"run_id": "", "run_no": 3, "pinned": false, "score": 1})
	m.history.append({"run_id": "", "run_no": 3, "pinned": false, "score": 2})
	m.history.append({"run_id": "x", "run_no": 2, "pinned": false})
	t.eq(String(H.pin(m, H.ticket(m, 0), true)["why"]), "ambiguous", "同名：ambiguous")
	t.eq(m.pinned_count(), 0, "没改")
	t.check(bool(H.pin(m, H.ticket(m, 2), true)["ok"]), "有局号的照改")
	var tk := H.ticket(m, 2)
	m.history[2]["score"] = 99
	t.eq(String(H.locate(m, tk)["why"]), "changed", "内容变了：changed")
	t.eq(String(H.pin(m, {}, true)["why"]), "no_ticket", "没凭据")


static func run_save_fail_retry(t: TestCase) -> void:
	t.begin("MOD-191 · 写失败：撤回这一行、报 save_failed；同一凭据再试成功；结算凭据不动")
	var m := _meta(4)
	var settled := JSON.stringify(m.settled_runs)
	var runs := m.runs
	var tk := H.ticket(m, 1)
	var bad := H.pin(m, tk, true, {}, func() -> bool: return false)
	t.eq(String(bad["why"]), "save_failed", "写失败")
	t.check(not bool(m.history[1]["pinned"]), "撤回")
	var ok := H.pin(m, tk, true, {}, func() -> bool: return true)
	t.check(bool(ok["ok"]) and bool(m.history[1]["pinned"]), "同一凭据再试成功")
	t.eq(JSON.stringify(m.settled_runs), settled, "结算凭据没变")
	t.eq(m.runs, runs, "局数没变")


static func run_slots_and_readback(t: TestCase) -> void:
	t.begin("MOD-191 · 切档：别档的凭据对不上；读回两轮：收藏标记与凭据都还在，读回后按凭据取消对得上")
	var c := GF._content()
	var a := _meta(6, "a")
	var b := _meta(6, "b")
	var tk := H.ticket(a, 2)
	t.check(not bool(H.pin(b, tk, true)["ok"]), "A 档凭据拿到 B 档：不改（%s）" % H.locate(b, tk)["why"])
	t.eq(b.pinned_count(), 0, "B 档没动")
	t.check(bool(H.pin(a, tk, true)["ok"]), "A 档收藏")
	var path := String(S.paths(PREFIX + "meta")["meta"])
	S.cleanup(PREFIX + "meta")
	var cur := a
	for turn in 2:
		t.eq(MetaSave.write(cur, path), OK, "第 %d 轮：存盘" % (turn + 1))
		var back := MetaSave.read(c.items, path)
		t.not_null(back, "第 %d 轮：读回" % (turn + 1))
		if back == null:
			break
		t.eq(_keys(back), _keys(a), "第 %d 轮：行序一致" % (turn + 1))
		t.eq(back.pinned_count(), 1, "第 %d 轮：收藏还在" % (turn + 1))
		t.eq(String(H.locate(back, tk)["why"]), "", "第 %d 轮：读回后旧凭据仍对得上同一行" % (turn + 1))
		cur = back
	t.check(bool(H.pin(cur, tk, false)["ok"]) and cur.pinned_count() == 0, "读回后按凭据取消")
	S.cleanup(PREFIX + "meta")
