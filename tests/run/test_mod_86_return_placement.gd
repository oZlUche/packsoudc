## MOD-86 返程落地的安置与演出分开（[Mod86Place] [Mod86Run]），在 L2-08 原返程演练上：
## 正常 / 减动效 / 无演出三模式存放一致，只演出不同，重播不重建物品；只给已结清批次演出；挤地面一空位、多件等待、拾起腾位、
## 放回、换点、两轮读回，等待件按原顺序只补放一次；关发现仍能取放旧件；读回逐件核归属，不按整批 landed 推断。
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const C := preload("res://tests/run/test_p07_scavenger_return_cards.gd")
const U := preload("res://core/run/mod_86/mod86_place.gd")

const AT := 4


static func _crowded(size: int, opts: Dictionary = {}) -> P07ScavengerReturnPractice:
	var s := C.hit_seed(func(b: Array) -> bool: return b.size() == size, "", M.CROWDED)
	if s <= 0:
		return null
	var o := opts.duplicate()
	o["seed"] = s
	var p := P.open(M.CROWDED, [], o)
	C.back(p)
	return p


static func run_mode(t: TestCase) -> void:
	t.begin("MOD-86 · 演出模式：未写 = normal；不认识的值只停演出")
	t.eq([U.mode_of(null), U.mode_of("reduced"), U.mode_of(3), U.mode_of("x")],
		[{"mode": "normal", "reason": ""}, {"mode": "reduced", "reason": ""}, {"mode": "none", "reason": "invalid"}, {"mode": "none", "reason": "invalid"}], "四种写法")


