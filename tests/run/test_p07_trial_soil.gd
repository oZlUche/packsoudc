## P07-T38：借地演练的核心（卡上四格、预览分开写失效目标与退出种类、原物不销毁、判题交叉、六种不生效、预览取消不扣、
## 成交未决定 / 改借后 / 章末读回与放下、重拾、出售、失效回调、换章、撤销、重开、提示两级、原演练不变）
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_soil.gd")
const D := preload("res://core/run/faith/p07_trial_soil_deal.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")


static func _cell(rows: Array, key: String) -> Dictionary:
	for r in rows:
		if String(r["key"]) == key:
			return r
	return {}


static func run_table(t: TestCase) -> void:
	t.begin("P07-T38 A1 · 卡上四格：保留 / 改借 × 没有亲采 / 已亲采黑豆，余 16 金，原物不销毁")
	var rows := T.table()
	var k := _cell(rows, "keep")
	t.eq([int(k["shield"]), k["ids"], String(k["target"]["id"]), String(k["state"])], [3, ["black_bean"], "black_bean", T.ST_NOT_YET], "保留、没亲采：黑豆 3 盾")
	var kw := _cell(rows, "keep_wild")
	t.eq([int(kw["shield"]), kw["ids"]], [3, ["black_bean"]], "保留、已亲采：同种只计一次，3 盾")
	var m := _cell(rows, "move")
	t.eq([int(m["shield"]), m["ids"], String(m["target"]["id"]), String(m["state"])], [3, ["cabbage"], "cabbage", T.ST_NOT_YET], "改借、没亲采：黑豆失效，白菜 3 盾")
	var mw := _cell(rows, "move_wild")
	t.eq([int(mw["shield"]), String(mw["state"])], [6, T.ST_MET], "改借、已亲采：共 6 盾，达标")
	t.eq((mw["ids"] as Array).size(), 2, "改借、已亲采：两种计入")
	t.check((mw["ids"] as Array).has("black_bean") and (mw["ids"] as Array).has("cabbage"), "改借、已亲采：亲采黑豆仍计、白菜另计")
	for r in rows:
		t.eq(int(r["gold"]), 16, "%s：两笔各 2，余 16" % String(r["key"]))
		t.check(bool(r["bean_held"]), "%s：买来的黑豆仍在手（改借不销毁原物）" % String(r["key"]))
	t.eq([int(T.original(false)["shield"]), int(T.original(true)["shield"])], [3, 3], "原样（保留借地）：两种前提都是 3 盾")


static func run_preview(t: TestCase) -> void:
	t.begin("P07-T38 A1 · 预览：失效的借地目标与退出计数的种类分开写；预览不改任何东西")
	var t0 := D.setup([["buy", [T.BEAN]], ["soil", "black_bean@shop"], ["buy", [T.CABBAGE]]])
	var cab := T.uid_of(t0, "cabbage@shop")
	var bean := T.uid_of(t0, "black_bean@shop")
	var s := T.select(t0, cab)["trial"] as Dictionary
	var pv := T.preview(s)
	t.eq([int(pv["lapse"]), String(pv["lapse_id"]), pv["lose"], pv["gain"], int(pv["from"]), int(pv["to"])], [bean, "black_bean", ["black_bean"], ["cabbage"], 3, 3], "没亲采：黑豆这份失效、黑豆退出计数、白菜进来")
	var w0 := D.setup([["buy", [T.BEAN]], ["soil", "black_bean@shop"], ["search", T.WILD], ["buy", [T.CABBAGE]]])
	var pw := T.preview(T.select(w0, T.uid_of(w0, "cabbage@shop"))["trial"])
	t.eq([int(pw["lapse"]), pw["lose"], pw["gain"], int(pw["to"])], [T.uid_of(w0, "black_bean@shop"), [], ["cabbage"], 6], "已亲采：买的黑豆失效，但没有种类退出，6 盾")
	t.eq([int(T.result(s)["gold"]), int(T.result(s)["target"]["uid"]), (s["acts"] as Array).size()], [16, bean, (t0["acts"] as Array).size()], "预览不扣款、不改目标、不进动作表")
	var c := T.cancel(s)["trial"] as Dictionary
	t.eq([int(c["sel"]), int(T.result(c)["gold"]), int(T.result(c)["target"]["uid"]), bool(T.result(c)["deal_open"])], [0, 16, bean, true], "取消：不扣、目标不变、这笔仍未决定")
	t.eq(T.preview(c), {}, "没选东西时没有预览")


