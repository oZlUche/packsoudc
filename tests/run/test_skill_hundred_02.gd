## SKILL-HUNDRED-02 【百器成招】的三张专精：杂耍、重手、收势和各自的二级
extends RefCounted

const H := preload("res://tests/run/test_skill_hundred_01.gd")
const JUGGLE := "god_skill_juggle"
const HEAVY := "god_skill_heavy"
const HOLD := "god_skill_hold"


static func run_pool(t: TestCase) -> void:
	t.begin("专精 · 三张互斥、条件不够不出、没拿百器不出；二级跟着一级出，走普通选牌")
	var run := H._run()
	var lv := LevelModule.of(run)
	for raw in run.board.items().duplicate():
		run.board.remove((raw as ItemInstance).uid)
	run.board = GridInventory.new(Vector2i(10, 8), 1, false)
	TestSupport.put(run.board, run.items.get_def(&"brass_gear"))
	t.eq([JUGGLE, HEAVY, HOLD].map(func(c: String) -> bool: return lv.eligible(StringName(c))), [false, false, false], "只有一个齿轮：三张都不出")
	TestSupport.put(run.board, run.items.get_def(&"kite_shield"))
	t.eq([JUGGLE, HEAVY, HOLD].map(func(c: String) -> bool: return lv.eligible(StringName(c))), [false, true, false], "加鸢盾：重手能出")
	TestSupport.put(run.board, run.items.get_def(&"shortsword"))
	t.eq([JUGGLE, HEAVY, HOLD].map(func(c: String) -> bool: return lv.eligible(StringName(c))), [true, true, true], "再加短剑：三种、大件、付耐力的武器都有")
	lv.taken.erase(H.CARD)
	t.check(not lv.eligible(StringName(JUGGLE)), "没拿百器：不出")
	lv.taken[H.CARD] = 1
	var r := lv.rules()
	for c: String in [JUGGLE, HEAVY, HOLD]:
		t.check(not lv.eligible(StringName(c + "_up")) and not r.is_qual(StringName(c)) and not r.is_qual(StringName(c + "_up")), "%s：普通牌，二级先不出" % c)
		lv.taken[c] = 1
		t.eq([JUGGLE, HEAVY, HOLD].filter(func(o: String) -> bool: return lv.eligible(StringName(o))), [], "拿了 %s：三张都退池" % c)
		t.check(lv.eligible(StringName(c + "_up")), "二级进池")
		lv.taken[c + "_up"] = 1
		t.check(not lv.eligible(StringName(c + "_up")), "二级只拿一次")
		lv.taken.erase(c)
		lv.taken.erase(c + "_up")
	t.eq([lv._weight_now(StringName(JUGGLE)), lv._weight_now(StringName(HEAVY)), lv._weight_now(StringName(HOLD)), lv._weight_now(StringName(HEAVY + "_up"))], [1.0, 0.8, 0.8, 0.5], "权重")
	run.dispose()


static func run_effects(t: TestCase) -> void:
	t.begin("专精 · 杂耍收尾 5 / 7；重手大件 +3 / +5、多停 0.3 秒，小件不变")
	var run := H._run()
	var lv := LevelModule.of(run)
	var three: GridInventory = H._board(run, ["bandage", "steel_round_shield", "brass_gear"])[0]
	var raws := func() -> Array: return H._spec(run, three, 100.0).hundred.plan(3).map(func(p: Dictionary) -> Array: return [p["raw"], roundi(float(p["sec"]) * 10.0)])
	t.eq(raws.call(), [[3, 6], [7, 12], [7, 18]], "没有专精")
	lv.taken[JUGGLE] = 1
	t.eq(raws.call(), [[3, 6], [7, 12], [9, 18]], "杂耍")
	lv.taken[JUGGLE + "_up"] = 1
	t.eq(raws.call(), [[3, 6], [7, 12], [11, 18]], "杂耍二级")
	lv.taken.erase(JUGGLE)
	lv.taken.erase(JUGGLE + "_up")
	lv.taken[HEAVY] = 1
	t.eq(raws.call(), [[3, 6], [10, 12], [7, 21]], "重手：圆盾 +3，下一招晚 0.3 秒")
	lv.taken[HEAVY + "_up"] = 1
	t.eq(raws.call(), [[3, 6], [12, 12], [7, 21]], "重手二级 +5")
	run.board = three
	t.eq(SkillHundredPerk.tip_line(run, three.items()[1]), "百器：顶撞 12", "悬浮窗写加过的数")
	run.dispose()


