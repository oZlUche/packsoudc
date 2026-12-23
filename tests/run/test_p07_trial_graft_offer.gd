## P07-T39：以新换旧演练的核心（卡上三行、判题交叉来源 / 去向 / 理由 / 盾、拒绝不消耗机会、A2 预览三项分开、确认 9 / 取消 12、
## 普通点无机会、新物作目标、原目标已计入、同轮二次、旧回调、章末失效、撤销与重开不复制实物、提示两级、原演练不变）
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_graft_offer.gd")
const S := preload("res://core/run/faith/p07_trial_graft_offer_swap.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")


static func _row(rows: Array, key: String) -> Dictionary:
	for r in rows:
		if String(r[("key" if (r as Dictionary).has("key") else "step")]) == key:
			return r
	return {}


static func run_table(t: TestCase) -> void:
	t.begin("P07-T39 A1 · 卡上三行：不用 3 盾；新黑豆换山梨 6 盾、只耗那一份；自带黑豆当成本或目标同种拒绝、不耗机会")
	var rows := T.table()
	var none := _row(rows, "none")
	t.eq([int(none["shield"]), none["ids"], none["given"], String(none["state"]), bool(none["chance"])], [3, ["black_bean"], [], T.ST_NOT_YET, true], "不用：三份新黑豆只计一种，3 盾")
	var use := _row(rows, "use")
	t.eq([int(use["shield"]), String(use["state"]), int(use["fresh_left"]), bool(use["chance"])], [6, T.ST_MET, 2, false], "用：6 盾达成，仍有两份新豆，机会已用")
	t.eq(use["given"], [{"uid": 4, "id": "black_bean", "src": "natural", "at": "n2"}], "只消耗交出的那一份")
	t.check((use["ids"] as Array).has("black_bean") and (use["ids"] as Array).has("mountain_pear"), "黑豆、山梨两种计入")
	for k in ["own", "same"]:
		var r := _row(rows, k)
		t.eq([String(r["why"]), int(r["shield"]), r["given"], bool(r["chance"])], [R.X_NOT_HERE if k == "own" else R.X_SAME, 3, [], true], "%s：拒绝，不消耗，机会还在" % k)
	var t1 := S.setup(T.route("use"))
	var p: P07GardenerSeedPractice = T.now(t1)["p"]
	t.check(bool(p.piece(3)["held"]) and String(p.piece(3)["src"]) == "gift", "山梨原件留在包里（获赠）")
	t.eq([int(T.result(t1)["target"]["uid"]), bool(T.result(t1)["target"]["counts"])], [3, true], "目标山梨靠以新换旧计入")
	t.eq([int(T.original(["n2"])["shield"]), int(T.original(["n2", "n1"])["shield"])], [3, 9], "原样：同搜不用，3 / 9 盾")


static func run_verdict(t: TestCase) -> void:
	t.begin("P07-T39 A1 · 判题：来源、实例去向、计入理由和盾一起判，不只看盾")
	t.eq(String(T.result(T.fresh())["state"]), T.ST_NONE, "没去 n2：不判")
	# n2 then the pear by a fresh bean, then n1 and the swap: the A1 verdict is read before n1
	var sw := S.setup(T.route("use", true, true))
	var r := T.result(sw)
	t.eq([String(r["state"]), int(r["a1_shield"]), int(r["shield"]), int(r["stage"])], [T.ST_MET, 6, 9, 2], "A2 换完 9 盾：A1 判定仍按去 n1 前的 6 盾达成，减盾不算错")
	t.eq(T.preview(T.fresh()), {}, "没选两件时没有预览")
	var one := T.select(S.setup([["search", T.WILD]]), 4)["trial"] as Dictionary
	t.eq([String(T.graft(one)["why"]), T.preview(one)], [T.W_TWO, {}], "只选一件：要两件")
	var three := T.select(T.select(one, 3)["trial"], 5)
	t.eq(String(three["why"]), T.W_TWO, "已选两件：第三件拒绝")
	var gift := S.setup([["search", T.WILD], ["skip"]])
	t.eq([String(T.result(gift)["state"]), T.result(gift)["gaps"]], [T.ST_NOT_YET, [T.G_PEAR, T.G_SHIELD]], "不使用、离开：差山梨、差盾")


