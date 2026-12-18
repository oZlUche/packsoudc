## MOD-83 07P2 返程失手存份和命中兑现（[Mod83Config] [Mod83Reserve] [Mod83Run]），全部在 L2-08 原演练 + MOD-69 上跑：
## 开 = 原样（同种子一字不差）；关 = 冻结既存存份，落空不累计、命中不兑现、重开不追补；基础命中与原抽取不变；
## 07S2 同点再试只记最终一次；两点落空存一份、存满再失手记满；无白材料不扣份额；跨章存份留着、每章兑两次；
## 请求号重发回原回执、旧戳拒；两轮存读一致；07P1 偏好、07S4 翻口袋、07P3 减重照旧。
extends RefCounted

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const OFF := {"return.reserve": false}


static func _cfg(raw := {}) -> Mod83Config:
	return Mod83Config.from(raw)


static func _walk(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(Mod83Reserve.step(p, cfg, book, int(id)))
	return out


static func _p2(p: P07ScavengerReturnPractice) -> Array:
	var d: Dictionary = p.record["p2"]
	return [int(d["stored"]), int(d["got"]), int(d["used"]), int(d["full"])]


## 每批「发现」件（不含记路多给的那件）
static func _found(p: P07ScavengerReturnPractice) -> Array:
	var out: Array = []
	for b in p.record["batches"]:
		var ids: Array = []
		for u in (b as Dictionary)["uids"]:
			var tw: Dictionary = p.record["trace"][str(int(u))]
			if String(tw["how"]) == "found":
				ids.append(String(tw["id"]))
		out.append(ids)
	return out


static func _hows(p: P07ScavengerReturnPractice) -> Array:
	var out: Array = []
	for b in p.record["batches"]:
		for u in (b as Dictionary)["uids"]:
			out.append(String(p.record["trace"][str(int(u))]["how"]))
	return out


static func _acts(book: Dictionary) -> Array:
	var out: Array = []
	for r in book["rows"]:
		out.append(("~" if bool(r["frozen"]) else "") + "%s@%d" % [String(r["act"]), int(r["node"])])
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-83 · 配置：没写开；false 关；坏值只停本项；未知键留；返程五键交 MOD-19")
	t.check(Mod83Keys.present(), "L2-08 原演练与 MOD-69 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"return.reserve": "no", "return.pocket": false, "zz": 1})
	t.eq([bad.why_off(Mod83Keys.RESERVE), bad.c19.on(Mod19Keys.JUDGE), bad.c19.on(Mod19Keys.POCKET), bad.unknown], ["invalid", true, false, {"zz": 1}],
		"坏值只停本项（发现照开）；return.pocket 交 MOD-19；未知键原样")
	t.eq(Mod83Config.from({}, false).why_off(Mod83Keys.RESERVE), "absent", "原演练不在")
	t.eq(Mod83Config.from_dict(JSON.parse_string(JSON.stringify(_cfg(OFF).to_dict()))).off_keys(), ["return.reserve"] as Array[String], "读回一致")
	t.eq(Mod83Keys.inventory()[0]["card"], "07P2", "清单")


static func run_on_same(t: TestCase) -> void:
	t.begin("MOD-83 · 开：两个不同点最终落空存一份、下次成功兑一件白色工料；与原演练同种子一字不差；账对得上")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	var cfg := _cfg()
	_walk(p, cfg, book, [1, 4, 5, 4])
	t.eq([_p2(p), Mod83Reserve.look(p, cfg, book)["to_next"]], [[0, 0, 0, 0], 1], "一处落空：没存，还差一处")
	_walk(p, cfg, book, [1])
	t.eq(_p2(p), [1, 1, 0, 0], "两处：存一份")
	_walk(p, cfg, book, [0, 4, 5])
	t.eq([_p2(p), _hows(p).back()], [[0, 1, 1, 0], "reserve"], "5 号成功：兑一件（reserve）")
	t.eq(_acts(book), ["miss@4", "miss@1", "store@1", "redeem@5", "hit@5"], "账：两次最终落空、一次存、一次兑、一次命中（原日志顺序）")
	var ck := Mod83Reserve.check(p, book)
	t.eq([ck["ok"], ck["once"], ck["origin"]], [true, true, true], "账 = 原演练；兑现的 UID 只入一批一次、来路 reserve")
	var q := P.open(M.LOOP, [K.P2], {"seed": s})
	T.walk(q, [1, 4, 5, 4, 1, 0, 4, 5])
	t.eq(JSON.stringify(p.to_dict()), JSON.stringify(q.to_dict()), "开 = 原演练直走，一字不差")


static func run_off_freeze(t: TestCase) -> void:
	t.begin("MOD-83 · 关：落空不累计、命中不兑现；基础命中与原抽取不变；持牌原位不动；重开不追补")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var on := P.open(M.LOOP, [K.P2], {"seed": s})
	_walk(on, _cfg(), Mod83Reserve.new_book(), [1, 4, 5, 4, 1, 0, 4, 5])
	var p := P.open(M.LOOP, [K.S4, K.P2, K.P3], {"seed": s})
	var picks0 := JSON.stringify(p.picks)
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(OFF), book, [1, 4, 5, 4, 1, 0, 4, 5])
	var none := P.open(M.LOOP, [], {"seed": s})
	T.walk(none, [1, 4, 5, 4, 1, 0, 4, 5])
	t.eq([_p2(p), int((p.record["p2"]["count"] as Dictionary).get("1", 0))], [[0, 0, 0, 0], 0], "关：不存、不数")
	t.eq([_found(p), p.hits(), _hows(p)], [_found(on), on.hits(), _hows(none)], "命中次数、发现件与开着一样；批里没有 reserve（= 未持）")
	t.eq([JSON.stringify(p.picks) == picks0, p.holds(K.P2)], [true, true], "持牌原样、原位")
	t.eq([_acts(book), Mod83Reserve.check(p, book)["ok"]], [["~miss@4", "~miss@1", "~hit@5"], true], "账只记冻结的落空与命中，不计")
	var look := Mod83Reserve.look(p, _cfg(OFF), book)
	t.eq([look["eff"]["frozen"], look["eff"]["why"]], [true, "disabled"], "页面：冻结")
	var bk2 := Mod83Reserve.new_book()
	var r := P.open(M.LOOP, [K.P2], {"seed": s})
	_walk(r, _cfg(OFF), bk2, [1, 4, 5, 4, 1])
	_walk(r, _cfg(), bk2, [0, 4, 5])
	t.eq([_p2(r), _hows(r).has("reserve")], [[0, 0, 0, 0], false], "关着的两处落空，重开后不追补：成功也没得兑")


static func run_frozen_stock(t: TestCase) -> void:
	t.begin("MOD-83 · 既存存份：关着命中不动它；重开后下次成功照兑")
	var s := T.seed_where({4: false, 1: false, 5: true, 9: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5, 4, 1])
	_walk(p, _cfg(OFF), book, [0, 4, 5])
	t.eq([_p2(p), p.hits()], [[1, 1, 0, 0], 1], "关着 5 号命中：存份 1 份留着，基础命中照算")
	_walk(p, _cfg(), book, [9, 8, 9])
	t.eq([_p2(p), _hows(p).back(), p.hits()], [[0, 1, 1, 0], "reserve", 2], "重开后 9 号命中：兑掉")
	t.eq(Mod83Reserve.check(p, book)["ok"], true, "账对得上")


static func run_full(t: TestCase) -> void:
	t.begin("MOD-83 · 存满再失手：最多存一份，满了记满；后面成功兑一份")
	var s4 := T.seed_where({4: false, 1: false, 5: false, 9: false, 8: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s4})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5, 9, 8, 9, 5, 4, 1, 4, 8])
	var tt := Mod83Reserve.totals(book)
	t.eq([_p2(p), tt["miss"], tt["store"], tt["store_full"], tt["redeem"]], [[0, 1, 1, 1], 4, 1, 1, 1], "四处落空：存 1、满 1；8 号成功兑掉")
	t.eq(Mod83Reserve.check(p, book)["ok"], true, "账对得上")


