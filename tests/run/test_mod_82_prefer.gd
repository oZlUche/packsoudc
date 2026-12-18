## MOD-82 07P1 返程发现的类别偏好（[Mod82Config] [Mod82Pref] [Mod82Run]），全部在 L2-08 原演练 + MOD-69 上跑：
## 同种子核未持、持有、单关、偏好类空池、多类池；合法类权重 ×2、品质权重不变；初判、再试（07S2）、遭遇暂存、
## 存读后下一批都在真实命中路径上核抽取 = 原 draw_batch(原池, 原批次流, 有效偏好)；看偏好不动随机流；
## 关后持牌与已选值不变，命中、兑换次数不变；关发现照常行走。
extends RefCounted

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const FOOD := {"card": "07P1", "prefer": "food"}
const OFF := {"return.prefer": false}


static func _cfg(raw := {}) -> Mod82Config:
	return Mod82Config.from(raw)


static func _walk(p: P07ScavengerReturnPractice, cfg: Mod82Config, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(Mod82Pref.step(p, cfg, int(id)))
	return out


static func _all_ok(rs: Array) -> bool:
	for r in rs:
		if not bool(r["drawn_ok"]):
			return false
	return true


static func _found(p: P07ScavengerReturnPractice) -> Array:
	var out: Array = []
	for i in (p.record["batches"] as Array).size():
		out.append(Mod82Pref.found(p, i))
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-82 · 配置：没写开；false 关；坏值只停本项；未知键留；返程五键交 MOD-19")
	t.check(Mod82Keys.present(), "L2-08 原演练与 MOD-69 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"return.prefer": 3, "return.judge": false, "zz": 1})
	t.eq([bad.why_off(Mod82Keys.PREFER), bad.c19.on(Mod19Keys.JUDGE), bad.unknown], ["invalid", false, {"zz": 1}], "坏值只停本项；return.judge 交 MOD-19；未知键原样")
	t.eq(Mod82Config.from({}, false).why_off(Mod82Keys.PREFER), "absent", "原演练不在")
	t.eq(Mod82Config.from_dict(JSON.parse_string(JSON.stringify(_cfg(OFF).to_dict()))).off_keys(), ["return.prefer"] as Array[String], "读回一致")


static func run_weights(t: TestCase) -> void:
	t.begin("MOD-82 · 偏好视图：合法类 ×2、品质不变；未持 / 单关 = 原权重；偏好类空池不列；查看不动任何东西")
	var p := P.open(M.LOOP, [FOOD])
	var before := JSON.stringify(p.to_dict())
	var on := Mod82Pref.look(p, _cfg())
	var off := Mod82Pref.look(p, _cfg(OFF))
	var base: Dictionary = on["base"]
	t.eq([int(on["class_weights"]["food"]), int(base["food"]), on["eff"]["prefer"], off["eff"]["prefer"], off["eff"]["chosen"], off["eff"]["why"]],
		[int(base["food"]) * 2, 25, "food", "", "food", "disabled"], "开：食材 25 → 50；关：去掉倍率，已选值照留")
	var others_same := true
	for c in R.CLASSES:
		if c != "food":
			others_same = others_same and int(on["class_weights"].get(c, 0)) == int(base.get(c, 0))
	t.eq([others_same, off["class_weights"] == base, on["quality"] == off["quality"]], [true, true, true], "其它类、品质权重都不变")
	var none := Mod82Pref.look(P.open(M.LOOP, []), _cfg())
	t.eq([none["eff"]["why"], none["class_weights"] == base], ["not_held", true], "未持：原权重")
	var pool2: Dictionary = p.pool.duplicate(true)
	pool2["food"] = [[], []]
	var em := Mod82Pref.look(p, _cfg(), pool2)
	t.eq([em["class_weights"].has("food"), int(em["class_weights"]["craft"]), em["eff"]["prefer"]], [false, 45, "food"], "偏好类空池：不列，其余照原")
	t.eq(JSON.stringify(p.to_dict()), before, "查看前后演练一字不变")


static func run_hit(t: TestCase) -> void:
	t.begin("MOD-82 · 初判命中：同种子开 / 关 / 未持，抽取 = 原 draw_batch(有效偏好)；关后持牌不变、命中次数不变")
	var s := T.seed_where({4: true})
	var rows: Array = []
	var finds: Array = []
	for cs in ["开", "关", "未持"]:
		var p := P.open(M.LOOP, [] if cs == "未持" else [FOOD], {"seed": s})
		var picks := JSON.stringify(p.picks)
		var rs := _walk(p, _cfg(OFF if cs == "关" else {}), [4, 0, 4])
		rows.append([cs, _all_ok(rs), p.hits(), (p.record["batches"] as Array).size(), JSON.stringify(p.picks) == picks, p.prefer()])
		finds.append(_found(p))
	t.eq(rows, [["开", true, 1, 1, true, "food"], ["关", true, 1, 1, true, "food"], ["未持", true, 1, 1, true, ""]], "三种都是 1 次命中 1 批，抽取对上；关后已选值仍是食材")
	var p0 := P.open(M.LOOP, [FOOD], {"seed": s})
	t.eq([finds[1] == finds[2], Mod82Pref.expect(p0, 4, 1, "food") == finds[0][0], Mod82Pref.expect(p0, 4, 1, "") == finds[1][0]], [true, true, true], "关 = 未持；开 = 偏好食材的那一批")
	var q := P.open(M.LOOP, [FOOD], {"seed": s})
	Mod82Pref.look(q, _cfg())
	Mod82Pref.eff(q, _cfg())
	_walk(q, _cfg(), [4, 0, 4])
	t.eq(_found(q), finds[0], "先看偏好再走：抽到的同不看（不动随机流）")


static func run_empty_pool(t: TestCase) -> void:
	t.begin("MOD-82 · 偏好类空池的真实命中：不出食材，抽取对上；多类池照常")
	var s := T.seed_where({4: true})
	var p := P.open(M.LOOP, [FOOD], {"seed": s})
	var pool2: Dictionary = p.pool.duplicate(true)
	pool2["food"] = [[], []]
	p.pool = pool2
	var rs := _walk(p, _cfg(), [4, 0, 4])
	var cls: Array = []
	for u in p.batch(0)["uids"]:
		cls.append(String((p.record["trace"] as Dictionary)[str(int(u))]["cls"]))
	t.eq([_all_ok(rs), cls.has("food"), p.hits()], [true, false, 1], "空的偏好类不出，命中照算")


static func run_again(t: TestCase) -> void:
	t.begin("MOD-82 · 07S2 再找一遍命中：抽取按有效偏好；关着再试不多命中")
	var s := T.seed_where({4: false}, func(x: int) -> bool: return T.again_roll(x, 4) < R.AGAIN_CHANCE)
	var res: Array = []
	for raw in [{}, OFF]:
		var p := P.open(M.LOOP, [FOOD, K.S2], {"seed": s})
		_walk(p, _cfg(raw), [4, 0, 4])
		var a := Mod82Pref.again(p, _cfg(raw))
		res.append([a["why"], a["hit"], a["drawn_ok"], p.hits(), a["drawn"][0]["found"] == Mod82Pref.expect(p, 4, 1, "food" if raw.is_empty() else "")])
	t.eq(res, [["", true, true, 1, true], ["", true, true, 1, true]], "开 / 关都命中一次，抽取各按有效偏好")


static func run_hold(t: TestCase) -> void:
	t.begin("MOD-82 · 遭遇暂存：判定时抽好、遭遇结束才落地，抽取按当时有效偏好")
	var s := T.seed_where({4: true})
	for raw in [{}, OFF]:
		var p := P.open(M.LOOP, [FOOD], {"seed": s})
		_walk(p, _cfg(raw), [4, 0])
		p.set_encounter(4)
		var r := Mod82Pref.step(p, _cfg(raw), 4)
		var st := String(p.batch(0)["state"])
		var e := p.end_encounter()
		t.eq([r["drawn_ok"], st, e["why"], Mod82Pref.found(p, 0) == Mod82Pref.expect(p, 4, 1, "food" if raw.is_empty() else "")], [true, "held", "", true],
			"%s：暂存一批、结束后落地，件不变" % ("开" if raw.is_empty() else "关"))


static func run_save_next(t: TestCase) -> void:
	t.begin("MOD-82 · 存读两次后下一批：开关读回，下一批按读回的开关抽；命中、兑换次数开关两边相同")
	var s := T.seed_where({4: true, 1: true})
	var counts: Array = []
	for raw in [{}, OFF]:
		var p := P.open(M.LOOP, [FOOD, K.P2], {"seed": s})
		_walk(p, _cfg(raw), [1, 4, 5, 4])
		var a := Mod82Run.round_trip(p, _cfg(raw))
		var b := Mod82Run.round_trip(a[0], a[1])
		var q: P07ScavengerReturnPractice = b[0]
		var cfg: Mod82Config = b[1]
		t.eq([cfg.off_keys(), q.prefer(), JSON.stringify(q.picks) == JSON.stringify(p.picks)], [_cfg(raw).off_keys(), "food", true], "两次读回：开关、持牌、已选值")
		var r := _walk(q, cfg, [1])
		t.eq([_all_ok(r), (q.record["batches"] as Array).size()], [true, 2], "读回后回 1：第二批抽取对上")
		counts.append([q.hits(), JSON.stringify(q.record["p2"]), q.clock()])
	t.eq(counts[0], counts[1], "开 / 关：命中、07P2 兑换、时间相同")
	t.eq((Mod82Run.restore(P.open(M.LOOP, [FOOD]).to_dict())[1] as Mod82Config).off_keys(), [] as Array[String], "旧档：开")


static func run_judge_off(t: TestCase) -> void:
	t.begin("MOD-82 · 关发现（return.judge）：照常行走，不判不抽；偏好视图照常")
	var s := T.seed_where({4: true})
	var p := P.open(M.LOOP, [FOOD], {"seed": s})
	var cfg := _cfg({"return.judge": false})
	var rs := _walk(p, cfg, [4, 0, 4])
	t.eq([p.here(), p.hits(), (p.record["batches"] as Array).size(), _all_ok(rs), Mod82Pref.eff(p, cfg)["prefer"]], [4, 0, 0, true, "food"], "走到 4，不命中、无批次；偏好仍生效（只是没抽）")