static func run_swap(t: TestCase) -> void:
	t.begin("P07-T39 A2 · 去 n1：四种 12 盾；预览三项分开；确认 9 盾、曼陀罗花消耗、山梨在包不计、蜜柚计入；取消 12")
	var s := S.swap()
	var b: Dictionary = s["before"]
	t.eq([int(b["shield"]), (b["ids"] as Array).size()], [12, 4], "n1 后四种 12 盾")
	t.check(not (b["ids"] as Array).has("beast_hide"), "兽皮不计入")
	var pv: Dictionary = s["preview"]
	t.eq([String(pv["give_id"]), String(pv["lapse_id"]), String(pv["id"]), pv["lose"], pv["gain"], int(pv["from"]), int(pv["to"])],
		["datura_flower", "mountain_pear", "honey_pomelo", ["datura_flower", "mountain_pear"], ["honey_pomelo"], 12, 9], "预览：交出曼陀罗花、山梨失去资格、蜜柚新计入；退出计数的是曼陀罗花与山梨，12 → 9")
	t.eq([int(s["preview_read"]["shield"]), int(s["preview_read"]["given"])], [12, 1], "预览不改")
	var c: Dictionary = s["confirm"]
	t.eq([int(c["shield"]), String(c["id"]), int(c["given"]), c["ids"]], [9, "honey_pomelo", 2, ["black_bean", "dried_herbs", "honey_pomelo"]], "确认：9 盾，黑豆、草药、蜜柚")
	var tc := S.setup(T.route("use", true, true))
	var p: P07GardenerSeedPractice = T.now(tc)["p"]
	t.eq([String(p.piece(8)["gone"]), bool(p.piece(3)["held"]), R.counts(p.pouch(), 3)], ["given", true, false], "曼陀罗花已交出；山梨在包里但不再计入")
	t.eq([int(s["cancel"]["shield"]), String(s["cancel"]["id"])], [12, "mountain_pear"], "取消：原状 12 盾")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T39 A2 · 不得生效：普通点、新物作目标、原目标已计入、同轮二次、自带当成本、目标同种")
	var want := {"plain": R.X_NO_EVENT, "fresh_aim": R.X_NOT_HERE, "counted": R.X_COUNTED, "again": R.X_USED,
		"own_cost": R.X_NOT_HERE, "same_kind": R.X_SAME}
	for r in S.refusals():
		var key := String(r["key"])
		t.eq([bool(r["ok"]), String(r["why"])], [false, String(want[key])], "%s：拒绝 %s" % [key, String(want[key])])
		t.eq(r["counts"][0], r["counts"][1], "%s：实物不变" % key)
		t.eq(int(r["target"][0]), int(r["target"][1]), "%s：目标不变" % key)
		t.eq(int(r["shield"][0]), int(r["shield"][1]), "%s：盾不变" % key)
		t.check(bool(r["acts"]), "%s：不进动作表" % key)
		if key in ["fresh_aim", "counted", "own_cost", "same_kind"]:
			t.check(bool(r["chance"]), "%s：本次机会还在" % key)


static func run_timeline(t: TestCase) -> void:
	t.begin("P07-T39 A2 · 读回：同号回调、换章失效、撤销、旧回调、重开；不复制实物")
	var rows := S.timeline()
	var by := {}
	for r in rows:
		by[String(r["step"])] = r
	t.eq([int(by["swap"]["shield"]), int(by["swap"]["all"])], [9, 9], "换完 9 盾，共 9 件")
	t.eq([String(by["resend"]["why"]), int(by["resend"]["shield"]), int(by["resend"]["given"])], [T.W_REPLAY, 9, 2], "同号回调：回第一次，不再交出")
	t.eq([int(by["end"]["chapter"]), int(by["end"]["shield"]), bool(by["end"]["live"]), bool(by["end"]["counts"])], [2, 0, false, false], "换章：上章计数不沿用，0 盾")
	t.eq([int(by["undo_end"]["chapter"]), int(by["undo_end"]["shield"])], [1, 9], "撤销换章：回 9")
	t.eq([int(by["undo_swap"]["shield"]), String(by["undo_swap"]["id"]), int(by["undo_swap"]["given"]), int(by["undo_swap"]["all"])], [12, "mountain_pear", 1, 9], "撤销换：回 12，曼陀罗花回来，件数不变")
	t.eq(String(by["stale"]["why"]), T.W_OLD, "撤销后旧回调：拒绝")
	t.eq([int(by["retry"]["shield"]), int(by["retry"]["all"]), int(by["retry"]["uid"])], [0, 3, 0], "重开：只剩三件随身，无目标")


static func run_ops(t: TestCase) -> void:
	t.begin("P07-T39 · 操作：选择、取消、跳过、提示两级、撤销")
	var t0 := S.setup([["search", T.WILD]])
	var s := T.select(T.select(t0, 4)["trial"], 3)["trial"] as Dictionary
	t.eq(s["sel"], [4, 3], "先选交出、再选目标")
	t.eq((T.select(s, 4)["trial"]["sel"] as Array), [3], "再点交出的那件：取消它")
	t.eq(T.cancel(s)["trial"]["sel"], [], "取消选择")
	var g := T.graft(s)
	t.eq([bool(g["ok"]), String(g["res"]["cid"])], [true, "g1c1"], "第一份号 g1c1")
	t.eq(String(T.resend(T.fresh())["why"]), T.W_NONE, "还没换过：没有可重发")
	t.eq(String(T.skip(T.fresh())["why"]), T.W_NO_EVENT, "没有收获时无从跳过")
	var h := T.hint(T.show_goal(t0)["trial"])
	t.eq(h["res"], [["h_pear", 3], ["h_shield", 3]], "一级提示：缺山梨、差 3")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).slice(2), [["h_give", 0], ["h_aim", 0]], "二级提示：能交出的范围、目标的范围")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "只有两级")
	t.eq(T.hint(T.show_goal(T.fresh())["trial"])["res"], [["h_first", 0]], "没去 n2：先去收获")
	t.eq(String(T.undo(T.fresh())["why"]), T.W_NO_ACT, "空的不能撤销")


static func run_untouched(t: TestCase) -> void:
	t.begin("P07-T39 · 原演练不变：run_route graft 同前；随机流不动")
	seed(424242)
	var a := randi()
	seed(424242)
	var before := P.run_route("graft", P.USE, {"cards": [T.S4]}).to_dict()
	var rows := T.table()
	S.refusals()
	S.timeline()
	var after := P.run_route("graft", P.USE, {"cards": [T.S4]}).to_dict()
	t.eq(after, before, "原演练 graft 路线前后一样")
	t.eq(randi(), a, "演练不动全局随机流")
	t.eq(rows.size(), 4, "三行（拒绝分两种）")
