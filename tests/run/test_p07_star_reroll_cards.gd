## P07-L2-07 A2 the astrologer's eight cards on the star-change practice ([P07StarRerollCards],
## [P07StarRerollPractice]): taking them at the five qual slots; each card alone, compared with no card and with the
## card held but not used; 04S1 two results without putting back, 04S2 three edges, 04S3 keep the old type, 04S4
## strike a type; 04P1 points from arrivals, 04P2 markers and the step that uses them, 04P3 shields, 04P4 exp; no
## reward from staying, walking back, another chapter or a kept result; save and load of a waiting result.
extends RefCounted

const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _type(p: P, id: int) -> String:
	return String(NodeEvents.effective_type(p.graph().get_node(id)))


static func _chances(p: P, id: int, opts: Dictionary = {}) -> Dictionary:
	var out := {}
	for c in p.preview(id, opts)["chances"]:
		out[String(c[0])] = [int(c[1]), int(c[2])]
	return out


static func _names(a: Array) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	return out


## A practice whose map reads [param weights] instead of its own (constructed input for short tables)
static func _weighted(weights: Dictionary, cards: Array) -> P:
	var p := P.open(M.FULL, cards)
	var r := p.events().rules.duplicate() as NodeRules
	r.random_weights = weights
	p.events().rules = r
	return p


static func run_slots(t: TestCase) -> void:
	t.begin("改星牌 · 五个正常质变位：明确无信才给角色牌，每位一张，可混通用，不重复")
	var picks := K.new_picks()
	t.eq(K.next_slot(picks), 6, "第一位是 6 级")
	t.eq(K.offer(picks), [K.P1, K.P2, K.P3, K.P4, K.S1, K.S2, K.S3, K.S4, K.GENERIC], "八张角色牌加通用回退")
	t.eq(K.take(picks, K.P1), "", "6 级拿择路")
	t.eq(K.take(picks, K.P1), K.T_TAKEN, "同一张不能再拿")
	t.eq(K.take(picks, K.GENERIC), "", "12 级拿通用")
	t.eq(K.offer(picks).size(), 8, "18 级还剩 7 张角色牌加通用")
	t.check(not K.offer(picks).has(K.P1), "择路不再出现")
	t.eq(K.take(picks, "05P1"), K.T_UNKNOWN, "别的角色的牌不收")
	for c in [K.S1, K.S3, K.P3]:
		t.eq(K.take(picks, c), "", "拿 %s" % c)
	t.eq(K.next_slot(picks), -1, "五位用完")
	t.eq(K.take(picks, K.P4), K.T_NO_SLOT, "第六张被拒")
	t.eq(K.held_of(picks), [K.P1, K.S1, K.S3, K.P3], "持有四张角色牌（另一位是通用）")
	t.eq([int(picks[0]["slot"]), int(picks[1]["slot"]), int(picks[4]["slot"])], [6, 12, 30], "按 6 / 12 / 30 记位")
	t.eq(K.offer([], false), [], "有神：质变位不给角色牌")
	t.eq(K.take([], K.P1, false), K.T_NOT_FAITHLESS, "有神：拿角色牌被拒")
	# 分两趟覆盖八张
	var trip_a := P.open(M.FULL, [K.P1, K.P2, K.S1, K.S2, K.S4])
	var trip_b := P.open(M.FULL, [K.P3, K.P4, K.S3, K.GENERIC, K.GENERIC])
	var seen := {}
	for c in trip_a.held() + trip_b.held():
		seen[c] = true
	t.eq(seen.size(), 8, "两趟合起来八张都拿到过")
	t.eq(trip_b.held(), [K.P3, K.P4, K.S3], "第二趟三张角色牌、两位通用")