static func run_three_modes(t: TestCase) -> void:
	t.begin("MOD-86 · 三模式：地面与背包 UID、位置、负重、标记、队列一致；只有延迟与掉落不同；重播不重建物品")
	var a := _crowded(3)
	var b := _crowded(3, {"reduced": true})
	t.check(a != null, "找到三件一批的挤地面种子")
	t.eq(U.placement(b), U.placement(a), "原演练开减动效：存放与平常一样")
	var n0 := int(a.record["next_uid"])
	var g0 := ItemInstance._next_uid
	var things0: Array = a.things.keys()
	var shows := {}
	for m in U.MODES:
		shows[m] = U.show(a, 0, m)
	t.eq((shows["normal"]["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["delay"], r["fall"]]), [[0.0, true], [R.LAND_GAP, true]], "平常：依次掉落")
	t.eq((shows["reduced"]["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["delay"], r["fall"]]), [[0.0, false], [0.0, false]], "减动效：直接放下")
	t.eq(shows["none"]["rows"], [], "无演出：不演")
	t.eq([(shows["normal"]["rows"] as Array).map(func(r: Dictionary) -> Variant: return r["spot"]), (shows["reduced"]["rows"] as Array).map(func(r: Dictionary) -> Variant: return r["spot"])],
		[(U.placement(a)["grounds"][str(AT)] as Array).map(func(r: Dictionary) -> Variant: return r["spot"]), (U.placement(a)["grounds"][str(AT)] as Array).map(func(r: Dictionary) -> Variant: return r["spot"])], "演出位置 = 实际存放位置")
	var place := U.placement(a)
	for m in U.MODES:
		t.eq(U.show(a, 0, m), shows[m], "%s 重播一样" % m)
	t.eq([U.placement(a), int(a.record["next_uid"]), ItemInstance._next_uid, a.things.keys()], [place, n0, g0, things0], "重播不重建物品、不动计数")
	t.eq(shows["normal"]["status"].values(), ["ground:4", "ground:4", "waiting:4"], "第三件在等位（不按整批 landed 算）")


static func run_settled_only(t: TestCase) -> void:
	t.begin("MOD-86 · 只给已结清批次演出：待选中拒，结清后才演")
	var p: P07ScavengerReturnPractice = null
	for s in range(1, 3000):
		if C.first(s, AT) >= R.CHANCE:
			continue
		var q := P.open(M.LOOP, [K.S1], {"seed": s})
		C.back(q)
		if String(q.pending().get("kind", "")) == "batch":
			p = q
			break
	t.check(p != null, "找到待选批次")
	t.eq([U.show(p, 0)["why"], U.show(p, 5)["why"]], [U.X_NOT_SETTLED, U.X_NO_BATCH], "待选中 / 没有这批：拒")
	t.eq(U.audit(p), [], "待选中的件不算错")
	p.keep_batch()
	t.eq([U.show(p, 0)["why"], (U.show(p, 0)["rows"] as Array).size()], ["", (p.batch(0)["uids"] as Array).size()], "结清后演出")


static func run_crowded(t: TestCase) -> void:
	t.begin("MOD-86 · 挤地面：一空位、拾起腾位、放回、换点、两轮读回；等待件按原顺序只补放一次")
	var p := _crowded(3)
	var st := U.new_state()
	var uids: Array = p.batch(0)["uids"]
	t.eq([U.placement(p)["waiting"], U.audit(p)], [{str(AT): [int(uids[2])]}, []], "两件落地、第三件等位")
	var r := U.pick(p, st, int(uids[0]))
	t.eq([r["why"], r["settled"]], ["", [int(uids[2])]], "拾起腾出一空位：等待件补放")
	var g: Array = U.placement(p)["grounds"][str(AT)]
	t.eq(g.map(func(x: Dictionary) -> Array: return [x["uid"], x["via"]]), [[int(uids[1]), "land"], [int(uids[2]), "settle"]], "来路：落地 / 补放")
	t.eq(U.put(p, st, int(uids[0]))["why"], P.X_NO_ROOM, "放回：地上又满")
	t.eq(U.pick(p, st, int(uids[1]))["settled"], [], "再拾起：没有等待件，不补放")
	t.eq(U.put(p, st, int(uids[1]))["why"], "", "放回")
	t.eq((U.placement(p)["grounds"][str(AT)] as Array).map(func(x: Dictionary) -> String: return String(x["via"])), ["settle", "put"], "来路：补放 / 放回")
	p.step_to(0)
	t.eq([U.pick(p, st, int(uids[2]))["why"], U.put(p, st, int(uids[0]))["why"]], [P.X_NOT_HERE, ""], "换点：不能隔空捡，可放在脚下")
	var want := U.placement(p)
	var rt := Mod86Run.round_trip(p, Mod19Config.from({}), st)
	rt = Mod86Run.round_trip(rt[0], rt[1], rt[2])
	t.eq([U.placement(rt[0]), rt[3], rt[2]["settled"]], [want, [], {str(int(uids[2])): 1}], "两轮读回：存放一样、归属全对、补放只记一次")
	t.eq((st["settled"] as Dictionary), {str(int(uids[2])): 1}, "补放簿：一件一次")


static func run_many_wait(t: TestCase) -> void:
	t.begin("MOD-86 · 多件等待：先在 4 号地上放一件旧物，三件一批只落一件、两件等；按原顺序逐件补放，每件一次")
	var s := 0
	for x in range(1, 30000):
		if C.first(x, 1) < R.CHANCE and C.first(x, AT) < R.CHANCE and C.drawn(x, AT, "", M.CROWDED).size() == 3:
			s = x
			break
	t.check(s > 0, "找到 1 号与 4 号都中、4 号三件的种子 %d" % s)
	var p := P.open(M.CROWDED, [], {"seed": s})
	var st := U.new_state()
	for id in [1, 0, 1]:
		p.step_to(id)
	var old := int((p.ground_of(1).items()[0] as ItemInstance).uid)
	U.pick(p, st, old)
	for id in [0, AT]:
		p.step_to(id)
	t.eq(U.put(p, st, old)["why"], "", "首访 4 号：把旧物放下占一格")
	p.step_to(0)
	p.step_to(AT)
	var uids: Array = p.batch(1)["uids"]
	var wait: Array = U.placement(p)["waiting"].get(str(AT), [])
	t.eq(wait, [int(uids[1]), int(uids[2])], "只剩一空位：第一件落地，后两件按原顺序等")
	t.eq(U.audit(p), [], "归属全对")
	var first := U.pick(p, st, old)
	t.eq(first["settled"], [int(uids[1])], "拾起旧物：先等的那件补放")
	var second := U.pick(p, st, int(uids[0]))
	t.eq(second["settled"], [int(uids[2])], "再拾一件：后等的那件补放")
	t.eq(U.pick(p, st, int(uids[1]))["settled"], [], "没有等待件：不再补放")
	t.eq(st["settled"], {str(int(uids[1])): 1, str(int(uids[2])): 1}, "补放簿：每件一次")
	for u in [int(uids[1]), int(uids[2])]:
		t.eq((p.record["trace"][str(u)]["path"] as Array).count("ground:%d" % AT), 1, "uid %d 去向里只落地一次" % u)


static func run_discovery_off(t: TestCase) -> void:
	t.begin("MOD-86 · 关发现：不判新批次，仍能取放旧件、补放照原规则")
	var p := _crowded(3)
	var st := U.new_state()
	var off := Mod19Config.from({"return.judge": false})
	var uids: Array = p.batch(0)["uids"]
	Mod69Gate.step(p, off, 0)
	Mod69Gate.step(p, off, AT)
	t.eq((p.record["batches"] as Array).size(), 1, "关着回访：不出新批")
	var r := U.pick(p, st, int(uids[0]))
	t.eq([r["why"], r["settled"], U.put(p, st, int(uids[0]))["why"]], ["", [int(uids[2])], P.X_NO_ROOM], "取放与补放照常")


static func run_audit(t: TestCase) -> void:
	t.begin("MOD-86 · 读回核归属：地上少了的件、重复归属都列出；补放只在真落下时记")
	var p := _crowded(3)
	var st := U.new_state()
	var uids: Array = p.batch(0)["uids"]
	var d := Mod86Run.save(p, Mod19Config.from({}), st)
	var rows: Array = d["grounds"][str(AT)]
	var gone := int(rows[0][0])
	d["grounds"][str(AT)] = rows.slice(1)
	d["things"].erase(str(gone))
	var got := Mod86Run.restore(JSON.parse_string(JSON.stringify(d)))
	var q: P07ScavengerReturnPractice = got[0]
	var issues: Array = got[3]
	t.eq(issues.map(func(x: Dictionary) -> Array: return [x["uid"], x["why"]]), [[gone, "mismatch"], [gone, "landed_missing"]], "记录说在地上、实物不在：列出")
	t.eq([U.show(q, 0)["status"][str(gone)], (U.show(q, 0)["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"])).has(gone)], ["gone", false], "演出不演不在的件")
	t.eq([got[2]["settled"], q.ground_of(AT).has_item(int(uids[2]))], [{str(int(uids[2])): 1}, true], "腾出的位子：读回时等待件补放一次")
	var d2 := Mod86Run.save(p, Mod19Config.from({}), st)
	(d2["bag"] as Array).append(d2["things"][str(int(uids[0]))])
	var dup := Mod86Run.restore(JSON.parse_string(JSON.stringify(d2)))
	t.check((dup[3] as Array).any(func(x: Dictionary) -> bool: return int(x["uid"]) == int(uids[0]) and String(x["why"]) == "twice"), "同一件又在地上又在包里：列出")
