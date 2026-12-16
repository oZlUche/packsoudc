## P07-L2-03 the same trip ([P07AndreusOpenerTrip]) on the 1V sample (Andreus's real new run, the kit, the real map):
## the five qual slots taken once each (a generic card on one is not given back, no card twice, nothing after 30); the
## marks walked on the copy's own map (two sides on the pit viper, an arrival again adds nothing); the ambush there
## (40 %) with the head start, 01P3 stopping the first fang and the second fang at the same moment still ending the
## head start, 1V's ledger over the same fight agreeing with the stand-in; a filled bag (1V's own fill) taking the hide
## away: the feint +12 and the head start ended by that blow; Peek first (map time, no ambush use) then the feint with
## the gap kept: +20 and +3, the first Health lost at Peek's estimate (QA-Faithless-Scout: 2.0 s with Hiding Place; the
## old candidate's 1.0 s without it kept as a negative); a gap filled after paying: Peek keeps its paid 2.0 s while the
## head start ends at the real first loss (1.0 s); the rush (20 %) moving the first fire to the start; the eight ids
## measured / referenced / gap; the sample, uid counter, random stream and user:// untouched.
extends RefCounted

const TR := preload("res://core/run/faith/p07_andreus_opener_trip.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const TOOL := preload("res://tools/p07/p07_faithless_scout.gd")
const J := preload("res://tools/p07/earth_convert.gd")
const QA := preload("res://tests/run/test_qa_faithless_scout.gd")

## The 1V sample's map: spawn 3; battles 2 (marksman) and 14 (pit viper) next to it; event 15 and rest 24 next to 14
const MARKSMAN := 2
const VIPER := 14
const EVENT := 15
const REST := 24
const PATH_A := ["01P4", "01P1", "g", "01P3", "01S4"]
const PATH_B := ["01S3", "01S1", "01S4", "01P1", "01P3"]


static func _fx(sec: float) -> int:
	return StatMath.from_float(sec)


static func _trip(src: RunState, path: Array) -> P07AndreusOpenerTrip:
	var s := TR.new(src)
	s.start()
	s.take_path(path)
	return s


static func _acts(f: Dictionary, act: String) -> Array:
	return (f["lines"] as Array).filter(func(l: Dictionary) -> bool: return String(l["act"]) == act)


static func run_slots(t: TestCase) -> void:
	t.begin("P07-L2-03 · 同趟选牌：6、12、18、24、30 五个位置各用一次；中间拿通用牌不补位；同一张不能再拿；30 级后没有位置；四张新牌和 1T、1V 的四张一起列出，按选择进行")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := TR.new(src)
	s.start()
	var rows := s.take_path(PATH_A)
	t.eq(rows.map(func(r: Dictionary) -> Array: return [int(r["level"]), String(r["reason"])]), [[6, ""], [12, ""], [18, ""], [24, ""], [30, ""]], "五个位置依次拿下")
	t.check(String(rows[2]["took"]) != "g" and not O.IDS.has(String(rows[2]["took"])) and not TR.COVER.has(String(rows[2]["took"])), "18 级拿的是通用牌（%s）" % rows[2]["took"])
	t.eq(s.record.chosen, ["01P4", "01P1", "01P3", "01S4"] as Array[String], "专属牌四张，按拿的顺序")
	t.eq(s.record.slots.map(func(x: Dictionary) -> int: return int(x["level"])), [6, 12, 18, 24, 30], "每个位置记一次")
	t.eq(String(s.advance()["reason"]), P07FaithlessChoice.X_LAST, "30 级之后没有位置：拿通用牌那次不补")
	t.eq(String(s.take_card("01S1")["reason"]), P07FaithlessChoice.X_NOT_SLOT, "不再给专属牌")
	t.eq(s.held_cards(), ["01P1", "01P3", "01P4", "01S4"] as Array[String], "在手：先手、藏身、暗记、假退")
	s.close()
	s = TR.new(src)
	s.start()
	rows = s.take_path(["01P1", "01P1"])
	t.eq([String(rows[0]["reason"]), String(rows[1]["reason"])], ["", P07FaithlessChoice.X_CARD], "同一张不能拿两次")
	s.close()
	s = _trip(src, PATH_B)
	t.eq(s.record.chosen, ["01S3", "01S1", "01S4", "01P1", "01P3"] as Array[String], "五张全拿专属牌也行")
	var states := {}
	for r in s.card_rows():
		states[String(r["id"])] = String(r["state"])
	t.eq([states["01P2"], states["01P4"], states["01S2"]], [P07FaithlessChoice.C_CLOSED, P07FaithlessChoice.C_CLOSED, P07FaithlessChoice.C_CLOSED], "没拿的三张：位置用完，关闭")
	var both_rush := s.plan_at(MARKSMAN, O.C_RUSH)
	var both_feint := s.plan_at(MARKSMAN, O.C_FEINT)
	t.check(String(both_rush["why"]) == "" and String(both_feint["why"]) == "", "抢先一步与假退都在手：这一战两种都能选，开战才锁")
	s.close()
	src.dispose()


static func run_trip_a(t: TestCase) -> void:
	t.begin("P07-L2-03 · 同趟 A（暗记、先手、通用、藏身、假退）：事件点与休息点给毒蛇战点记两向，重到事件点不加；偷袭削 40%；藏身挡下第一只獠牙，同刻第二只照扣并中断先手；1V 的账与替身一致；用 1V 的构造填包后藏身失效：假退 +12、先手被那一下中断")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _trip(src, PATH_A)
	var a := s.arrive(EVENT)
	t.eq([String(a["why"]), a["added"]], ["", [[VIPER, EVENT], [16, EVENT]]], "到事件点：毒蛇（14）和 16 号战点各记一向")
	var b := s.arrive(REST)
	t.check(String(b["why"]) == "" and (b["added"] as Array).has([VIPER, REST]), "到休息点：毒蛇再记一向")
	t.eq(String(s.arrive(EVENT)["why"]), String(O.M_SEEN), "再到事件点：不加")
	t.eq([O.count_on(s.marks, VIPER), O.count_on(s.marks, MARKSMAN)], [2, 0], "毒蛇两向，神射手没有")
	var f := s.fight_at(VIPER, O.C_AMBUSH)
	t.eq(String(f.get("reason", "?")), "", "毒蛇：偷袭")
	if String(f.get("reason", "?")) != "":
		s.close()
		src.dispose()
		return
	var p: Dictionary = f["plan"]
	t.eq([p["pct"], p["marks"], f["uses_before"], f["uses_after"], f["enter"]], [40, 2, 3, 2, {"used": 2, "cleared": 2}], "削 40%（两个暗记），用一次偷袭，记号用掉清除")
	var fight: Dictionary = f["fight"]
	t.eq(int(fight["foe_max"]), O.cut(int(fight["foe_full"]), 40), "对手生命按真实偷袭取整一次")
	t.eq(String(f["hide"]), "", "1V：包里有 2×2 空位，藏身生效")
	var hu: Dictionary = fight["hide_used"]
	var led: Dictionary = f["ledger"]
	t.eq([hu.get("at", -1), hu.get("cut", -1), hu.get("left", -1)], [led["at"], led["cut"], led["left"]], "替身与 1V 的账一致：%s 秒挡 %s，剩 %s" % [StatMath.to_float(int(led["at"])), StatMath.to_float(int(led["cut"])), StatMath.to_float(int(led["left"]))])
	var ends := _acts(fight, E.A_PREP_END)
	t.check(not ends.is_empty() and int(ends[0]["t"]) == int(led["at"]) and String(ends[0]["why"]) == E.E_HIT, "同一刻第二只獠牙照扣：先手在 %s 秒中断，不把首段全挡当成整刻免伤" % StatMath.to_float(int(led["at"])))
	t.eq(TR.first_loss(fight), int(led["first_loss"]), "实际首次掉血与 1V 的账同一刻")
	var preps := _acts(fight, E.A_PREP)
	t.check(preps.size() == 1 and int(preps[0]["bonus"]) == 3, "掉血前只有第一下 +3")
	t.eq(String(s.toggle_fill(TOOL.kit_uid(s.run, &"bandage"))), "", "1V 的构造填包：绷带放进空位")
	t.check(s.hide_why() != "", "填满后藏身不生效（%s）" % s.hide_why())
	f = s.fight_at(MARKSMAN, O.C_FEINT)
	t.eq(String(f.get("reason", "?")), "", "神射手：假退")
	if String(f.get("reason", "?")) == "":
		fight = f["fight"]
		var hits := _acts(fight, E.A_HIT)
		var gone := _acts(fight, E.A_GO)
		t.check(not gone.is_empty() and not bool(gone[0]["safe"]) and not hits.is_empty() and int(hits[0]["bonus"]) == O.FEINT_HIT, "第一箭掉血：假退 +12")
		ends = _acts(fight, E.A_PREP_END)
		t.check(not ends.is_empty() and int(ends[0]["t"]) == int(gone[0]["t"]) and int(ends[0]["left"]) == 3 and _acts(fight, E.A_PREP).is_empty(), "先手被那一箭中断，一次没用上")
		t.eq([f["uses_before"], f["uses_after"]], [2, 2], "假退不用偷袭次数")
	var cov := {}
	for row in s.coverage():
		cov[String(row["id"])] = row
	t.eq([cov["01P1"]["measured"], cov["01P3"]["measured"], cov["01P4"]["measured"], cov["01S4"]["measured"]], ["fights:2", "fights:1", "marks:4", "fights:1"],
		"这一趟实测：先手两战、藏身一战、暗记四向、假退一战")
	t.eq([cov["01S1"]["measured"], cov["01S3"]["measured"]], ["", ""], "没拿的牌不算实测")
	s.close()
	src.dispose()


static func run_trip_b(t: TestCase) -> void:
	t.begin("P07-L2-03 · 同趟 B（探头、抢先、假退、先手、藏身）：先探头（花地图时间、不用偷袭）再决定假退；留空时假退 +20、先手 +3，实际首次掉血与探头估计同为 2.0 秒（不算藏身的 1.0 秒是原候选的负例）；付费后填掉空位：探头仍是付费时的 2.0 秒，先手在实际首扣 1.0 秒中断；毒蛇抢先一步削 20%、首动提前到开战；八个 ID 实测、引用与缺口")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _trip(src, PATH_B)
	var clock := s.run.travel.clock.total
	var look := s.scout(MARKSMAN)
	t.eq(String(look.get("reason", "?")), "", "探头神射手")
	t.eq([s.run.travel.clock.total - clock, s.ambush_left()], [P07FaithlessScout.SCOUT_COST, 3], "花 1 点地图时间，不用偷袭")
	var est := int(((look.get("try", {}) as Dictionary).get("loss", {}) as Dictionary).get("t", -1))
	var base := int(((look.get("try", {}) as Dictionary).get("loss_base", {}) as Dictionary).get("t", -1))
	t.eq([est, base], [_fx(QA.MARK_LOSS_HIDDEN), _fx(QA.MARK_FIRST_HIT)], "探头（QA-Faithless-Scout 修正版）：留空藏身，预计首次掉血 2.0 秒；不算藏身的对照 1.0 秒")
	var f := s.fight_at(MARKSMAN, O.C_FEINT)
	t.eq(String(f.get("reason", "?")), "", "探头后再选假退")
	if String(f.get("reason", "?")) == "":
		var fight: Dictionary = f["fight"]
		var hits := _acts(fight, E.A_HIT)
		var preps := _acts(fight, E.A_PREP)
		t.eq(String(f["hide"]), "", "留空：藏身生效")
		t.check(not hits.is_empty() and int(hits[0]["bonus"]) == O.FEINT_SAFE and not preps.is_empty() and int(preps[0]["bonus"]) == 3, "第一箭被藏身挡完：假退 +20，先手 +3")
		var led: Dictionary = f["ledger"]
		var hu: Dictionary = fight["hide_used"]
		t.eq([hu.get("at", -1), hu.get("cut", -1), hu.get("left", -1)], [led["at"], led["cut"], led["left"]], "替身与 1V 的账一致")
		t.eq([TR.first_loss(fight), int(led["first_loss"])], [est, est], "实际首次掉血、1V 的账与探头估计同为 %s 秒" % StatMath.to_float(est))
		t.check(base != TR.first_loss(fight), "负例：原候选的估计（不算藏身，%s 秒）与实战不符" % StatMath.to_float(base))
		t.eq([f["uses_before"], f["uses_after"]], [3, 3], "假退不用偷袭")
	_paid_then_filled(t, src)
	f = s.fight_at(VIPER, O.C_RUSH)
	t.eq(String(f.get("reason", "?")), "", "毒蛇：抢先一步")
	if String(f.get("reason", "?")) == "":
		var fight: Dictionary = f["fight"]
		var p: Dictionary = f["plan"]
		var rush := _acts(fight, E.A_RUSH)
		t.eq([p["pct"], f["uses_before"], f["uses_after"]], [O.RUSH_PCT, 3, 2], "削 20%，用一次偷袭")
		t.check(not rush.is_empty() and int(rush[0]["to"]) == maxi(0, int(rush[0]["from"]) - _fx(O.RUSH_SEC)) and int((fight["first"] as Dictionary).get("hand_axe", -1)) == int(rush[0]["to"]),
			"手斧首动从 %s 秒提前到 %s 秒（最早开战）" % [StatMath.to_float(int(rush[0]["from"])) if not rush.is_empty() else -1.0, StatMath.to_float(int(rush[0]["to"])) if not rush.is_empty() else -1.0])
	var cov := {}
	for row in s.coverage():
		cov[String(row["id"])] = row
	t.eq([cov["01P1"]["measured"], cov["01P3"]["measured"], cov["01S1"]["measured"], cov["01S3"]["measured"], cov["01S4"]["measured"]],
		["fights:2", "fights:2", "fights:1", "looks:1", "fights:1"], "这一趟实测：先手、藏身两战，抢先、假退各一战，探头一次")
	t.eq([cov["01P2"]["by"], cov["01P2"]["gap"], cov["01S2"]["gap"], cov["01P2"]["measured"]], ["1T", "ransom", "ransom", ""], "谈判、讨个价：只引用复测版本，旧报价不计入")
	s.close()
	src.dispose()


## QA-Faithless-Scout (acceptance, L2-03 trip): a lawful difference instead of the old error. A new trip B peeks with
## the gap kept (2.0 s paid), then fills the gap before the fight: Peek still shows its paid 2.0 s (the bag changed),
## while the fight has no hide, the first arrow costs Health at 1.0 s and the head start ends there, by that blow
static func _paid_then_filled(t: TestCase, src: RunState) -> void:
	var s := _trip(src, PATH_B)
	var paid := int(((s.scout(MARKSMAN).get("try", {}) as Dictionary).get("loss", {}) as Dictionary).get("t", -1))
	t.eq(String(s.toggle_fill(TOOL.kit_uid(s.run, &"bandage"))), "", "另一趟 B：探头付费后，用 1V 的构造把绷带放进空位")
	var again := s.scout(MARKSMAN)
	t.eq([paid, int(((again.get("try", {}) as Dictionary).get("loss", {}) as Dictionary).get("t", -1)), again.get("changed", false), s.hide_why() != ""],
		[_fx(QA.MARK_LOSS_HIDDEN), _fx(QA.MARK_LOSS_HIDDEN), true, true], "再看：仍是付费时的 2.0 秒，说背包变了；填满后藏身不生效")
	var f := s.fight_at(MARKSMAN, O.C_FEINT)
	t.eq(String(f.get("reason", "?")), "", "填包后假退")
	if String(f.get("reason", "?")) == "":
		var fight: Dictionary = f["fight"]
		var gone := _acts(fight, E.A_GO)
		var ends := _acts(fight, E.A_PREP_END)
		t.eq(TR.first_loss(fight), _fx(QA.MARK_FIRST_HIT), "实际首次掉血 1.0 秒，早于探头付费时的 2.0 秒")
		t.check(not gone.is_empty() and not bool(gone[0]["safe"]) and not ends.is_empty() and int(ends[0]["t"]) == TR.first_loss(fight)
			and String(ends[0]["why"]) == E.E_HIT and _acts(fight, E.A_PREP).is_empty(), "先手在实际首扣 1.0 秒被那一箭中断，不等探头说的 2.0 秒")
	s.close()


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-03 · 同趟演练只动演练副本：样例局、物品编号计数器、全局随机流、user:// 都不动")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var sig := TOOL.sample_sig(src)
	var uid0 := ItemInstance._next_uid
	var files := J.user_files()
	seed(4242)
	var r0 := randi()
	seed(4242)
	for path in [PATH_A, PATH_B]:
		var s := _trip(src, path)
		if s.held_cards().has("01P4"):
			s.arrive(EVENT)
			s.arrive(REST)
		if s.held_cards().has("01S3"):
			s.scout(MARKSMAN)
		s.fight_at(VIPER, O.C_RUSH if s.held_cards().has("01S1") else O.C_AMBUSH)
		s.fight_at(MARKSMAN, O.C_FEINT)
		s.close()
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(TOOL.sample_sig(src), sig, "样例局不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(J.user_files(), files, "user:// 下的文件不动")
	src.dispose()