static func run_two(t: TestCase) -> void:
	t.begin("04S1 双解：按原合法权重不放回给两种，必选其一；不足两种不开放；与悔棋互斥")
	var none := P.open(M.FULL)
	none.confirm(6)
	var idle := P.open(M.FULL, [K.S1])
	idle.confirm(6)
	t.eq(_type(idle, 6), _type(none, 6), "持牌不用：与无牌一样，直接生效（%s）" % _type(none, 6))
	t.eq(String(none.confirm(5, {"two": true})["why"]), P.X_NOT_HELD, "无牌不能要两种")
	var p := P.open(M.FULL, [K.S1])
	var before := JSON.stringify(p.graph().to_dict())
	var r := p.confirm(6, {"two": true})
	t.eq(String(r["why"]), "", "用双解")
	var two := _names(r["types"])
	t.eq(two.size(), 2, "给两种")
	t.check(two[0] != two[1], "两种不同")
	for x in two:
		t.check(x in ["search", "event", "shop", "chest"], "%s 在 6 号的合法表里（不含战斗、休息）" % x)
	t.eq(p.left(), 1, "揭晓即扣 1 次")
	t.check(not bool(r["applied"]), "还没生效")
	t.eq(JSON.stringify(p.graph().to_dict()), before, "选之前地图不动")
	t.eq(p.skill_why(), R.W_PENDING, "等着选：技能不能再开")
	t.eq(String(p.confirm(5)["why"]), R.W_PENDING, "等着选时确认别处被拒")
	t.eq(String(p.keep()["why"]), P.X_TWO_ONLY, "双解不能悔棋（互斥）")
	t.eq(String(p.adopt()["why"]), P.X_BAD_CHOICE, "双解不能只拿一个")
	t.eq(String(p.choose(2)["why"]), P.X_BAD_CHOICE, "只有两项")
	# 存退：同一结果
	var q := P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq(_names(q.pending()["types"]), two, "读档后还是这两种")
	t.eq(q.left(), 1, "读档后仍剩 1 次")
	t.eq(String(q.choose(1)["why"]), "", "选第二种")
	t.eq(_type(q, 6), two[1], "6 号改成 %s" % two[1])
	t.eq(String(q.choose(0)["why"]), P.X_NO_PENDING, "重复回调：再选被拒")
	t.eq(q.left(), 1, "只扣一次")
	t.check(R.changed_at(q.record, 6), "锁点")
	# 不足两种：构造只剩一种可变的表
	var short := _weighted({"battle": 3, "search": 2}, [K.S1])
	t.eq(_chances(short, 1), {"search": [2, 2]}, "构造：1 号只能变搜索")
	t.eq(String(short.confirm(1, {"two": true})["why"]), P.X_TWO_SHORT, "不足两种：双解不开放")
	t.eq(short.left(), 2, "不扣")
	# 频率（手算：1 号表 2/7、2/7、1/7、1/7、1/7，不放回）
	var table := R.table(p.graph(), p.graph().get_node(1), p.weights())
	var has := {}
	for s in 7000:
		for x in R.pick_two(table, R.stream(s, 1, 1)):
			has[String(x)] = int(has.get(String(x), 0)) + 1
	t.check(absi(int(has.get("search", 0)) - 3800) < 160, "搜索出现在两种里约 54.3%%（%d / 7000）" % int(has.get("search", 0)))
	t.check(absi(int(has.get("shop", 0)) - 2133) < 160, "商店出现约 30.5%%（%d / 7000）" % int(has.get("shop", 0)))
	t.check(not has.has("battle"), "原类战斗不出现")


static func run_far(t: TestCase) -> void:
	t.begin("04S2 远引：可选恰好 3 条边的普通点，两条边内照旧")
	var none := P.open(M.FULL)
	t.eq(String(none.confirm(9)["why"]), R.N_NEEDS_FAR, "无牌：9 号 3 条边被拒")
	t.eq(none.left(), 2, "不扣")
	var idle := P.open(M.FULL, [K.S2])
	t.eq(String(idle.confirm(9)["why"]), R.N_NEEDS_FAR, "持牌不用：同样被拒")
	t.eq(String(idle.confirm(1)["why"]), "", "持牌不用：1 号照常改")
	t.eq(R.change_of(idle.record, 1)["cards"], [], "这一次没有用远引")
	var p := P.open(M.FULL, [K.S2])
	t.eq(String(p.confirm(9, {"far": true})["why"]), "", "用远引改 9 号")
	var c := R.change_of(p.record, 9)
	t.eq([c["dist"], c["cards"]], [3, [K.S2]], "记下 3 条边、用了远引")
	t.eq(String(p.confirm(1, {"far": true})["why"]), "", "带远引也能改两条边内的 1 号")
	t.eq(R.change_of(p.record, 1)["cards"], [], "1 号这次没有借远引")
	t.eq(String(P.open(M.FULL, [K.S2]).confirm(11, {"far": true})["why"]), R.N_FAR, "4 条边仍太远")


