## MOD-423：概率条件短路与随机序列；原 unpaid / 原战斗照跑，只读原记录，预期在独立随机副本里算
extends RefCounted

const X := preload("res://core/run/mod_423/mod423_chance.gd")


static func _vals(p: Dictionary) -> Array:
	return (p["rolls"] as Array).map(func(r: Dictionary) -> Array: return [int(r["need"]), int(r["value"])])


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原战斗照跑；未知键留；存读回")
	var on := X.look()
	t.check(on["why"] == "" and on.has("rows"), "缺省开")
	var off := X.look([["c", 50], ["s", 3]], {"combat.chance_detail": false})
	t.check(off["why"] == "off" and not off.has("rows") and not (off["fires"] as Array).is_empty(), "关：原战斗照跑、只停明细")
	t.eq(String(X.look([["c", 50]], {"combat.chance_detail": 1})["why"]), "invalid", "非布尔")
	var c := Mod423Config.from({"combat.chance_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod423Run.restore(JSON.parse_string(JSON.stringify(Mod423Run.save(c)))).why(), "off", "存读回")


static func run_edges(t: TestCase) -> void:
	t.begin("0、100、越界钳制、恰等阈值：都照样掷一次（推进随机流），need 是钳制后的值")
	var v0 := int(X.first_rolls(7, 1)[0])
	var cases := {0: false, 100: true, -5: false, 150: true, v0: true, v0 - 1: false}
	for p: int in cases:
		var r := X.probe([["c", p]])
		t.check(bool(r["match"]), "%d%%：与独立副本一致" % p)
		t.eq(_vals(r), [[clampi(p, 0, 100), v0]], "%d%%：掷一次，need %d，值 %d" % [p, clampi(p, 0, 100), v0])
		t.eq(bool(r["fire"]), cases[p], "%d%%：%s" % [p, "放行" if cases[p] else "拦下"])
		t.eq(int(r["next"]), int(X.first_rolls(7, 2)[1]), "%d%%：之后的随机值是第二个数" % p)


static func run_two(t: TestCase) -> void:
	t.begin("两次概率条件：第一次中才掷第二次；第一次不中就短路，后续随机值跟着变")
	var v := X.first_rolls(7, 3)
	var hit := X.probe([["c", 100], ["c", 50]])
	t.eq((hit["rolls"] as Array).size(), 2, "第一次中：掷两次")
	t.eq(int(hit["next"]), int(v[2]), "之后是第三个数")
	var miss := X.probe([["c", int(v[0]) - 1], ["c", 100]])
	t.eq((miss["rolls"] as Array).size(), 1, "第一次不中：只掷一次")
	t.eq(miss["fail"], 0, "首次失败在第 0 笔")
	t.eq(int(miss["next"]), int(v[1]), "之后是第二个数")
	t.check(bool(hit["match"]) and bool(miss["match"]), "都与独立副本一致")


static func run_resources(t: TestCase) -> void:
	t.begin("资源不足前置不掷、后置已掷；分笔够但合计不足：概率照掷，交回合计")
	var pre := X.probe([["s", 30], ["c", 50]])
	t.check((pre["rolls"] as Array).is_empty() and pre["fail"] == 0 and String(pre["info"]["cost"]) == "ResourceCost", "前置：不掷，拦在耐力")
	t.eq(int(pre["next"]), int(X.first_rolls(7, 1)[0]), "随机流没动")
	var post := X.probe([["c", 100], ["s", 30]])
	t.check((post["rolls"] as Array).size() == 1 and post["fail"] == 1, "后置：掷了一次，拦在第 1 笔")
	t.eq(int(post["next"]), int(X.first_rolls(7, 2)[1]), "随机流前进一格")
	var split := X.probe([["s", 12], ["c", 100], ["s", 12]])
	t.check(split["fail"] == "total" and int(split["info"]["parts"]) == 2 and int(split["info"]["need"]) == StatMath.from_float(24.0), "合计 24 > 20：交回两笔合计")
	t.eq((split["rolls"] as Array).size(), 1, "合计拦下之前概率已掷")
	t.check(bool(pre["match"]) and bool(post["match"]) and bool(split["match"]), "都与独立副本一致")


static func run_fight(t: TestCase) -> void:
	t.begin("固定种子战斗：逐次对照原记录与独立副本；耐力用完后先掷骰再被拦")
	var f := X.fight([["c", 50], ["s", 3]])
	t.check(bool(f["all_match"]), "每次都一致（%d 次尝试）" % (f["rows"] as Array).size())
	t.eq((f["rows"] as Array).size(), 12, "12 秒 12 次尝试")
	t.eq((f["fires"] as Array).size(), 6, "出手 6 次（20 耐力 / 3）")
	var late := (f["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["cost"] == "ResourceCost")
	t.check(not late.is_empty() and late.all(func(r: Dictionary) -> bool: return (r["rolls"] as Array).size() == 1), "耐力不够的那几次也各掷了一次")
	t.eq(int(f["left"]), 0, "没有落单的骰子")


static func run_reorder(t: TestCase) -> void:
	t.begin("换序本身的差异：同样两笔，概率在前 / 耐力在前，掷骰次数与后续随机值不同")
	var r := X.reorder([["c", 100], ["s", 30]], [["s", 30], ["c", 100]])
	t.check(bool(r["rolls_diff"]) and bool(r["next_diff"]), "单次：掷骰次数与下一个值都不同")
	t.eq(r["a"]["fail"], 1, "概率在前：拦在第 1 笔")
	t.eq(r["b"]["fail"], 0, "耐力在前：拦在第 0 笔")
	var w := X.reorder([["c", 50], ["s", 3]], [["s", 3], ["c", 50]])
	t.check(bool(w["rng_diff"]), "整场：掷骰流不同")
	t.check(bool(w["fight_a"]["all_match"]) and bool(w["fight_b"]["all_match"]), "两种顺序各自与独立副本一致")
	var fb: Dictionary = w["fight_b"]
	var no_roll := (fb["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["cost"] == "ResourceCost" and (x["rolls"] as Array).is_empty())
	t.check(not no_roll.is_empty(), "耐力在前：耐力用完后不再掷")


static func run_switch(t: TestCase) -> void:
	t.begin("开关明细导致的差异：开 / 关 / 非布尔同一场，掷骰流与出手逐条一样")
	var s := X.switch_case([["c", 50], ["s", 3]])
	t.check(bool(s["same"]), "原记录一样")
	t.check(s["on"].has("rows") and not s["off"].has("rows") and not s["bad"].has("rows"), "只有开着出明细")
