## P07-T36：熬汤保盾演练的核心（四行判定、全部合法异种组合、反序、同种、留籽再下锅、取消 / 重复确认 / 换样本、
## 提示两级、A2 喝汤时机与留籽名额先用尽）
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_soup.gd")
const D := preload("res://core/run/faith/p07_trial_soup_drink.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const PEAR := "mountain_pear@natural"
const GIFT := "mountain_pear@gift"
const BERRY := "red_berry_cluster"
const PUMPKIN := "big_pumpkin"


static func _fx(v: float) -> int:
	return StatMath.from_float(v)


static func _soup_gone(r: Dictionary) -> int:
	var n := 0
	for p in r["pieces"]:
		if String((p as Dictionary)["gone"]) == "soup":
			n += 1
	return n


static func run_rows(t: TestCase) -> void:
	t.begin("P07-T36 A1 · 卡上四行：不下锅 9 盾未熬汤；单持下锅只余大南瓜 3 盾差 6；加留籽 9 盾达标；赠梨原料不合格拒绝不扣")
	var o := T.original(T.SM_N4)
	t.eq([int(o["kinds"]), int(o["open"])], [3, 9], "原样：三种实物，开场 9 盾")
	var none := T.route(T.SM_N4, T.PL_ONE, [])
	t.eq([String(none["why"]), none["gaps"], int(none["fight"]["open"]), bool(none["fight"]["ready"])], ["", [T.G_SOUP], 9, false], "不下锅：9 盾，未熬汤")
	var one := T.route(T.SM_N4, T.PL_ONE, [PEAR, BERRY])
	var f1: Dictionary = one["fight"]
	t.eq([int(f1["kinds"]), f1["ids"], int(f1["open"]), bool(f1["ready"])], [1, ["big_pumpkin"], 3, true], "单持：只余大南瓜计入，开场 3 盾，汤已备好")
	t.eq([one["gaps"], int(one["short"])], [[T.G_SHIELD], 6], "单持：差 6 盾")
	t.eq(f1["kept"], [], "单持：没有留籽记录")
	var keep := T.route(T.SM_N4, T.PL_KEEP, [PEAR, BERRY])
	var f2: Dictionary = keep["fight"]
	t.eq([int(f2["kinds"]), int(f2["open"]), String(keep["state"])], [3, 9, T.ST_MET], "加留籽：开场 9 盾，达标")
	t.eq((f2["kept"] as Array).size(), 2, "加留籽：两种留籽")
	t.check(_soup_gone(keep) == 2 and int(keep["kinds"]) == 3, "两件进汤，一种在手 + 两种留籽 = 三种")
	t.check(bool(one["agree"]) and bool(keep["agree"]) and bool(none["agree"]), "扣料后种类、计划盾、开场实发三方一致")
	var gift := T.route(T.SM_N4, T.PL_KEEP, [GIFT, BERRY])
	t.eq(String(gift["why"]), R.X_NOT_COUNTED, "赠梨代替亲采梨：拒绝（原料不合格）")
	t.check((gift["fight"] as Dictionary).is_empty() and (gift["trial"]["acts"] as Array).is_empty() and _soup_gone(gift) == 0, "拒绝：不开战、不扣料")


static func run_all_pairs(t: TestCase) -> void:
	t.begin("P07-T36 A1 · 全部合法异种组合按真实结果判；反序同结果")
	for plan in T.PLANS:
		var names := [PEAR, BERRY, PUMPKIN]
		for i in 3:
			for j in range(i + 1, 3):
				var a := T.route(T.SM_N4, plan, [names[i], names[j]])
				var b := T.route(T.SM_N4, plan, [names[j], names[i]])
				var fa: Dictionary = a["fight"]
				t.check(bool(a["agree"]) and int(fa["open"]) == int(fa["kinds"]) * 3, "%s %s+%s：开场 = 扣料后种类 × 3" % [plan, names[i], names[j]])
				var kb: Array = (b["fight"]["kept"] as Array).duplicate()
				var ka: Array = (fa["kept"] as Array).duplicate()
				kb.sort()
				ka.sort()
				t.eq([int(b["fight"]["open"]), kb, String(b["state"])], [int(fa["open"]), ka, String(a["state"])],
					"%s %s+%s：反序同结果（留籽记录只差先后）" % [plan, names[i], names[j]])
				t.eq(String(a["state"]), T.ST_MET if plan == T.PL_KEEP else T.ST_NOT_YET, "%s %s+%s：判定" % [plan, names[i], names[j]])


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-T36 A1 · n2 两份同种黑豆、留籽记录再下锅、只选一件：拒绝且不扣")
	var t2 := T.fresh(T.SM_N2, T.PL_KEEP)
	var beans: Array = []
	for p in T.result(t2)["pieces"]:
		if String((p as Dictionary)["id"]) == "black_bean" and String(p["src"]) == "natural":
			beans.append(int(p["uid"]))
	t.check(beans.size() >= 2, "n2：至少两份亲采黑豆")
	t2 = T.pick(T.pick(t2, int(beans[0]))["trial"], int(beans[1]))["trial"]
	t.eq(String(T.preview(t2)["why"]), R.X_SAME, "预览：同一种")
	var r2 := T.confirm(t2)
	t.eq(String(r2["why"]), R.X_SAME, "确认：同一种，拒绝")
	t.check((r2["trial"]["acts"] as Array).is_empty(), "不开战、不扣")
	var k := T.fresh(T.SM_N4, T.PL_KEEP)
	var pear := T.uid_of(k, PEAR)
	k = T.eat(T.pick(k, pear)["trial"])["trial"]
	t.eq(T.result(k)["kept"], ["mountain_pear"], "先生吃亲采梨：留籽记下山梨")
	k = T.pick(T.pick(k, pear)["trial"], T.uid_of(k, PUMPKIN))["trial"]
	var rk := T.confirm(k)
	t.eq(String(rk["why"]), R.X_GONE, "把留籽记录（已吃掉的梨）再下锅：拒绝")
	t.eq((rk["trial"]["acts"] as Array).size(), 1, "只有那一次生吃")
	var only: Dictionary = T.pick(T.fresh(), T.uid_of(T.fresh(), PEAR))["trial"]
	t.eq(String(T.confirm(only)["why"]), T.W_ONE, "只选一件：下锅要两件")


static func run_confirms(t: TestCase) -> void:
	t.begin("P07-T36 A1 · 取消不扣；同一确认再发回第一次结果；开过战再确认被挡；重开 / 换样本 / 换方案后旧确认不认")
	var a := T.fresh(T.SM_N4, T.PL_KEEP)
	a = T.pick(T.pick(a, T.uid_of(a, PEAR))["trial"], T.uid_of(a, BERRY))["trial"]
	var c: Dictionary = T.cancel(a)["trial"]
	t.check((c["picks"] as Array).is_empty() and _soup_gone(T.result(c)) == 0, "取消：选择清空，什么都没扣")
	var done: Dictionary = T.confirm(a)["trial"]
	var cid := String(done["acts"][0][2])
	var p: P07GardenerSeedPractice = T.run(T.SM_N4, T.PL_KEEP, done["acts"])["p"]
	t.eq((p.record["fights"] as Array).size(), 1, "开了一战")
	var again := T.resend(done)
	t.eq(String(again["why"]), T.W_REPLAY, "同一确认再发：回第一次结果")
	t.eq(int((again["res"] as Dictionary).get("open", -1)), 9, "回的是第一次的开场 9 盾")
	t.eq(again["trial"], done, "再发不改动这一份")
	var more: Dictionary = T.pick(T.pick(done, T.uid_of(done, PUMPKIN))["trial"], T.uid_of(done, GIFT))["trial"]
	t.eq(String(T.confirm(more)["why"]), T.W_FOUGHT, "开过战：新的确认被挡")
	t.eq(String(T.resend(T.retry(done)["trial"], cid)["why"]), T.W_OLD, "重开后旧确认：不认")
	t.eq(String(T.resend(T.switch_sample(done, T.SM_N2)["trial"], cid)["why"]), T.W_OLD, "换样本后旧确认：不认")
	t.eq(String(T.resend(T.switch_plan(done, T.PL_ONE)["trial"], cid)["why"]), T.W_OLD, "换方案后旧确认：不认")
	t.eq(String(T.resend(T.undo(done)["trial"], cid)["why"]), T.W_OLD, "退一步后旧确认：不认")
	var r := T.result(done)
	var where := {}
	for pc in r["pieces"]:
		var d: Dictionary = pc
		where[String(d["id"]) + "@" + String(d["src"])] = String(d["gone"])
	t.eq(where, {"black_bean@own": "", "honey_pomelo@own": "", "mountain_pear@gift": "", "big_pumpkin@natural": "",
		"red_berry_cluster@natural": "soup", "mountain_pear@natural": "soup"}, "读回每件去向：只有那两件进汤")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T36 A1 · 提示两级：一级区分材料与盾差，二级讲扣料与计种先后；不点名该带的牌")
	var one: Dictionary = T.route(T.SM_N4, T.PL_ONE, [PEAR, BERRY])["trial"]
	one = T.show_goal(one)["trial"]
	var h1: Dictionary = T.hint(one)["trial"]
	t.eq(T.hints(h1), [["h_shield", [6, 1]]], "一级：汤熬成了，差 6 盾，只计入 1 种")
	var h2: Dictionary = T.hint(h1)["trial"]
	t.eq((T.hints(h2)[1] as Array)[0], "h_order", "二级：先扣料再计种")
	t.eq(String(T.hint(h2)["why"]), T.W_HINTS, "只有两级")
	var none: Dictionary = T.show_goal(T.route(T.SM_N4, T.PL_ONE, [])["trial"])["trial"]
	t.eq(T.hints(T.hint(none)["trial"])[0], ["h_soup", []], "没熬汤：一级说材料")
	var blank: Dictionary = T.hint(T.show_goal(T.fresh())["trial"])["trial"]
	t.eq(T.hints(blank)[0], ["h_first", []], "还没开战：先开一战")


static func run_drink(t: TestCase) -> void:
	t.begin("P07-T36 A2 · 喝汤时机：正好半血不喝；低于半血且存活回 24 一次；连续两次只一次；满血不触发；致死不救；06P1 按种类取档")
	var rows := {}
	for r in D.table():
		rows["%s_%s" % [String(r["case"]), "p1" if bool(r["p1"]) else "no"]] = r
	var top := _fx(220.0)
	var half: Dictionary = rows["half_no"]
	t.eq([int(half["after"]), int(half["soup"]), int(half["lows"])], [top >> 1, -1, 0], "正好半血：伤后 110，汤未触发")
	t.eq(int(half["took"]), _fx(9.0), "盾实吸收 9")
	var below: Dictionary = rows["below_no"]
	t.eq([int(below["soup"]), int(below["mix"]), int(below["lows"])], [_fx(24.0), -1, 1], "低于半血且存活：汤实回 24，无 06P1 不混种")
	var below1: Dictionary = rows["below_p1"]
	t.eq([int(below1["soup"]), int(below1["mix"])], [_fx(24.0), _fx(float(R.mix_extra(int(below1["kinds"]))))], "有 06P1：汤是本战首次有效回复，混种按 %d 种取档" % int(below1["kinds"]))
	t.eq(int(below1["end"]) - int(below["end"]), int(below1["mix"]), "混种只多回这一次（不递归）")
	var twice: Dictionary = rows["twice_no"]
	t.eq([int(twice["lows"]), int(twice["soup"])], [2, _fx(24.0)], "连续两次低于半血：只回一次 24")
	var full: Dictionary = rows["full_p1"]
	t.eq([int(full["hits"]), int(full["soup"]), int(full["mix"]), int(full["end"])], [0, -1, -1, top], "满血结束：汤和混种都未触发")
	var lethal: Dictionary = rows["lethal_p1"]
	t.check(bool(lethal["dead"]) and bool(lethal["soup_dead"]) and int(lethal["soup"]) == -1 and int(lethal["mix"]) == -1, "致死：倒下用掉，不救、不混种")
	var q := D.quota()
	var a: Dictionary = q["eat_first"]
	var b: Dictionary = q["soup_first"]
	t.check((q["eats"] as Array).size() == 2 and (q["soup"] as Array).size() == 2, "先吃两种、再熬两种")
	t.check(int(a["open"]) < int(b["open"]) and (a["kept"] as Array).size() == 2, "先吃两种用尽留籽：汤的种类不再计入，开场 %d < 先熬汤 %d" % [int(a["open"]), int(b["open"])])


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T36 · 隔离：物品编号计数、全局随机流不变")
	var uid0 := ItemInstance._next_uid
	seed(424242)
	var r0 := randi()
	seed(424242)
	T.route(T.SM_N4, T.PL_KEEP, [PEAR, BERRY])
	D.table()
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数没动")
	t.eq(randi(), r0, "全局随机流没动")