static func run_verdict(t: TestCase) -> void:
	t.begin("P07-T38 A1 · 判题：实际交易、目标 UID、仍持有、来源与计入种类共同判")
	var t0 := T.fresh()
	t.eq(String(T.result(t0)["state"]), T.ST_NONE, "还没成交：不判")
	var mw := T.fresh()
	for a in [["buy", [T.BEAN]], ["soil", "black_bean@shop"], ["search", T.WILD], ["buy", [T.CABBAGE]], ["soil", "cabbage@shop"]]:
		mw = D._do(mw, a)
	var r := T.result(mw)
	t.eq([String(r["state"]), int(r["shield"]), int(r["spent"]), String(r["target"]["src"]), bool(r["target"]["held"]), bool(r["target"]["counts"])], [T.ST_MET, 6, 4, "shop", true, true], "达标：花 4，目标是买来的白菜、在手、靠借地计入")
	t.eq((r["deals"] as Array).size(), 2, "两笔交易")
	# the cabbage put down: the target uid stays but no longer counts
	var dr := T.drop(mw, T.uid_of(mw, "cabbage@shop"))["trial"] as Dictionary
	var rd := T.result(dr)
	t.eq([String(rd["state"]), rd["gaps"], int(rd["target"]["uid"]), bool(rd["target"]["held"])], [T.ST_NOT_YET, [T.G_CABBAGE, T.G_SHIELD], T.uid_of(mw, "cabbage@shop"), false], "放下白菜：目标仍是它但不在手，差白菜")
	# cabbage first, bean later: the deals are not the card's two
	var rev := D.setup([["buy", [T.CABBAGE]], ["soil", "cabbage@shop"], ["search", T.WILD]])
	var rr := T.result(rev)
	t.eq([String(rr["state"]), int(rr["shield"])], [T.ST_NONE, 6], "先买白菜、没买黑豆：6 盾也不算这道题（两笔未成）")
	# a cabbage found at o2 does not count
	var o2 := D.setup([["buy", [T.BEAN]], ["soil", "black_bean@shop"], ["search", "o2"], ["buy", [T.CABBAGE]], ["keep"]])
	var ro := T.result(o2)
	t.eq([String(ro["state"]), ro["gaps"]], [T.ST_NOT_YET, [T.G_CABBAGE, T.G_SHIELD]], "普通点的白菜不计入：差白菜")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T38 A2 · 六种不得生效：同笔矿石、自带同名件、上笔物品、无牌、使用后重发、成交后先走再借")
	var want := {"ore": R.X_NOT_PLANT, "own": R.X_NOT_HERE, "last": R.X_NOT_HERE, "no_card": R.X_NOT_HELD,
		"again": R.X_USED, "walked": R.X_NO_EVENT}
	for r in D.refusals():
		var key := String(r["key"])
		t.eq([bool(r["ok"]), String(r["why"])], [false, String(want[key])], "%s：拒绝 %s" % [key, String(want[key])])
		t.eq(int(r["gold"][0]), int(r["gold"][1]), "%s：不扣款" % key)
		t.eq(int(r["target"][0]), int(r["target"][1]), "%s：目标不变" % key)
		t.eq(int(r["shield"][0]), int(r["shield"][1]), "%s：盾不变" % key)
		t.check(bool(r["acts"]), "%s：不进动作表" % key)