static func run_again(t: TestCase) -> void:
	t.begin("MOD-83 · 同点再试（07S2）：再试之前的空不记，最终落空才算一次；不再找也算最终落空")
	var s := T.seed_where({4: false, 1: false}, func(x: int) -> bool: return T.again_roll(x, 4) >= R.AGAIN_CHANCE)
	var p := P.open(M.LOOP, [K.S2, K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5, 4])
	t.eq([_acts(book), String(p.pending().get("kind", ""))], [[], "again"], "初判落空等再试：还没记")
	Mod83Reserve.again(p, _cfg(), book)
	t.eq([_acts(book), int(p.record["p2"]["count"]["1"])], [["miss@4"], 1], "再试也空：记一次")
	_walk(p, _cfg(), book, [1])
	Mod83Reserve.pass_again(p, _cfg(), book)
	t.eq([_acts(book), _p2(p)], [["miss@4", "miss@1", "store@1"], [1, 1, 0, 0]], "1 号不再找：最终落空，两处存一份")
	t.eq(Mod83Reserve.totals(book)["dup"], 0, "同点不重复记")


static func run_no_white(t: TestCase) -> void:
	t.begin("MOD-83 · 无白材料：成功时兑不出，不扣份额，账不记兑")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5, 4, 1])
	var pl: Dictionary = p.pool.duplicate(true)
	(pl[R.C_CRAFT] as Array)[0] = []
	p.pool = pl
	t.eq(Mod83Reserve.look(p, _cfg(), book)["whites"], false, "页面：没有白色工料")
	_walk(p, _cfg(), book, [0, 4, 5])
	t.eq([_p2(p), _hows(p).has("reserve"), Mod83Reserve.totals(book)["redeem"]], [[1, 1, 0, 0], false, 0], "成功但无白材料：份额留着")


