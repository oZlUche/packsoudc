extends RefCounted
## MOD-285：战记筛选与回放进度同步。原 BattleNarrator.lines 的行：同刻同名不同件、双方交错、持续伤害、无 UID、上限截断、末行战报；
## 前跳再回退、改筛选、读回同场都不显示未来行；原日志与战斗结果不变；与原战记栏的已贴行数、回放簿的筛选逐行一致。

const K := preload("res://core/run/mod_285/mod285_keys.gd")
const M := preload("res://core/run/mod_285/mod285_filter.gd")
const N272 := preload("res://tests/battle/test_battle_narrator_272.gd")
const ONE := StatMath.ONE
const NAMES := ["阿明", "坑蝰"]
const ITEMS := [{3: "短剑", 5: "短剑"}, {9: "毒牙"}]


## 同刻同名不同件 + 双方交错 + 持续伤害（无 UID）+ 倒下
static func _twin() -> BattleResult:
	var r := BattleResult.new()
	r.buffs = {&"poison": N272._poison()}
	r.winner = 0
	r.duration = StatMath.from_float(3.0)
	r.log = [
		N272._ev(BattleEvent.BATTLE_START, 0.0, -1),
		N272._ev(BattleEvent.ITEM_FIRED, 1.0, 0, {"uid": 3}),
		N272._hit(1.0, 1, 0, 3, 5, 5),
		N272._ev(BattleEvent.ITEM_FIRED, 1.0, 1, {"uid": 9}),
		N272._hit(1.0, 0, 1, 9, 4, 4),
		N272._ev(BattleEvent.STATUS_STACKED, 1.0, 0, {"buff": "poison", "delta": 1, "stacks": 1}),
		N272._ev(BattleEvent.ITEM_FIRED, 1.0, 0, {"uid": 5}),
		N272._hit(1.0, 1, 0, 5, 6, 6),
		N272._hit(2.0, 0, 0, 0, 1, 1, {"type": "poison", "direct": false}),
		N272._ev(BattleEvent.DIED, 3.0, 1),
		N272._ev(BattleEvent.BATTLE_END, 3.0, -1, {"winner": 0}),
	] as Array[BattleEvent]
	return r


static func _lines(r: BattleResult) -> Array[Dictionary]:
	return BattleNarrator.lines(r, NAMES, ITEMS)


