## MOD-275 劣化武器的持有、摆放与胜后掉落（[Mod275Config] [Mod275Lesser] [Mod275Run]）：真实物品库（八把劣化版）、真实 free_mode / 序章一局，
## 原 RedSources.arm / roll_drop 与 DropResolver.roll；档位边界、同类缺失、替换后需重排、腾位仍失败、已掷未持有、持有未掉、实际掉落；
## 失败保留原装备，读回不重掷持有，同一胜场普通池与本路径不双投；范围照原调用条件（首领点、猎手）。
extends RefCounted

const HOLD := RedSources.HOLD_KEY


static func _run(chapter := "free_mode") -> RunState:
	var c := TestSupport.load_content(chapter, ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	run.meta = MetaState.new()
	return run


static func _content() -> Dictionary:
	return {"enemy": "brute", "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}, {"id": "longsword", "at": [1, 0], "rot": 0}]}


static func _rng(s: int = 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func run_config(t: TestCase) -> void:
	t.begin("MOD-275 · 开关：缺省开，关 / 非布尔只停核对，未知键留着，存读")
	t.eq(Mod275Config.from({}).why(), "", "缺省开")
	t.eq(Mod275Config.from({"lesser.track": false}).why(), "off", "关")
	t.eq(Mod275Config.from({"lesser.track": [1]}).why(), "invalid", "非布尔")
	t.eq(Mod275Config.from({"lesser.track": true, "q": 1}).unknown, {"q": 1}, "未知键留着")
	t.eq(Mod275Run.restore(Mod275Run.save(Mod275Lesser.new(Mod275Config.from({"lesser.track": false})))).cfg.why(), "off", "存读")
	t.eq(Mod275Run.restore({}).cfg.why(), "", "旧档：开")


static func run_scope(t: TestCase) -> void:
	t.begin("MOD-275 · 范围照原调用条件：首领点、猎手在内；普通战、精英不在（不调原入口、不写持有键）")
	var run := _run()
	var l := Mod275Lesser.new()
	for kind in [&"battle", &"elite", &"search"]:
		var c := _content()
		t.eq([String(l.arm(c, run, _rng(), kind, "f:%s" % kind, 0.0)["why"]), c.has(HOLD)], ["out_of_scope", false], "%s：不在范围" % kind)
	t.check(Mod275Lesser.in_scope(&"core") and Mod275Lesser.in_scope(&"hunter"), "首领点、猎手在内")


static func run_hold(t: TestCase) -> void:
	t.begin("MOD-275 · 持有：掷中按手里的类换（短兵 / 单手），结果与内容 = 副本算的；记了换下哪件；读回不重掷（换种子、换掷数都一样）")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := _content()
	var seen := l.look(c, run, _rng(), 0.0)
	t.eq([String(seen["why"]), seen["options"]], ["held", ["0:chana_lesser", "1:duanshui_lesser"]], "看：两个可换位")
	t.eq(c, _content(), "看不碰内容")
	var res := l.arm(c, run, _rng(), &"core", "run1@node3", 0.0)
	t.eq([bool(res["ok"]), String(res["why"]), String(res["held"])], [true, "held", String(seen["held"])], "持有 = 看到的")
	t.check(String(res["row"]["swapped"]) in ["knife", "longsword"], "记换下的件：%s" % String(res["row"]["swapped"]))
	t.check(EnemyKit.board_of(c, run.items, false).items().any(func(i: ItemInstance) -> bool: return String(i.def.id) == String(res["held"])), "真的摆在棋盘上")
	var again := l.arm(c, run, _rng(99), &"core", "run1@node3", 0.99)
	t.eq([String(again["why"]), String(again["held"]), bool(again["kept"])], ["kept", String(res["held"]), true], "读回：不重掷")
	t.eq(l.check({"run1@node3": c}), [] as Array[String], "对账无差")


static func run_rng_stream(t: TestCase) -> void:
	t.begin("MOD-275 · 用随机数掷（不给掷数）：副本算的与原入口真掷一致，原随机数照常往前走（与直接调原入口走到同一处）")
	var run := _run("free_mode")
	var hit := 0
	for s in range(0, 400):
		var c := _content()
		c["strength"] = 3
		var a := _rng(s)
		var b := _rng(s)
		var res := Mod275Lesser.new().arm(c, run, a, &"hunter", "h%d" % s)
		var ref := _content()
		ref["strength"] = 3
		var want := RedSources.arm(ref, run, b)
		if String(res["held"]) != String(want) or a.state != b.state or not bool(res["ok"]):
			t.check(false, "种子 %d 不一致" % s)
			return
		if String(want) != "":
			hit += 1
	t.check(hit > 0, "400 次里掷中 %d 次，次次一致" % hit)


static func run_bounds(t: TestCase) -> void:
	t.begin("MOD-275 · 档位边界与几率边界：档 2 不掷 / 档 3 掷；没档位看章节（序章不掷）；掷数 = 几率不中、略小于中；没敌人不掷")
	var run := _run()
	var pro := _run("prologue_2")
	var l := Mod275Lesser.new()
	var c2 := _content()
	c2["strength"] = 2
	t.eq(l.look(c2, run, _rng(), 0.0)["why"], "low_strength", "档 2")
	var c3 := _content()
	c3["strength"] = 3
	t.eq(l.look(c3, run, _rng(), 0.0)["why"], "held", "档 3")
	t.eq(l.look(_content(), pro, _rng(), 0.0)["why"], "low_strength", "序章没档位：不掷")
	var c3p := _content()
	c3p["strength"] = 3
	t.eq(l.look(c3p, pro, _rng(), 0.0)["why"], "held", "序章有档位就看档位")
	var ch := RedSources.hold_chance(RedSources.level_of(run))
	t.eq(l.look(_content(), run, _rng(), ch)["why"], "missed", "掷数 = 几率：不中")
	t.eq(l.look(_content(), run, _rng(), ch - 0.0001)["why"], "held", "略小于：中")
	t.eq(l.look({"board": [4, 3], "items": []}, run, _rng(), 0.0)["why"], "no_enemy", "没敌人")
	var a2 := _content()
	a2["strength"] = 2
	t.eq([String(l.arm(a2, run, _rng(), &"hunter", "b2", 0.0)["why"]), String(a2[HOLD])], ["low_strength", ""], "提交：档 2 记空串，核对通过")
	var ap := _content()
	t.eq([String(l.arm(ap, pro, _rng(), &"core", "bp", 0.0)["why"]), String(ap[HOLD])], ["low_strength", ""], "提交：序章记空串")
	var an := {"board": [4, 3], "items": []}
	t.eq([String(l.arm(an, run, _rng(), &"core", "bn", 0.0)["why"]), String(an[HOLD])], ["no_enemy", ""], "提交：没敌人记空串")


static func run_no_class(t: TestCase) -> void:
	t.begin("MOD-275 · 同类缺失：手里没有八类武器（只有杂件 / 盾）—— no_class，内容只多一个空持有键，装备原样")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := {"enemy": "brute", "board": [4, 3], "items": [{"id": "wolf_heart", "at": [0, 0], "rot": 0}]}
	var before: Array = (c["items"] as Array).duplicate(true)
	var res := l.arm(c, run, _rng(), &"core", "nc", 0.0)
	t.eq([String(res["why"]), String(res["held"]), String(c[HOLD]), c["items"]], ["no_class", "", "", before], "no_class，装备原样")


static func run_rearrange(t: TestCase) -> void:
	t.begin("MOD-275 · 替换后需重排 / 腾位：短剑 1×3 换断水劣化版 1×4 —— 拿掉最便宜的杂件（狼心）再摆，记 removed；必掉携带品不拿 → 腾位仍失败 no_room，原装备一件不少")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := {"enemy": "brute", "board": [1, 4], "items": [{"id": "shortsword", "at": [0, 0], "rot": 0}, {"id": "wolf_heart", "at": [0, 3], "rot": 0}]}
	var res := l.arm(c, run, _rng(), &"core", "rr", 0.0)
	t.eq([String(res["why"]), String(res["held"]), res["row"]["swapped"], res["row"]["removed"]], ["held", "duanshui_lesser", "shortsword", ["wolf_heart"]], "持有，换下短剑，拿掉狼心")
	var kept := {"enemy": "brute", "board": [1, 4], "items": [{"id": "shortsword", "at": [0, 0], "rot": 0}, {"id": "wolf_heart", "at": [0, 3], "rot": 0, "carried": true}]}
	var gear: Array = (kept["items"] as Array).duplicate(true)
	var r2 := l.arm(kept, run, _rng(), &"core", "rr2", 0.0)
	t.eq([String(r2["why"]), String(r2["held"]), kept["items"]], ["no_room", "", gear], "腾位仍失败：原装备一件不少")
	var big := {"enemy": "brute", "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}, {"id": "longsword", "at": [1, 0], "rot": 0}]}
	var r3 := l.look(big, run, _rng(), 0.0)
	t.check(r3.has("rearranged"), "记要不要重摆（%s）" % str(r3["rearranged"]))


static func run_rolled(t: TestCase) -> void:
	t.begin("MOD-275 · 已掷未持有：内容里持有键是空串 —— 读回 kept、不再掷；存读后两本账还在")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := _content()
	l.arm(c, run, _rng(), &"core", "miss", 0.5)
	t.eq(String(c[HOLD]), "", "没掷中：记空串")
	var again := l.arm(c, run, _rng(), &"core", "miss", 0.0)
	t.eq([String(again["why"]), String(again["held"])], ["kept", ""], "掷数再小也不重掷")
	var fresh := _content()
	fresh[HOLD] = ""
	var other := Mod275Lesser.new().arm(fresh, run, _rng(), &"hunter", "x", 0.0)
	t.eq([String(other["why"]), String(other["held"])], ["kept", ""], "别处读来的已掷内容：不重掷")
	var back := Mod275Run.restore(JSON.parse_string(JSON.stringify(Mod275Run.save(l))))
	t.eq(String(back.holds["miss"]["why"]), "missed", "存读后持有账还在")


static func _rolled() -> Dictionary:
	return {"dropped": [] as Array[StringName], "treasure": [] as Array[StringName]}


static func run_drop(t: TestCase) -> void:
	t.begin("MOD-275 · 掉落分开记：持有未掉 missed / 实际掉落 dropped（进尸体）/ 没持有 not_held；同一胜场再来读回、不再投（只一件）")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := _content()
	l.arm(c, run, _rng(), &"core", "w1", 0.0)
	var red := StringName(String(c[HOLD]))
	var rolled := _rolled()
	t.eq(l.drop(c, run, _rng(), rolled, "w1", 0.99)["why"], "missed", "持有未掉")
	var c2 := _content()
	l.arm(c2, run, _rng(), &"core", "w2", 0.0)
	var r2 := _rolled()
	var got := l.drop(c2, run, _rng(), r2, "w2", 0.0)
	t.eq([String(got["why"]), (r2["dropped"] as Array).count(red)], ["dropped", 1], "实际掉落：一件")
	t.check(DropResolver.corpse_of(c2, r2, run.items).items().any(func(i: ItemInstance) -> bool: return i.def.id == red), "进了尸体")
	var again := l.drop(c2, run, _rng(), r2, "w2", 0.0)
	t.eq([bool(again["kept"]), (r2["dropped"] as Array).count(red)], [true, 1], "同一胜场再来：读回，不再投")
	t.eq(l.drop(_content(), run, _rng(), _rolled(), "w3", 0.0)["why"], "not_held", "没持有")
	t.eq(l.check({"w1": c, "w2": c2}), [] as Array[String], "对账无差")


static func run_pool(t: TestCase) -> void:
	t.begin("MOD-275 · 同一胜场普通池与本路径不双投：真实普通池（standard 掉落表）200 次从不出劣化版；掷中后合计只有一件；普通池那份里塞进劣化版 → pool_had_lesser")
	var run := _run()
	var l := Mod275Lesser.new()
	var c := _content()
	l.arm(c, run, _rng(), &"core", "p", 0.0)
	var red := StringName(String(c[HOLD]))
	var rule: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var ever := 0
	var total := 0
	for s in 200:
		var rolled := DropResolver.roll(c, rule, LootContext.new(), run.items, _rng(s))
		ever += (rolled["dropped"] as Array).count(red)
		var res := Mod275Lesser.new().drop(c, run, _rng(s), rolled, "p%d" % s, 0.0)
		total += (rolled["dropped"] as Array).count(red)
		if String(res["why"]) != "dropped":
			t.check(false, "种子 %d：%s" % [s, String(res["why"])])
			return
	t.eq([ever, total], [0, 200], "普通池 0 件，本路径每场 1 件")
	var dirty := _rolled()
	(dirty["dropped"] as Array).append(red)
	t.eq(l.drop(c, run, _rng(), dirty, "dirty", 0.0)["why"], "pool_had_lesser", "普通池里先有了：报")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-275 · 关 / 非布尔：照原 arm / roll_drop 直走（不登记、不查读回）—— 结果与开着一样")
	var run := _run()
	for raw in [{"lesser.track": false}, {"lesser.track": "x"}]:
		var l := Mod275Lesser.new(Mod275Config.from(raw))
		var c := _content()
		var ref := _content()
		var res := l.arm(c, run, _rng(), &"core", "o", 0.0)
		t.eq([String(res["held"]), JSON.stringify(c)], [String(RedSources.arm(ref, run, _rng(), 0.0)), JSON.stringify(ref)], "%s：持有一样" % str(raw))
		var rolled := _rolled()
		t.eq([bool(l.drop(c, run, _rng(), rolled, "o", 0.0)["dropped"]), l.holds.size(), l.drops.size()], [true, 0, 0], "掉落一样、不登记")