static func run_chapters(t: TestCase) -> void:
	t.begin("MOD-83 · 跨章：每章最多兑两次；存份过章留着，下一章重新可兑；本章计数换章清零")
	var s := T.seed_where({4: false, 1: false, 5: true}, func(x: int) -> bool: return T.first(x, 4, 2) < R.CHANCE)
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5, 4, 1])
	p.record["p2"]["redeemed"]["1"] = 2     # 构造：本章已兑两次
	_walk(p, _cfg(), book, [0, 4, 5])
	t.eq([_p2(p), _hows(p).has("reserve")], [[1, 1, 0, 0], false], "本章兑满：成功不兑，份额留着")
	Mod83Reserve.next_chapter(p, _cfg(), book)
	var lk := Mod83Reserve.look(p, _cfg(), book)
	t.eq([lk["stored"], lk["redeemed"], lk["count"]], [1, 0, 0], "第 2 章：存份留着，兑次与计数从零")
	_walk(p, _cfg(), book, [1, 4, 5, 4])
	t.eq([_p2(p), _hows(p).back(), int(p.record["p2"]["redeemed"]["2"])], [[0, 1, 1, 0], "reserve", 1], "第 2 章 4 号成功：兑掉")
	t.eq([book["rows"][-2]["key"], Mod83Reserve.check(p, book)["ok"]], ["t1@2@4@redeem", true], "账键带章")


