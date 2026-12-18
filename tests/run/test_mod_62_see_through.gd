## MOD-62 识破实持与首次受击减伤（[Mod62See] [Mod62Config] [Mod62Run]）：普通升级拿识破，开战时按账本实持份数交
## Mod54Growth.start 的 see（拒主机自报），局部键 combat.see_through 缺键原效果、关或坏值只停本项。
## 首个未闪过且有正伤的普通命中 / 不可闪攻击每份抵 4 + 2 × 洞察、不超本次伤害：两份洞察 0 抵 8、洞察 4 抵 24；
## 持续伤、零伤、必闪、概率闪过不消耗；只耗一次；全抵扣不触发实损效果（先手准备不结束）；第二击、同号重发、中途读档、
## 下场重置、独立关游走与关识破时的层数、随机流、实损。账本（MOD-31 配套）不在时只核拒。
extends RefCounted

const KEY := "combat.see_through"


static func _skip(t: TestCase) -> bool:
	if Mod62Keys.present():
		return false
	var o := Mod62See.open("slot1", "trip1", Mod62Config.from({}))
	t.eq([o["ok"], o["why"], Mod62See.start(o["state"], Mod62Config.from({}), "f1")["ok"]], [false, Mod54Keys.WHY_ABSENT, false], "账本不在：拒，不伪造份数")
	return true


## 持 [param see] 份识破、[param rat] 份游走
static func _st(see: int, rat: int = 0, raw: Dictionary = {}) -> Dictionary:
	var cfg := Mod62Config.from(raw)
	var st: Dictionary = Mod62See.open("slot1", "trip1", cfg)["state"]
	var k := 0
	for i in see:
		st = Mod62See.offer(st, Mod62Config.from({}), "u%d" % k)["state"]
		st = Mod62See.pick(st, Mod62Config.from({}), "u%d" % k, "see_through", "p%d" % k)["state"]
		k += 1
	for i in rat:
		st = Mod62See.offer(st, Mod62Config.from({}), "u%d" % k)["state"]
		st = Mod62See.pick(st, Mod62Config.from({}), "u%d" % k, "scurry", "p%d" % k)["state"]
		k += 1
	return st


static func _hit(id: String, t: int, loss: int, roll: int = 99, kind: String = "hit") -> Dictionary:
	var ev := {"side": "foe", "id": id, "t": t, "kind": kind, "loss": loss}
	if roll >= 0:
		ev["roll"] = roll
	return ev


static func _play(st: Dictionary, cfg: Mod62Config, id: String, o: Dictionary, evs: Array) -> Dictionary:
	var s: Dictionary = Mod62See.start(st, cfg, id, o)["state"]
	for ev in evs:
		s = Mod62See.send(s, id, ev)["state"]
	return s


static func run_values(t: TestCase) -> void:
	t.begin("MOD-62 · 两份识破：洞察 0 抵 8、洞察 4 抵 24，只耗一次")
	if _skip(t):
		return
	var cfg := Mod62Config.from({})
	var rows: Array = []
	for ins in [0, 4]:
		var st := _st(2)
		var lk := Mod62See.look(st, cfg, ins)
		var s := _play(st, cfg, "f1", {"insight": ins}, [_hit("h1", 10, 40), _hit("h2", 20, 40)])
		var rs: Array = s["s54"]["fights"]["f1"]["rows"]
		var f := Mod62See.fight_facts(s, "f1")
		rows.append([ins, lk["held"], lk["block"], rs[0]["absorbed"], rs[0]["loss"], rs[1]["absorbed"], rs[1]["loss"], f["lost"], f["see_used"]])
	t.eq(rows, [[0, 2, 8, 8, 32, 0, 40, 72, true], [4, 2, 24, 24, 16, 0, 40, 56, true]], "首击抵 8 / 24，第二击不抵")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-62 · 不超本次伤害；全抵扣不触发实损效果")
	if _skip(t):
		return
	var cfg := Mod62Config.from({})
	var s := _play(_st(2), cfg, "f1", {"insight": 0, "head": true}, [_hit("h1", 10, 5)])
	var f := Mod62See.fight_facts(s, "f1")
	var r0: Dictionary = s["s54"]["fights"]["f1"]["rows"][0]
	t.eq([r0["absorbed"], r0["loss"], f["lost"], f["head_over"], f["see_used"]], [5, 0, 0, false, true], "伤 5：抵 5、实损 0、先手准备不结束、识破已用")
	s = Mod62See.send(s, "f1", _hit("h2", 20, 10))["state"]
	f = Mod62See.fight_facts(s, "f1")
	t.eq([f["lost"], f["head_over"], f["absorbed"]], [10, true, 5], "第二击 10：不再抵，实损触发先手准备结束")