static func run_hold(t: TestCase) -> void:
	t.begin("专精 · 收势：每连出 4 招空一拍，不花耐力、不断连；空过后原武器下一次出手加伤，只加一次；断了重新数")
	var run := H._run()
	var lv := LevelModule.of(run)
	var five: GridInventory = H._board(run, ["bandage", "steel_round_shield", "brass_gear", "ale", "wool_cloth"])[0]
	var got := func(b: GridInventory, stamina: float, sec: float) -> Array:
		var res := H._fight(H._spec(run, b, stamina), H._foe(0.0), sec)
		return [H._marks(res, HundredArms.HIT), H._marks(res, HundredArms.HOLD), H._marks(res, HundredArms.MISS)]
	t.eq(got.call(five, 100.0, 4.0), [[0.6, 1.2, 1.8, 2.4, 3.0], [], []], "没有收势：五件连着出")
	lv.taken[HOLD] = 1
	t.eq(got.call(five, 100.0, 4.0), [[0.6, 1.2, 1.8, 2.4, 3.6], [3.0], []], "收势：第 5 件晚一拍")
	t.eq(got.call(five, 8.0, 4.0), [[0.6, 1.2, 1.8, 2.4], [3.0], [3.6]], "耐力刚好用光：空过这一拍不要耐力，下一拍付不起才断")
	t.eq(got.call(five, 6.0, 5.0)[1], [], "第四招付不起：断了，不算连出 4 招")
	t.eq(H._spec(run, five, 100.0).hundred.plan(5).map(func(p: Dictionary) -> int: return roundi(float(p["sec"]) * 10.0)), [6, 12, 18, 24, 36], "战前预告也写空过那一拍")
	var armed: GridInventory = H._board(run, ["shortsword", "steel_round_shield", "brass_gear", "ale", "wool_cloth"])[0]
	var swings := func() -> Array:
		var res := H._fight(H._spec(run, armed, 100.0), H._foe(0.0), 12.0)
		var first_hold: float = (H._marks(res, HundredArms.HOLD) + [1e9])[0]
		var out: Array = []
		for raw in res.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == (armed.items()[0] as ItemInstance).uid:
				out.append([StatMath.to_float(e.time) > first_hold, e.get_int(&"amount")])
		return [out, H._marks(res, HundredArms.HOLD).size(), H._marks(res, HundredArms.SPEND).size()]
	for row: Array in [[HOLD, 1.8], [HOLD + "_up", 2.4]]:
		lv.taken[row[0]] = 1
		var r: Array = swings.call()
		var hits: Array = r[0]
		var plain: int = hits.filter(func(h: Array) -> bool: return not h[0])[0][1]
		var after: Array = hits.filter(func(h: Array) -> bool: return h[0]).map(func(h: Array) -> int: return h[1])
		var big := after.filter(func(n: int) -> bool: return absi(n - roundi(plain * float(row[1]))) <= 2)
		t.eq(after[0], big[0] if not big.is_empty() else -1, "%s：空过后第一剑 ×%s" % row)
		t.check(r[2] >= 1 and r[2] <= r[1] and big.size() == r[2], "加重的剑数 %d = 写进战记的 %d，不多于空过的 %d 拍" % [big.size(), r[2], r[1]])
		t.check(after.filter(func(n: int) -> bool: return n == plain).size() == after.size() - big.size(), "别的剑照旧")
	run.dispose()
