## QA-Faithless-Scout（修复线，验收 scout-block 第 1、3 条）：探头报的「预计首次掉血」按付款那一刻的摆法与生效能力，
## 把藏身算进去。神射手样例：他 1.0 秒第一下扣 8，藏身全挡，2.0 秒才真掉血；没拿藏身、或付款前填掉空位，仍是 1.0 秒。
## 期望值都是手算写死的常数（命中序列手写），不拿探头和开战演练互相对照（两边都用藏身账本，互证不算数）。
extends RefCounted

const S := preload("res://core/run/faith/p07_faithless_scout.gd")
const T := preload("res://tests/run/test_p07_faithless_scout.gd")
const TOOL := preload("res://tools/p07/p07_faithless_scout.gd")

## 神射手样例（种子 7）手算：你 7×6 的两只包各留 2×2 空位；他第一下 1.0 秒扣 8（≤ 18，全挡），下一下 2.0 秒照扣
const MARK_FIRST_HIT := 1.0
const MARK_LOSS_HIDDEN := 2.0
## 毒蛇：1.6 秒两颗毒牙同一刻各扣 2，藏身只挡第一颗，第二颗照扣
const VIPER_LOSS := 1.6


static func _try(hits: Array, other: float = -1.0, left_out: int = 0, ended: float = -1.0) -> Dictionary:
	var base := {"uid": 0, "t": -1, "dot": false}
	for h in hits:
		if int((h as Dictionary)["hp"]) > 0:
			base = {"uid": 0, "t": int(h["t"]), "dot": bool(h["dot"])}
			break
	var o := {"uid": 0, "t": T._fx(other) if other >= 0.0 else -1}
	if int(o["t"]) >= 0 and (int(base["t"]) < 0 or int(o["t"]) < int(base["t"])):
		base = {"uid": 0, "t": int(o["t"]), "dot": false}
	return {"ok": true, "seconds": S.SCOUT_SEC, "me_first": {"uid": 0, "t": -1}, "foe_first": {"uid": 0, "t": -1}, "short": {"uid": 0, "t": -1},
		"loss": base, "other_loss": o, "hits": hits, "ended": T._fx(ended) if ended >= 0.0 else -1, "rolls": 0, "left_out": left_out, "names": {}}


static func _loss(t: Dictionary) -> Array:
	var r := S.scout_rows(t)["loss"] as Dictionary
	return [r["state"], int(r["t"]), bool(r["dot"])]


static func run_ledger_cases(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout · 探头的预计首次掉血（手写命中序列）：18 全挡看下一下、19 剩 1 当刻掉血；同一刻两段只挡第一段；持续伤害先到；全挡到窗口末；护甲先吃掉的那下不算；别的掉血更早；没拿藏身照基础")
	var x := T._fx
	var seen := S.R_SEEN
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 18), T._hit(2.0, 18)]), true)), [seen, x.call(2.0), false], "第一下 18：全挡，2.0 秒才掉血")
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 19), T._hit(2.0, 18)]), true)), [seen, x.call(1.0), false], "第一下 19：剩 1，1.0 秒就掉血")
	t.eq(_loss(S.with_hide(_try([T._hit(1.6, 2), T._hit(1.6, 2), T._hit(2.6, 1, true)]), true)), [seen, x.call(1.6), false], "毒蛇：同一刻两颗毒牙，只挡第一颗，仍是 1.6 秒")
	t.eq(_loss(S.with_hide(_try([T._hit(0.5, 1, true), T._hit(1.0, 8), T._hit(2.0, 8)]), true)), [seen, x.call(0.5), true], "持续伤害先到：0.5 秒掉血（持续伤害），藏身留给 1.0 秒那下")
	var whole := S.with_hide(_try([T._hit(1.0, 8)]), true)
	t.eq(_loss(whole), [S.R_UNSEEN, -1, false], "4 秒里只有一下 8、全挡：前 4 秒内未见")
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 8)], -1.0, 1), true)), [S.R_UNKNOWN, -1, false], "同上但对手有东西没摆上：未知")
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 0), T._hit(2.0, 12)]), true)), [S.R_UNSEEN, -1, false], "第一下护甲全吃掉（扣 0）不算；2.0 秒 12 被藏身全挡：未见")
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 8), T._hit(2.0, 8)], 0.8), true)), [seen, x.call(0.8), false], "0.8 秒别的掉血更早：照报 0.8")
	t.eq(_loss(S.with_hide(_try([T._hit(1.0, 8)], -1.0, 0, 3.0), true)), [S.R_UNSEEN, -1, false], "3.0 秒就有一方倒下（早停），之前没掉血：未见")
	var off := S.with_hide(_try([T._hit(1.0, 8), T._hit(2.0, 8)]), false)
	t.eq([_loss(off), off["loss"] == off["loss_base"], off["hide"]["used"]], [[seen, x.call(1.0), false], true, false], "没拿藏身 / 空位不算：照基础 1.0 秒，藏身没用上")
	var on := S.with_hide(_try([T._hit(1.0, 8), T._hit(2.0, 8)]), true)
	t.eq([int(on["loss_base"]["t"]), on["hide"]["used"], int(on["hide"]["at"]), int(on["hide"]["cut"]), on["hide"]["whole"]], [x.call(1.0), true, x.call(1.0), x.call(8), true],
		"基础值留作对照：不算藏身 1.0 秒；藏身在 1.0 秒挡下 8（全挡）")
	t.eq(S.with_hide({"ok": false}, true), {"ok": false}, "没试成的不动")