## 原回放簿的筛选（复写 ReplayBookScreen.passes 的规则，逐行对照用）
static func _book(line: Dictionary, f: Dictionary) -> bool:
	return M.passes(line, f)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-285 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "no"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")
	t.check(M.view([], 0, {}, 400, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_twin(t: TestCase) -> void:
	t.begin("MOD-285 · 同刻同名不同件、双方交错、持续伤害无 UID：按真实事件与组保留，不合并")
	UiText.lang = "zh"
	var r := _twin()
	var ls := _lines(r)
	t.eq(ls.size(), 7, "六行事件 + 末行战报")
	if ls.size() < 7:
		return
	t.eq([ls[0]["uid"], ls[3]["uid"]], [3, 5], "同一刻两件同名短剑各一行、各自 uid")
	t.check(int(ls[0]["group"]) != int(ls[3]["group"]) and int(ls[0]["time"]) == int(ls[3]["time"]), "同刻不同组")
	t.eq([ls[1]["side"], ls[2]["side"], ls[2]["group"]], [1, 1, ls[1]["group"]], "对方出手与施加同组，夹在两件短剑之间")
	t.eq([ls[4]["kind"], ls[4]["uid"]], ["dot", 0], "持续伤害：dot、无 UID")
	t.check(M.monotonic(ls), "行序 at 不倒退")
	var only5 := M.view(ls, r.log.size(), {"item": [0, 5]})
	t.eq(only5["rows"], [3, 6], "只看第二把短剑：只它那一行 + 战报（不并进第一把）")
	var only3 := M.view(ls, r.log.size(), {"item": [0, 3]})
	t.eq(only3["rows"], [0, 6], "只看第一把短剑")
	t.eq(M.view(ls, r.log.size(), {"side": 1})["rows"], [1, 2, 5, 6], "只看对方：对方出手、施加，以及对方倒下（倒下那行记在倒下的一方）")
	t.eq(M.view(ls, r.log.size(), {"hidden": [0]})["rows"], [2, 4, 5, 6], "关伤害：剩施加、跳伤、倒下、战报")
	t.eq(M.view(ls, r.log.size(), {"item": [1, 0]})["rows"], [0, 1, 2, 3, 4, 5, 6], "uid 0 = 不筛")


static func run_seek(t: TestCase) -> void:
	t.begin("MOD-285 · 播放进度：每个下标与原战记栏同数；前跳再回退、改筛选、读回同场都不显示未来行；末行战报放完才有")
	UiText.lang = "zh"
	for r: BattleResult in [N272._result(), _twin()]:
		var ls := _lines(r)
		var before := JSON.stringify(r.to_dict())
		var lines_before := JSON.stringify(ls)
		var bad := 0
		var future := 0
		for upto in range(-1, r.log.size() + 1):
			var v := M.view(ls, upto)
			if int(v["shown"]) != M.ticker_count(ls, upto) or int(v["played"]) != M.ticker_count(ls, upto):
				bad += 1
			for i in v["rows"]:
				if int(ls[i]["at"]) > upto:
					future += 1
			for f in [{"side": 0}, {"hidden": [0, 2]}, {"item": [0, 3]}]:
				for i in M.view(ls, upto, f)["rows"]:
					if int(ls[i]["at"]) > upto or not _book(ls[i], f):
						future += 1
		t.eq([bad, future], [0, 0], "每个下标：已贴行数与原栏相同；任何筛选都没有未来行（%d 个下标）" % (r.log.size() + 2))
		var last := r.log.size() - 1
		t.check(not (M.view(ls, last)["rows"] as Array).has(ls.size() - 1), "最后一条事件放过、还没放完：没有战报")
		t.check((M.view(ls, r.log.size())["rows"] as Array).has(ls.size() - 1), "放完：有战报")
		var jump := M.view(ls, last)
		var back := M.view(ls, 2)
		t.check(int(back["shown"]) < int(jump["shown"]) and (back["rows"] as Array).all(func(i: int) -> bool: return int(ls[i]["at"]) <= 2), "前跳再回退：只剩回退点之前的")
		t.check(not M.still_valid(ls, 2, {}, jump), "跳过去那份回退后判旧")
		t.check(not M.still_valid(ls, last, {"side": 0}, jump), "改筛选：判旧")
		var rr := BattleResult.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.buffs)
		var ls2 := _lines(rr)
		var a := M.view(ls, 3, {"side": 0})
		var b := M.view(ls2, 3, {"side": 0})
		t.eq([b["rows"], b["stamp"]], [a["rows"], a["stamp"]], "读回同场：同一视图、同一指纹")
		t.eq([JSON.stringify(r.to_dict()), JSON.stringify(ls)], [before, lines_before], "原日志、战斗结果与行都没变")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-285 · 上限截断：已播放的行里留最后 cap 行（与原栏同截法），再筛选；战报留着")
	UiText.lang = "zh"
	var r := BattleResult.new()
	r.winner = 0
	r.log = [N272._ev(BattleEvent.BATTLE_START, 0.0, -1)] as Array[BattleEvent]
	for i in 450:
		var side := i % 2
		var uid := 3 if side == 0 else 9
		r.log.append(N272._ev(BattleEvent.ITEM_FIRED, 0.1 * (i + 1), side, {"uid": uid}))
		r.log.append(N272._hit(0.1 * (i + 1), 1 - side, side, uid, 1, 1))
	r.log.append(N272._ev(BattleEvent.DIED, 46.0, 1))
	r.duration = StatMath.from_float(46.0)
	var ls := _lines(r)
	t.eq(ls.size(), 452, "450 次出手 + 倒下 + 战报")
	var v := M.view(ls, r.log.size())
	t.eq([v["played"], v["dropped"], v["shown"]], [452, 52, BattleNarrator.MAX_LINES], "放完：丢最早 52 行，留 %d 行" % BattleNarrator.MAX_LINES)
	t.eq([(v["rows"] as Array)[0], (v["rows"] as Array).back()], [52, 451], "留的是最后那段，含战报")
	var mine := M.view(ls, r.log.size(), {"side": 0})
	t.check((mine["rows"] as Array).all(func(i: int) -> bool: return i >= 52), "筛选在截断之后：不会把丢掉的旧行找回来")
	t.eq(M.view(ls, 400)["dropped"], 0, "播到一半没超上限：不丢")
	t.eq(M.view(ls, r.log.size(), {}, 0)["dropped"], 0, "cap 0 = 不截（回放簿整场）")