static func run_not_spent(t: TestCase) -> void:
	t.begin("MOD-62 · 持续伤、零伤、必闪、概率闪过不消耗；不可闪攻击会耗")
	if _skip(t):
		return
	var cfg := Mod62Config.from({})
	var evs := [_hit("d1", 1, 10, -1, "dot"), _hit("z1", 2, 0), _hit("s1", 3, 30), _hit("c1", 4, 30, 0), _hit("u1", 5, 20, -1, "undodgeable"), _hit("h9", 6, 20)]
	var s := _play(_st(2), cfg, "f1", {"insight": 0, "feint": true}, [])
	var used: Array = []
	for ev in evs:
		s = Mod62See.send(s, "f1", ev)["state"]
		var last: Dictionary = (s["s54"]["fights"]["f1"]["rows"] as Array).back()
		used.append([String(ev["id"]), last["src"], last["absorbed"], last["loss"], Mod62See.fight_facts(s, "f1")["see_used"]])
	var src_s1 := String(used[2][1])
	var src_c1 := String(used[3][1])
	t.eq(used, [["d1", used[0][1], 0, 10, false], ["z1", used[1][1], 0, 0, false], ["s1", src_s1, 0, 0, false], ["c1", src_c1, 0, 0, false],
		["u1", used[4][1], 8, 12, true], ["h9", used[5][1], 0, 20, true]], "持续伤 / 零伤 / 必闪 / 概率闪过不耗，不可闪 20 抵 8，之后不再抵")
	t.eq([src_s1 != src_c1, src_s1 != "", src_c1 != ""], [true, true, true], "必闪与概率闪过来源分开")


static func run_replay_save(t: TestCase) -> void:
	t.begin("MOD-62 · 同号重发、中途读档（两轮）与一口气打完相同")
	if _skip(t):
		return
	var cfg := Mod62Config.from({})
	var evs := [_hit("h1", 10, 40, -1), _hit("h2", 20, 40, -1), _hit("h3", 30, 40, -1)]
	var straight := Mod62See.fight_facts(_play(_st(2), cfg, "f1", {"insight": 4, "seed": 7}, evs), "f1")
	var s := _play(_st(2), cfg, "f1", {"insight": 4, "seed": 7}, [evs[0]])
	var rep := Mod62See.send(s, "f1", evs[0])
	t.eq([rep["res"].get("replay", false), Mod62See.fight_facts(rep["state"], "f1")["absorbed"]], [true, 24], "同号重发：原回执，不再抵")
	var back: Array = Mod62Run.round_trip(rep["state"], cfg)
	back = Mod62Run.round_trip(back[0], back[1])
	var again := Mod62See.start(back[0], back[1], "f1", {"insight": 4, "seed": 7})
	t.eq([again["res"]["replay"], again["res"]["see"]["eff"], again["state"] == back[0]], [true, 2, true], "读回后同号开场：原开局，不回满识破")
	var s2: Dictionary = back[0]
	for ev in evs.slice(1):
		s2 = Mod62See.send(s2, "f1", ev)["state"]
	var mid := Mod62See.fight_facts(s2, "f1")
	t.eq([mid["absorbed"], mid["lost"], mid["layers"], mid["rolls"]], [straight["absorbed"], straight["lost"], straight["layers"], straight["rolls"]], "抵扣、实损、层数、随机流一致")
	t.eq(Mod62Run.restore({})[1].off_keys(), [] as Array[String], "旧档没有 mod62：全开")