static func run_timeline(t: TestCase) -> void:
	t.begin("P07-T38 A2 · 读回：成交未决定、预览取消、改借后、放下、重拾、失效回调、换章、撤销、出售、重开")
	for wild in [false, true]:
		var rows := D.timeline(wild)
		var by := {}
		for r in rows:
			by[String(r["step"])] = r
		var tag := "亲采" if wild else "没亲采"
		var move_shield := 6 if wild else 3
		t.eq([int(by["undecided"]["gold"]), String(by["undecided"]["id"]), bool(by["undecided"]["deal_open"]), int(by["undecided"]["shield"])], [16, "black_bean", true, 3], "%s 未决定：16 金，目标仍是黑豆，这笔仍开着" % tag)
		t.eq([int(by["cancel"]["gold"]), String(by["cancel"]["id"]), bool(by["cancel"]["deal_open"])], [16, "black_bean", true], "%s 预览取消：不扣、不改目标；本来的 2 金不退" % tag)
		t.eq([String(by["moved"]["id"]), bool(by["moved"]["counts"]), int(by["moved"]["shield"]), bool(by["moved"]["bean_held"]), bool(by["moved"]["deal_open"])], ["cabbage", true, move_shield, true, true], "%s 改借后：白菜计入，黑豆原物仍在" % tag)
		t.eq([String(by["drop"]["why"]), bool(by["drop"]["held"]), bool(by["drop"]["counts"]), int(by["drop"]["shield"]), bool(by["drop"]["deal_open"])], ["", false, false, move_shield - 3, false], "%s 放下白菜：不计入，这笔关上" % tag)
		t.eq([bool(by["pick"]["counts"]), int(by["pick"]["shield"])], [true, move_shield], "%s 重拾：同一份，回到计入" % tag)
		t.eq([String(by["resend"]["why"]), int(by["resend"]["shield"])], [T.W_REPLAY, move_shield], "%s 重复回调：回第一次结果，不变" % tag)
		t.eq([String(by["end"]["why"]), int(by["end"]["chapter"]), bool(by["end"]["live"]), int(by["end"]["shield"])], ["", 2, false, 0], "%s 换章：借地只管本章，0 盾" % tag)
		t.eq([int(by["undo"]["chapter"]), int(by["undo"]["shield"])], [1, move_shield], "%s 撤销换章：回到本章" % tag)
		t.eq(String(by["stale"]["why"]), T.W_OLD, "%s 撤销后旧回调：拒绝" % tag)
		t.eq([String(by["sell"]["why"]), bool(by["sell"]["held"]), int(by["sell"]["gold"]), int(by["sell"]["shield"])], ["", false, 17, move_shield - 3], "%s 出售白菜：不计入，得 1 金" % tag)
		t.eq([int(by["retry"]["gold"]), int(by["retry"]["uid"]), String(by["retry"]["state"])], [20, 0, T.ST_NONE], "%s 重开：20 金，无目标" % tag)


static func run_ops(t: TestCase) -> void:
	t.begin("P07-T38 · 操作：重复回调、旧号、换方案、提示两级、撤销")
	var t0 := D.setup([["buy", [T.BEAN]]])
	var s := T.soil(t0, T.uid_of(t0, "black_bean@shop"))
	t.eq([bool(s["ok"]), String(s["res"]["cid"])], [true, "g1c1"], "第一份借地号 g1c1")
	var t1: Dictionary = s["trial"]
	var again := T.resend(t1, "g1c1")
	t.eq([String(again["why"]), (again["trial"]["acts"] as Array).size()], [T.W_REPLAY, 2], "同号再发：回第一次结果，不加动作")
	t.eq(String(T.resend(t1, "g0c1")["why"]), T.W_OLD, "旧份号：拒绝")
	t.eq(String(T.resend(T.fresh())["why"]), T.W_NONE, "还没借过：没有可重发的")
	var sw := T.switch_plan(t1, T.PL_NONE)["trial"] as Dictionary
	t.eq([String(sw["plan"]), int(sw["gen"]), (sw["acts"] as Array).size(), T.result(sw)["held"]], [T.PL_NONE, 2, 0, []], "换无牌：新一份，不持牌")
	t.eq(String(T.switch_plan(t1, "x")["why"]), T.W_BAD, "未知方案：拒绝")
	t.eq(String(T.keep(T.fresh())["why"]), T.W_NO_DEAL, "没有成交时无从保留")
	var h := T.hint(T.show_goal(t1)["trial"])
	t.eq(h["res"], [["h_deals", 3], ["h_cabbage", 3], ["h_shield", 3]], "一级提示：缺第二笔、缺白菜、差 3 盾")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).slice(3), [["h_src_soil"], ["h_src_wild"], ["h_src_one"]], "二级提示：可用来源，不替玩家行动")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "提示只有两级")
	t.eq((T.result(h2["trial"])["rows"] as Array).size(), 2, "看提示不改动作")
	var u := T.undo(t1)["trial"] as Dictionary
	t.eq([(u["acts"] as Array).size(), int(u["gen"]), int(T.result(u)["target"].get("uid", 0))], [1, 2, 0], "撤销借地：目标清空，换份号")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "空的不能撤销")


static func run_untouched(t: TestCase) -> void:
	t.begin("P07-T38 · 原演练不变：run_route soil 同前；正式编号与随机流不动")
	seed(424242)
	var a := randi()
	seed(424242)
	var before := P.run_route("soil", P.USE, {"cards": [T.S3]}).pouch()
	var cells := T.table()
	var after := P.run_route("soil", P.USE, {"cards": [T.S3]}).pouch()
	t.eq([int(before["shield"]), int(after["shield"])], [3, 3], "原演练 soil 路线前后都是 3 盾")
	t.eq(randi(), a, "演练不动全局随机流")
	t.eq(cells.size(), 4, "四格")