static func run_requests(t: TestCase) -> void:
	t.begin("MOD-83 · 请求：同号重发回原回执、不再动；旧戳拒；看页不动演练")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, _cfg(), book, [1, 4, 5])
	var before := JSON.stringify(p.to_dict())
	var lk := Mod83Reserve.look(p, _cfg(), book)
	t.eq(JSON.stringify(p.to_dict()), before, "看页一字不变")
	var r1 := Mod83Reserve.step(p, _cfg(), book, 4, {"rid": "a", "stamp": lk["stamp"]})
	var after := JSON.stringify(p.to_dict())
	var r2 := Mod83Reserve.step(p, _cfg(), book, 4, {"rid": "a", "stamp": lk["stamp"]})
	t.eq([r2.get("replay", false), JSON.stringify(p.to_dict()) == after, r2["reserve"]["rows"].size(), Mod83Reserve.totals(book)["miss"]], [true, true, 1, 1], "重发：原回执，不再走、不重记")
	var r3 := Mod83Reserve.step(p, _cfg(), book, 1, {"rid": "b", "stamp": lk["stamp"]})
	t.eq([r3["why"], JSON.stringify(p.to_dict()) == after], [Mod83Reserve.X_STALE, true], "旧戳：拒，不动")
	t.eq(String(r1["why"]), "", "首发照走")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-83 · 两轮存读：开关、账、存份一致；读回后接着走与不存档相同；旧档无 mod83 = 开")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book("trip-7")
	var cfg := _cfg(OFF)
	_walk(p, _cfg(), book, [1, 4, 5, 4, 1])
	var a := Mod83Run.round_trip(p, cfg, book)
	var b := Mod83Run.round_trip(a[0], a[1], a[2])
	t.eq([JSON.stringify(Mod83Run.save(b[0], b[1], b[2])), (b[1] as Mod83Config).off_keys()], [JSON.stringify(Mod83Run.save(p, cfg, book)), ["return.reserve"]], "两轮读回一字不差")
	var on := _cfg()
	_walk(p, on, book, [0, 4, 5])
	_walk(b[0], on, b[2], [0, 4, 5])
	t.eq([JSON.stringify((b[0] as P07ScavengerReturnPractice).to_dict()), _acts(b[2])], [JSON.stringify(p.to_dict()), _acts(book)], "读回后接着走：一样")
	var d := Mod69Run.save(p, on.c19)
	var old := Mod83Run.restore(JSON.parse_string(JSON.stringify(d)))
	t.eq([(old[1] as Mod83Config).off_keys(), (old[2]["rows"] as Array).size()], [[] as Array[String], 0], "旧档：开、空账")


static func run_others(t: TestCase) -> void:
	t.begin("MOD-83 · 别的牌照旧：07P1 偏好的抽取、07S4 翻口袋的几率与扣时、07P3 减重，开关一样")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var res: Array = []
	for raw in [{}, OFF]:
		var p := P.open(M.LOOP, [{"card": "07P1", "prefer": "food"}, K.P2, K.S4, K.P3], {"seed": s})
		var book := Mod83Reserve.new_book()
		_walk(p, _cfg(raw), book, [1, 4, 5, 4, 1, 0, 4])
		Mod83Reserve.step(p, _cfg(raw), book, 5, {"pocket": true})
		var chances: Array = []
		for k in p.record["judged"]:
			chances.append([k, float(p.record["judged"][k]["chance"]), bool(p.record["judged"][k]["pocket"])])
		res.append([_found(p), chances, p.clock(), p.prefer(), p.cuts()])
	t.eq(res[1], res[0], "发现件、判定几率与口袋、时间、偏好、减重一样")


static func run_judge_off(t: TestCase) -> void:
	t.begin("MOD-83 · 关发现（return.judge）：不判，不记落空也不记命中；存份不动")
	var s := T.seed_where({4: false, 1: false, 5: true})
	var p := P.open(M.LOOP, [K.P2], {"seed": s})
	var book := Mod83Reserve.new_book()
	var cfg := _cfg({"return.judge": false})
	_walk(p, cfg, book, [1, 4, 5, 4, 1, 0, 4, 5])
	t.eq([_acts(book), _p2(p), p.hits(), p.here()], [[], [0, 0, 0, 0], 0, 5], "照常行走，账空")