static func run_peek_sample(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout · 神射手样例：藏身 + 探头，探头报 2.0 秒（基础 1.0 秒）；只拿探头 1.0 秒；付款前填掉空位 1.0 秒；付款后再改摆法再看，仍是当时的 2.0 秒、说背包变了、不再花时间；毒蛇 1.6 秒")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var both := T._session(src)
	T._slot_take(both, S.HIDE)
	T._slot_take(both, S.SCOUT)
	var mark := TOOL.node_of(both.run, "marksman")
	var viper := TOOL.node_of(both.run, "pit_viper")
	t.eq(both.hide_why(), "", "藏身在手，包里留着空位")
	var c0 := both.run.travel.clock.total
	var got := both.scout(mark)
	var peek: Dictionary = got["try"]
	t.eq([_loss(peek), int(peek["loss_base"]["t"]), int(peek["hide"]["at"]), peek["hide"]["whole"]],
		[[S.R_SEEN, T._fx(MARK_LOSS_HIDDEN), false], T._fx(MARK_FIRST_HIT), T._fx(MARK_FIRST_HIT), true], "藏身 + 探头：预计首次掉血 2.0 秒（不算藏身 1.0 秒，藏身全挡 1.0 秒那下）")
	both.toggle_fill(both.filler())
	var again := both.scout(mark)
	t.eq([_loss(again["try"]), again["changed"], again["again"], both.run.travel.clock.total], [[S.R_SEEN, T._fx(MARK_LOSS_HIDDEN), false], true, true, c0 + 1],
		"付款后填掉空位再看：仍是当时的 2.0 秒，说背包变了，不再花时间")
	both.toggle_fill(both.filler())
	t.eq(_loss(both.scout(viper)["try"]), [S.R_SEEN, T._fx(VIPER_LOSS), false], "毒蛇：同一刻第二颗照扣，仍是 1.6 秒")
	both.close()
	var only := T._session(src)
	T._slot_take(only, S.SCOUT)
	t.eq(_loss(only.scout(mark)["try"]), [S.R_SEEN, T._fx(MARK_FIRST_HIT), false], "只拿探头：1.0 秒")
	only.close()
	var filled := T._session(src)
	T._slot_take(filled, S.HIDE)
	T._slot_take(filled, S.SCOUT)
	filled.toggle_fill(filled.filler())
	t.eq([filled.hide_why(), _loss(filled.scout(mark)["try"])], [S.HD_CROSS, [S.R_SEEN, T._fx(MARK_FIRST_HIT), false]], "新副本付款前填掉空位（只剩两包拼的）：1.0 秒")
	filled.close()
	src.dispose()
