## MOD-390：通用闲话的候选与近期去重。自造句子（只有 id，没有文案）、自造通用池（临时换进去，跑完换回）、隔离局外存档、本地随机源
extends RefCounted

const X := preload("res://core/run/mod_390/mod390_chatter.gd")


static func _line(id: String, kind: StringName = NpcLine.LORE, requires: Array[EventCondition] = []) -> NpcLine:
	var l := NpcLine.new()
	l.id = StringName(id)
	l.kind = kind
	l.requires = requires
	return l


static func _def(id: StringName, ids: Array) -> NpcDef:
	var d := NpcDef.new()
	d.id = id
	for x in ids:
		d.lines.append(_line(String(x)))
	return d


static func _common(ids: Array) -> NpcDef:
	return _def(NpcDef.COMMON, ids)


static func _ids(prefix: String, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append("%s%02d" % [prefix, i])
	return out


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _all_same(steps: Array) -> bool:
	for s in steps:
		if not (bool(s["same"]) and bool(s["rng_same"]) and bool(s["pool_same"])):
			return false
	return true


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原 next_line 照掷；未知键留；存读回；通用池换回")
	var before: Variant = NpcChatter.defs().get(NpcDef.COMMON)
	var d := _def(NpcDef.SHOPKEEPER, ["a"])
	var off := X.look(d, _common([]), MetaState.new(), _rng(1), {Mod390Config.KEY: false})
	t.check(String(off["why"]) == "off" and String(off["got"]) == "a", "关：照掷出 a")
	t.eq(String(X.look(d, _common([]), MetaState.new(), _rng(1), {Mod390Config.KEY: 3})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod390Config.from({Mod390Config.KEY: false, "u": 1})
	t.eq(cfg.unknown, {"u": 1}, "未知键原样留")
	t.eq(Mod390Run.restore(JSON.parse_string(JSON.stringify(Mod390Run.save(cfg)))).why(), "off", "存读回：关")
	t.check(NpcChatter.defs().get(NpcDef.COMMON) == before, "通用池已换回原来那份")


static func run_empty(t: TestCase) -> void:
	t.begin("空池：返回空、历史不动")
	var m := MetaState.new()
	var s := X.step(_def(NpcDef.SHOPKEEPER, []), _common([]), m, _rng(2))
	t.check(String(s["got"]) == "" and bool(s["same"]), "没句可说")
	t.eq(NpcChatter.recent(m, NpcDef.SHOPKEEPER), [], "历史空")


static func run_single(t: TestCase) -> void:
	t.begin("单句：每次都是它；历史里同一 id 重复记，最多十条")
	var m := MetaState.new()
	var steps := X.run(_def(NpcDef.SHOPKEEPER, ["only"]), _common([]), m, _rng(3), 13)
	t.check(_all_same(steps), "13 次都与独立推算相同")
	t.eq(NpcChatter.recent(m, NpcDef.SHOPKEEPER).size(), 10, "历史封顶 10")
	t.check(int(steps[12]["relaxed"]) == 10, "第 13 次：十句全禁，放开十句才挑得到")


static func _cycle(t: TestCase, n: int, seed_: int) -> void:
	var m := MetaState.new()
	var steps := X.run(_def(NpcDef.SHOPKEEPER, _ids("l", n)), _common([]), m, _rng(seed_), n + 15)
	t.check(_all_same(steps), "%d 句：%d 次都与独立推算相同（id、随机状态、可选集合）" % [n, n + 15])
	var first: Array = []
	for i in n:
		first.append(steps[i]["got"])
	var uniq := {}
	for x in first:
		uniq[x] = true
	t.eq(uniq.size(), n, "%d 句：前 %d 次各不相同" % [n, n])
	var cyc := true
	for i in range(n, n + 15):
		cyc = cyc and steps[i]["got"] == steps[i - n]["got"] and (steps[i]["allowed"] as Array).size() == 1
	t.check(cyc, "%d 句：之后每次只剩最旧那句可挑 → 按固定次序轮转（不再随机）" % n)


static func run_small(t: TestCase) -> void:
	t.begin("少于十句（4）与恰好十句：先各说一遍，之后最旧优先放开，成固定轮转")
	_cycle(t, 4, 5)
	_cycle(t, 10, 6)


static func run_large(t: TestCase) -> void:
	t.begin("超过十句（13）：始终不放开，每次在最近十句以外的 3 句里掷；最近十句无重复")
	var m := MetaState.new()
	var steps := X.run(_def(NpcDef.SHOPKEEPER, _ids("l", 13)), _common([]), m, _rng(7), 40)
	t.check(_all_same(steps), "40 次都与独立推算相同")
	var ok := true
	for i in range(10, 40):
		ok = ok and int(steps[i]["relaxed"]) == 0 and (steps[i]["allowed"] as Array).size() == 3
	t.check(ok, "第 11 次起：不放开、可挑 3 句")
	var win := NpcChatter.recent(m, NpcDef.SHOPKEEPER)
	var u := {}
	for x in win:
		u[x] = true
	t.eq(u.size(), 10, "最近十句各不相同")


static func run_merge(t: TestCase) -> void:
	t.begin("合并次序：本人的在前、通用的在后；不在三位里的不并通用；情境句（问候 / 钱不够）剔除、分列")
	var d := _def(NpcDef.BLACKSMITH, ["own1"])
	d.lines.append(_line("hi", NpcLine.GREET))
	d.lines.append(_line("poor", NpcLine.SHORT_MINE))
	var c := _common(["c1", "c2"])
	c.lines.append(_line("c_hi", NpcLine.GREET))
	var rows := X.candidates(d, c, MetaState.new())
	t.eq(rows.map(func(r): return r["id"]), ["own1", "hi", "poor", "c1", "c2", "c_hi"], "列出全部，本人在前")
	t.eq(rows.filter(func(r): return bool(r["in_pool"])).map(func(r): return r["id"]), ["own1", "c1", "c2"], "进池的：情境句剔除")
	t.eq(rows.filter(func(r): return bool(r.get("situational", false))).size(), 3, "情境句 3 句单列")
	var s := X.step(d, c, MetaState.new(), _rng(8))
	t.check(bool(s["pool_same"]), "与原 open_lines 次序相同：%s" % str(s["host_pool"]))
	var stranger := _def(&"mod390_stranger", ["x"])
	t.eq(X.step(stranger, c, MetaState.new(), _rng(9))["pool"], ["x"], "不在三位里的：不并通用句")


static func run_conditions(t: TestCase) -> void:
	t.begin("切换开放条件：旗标没立不进池；立了进池；说过再关掉，历史里还占着一格")
	var flag := HasFlag.new()
	flag.flag = &"mod390_gate"
	var conds: Array[EventCondition] = [flag]
	var d := _def(NpcDef.SHOPKEEPER, ["free"])
	d.lines.append(_line("gated", NpcLine.LORE, conds))
	var m := MetaState.new()
	var s1 := X.step(d, _common([]), m, _rng(10))
	t.check(s1["pool"] == ["free"] and bool(s1["pool_same"]), "没立：只有 free")
	m.set_flag(&"mod390_gate", 1)
	var steps := X.run(d, _common([]), m, _rng(11), 3)
	t.check(_all_same(steps) and steps[0]["pool"] == ["free", "gated"], "立了：两句都在池里")
	var said_gated := NpcChatter.recent(m, NpcDef.SHOPKEEPER).has("gated")
	m.set_flag(&"mod390_gate", 0)
	var s3 := X.step(d, _common([]), m, _rng(12))
	t.check(s3["pool"] == ["free"] and bool(s3["same"]), "关掉：池里又只有 free")
	t.check(not said_gated or (s3["said_before"] as Array).has("gated"), "说过的 gated 还在历史里占着")


static func run_two_histories(t: TestCase) -> void:
	t.begin("交错两份独立历史：两位共用通用池、各记各的；同一句通用句可以被两位接连说")
	var m := MetaState.new()
	var c := _common(_ids("c", 3))
	var a := _def(NpcDef.SHOPKEEPER, [])
	var b := _def(NpcDef.BLACKSMITH, [])
	var ra := _rng(13)
	var rb := _rng(13)
	var back_to_back := false
	var ok := true
	for i in 12:
		var sa := X.step(a, c, m, ra)
		var sb := X.step(b, c, m, rb)
		ok = ok and bool(sa["same"]) and bool(sb["same"]) and bool(sa["rng_same"]) and bool(sb["rng_same"])
		back_to_back = back_to_back or sa["got"] == sb["got"]
	t.check(ok, "交错 24 次都与独立推算相同")
	t.check(NpcChatter.recent(m, NpcDef.SHOPKEEPER).size() == 10 and NpcChatter.recent(m, NpcDef.BLACKSMITH).size() == 10, "两份历史各自封顶 10")
	t.check(back_to_back, "同一句通用句被两位接连说过（去重只在各自历史里）")


static func run_dup_ids(t: TestCase) -> void:
	t.begin("按 id 去重：本人句与通用句同 id 时池里两条都在（被掷中的机会翻倍），禁用时一起禁")
	var d := _def(NpcDef.SHOPKEEPER, ["same", "own"])
	var c := _common(["same", "cx"])
	var m := MetaState.new()
	var s := X.step(d, c, m, _rng(14))
	t.eq(s["pool"], ["same", "own", "same", "cx"], "池里 same 两条")
	var steps := X.run(d, c, m, _rng(15), 6)
	t.check(_all_same(steps), "之后 6 次都与独立推算相同")
	var hit := 0
	for i in 400:
		var mm := MetaState.new()
		var got := String(X.step(d, c, mm, _rng(1000 + i))["got"])
		if got == "same":
			hit += 1
	t.check(hit > 150, "空历史头一句掷中 same 的 %d / 400（约一半，不是三分之一）" % hit)


static func run_save_load(t: TestCase) -> void:
	t.begin("存读后：历史一样、随机状态记成整数接着掷，下一句与没存读的相同；旧档超长历史读回截到最近十句")
	var d := _def(NpcDef.SHOPKEEPER, _ids("l", 12))
	var c := _common([])
	var m := MetaState.new()
	var r := _rng(16)
	X.run(d, c, m, r, 7)
	var state := r.state
	var m2 := X.reload_meta(m)
	t.eq(NpcChatter.recent(m2, NpcDef.SHOPKEEPER), NpcChatter.recent(m, NpcDef.SHOPKEEPER), "历史读回一样")
	var r2 := RandomNumberGenerator.new()
	r2.state = int(JSON.parse_string(JSON.stringify({"s": str(state)}))["s"])
	var a := X.run(d, c, m, r, 5)
	var b := X.run(d, c, m2, r2, 5)
	t.eq(b.map(func(s): return s["got"]), a.map(func(s): return s["got"]), "接着掷 5 句一样")
	var long := MetaState.new()
	long.npc_said[String(NpcDef.SHOPKEEPER)] = _ids("old", 14)
	t.eq(NpcChatter.recent(X.reload_meta(long), NpcDef.SHOPKEEPER), _ids("old", 14).slice(4), "14 条的旧历史读回留最近 10 条")