static func run_reset(t: TestCase) -> void:
	t.begin("MOD-62 · 下场重置；开战快照不随战中拿牌改变；拒自报")
	if _skip(t):
		return
	var cfg := Mod62Config.from({})
	var st := _st(2)
	var self_r := Mod62See.start(st, cfg, "f1", {"see": 5})
	t.eq([self_r["why"], self_r["state"] == st], [Mod62Keys.WHY_SELF, true], "开局选项自报 see：拒，零改动")
	var s := _play(st, cfg, "f1", {"insight": 0}, [])
	s = Mod62See.offer(s, cfg, "uX")["state"]
	s = Mod62See.pick(s, cfg, "uX", "see_through", "pX")["state"]
	s = Mod62See.send(s, "f1", _hit("h1", 10, 40))["state"]
	t.eq([Mod62See.held(s), Mod62See.fight_facts(s, "f1")["absorbed"]], [3, 8], "战中再拿一份：本场仍按开战两份抵 8")
	s = _play(s, cfg, "f2", {"insight": 0}, [_hit("h1", 10, 40)])
	var f2 := Mod62See.fight_facts(s, "f2")
	t.eq([f2["see"]["held"], f2["absorbed"], f2["see_used"]], [3, 12, true], "下一场：重读三份，识破回满，抵 12")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-62 · 关识破 / 坏值 / 关游走 / 关识破供选 各自独立")
	if _skip(t):
		return
	var evs := [{"side": "me", "id": "m1", "t": 0}, {"side": "me", "id": "m2", "t": 5}, {"side": "me", "id": "m3", "t": 10},
		{"side": "foe", "id": "h1", "t": 12, "kind": "hit", "loss": 40}, {"side": "foe", "id": "h2", "t": 14, "kind": "hit", "loss": 40}]
	var rows: Array = []
	var rolls := {}
	for raw in [{}, {KEY: false}, {KEY: 1}, {"dodge.rat": false}, {"card.see_through": false}]:
		var cfg := Mod62Config.from(raw)
		var st := _st(2, 1)
		var lk := Mod62See.look(st, cfg, 0)
		var s := _play(st, cfg, "f1", {"insight": 0, "seed": 3}, evs)
		var f := Mod62See.fight_facts(s, "f1")
		var o := Mod62See.offer(st, cfg, "uN")
		rows.append([raw.keys(), lk["held"], lk["eff"], lk["why"], f["absorbed"], f["fired"], (o["res"]["offer"] as Array).has("see_through")])
		rolls[str(raw)] = f["rolls"]
	t.eq(rows, [[[], 2, 2, "", 8, 1, true], [[KEY], 2, 0, "disabled", 0, 1, true], [[KEY], 2, 0, "invalid", 0, 1, true],
		[["dodge.rat"], 2, 2, "", 8, 0, true], [["card.see_through"], 2, 2, "", 8, 1, false]],
		"关识破 / 坏值：照持两份、生效 0、不抵、游走照补；关游走：不补层、识破照抵；关供选：新供选没有识破、已持照抵")
	t.eq(rolls[str({})], rolls[str({KEY: false})], "识破开关不改随机流（同种子同出手号取样相同）")
	var on := _play(_st(2, 1), Mod62Config.from({}), "f1", {"insight": 0, "seed": 3}, evs)
	var off := _play(_st(2, 1), Mod62Config.from({KEY: false}), "f1", {"insight": 0, "seed": 3}, evs)
	t.eq([Mod62See.fight_facts(on, "f1")["layers"], Mod62See.fight_facts(on, "f1")["lost"] + 8], [Mod62See.fight_facts(off, "f1")["layers"], Mod62See.fight_facts(off, "f1")["lost"]], "层数相同；实损差正好 8")
