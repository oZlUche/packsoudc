## MOD-362：短战斗场景的筛选依据与重放（[Mod362ScenarioWalk]）。按 FeelScenarios 的候选顺序再走一遍，
## 核前序落选原因、临界值、种子、胜方、余血、关键时刻；选中那一场离线重跑两遍对上才记可复现。只用无调用关系的固定样例。
extends RefCounted

const W := preload("res://core/run/calibration/mod_362/mod362_scenario_walk.gd")

static var _ctx: Dictionary = {}
static var _walks: Dictionary = {}


static func _setup() -> Dictionary:
	if _ctx.is_empty():
		var items := ItemDatabase.new()
		items.load_dir()
		var enemies := EnemyDatabase.new()
		enemies.load_all()
		_ctx = {"items": items, "enemies": enemies}
	return _ctx


static func _walk(id: String) -> Dictionary:
	if not _walks.has(id):
		_walks[id] = W.walk(W.row_of(id), _setup())
	return _walks[id]


static func _json(v: Variant) -> String:
	return JSON.stringify(JSON.from_native(v), "", true)


## 和 FeelScenarios._search 选的是同一场：种子、敌人、档、配装、事实逐项一样
static func _same_as_search(t: TestCase, id: String, w: Dictionary) -> void:
	var theirs := FeelScenarios._search(W.row_of(id), _setup())
	t.eq(bool(theirs["found"]), bool(w["found"]), id + "：找没找到和 _search 一样")
	if bool(w["found"]):
		var h: Dictionary = w["hit"]
		t.eq([h["seed"], h["enemy"], h["tier"], h["mine"]], [theirs["seed"], theirs["enemy"], theirs["tier"], theirs["mine"]], id + "：同一场")
		t.eq(_json(h["facts_full"]), _json(theirs["facts"]), id + "：事实逐项一样")


static func run_crush_win(t: TestCase) -> void:
	t.begin("MOD-362 · 大胜：第 2 场选中；第 1 场落在「我方余血 ≥ 0.8」；选中那场时长正好卡在 6 秒线上")
	var w := _walk("crush_win")
	t.check(bool(w["found"]) and bool(w["agree"]), "找到；条件拆分与目录逐场一致")
	var tried: Array = w["tried"]
	t.eq(tried.size(), 2, "共打 2 场")
	var first: Dictionary = tried[0]
	t.eq([first["status"], first["fail"]["name"], first["fail"]["op"], first["fail"]["limit"]], [W.MISS, "我方余血", ">=", 0.8], "第 1 场落在余血")
	t.check(float(first["fail"]["value"]) < 0.8, "实测余血 %.3f 低于临界 0.8" % float(first["fail"]["value"]))
	var h: Dictionary = w["hit"]
	t.eq(int(h["seed"]), hash("crush_win:raider:1"), "种子 = hash(场景:敌人:1)")
	t.eq([h["enemy"], h["tier"], h["mine"]], ["raider", 0, ["longsword", "shortsword", "salve"]], "敌人 / 档 / 配装")
	var f: Dictionary = h["facts"]
	t.eq(f["outcome"], BattleMetrics.WIN, "赢")
	t.check(float(f["hp_end"][0]) >= 0.8, "余血 %.2f" % float(f["hp_end"][0]))
	t.eq(float(f["duration"]), 6.0, "时长正好 6.00（条件是 ≤ 6，临界值上选中）")
	t.check(not (f["decisive_window"] as Dictionary).is_empty() and f["first_interaction"] != null, "决定性窗口和第一次伤害都量到")
	_same_as_search(t, "crush_win", w)
	var rp := W.replay(h)
	t.eq([rp["reproducible"], rp["winner"], rp["plain"]], [true, 0, true], "可复现，胜方 0，无调用关系")


static func run_close_call(t: TestCase) -> void:
	t.begin("MOD-362 · 险胜：前 29 场落选（25 场输、4 场余血太多），第 30 场余血 15% 选中")
	var w := _walk("close_call")
	t.check(bool(w["found"]) and bool(w["agree"]), "找到；条件拆分一致")
	var tl := W.tally(w["tried"])
	t.eq(tl["status"], {W.HIT: 1, W.MISS: 29}, "去向")
	t.eq(tl["fail"], {"胜负 == win": 25, "我方余血 <= 0.15": 4}, "落在哪条")
	var h: Dictionary = w["hit"]
	var hp0 := float(h["facts"]["hp_end"][0])
	t.check(hp0 > 0.0 and hp0 <= 0.15, "余血 %.4f 在 (0, 0.15]" % hp0)
	t.eq([h["enemy"], h["tier"]], ["raider", 1], "raider 档 1")
	_same_as_search(t, "close_call", w)
	t.check(bool(W.replay(h)["reproducible"]), "可复现")