static func run_regret(t: TestCase) -> void:
	t.begin("04S3 悔棋：单结果揭晓后可保留原类型，仍扣一次且锁点")
	var none := P.open(M.FULL)
	t.check(bool(none.confirm(1)["applied"]), "无牌：立即生效")
	var idle := P.open(M.FULL, [K.S3])
	var r := idle.confirm(1)
	t.check(not bool(r["applied"]), "持牌：揭晓后先等一下")
	t.eq(_names(idle.pending()["types"]), [_type(none, 1)], "揭晓的与无牌相同（%s）" % _type(none, 1))
	t.eq(String(idle.adopt()["why"]), "", "采用")
	t.eq(_type(idle, 1), _type(none, 1), "持牌不用：结果与无牌一样")
	var p := P.open(M.FULL, [K.S3])
	var old: Dictionary = p.graph().get_node(1).content.duplicate(true)
	p.confirm(1)
	t.eq(String(p.keep()["why"]), "", "悔棋：保留原类型")
	t.eq(_type(p, 1), "battle", "1 号仍是战斗")
	t.eq(JSON.stringify(p.graph().get_node(1).content), JSON.stringify(old), "敌人原样")
	t.eq(p.left(), 1, "仍扣 1 次")
	var c := R.change_of(p.record, 1)
	t.eq([c["kept"], c["to"], c["cards"]], [true, "battle", [K.S3]], "记下：保留原类、用了悔棋")
	t.eq(String(p.confirm(1)["why"]), R.N_CHANGED, "锁点：本章不能再改")
	t.eq(String(p.keep()["why"]), P.X_NO_PENDING, "重复回调：再悔被拒")
	# 揭晓后读档：同一结果
	var w := P.open(M.FULL, [K.S3])
	w.confirm(5)
	var q := P.restore(JSON.parse_string(JSON.stringify(w.to_dict())))
	t.eq(q.pending()["types"], w.pending()["types"], "读档后揭晓结果不变")
	t.eq(String(q.adopt()["why"]), "", "读档后采用")
	t.eq(_type(q, 5), String(w.pending()["types"][0]), "5 号改成揭晓的那一种")


static func run_avoid(t: TestCase) -> void:
	t.begin("04S4 避忌：抽取前剔除一类再按原权重抽，须仍有合法结果；配双解须剩两类")
	var none := P.open(M.FULL)
	var idle := P.open(M.FULL, [K.S4])
	t.eq(_chances(idle, 1), _chances(none, 1), "持牌不用：概率与无牌相同（/7）")
	var p := P.open(M.FULL, [K.S4])
	t.eq(_chances(p, 1, {"avoid": "event"}), {"search": [2, 5], "shop": [1, 5], "rest": [1, 5], "chest": [1, 5]},
		"剔除事件：搜索 2/5，商店、休息、宝箱各 1/5")
	var r := p.confirm(1, {"avoid": "event"})
	t.eq(String(r["why"]), "", "用避忌")
	t.check(_type(p, 1) != "event" and _type(p, 1) != "battle", "抽到的不是事件也不是原类（%s）" % _type(p, 1))
	t.eq(R.change_of(p.record, 1)["cards"], [K.S4], "记下用了避忌")
	t.eq(String(P.open(M.FULL, [K.S4]).confirm(1, {"avoid": "battle"})["why"]), P.X_AVOID_BAD, "剔除原类无意义：被拒")
	t.eq(String(P.open(M.FULL).confirm(1, {"avoid": "event"})["why"]), P.X_NOT_HELD, "无牌不能剔除")
	var one := _weighted({"battle": 3, "search": 2}, [K.S4])
	t.eq(String(one.confirm(1, {"avoid": "search"})["why"]), P.X_AVOID_EMPTY, "剔除后没有合法结果：被拒")
	t.eq(one.left(), 2, "不扣")
	var pair := _weighted({"battle": 3, "search": 2, "event": 2}, [K.S1, K.S4])
	t.eq(String(pair.confirm(1, {"two": true, "avoid": "event"})["why"]), P.X_AVOID_EMPTY, "配双解剔除后只剩一类：被拒")
	var both := P.open(M.FULL, [K.S1, K.S4])
	var r2 := both.confirm(1, {"two": true, "avoid": "event"})
	t.eq(String(r2["why"]), "", "双解 + 避忌")
	t.check(not _names(r2["types"]).has("event"), "两种里没有被剔除的事件")
	t.eq(both.left(), 1, "合计只扣一次")


