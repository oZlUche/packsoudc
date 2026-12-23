extends RefCounted
## MOD-389：委托托盘排序与回执留存。同序号与缺序号、暂停与完成混排、反转插入顺序、两轮 JSON 读回；
## add_receipt 在第 19、20、21 条的顺序与挤掉对象，旧档超量与新写分开。读回前后核对并复原 Commissions.active。不发奖、不推进委托。

const K := preload("res://core/run/mod_389/mod389_keys.gd")
const O := preload("res://core/run/mod_389/mod389_order.gd")


static func _e(state: String, seq: int = -1, times: int = 0) -> Dictionary:
	var d := {"state": state, "stage": 0, "progress": 0, "keys": [], "times": times, "pick": ""}
	if seq >= 0:
		d["seq"] = seq
	return d


static func _book(rows: Array) -> CommissionBook:
	var b := CommissionBook.new()
	for r in rows:
		b.entries[String(r["id"])] = (r["entry"] as Dictionary).duplicate(true)
	return b


static func _mixed() -> Array:
	return [
		{"id": "c_a", "entry": _e(CommissionBook.TAKEN, 1)},
		{"id": "c_b", "entry": _e(CommissionBook.READY, 2)},
		{"id": "c_c", "entry": _e(CommissionBook.PAUSED, 3)},
		{"id": "c_d", "entry": _e(CommissionBook.DONE, 4, 1)},
		{"id": "c_e", "entry": _e(CommissionBook.TAKEN, 5, 2)},
	]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-389 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var b := _book(_mixed())
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0.5}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(O.detail(b, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(bool(O.detail(b)["on"]), "缺键：给明细")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-389 · 暂停与完成混排：在办、待结案、手头托盘各自的次序与分列")
	var b := _book(_mixed())
	t.eq(O.views(b), {"taken": ["c_a", "c_e"], "ready": ["c_b"], "in_hand": ["c_a", "c_b", "c_e"]}, "在办 a、e；待结案 b；手头按接单序号 a、b、e")
	var cols := O.columns(b)
	t.eq(cols.map(func(r: Dictionary) -> Array: return [r["id"], r["state"], r["seq"], r["times"], r["taken_at"], r["ready_at"], r["hand_at"]]),
		[["c_a", "taken", 1, 0, 0, -1, 0], ["c_b", "ready", 2, 0, -1, 0, 1], ["c_c", "paused", 3, 0, -1, -1, -1], ["c_d", "done", 4, 1, -1, -1, -1], ["c_e", "taken", 5, 2, 1, -1, 2]],
		"逐条：暂停与已完成的不进任何列表；已办次数单列")
	var io := O.insert_orders(_mixed())
	t.eq(io["moved"], [], "反转插入顺序：序号都不同时三个列表次序不变")


static func run_ties(t: TestCase) -> void:
	t.begin("MOD-389 · 同序号与缺序号：在办按 ID 破并列；待结案和手头托盘没有并列规则，只报实际次序")
	var rows := [
		{"id": "t_x", "entry": _e(CommissionBook.TAKEN, 2)},
		{"id": "t_w", "entry": _e(CommissionBook.TAKEN, 2)},
		{"id": "r_z", "entry": _e(CommissionBook.READY, 2)},
		{"id": "r_y", "entry": _e(CommissionBook.READY, 2)},
		{"id": "n_old", "entry": _e(CommissionBook.TAKEN)},
	]
	var io := O.insert_orders(rows)
	t.eq(io["forward"]["taken"], ["n_old", "t_w", "t_x"], "缺序号当 0 排最前；同序号的在办按 ID 文本排")
	t.check(not (io["moved"] as Array).has("taken"), "在办：反转插入后不变")
	t.eq(io["ties"]["ready"], [{"seq": 2, "ids": io["forward"]["ready"]}], "待结案：两条同序号，单列并列组")
	t.eq((io["ties"]["in_hand"] as Array).size(), 1, "手头托盘：序号 2 的四条成一组并列")
	var fr: Array = (io["forward"]["ready"] as Array).duplicate()
	var rv: Array = (io["reverse"]["ready"] as Array).duplicate()
	fr.sort()
	rv.sort()
	t.eq([fr, rv], [["r_y", "r_z"], ["r_y", "r_z"]], "待结案：两次的成员相同")
	t.eq([io["forward"]["ready"], io["reverse"]["ready"], io["moved"]], [["r_z", "r_y"], ["r_y", "r_z"], ["ready", "in_hand"]], "同序号的待结案按插入先后出（正序 z、y，反转 y、z），手头托盘跟着变")
	print("  · " + "待结案实际次序：正序 %s / 反转 %s；手头托盘：正序 %s / 反转 %s（原实现无并列规则，只记录）" % [str(io["forward"]["ready"]), str(io["reverse"]["ready"]), str(io["forward"]["in_hand"]), str(io["reverse"]["in_hand"])])
	var cols := O.columns(_book(rows))
	t.eq((cols.filter(func(r: Dictionary) -> bool: return r["id"] == "n_old").front() as Dictionary)["has_seq"], false, "缺序号：单列 has_seq = false")


static func run_roundtrip(t: TestCase) -> void:
	t.begin("MOD-389 · 两轮 JSON 读回：三个列表与回执数不变；读档改的 Commissions.active 被复原")
	var keep: CommissionBook = Commissions.active
	var sentinel := CommissionBook.new()
	t.check(Commissions.active == sentinel, "原 CommissionBook._init 建一本账就把它设成 Commissions.active（交检验线参考）")
	var b := _book(_mixed())
	t.check(Commissions.active == b, "再建一本：active 又换成新的")
	Commissions.active = sentinel
	for k in 3:
		b.add_receipt({"n": k})
	var r := O.roundtrip(b, 2)
	t.check(r["active_same"] == false and Commissions.active == sentinel, "原 from_dict 会把 Commissions.active 换成读回的账本；核对后复原为原对象")
	var io := O.insert_orders(_mixed())
	var rr := O.receipts_run([], 2)
	t.check(not bool(io["active_same"]) and rr.size() == 2 and Commissions.active == sentinel, "本卡建副本账本（反转插入、回执）后 active 也复原")
	t.eq([r["trail"][0]["views"], r["trail"][1]["views"]], [r["before"], r["before"]], "两轮读回：在办、待结案、手头次序都与原账本同")
	t.eq([r["trail"][0]["receipts"], r["trail"][1]["receipts"], r["stable"]], [3, 3, true], "回执数 3，两轮文本逐字相同")
	var seqless := _book([{"id": "n_old", "entry": _e(CommissionBook.TAKEN)}])
	var r2 := O.roundtrip(seqless, 1)
	t.eq(r2["trail"][0]["views"]["taken"], ["n_old"], "缺序号的条目读回后仍在在办里（seq 补 0）")
	Commissions.active = keep


static func run_receipts(t: TestCase) -> void:
	t.begin("MOD-389 · 回执留存：第 19、20、21 条的顺序与挤掉对象；旧档超量与新写分开")
	t.eq(CommissionBook.RECEIPTS_MAX, 20, "上限 20")
	var run := O.receipts_run([], 21)
	t.eq([run[18]["size"], run[18]["head"], run[18]["tail"], run[18]["dropped"]], [19, {"n": 19}, {"n": 1}, []], "第 19 条：19 条，最新在头，最早在尾，没挤掉")
	t.eq([run[19]["size"], run[19]["head"], run[19]["tail"], run[19]["dropped"]], [20, {"n": 20}, {"n": 1}, []], "第 20 条：正好 20，没挤掉")
	t.eq([run[20]["size"], run[20]["head"], run[20]["tail"], run[20]["dropped"]], [20, {"n": 21}, {"n": 2}, [{"n": 1}]], "第 21 条：挤掉最早的第 1 条")
	var keep: CommissionBook = Commissions.active
	var old := {"receipts": range(25).map(func(i: int) -> Dictionary: return {"old": i})}
	var g := O.guarded(func() -> int: return CommissionBook.from_dict(old).receipts.size())
	t.eq([g["value"], Commissions.active == keep], [25, true], "旧档 25 条：读回原样留 25 条（读档不截），Commissions.active 复原")
	var start: Array = range(25).map(func(i: int) -> Dictionary: return {"old": i})
	var after := O.receipts_run(start, 1)
	t.eq([after[0]["size"], after[0]["head"], (after[0]["dropped"] as Array).size(), after[0]["tail"]], [20, {"n": 1}, 6, {"old": 18}], "旧档超量后新写一条：一次截到 20，挤掉 6 条旧的")
	var b := CommissionBook.new()
	for k in 21:
		b.add_receipt({"n": k + 1})
	var rt := O.roundtrip(b, 1)
	t.eq(rt["trail"][0]["receipts"], 20, "新写 21 条存读后：20 条")