static func run_stamina_short(t: TestCase) -> void:
	t.begin("MOD-362 · 耐力见底：480 场全落在第一条（耐力从没打到 0），最低只到 0.4%；_search 同样没找到，不放宽")
	var w := _walk("stamina_short")
	t.eq(bool(w["found"]), false, "没找到")
	t.check(bool(w["agree"]), "条件拆分一致")
	var tried: Array = w["tried"]
	t.eq(tried.size(), 2 * 4 * FeelScenarios.SEED_TRIES, "2 份配装 × 4 个敌人 × 60 个种子全打了")
	t.eq(W.tally(tried)["fail"], {"我方耐力见底 != <null>": 480}, "全落在「耐力见底」")
	var low := 1.0
	for e in tried:
		low = minf(low, float(e["facts"]["stamina_low"]))
	t.check(low > 0.0 and low < 0.01, "最接近的一场耐力最低 %.4f：差一点但没到 0" % low)
	_same_as_search(t, "stamina_short", w)


static func run_no_hit(t: TestCase) -> void:
	t.begin("MOD-362 · 无命中（本卡固定样例）：只带药膏打 raider，第 1 场就选中，打满 30 秒无胜方")
	var w := _walk(W.NO_HIT)
	t.check(bool(w["found"]), "找到")
	var h: Dictionary = w["hit"]
	t.eq(int(h["n"]), 0, "第 1 场")
	t.eq((h["facts_full"]["top_damage"][0] as Array).size(), 0, "我方一件打出伤害的都没有")
	t.eq(h["facts"]["outcome"], BattleMetrics.TIMEOUT, "超时")
	var rp := W.replay(h)
	t.eq([rp["reproducible"], rp["winner"]], [true, -1], "可复现，无胜方")


static func run_clauses(t: TestCase) -> void:
	t.begin("MOD-362 · 条件临界值：等于临界值时过，越过一点不过")
	var m := {"outcome": BattleMetrics.WIN, "hp_end": [0.8, 0.0], "duration": 6.0, "stamina_empty_at": [null, null], "top_damage": [[], []]}
	t.eq(W.first_fail(W.clauses("crush_win", m)), {}, "余血 0.8 + 6.0 秒：过")
	m["duration"] = 6.01
	t.eq(W.first_fail(W.clauses("crush_win", m))["name"], "时长", "6.01 秒：时长不过")
	m["hp_end"] = [0.15, 0.0]
	t.eq(W.first_fail(W.clauses("close_call", m)), {}, "余血 0.15：险胜过")
	m["hp_end"] = [0.0, 0.0]
	t.eq(W.first_fail(W.clauses("close_call", m))["op"], ">", "余血 0：不算险胜")
	m["stamina_empty_at"] = [3.0, null]
	m["duration"] = 6.0
	t.eq(W.first_fail(W.clauses("stamina_short", m)), {}, "3 秒见底、6 秒结束：过（正好一半）")
	m["stamina_empty_at"] = [3.01, null]
	t.eq(W.first_fail(W.clauses("stamina_short", m))["name"], "见底时刻", "3.01 秒：过了一半")


static func run_replay_guard(t: TestCase) -> void:
	t.begin("MOD-362 · 重放核得出不一致：改了包里的随机状态就不算可复现；重走一遍逐场一样")
	var w := _walk("crush_win")
	var h: Dictionary = (w["hit"] as Dictionary).duplicate()
	var pack := (h["pack"] as BattleDiagPack).duplicate(true) as BattleDiagPack
	pack.expected = (h["pack"] as BattleDiagPack).expected.duplicate(true)
	pack.rng_state += 1
	h["pack"] = pack
	var rp := W.replay(h)
	t.check(not bool(rp["reproducible"]) and not (rp["diff"] as Dictionary).is_empty(), "随机状态变了：对不上（%s）" % str(rp["diff"].get("field", "")))
	var again := W.walk(W.row_of("crush_win"), _setup())
	var a := (w["tried"] as Array).map(func(e): return [e["seed"], e["status"], _json(e["facts"])])
	var b := (again["tried"] as Array).map(func(e): return [e["seed"], e["status"], _json(e["facts"])])
	t.eq(b, a, "重走一遍：种子、去向、事实逐场一样")


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-362 · 只收无调用关系：选中场两方都没有 calls；手设一件 calls 就不算普通")
	var h: Dictionary = _walk("close_call")["hit"]
	var specs := (h["pack"] as BattleDiagPack).specs()
	t.check(W.plain(specs[0]) and W.plain(specs[1]), "选中场无调用关系")
	(specs[0].items[0] as CompiledItem).calls = 2
	t.eq(W.plain(specs[0]), false, "有 calls 就不收")