static func run_p1(t: TestCase) -> void:
	t.begin("04P1 择路：实际抵达自己改成新类型的点才加层，每层首次自主命中 +4，至多四层")
	var none := P.open(M.FULL)
	none.confirm(1)
	none.step_to(1)
	t.eq(none.hit_bonus(), 0, "无牌：抵达也不加")
	var idle := P.open(M.FULL, [K.P1])
	idle.confirm(1)
	idle.step_to(2)
	t.eq(idle.p1_points(), 0, "持牌、改了但没去：0 层")
	var p := P.open(M.FULL, [K.P1])
	p.confirm(1)
	p.step_to(1)
	t.eq([p.p1_points(), p.hit_bonus()], [1, 4], "抵达改过的 1 号：1 层，首次自主命中 +4")
	p.step_to(0)
	p.step_to(1)
	t.eq(p.p1_points(), 1, "折返再到：不再加")
	# 悔棋留下的不算
	var k := P.open(M.FULL, [K.P1, K.S3])
	k.confirm(1)
	k.keep()
	k.step_to(1)
	t.eq(k.p1_points(), 0, "保留原类型（悔棋）的点：不算")
	# 追认本趟历史
	var late := P.open(M.FULL)
	late.confirm(1)
	late.step_to(1)
	t.eq(late.take(K.P1), "", "到过之后才拿择路")
	t.eq(late.p1_points(), 1, "追认本趟已到过的 1 号：1 层")
	# 跨章与上限：每章改 1、5 号并走到，第三章再改 1 号
	var cap := P.open(M.FULL, [K.P1])
	for ch in 3:
		cap.confirm(1)
		cap.step_to(1)
		if ch < 2:
			cap.confirm(5)
			cap.step_to(5)
			cap.next_chapter()
	t.eq((cap.record["arrived"] as Dictionary).size(), 5, "三章共抵达 5 个改过的点")
	t.eq([cap.p1_points(), cap.hit_bonus()], [4, 16], "至多四层：+16")
	var other := P.open(M.FULL, [K.P1])
	other.confirm(1)
	other.next_chapter()
	other.step_to(1)
	t.eq(other.p1_points(), 0, "上一章改的点，这一章（另一张图）到同号点不算")
	# 进战斗时写进账目
	var f := P.open(M.FULL, [K.P1])
	f.confirm(5)
	f.step_to(1)
	f.step_to(5)
	f.step_to(1)
	t.eq((f.record["battles"] as Array).size(), 1, "1 号是战斗：首次抵达记一场")
	t.eq(int(f.record["battles"][0]["bonus"]), 0, "那时还没到过改过的点：+0")


static func run_p2(t: TestCase) -> void:
	t.begin("04P2 移星：恰为 2 或 3 条边的成功改星给 1 枚路标，至多 2 枚；接近目标的首个普通实走步耗掉它并少 1 时间")
	var none := P.open(M.FULL)
	none.confirm(6)
	var s0 := none.step_to(3)
	t.eq([none.markers().size(), int(s0["time"])], [0, 1], "无牌：没有路标，这一步花 1")
	var idle := P.open(M.FULL, [K.P2])
	idle.confirm(1)
	t.eq(idle.markers().size(), 0, "持牌、改的是 1 条边的点：没有路标")
	var p := P.open(M.FULL, [K.P2])
	p.confirm(6)
	t.eq(p.markers(), [{"target": 6, "chapter": 1, "dist": 2}], "改 2 条边外的 6 号：1 枚路标")
	var away := p.step_to(2)
	t.eq([int(away["time"]), p.markers().size()], [1, 1], "走向 2 号（离 6 号更远）：照付 1，路标还在")
	var back := p.step_to(0)
	t.eq([int(back["time"]), int(back["marker"]), p.markers().size()], [0, 6, 0], "回到 0 号（离 6 号近了）：这一步花 0，用掉路标")
	t.eq(int(p.record["p2"]["saved"]), 1, "共省 1")
	t.eq(int(p.step_to(3)["time"]), 1, "再往前照付 1")
	# 两枚、一步只耗一枚
	var two := P.open(M.FULL, [K.P2, K.S2])
	two.confirm(6)
	two.confirm(9, {"far": true})
	t.eq(two.markers().size(), 2, "6 号（2 条边）、9 号（3 条边）：两枚")
	var s1 := two.step_to(3)
	t.eq([int(s1["time"]), int(s1["marker"]), two.markers().size()], [0, 6, 1], "0→3 同时接近两处：只耗先得的 6 号那枚")
	var s2 := two.step_to(6)
	t.eq([int(s2["time"]), int(s2["marker"]), two.markers().size()], [0, 9, 0], "3→6 接近 9 号：耗第二枚")
	t.eq(int(two.travel().clock.total), 0, "两步都免了时间")
	# 悔棋不给；过章作废
	var k := P.open(M.FULL, [K.P2, K.S3])
	k.confirm(6)
	k.keep()
	t.eq(k.markers().size(), 0, "保留原类型：没有路标")
	var c := P.open(M.FULL, [K.P2])
	c.confirm(6)
	c.next_chapter()
	t.eq([c.markers().size(), int(c.record["p2"]["lapsed"])], [0, 1], "过章：上一张图的路标作废")
	t.eq(int(c.step_to(3)["time"]), 1, "新章第一步照付")


static func run_p3(t: TestCase) -> void:
	t.begin("04P3 守成：每章首战每个未用次数 8 盾，之后每战按当时未用次数各 4")
	var none := P.open(M.FULL)
	none.step_to(1)
	t.eq(int(none.record["battles"][0]["shield"]), 0, "无牌：首战 0")
	var idle := P.open(M.FULL, [K.P3])
	idle.confirm(5)
	idle.confirm(6)
	idle.step_to(1)
	t.eq(int(idle.record["battles"][0]["shield"]), 0, "持牌、两次都用掉：首战 0")
	var p := P.open(M.FULL, [K.P3])
	p.step_to(1)
	t.eq([p.record["battles"][0]["first"], int(p.record["battles"][0]["shield"])], [true, 16], "首战剩 2 次：16")
	p.confirm(10)
	p.step_to(0)
	p.step_to(3)
	p.step_to(6)
	var last: Dictionary = (p.record["battles"] as Array).back()
	t.eq([last["id"], last["first"], last["left"], last["shield"]], [6, false, 1, 4], "之后一战（6 号）剩 1 次：4")
	p.next_chapter()
	p.step_to(1)
	last = (p.record["battles"] as Array).back()
	t.eq([last["chapter"], last["first"], last["shield"]], [2, true, 16], "下一章首战重新按 8：16")
	var late := P.open(M.FULL)
	late.step_to(1)
	late.take(K.P3)
	late.step_to(0)
	late.step_to(3)
	late.step_to(6)
	last = (late.record["battles"] as Array).back()
	t.eq([last["first"], last["shield"]], [false, 8], "首战后才拿：这一战算之后，2 × 4 = 8")


static func run_p4(t: TestCase) -> void:
	t.begin("04P4 观星：每个不同改星点首次抵达 4 基础经验，每章至多 8，不追补")
	var none := P.open(M.FULL)
	none.confirm(1)
	none.step_to(1)
	t.eq(none.exp_of(1), 0, "无牌：0")
	var p := P.open(M.FULL, [K.P4])
	p.confirm(1)
	p.confirm(5)
	t.eq(p.exp_of(1), 0, "改了没去：0")
	p.step_to(1)
	t.eq(p.exp_of(1), 4, "到 1 号：4")
	p.step_to(5)
	t.eq(p.exp_of(1), 8, "到 5 号：8")
	p.step_to(1)
	p.step_to(5)
	t.eq(p.exp_of(1), 8, "折返：不再给")
	p.next_chapter()
	p.confirm(1)
	p.step_to(1)
	t.eq([p.exp_of(1), p.exp_of(2)], [8, 4], "下一章另算：第 2 章 4")
	var late := P.open(M.FULL)
	late.confirm(1)
	late.step_to(1)
	late.take(K.P4)
	t.eq(late.exp_of(1), 0, "到过之后才拿：不追补")
	late.step_to(0)
	late.step_to(1)
	t.eq(late.exp_of(1), 0, "再去也不补")
	var k := P.open(M.FULL, [K.P4, K.S3])
	k.confirm(1)
	k.keep()
	k.step_to(1)
	t.eq(k.exp_of(1), 0, "保留原类型的点：不给")


static func run_save_isolation(t: TestCase) -> void:
	t.begin("改星牌 · 存退与隔离：路标、账目、选牌位读回不变；uid 计数、全局随机流、user:// 不动")
	var files := _user_files()
	seed(777)
	var mark := randi()
	seed(777)
	var uid := ItemInstance._next_uid
	var p := P.open(M.FULL, [K.P1, K.P2, K.P3, K.P4, K.S3])
	p.confirm(6)
	p.adopt()
	p.step_to(1)
	var q := P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq(q.picks, p.picks, "选牌位不变")
	t.eq(q.markers(), p.markers(), "路标不变")
	t.eq(q.record["battles"], p.record["battles"], "战斗账目不变")
	t.eq(q.record["arrived"], p.record["arrived"], "抵达记录不变")
	var a := p.step_to(0)
	var b := q.step_to(0)
	t.eq([int(a["time"]), int(a["marker"])], [int(b["time"]), int(b["marker"])], "读档后下一步一样（用掉路标、花 0）")
	t.eq(int(b["marker"]), 6, "用的是 6 号的路标")
	t.eq(ItemInstance._next_uid, uid, "物品编号计数器没动")
	t.eq(randi(), mark, "全局随机流没动")
	t.eq(_user_files(), files, "user:// 没有写入或新增")
